#!/usr/bin/env bash
#
# env-guard.sh
#
# PreToolUse hook (matcher: Read|Grep|Bash). Blocks the agent from reading
# `.env` files (secrets) by exiting 2 with a reason on stderr:
#   - Read: file_path is an env file
#   - Grep: path or glob targets an env file
#   - Bash: any word of the command names an env file (cat .env, source .env,
#           grep KEY .env.local, cat < .env, cat .env*, ...)
#
# An env file is `.env`, `.env.<anything>` or `<anything>.env`, except template
# names that hold no secrets: .env.example, .env.sample, .env.template,
# .env.dist, .env.defaults. Code such as process.env or import.meta.env in a
# Bash command is not a file and is let through.
#
# Best-effort safeguard against accidents, not a security boundary: it cannot
# see through indirection such as `cat $(echo .e)nv` or a script that reads the
# file. Put a `permissions.deny` rule next to it if you need a hard guarantee.
#
# Configuration:
#   AICHEMIST_ENV_GUARD_SKIP=1   disable the guard
#
# Fail-open: no python3 or unparsable input lets the call through.

set -u

[ "${AICHEMIST_ENV_GUARD_SKIP:-0}" = "1" ] && exit 0
command -v python3 >/dev/null 2>&1 || exit 0

exec python3 -I -c '
import fnmatch
import json
import os
import re
import sys

SAFE_SUFFIXES = (".example", ".sample", ".template", ".dist", ".defaults")
WORD_RE = re.compile(r"[^\s\x27\"`=<>|;&()]+")
# process.env and friends: code in a search pattern or one-liner, not a file.
CODE_ENV_RE = re.compile(r"(?:^|[^\w-])(?:process|import\.meta|Deno|Bun)\.env$")
# Quoted commit/tag messages are prose, not file paths.
MESSAGE_RE = re.compile(r"(\s(?:-m|--message)[=\s]*)(\"[^\"]*\"|\x27[^\x27]*\x27)")


def is_env_name(name):
    name = name.lower().rstrip("/")
    if not (name == ".env" or name.startswith(".env.") or name.startswith(".env*")
            or name.endswith(".env")):
        return False
    return not name.endswith(SAFE_SUFFIXES)


def is_env_path(path):
    return bool(path) and is_env_name(os.path.basename(str(path).rstrip("/")))


def is_code_expression(word):
    # A word with a slash is a path, so ./process.env stays blocked. Backslashes
    # are dropped because a regex search writes process\.env.
    return "/" not in word and bool(CODE_ENV_RE.search(word.replace("\\", "")))


def glob_hits_env(pattern):
    # A grep glob such as "*.env" or ".env*" is judged by its literal parts.
    pattern = str(pattern or "")
    if not pattern.strip("*/"):
        return False  # matches every file: no narrower than a grep without a glob
    if is_env_name(pattern):
        return True
    return any(fnmatch.fnmatch(sample, pattern) for sample in (".env", ".env.local"))


def bash_hits_env(command):
    command = MESSAGE_RE.sub(r"\1", command)
    return any(is_env_path(word) and not is_code_expression(word)
               for word in WORD_RE.findall(command))


def blocked_target(tool, ti):
    if tool == "Read":
        return ti.get("file_path") if is_env_path(ti.get("file_path")) else None
    if tool == "Grep":
        if is_env_path(ti.get("path")):
            return ti.get("path")
        return ti.get("glob") if glob_hits_env(ti.get("glob")) else None
    if tool == "Bash":
        return "a path in the command" if bash_hits_env(ti.get("command") or "") else None
    return None


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0
    target = blocked_target(data.get("tool_name"), data.get("tool_input") or {})
    if target is None:
        return 0
    sys.stderr.write(
        "Blocked: %s would read a .env file (%s). These files hold secrets and "
        "must not enter the conversation. Ask the user for the specific value "
        "you need, or read .env.example instead.\n" % (data.get("tool_name"), target)
    )
    return 2


sys.exit(main())
'
