import json
import os
import subprocess
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
GUARD = os.path.join(os.path.dirname(HERE), "env-guard.sh")


def guard(tool, tool_input, extra_env=None):
    env = dict(os.environ)
    env.update(extra_env or {})
    payload = json.dumps({"tool_name": tool, "tool_input": tool_input})
    return subprocess.run(["bash", GUARD], input=payload, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, universal_newlines=True, env=env)


class EnvGuardTest(unittest.TestCase):
    def assertBlocked(self, tool, tool_input):
        r = guard(tool, tool_input)
        self.assertEqual(r.returncode, 2, (tool, tool_input, r.stderr))
        self.assertIn(".env", r.stderr)

    def assertAllowed(self, tool, tool_input):
        r = guard(tool, tool_input)
        self.assertEqual(r.returncode, 0, (tool, tool_input, r.stderr))

    def test_read(self):
        for p in (".env", "/app/.env", "/app/.env.local", "/app/.env.production", "/app/prod.env"):
            self.assertBlocked("Read", {"file_path": p})
        for p in ("/app/.env.example", "/app/.env.sample", "/app/.env.template",
                  "/app/environment.ts", "/app/src/env.ts", "/app/.envrc.md", "/app/README.md"):
            self.assertAllowed("Read", {"file_path": p})

    def test_grep(self):
        self.assertBlocked("Grep", {"pattern": "KEY", "path": "/app/.env"})
        self.assertBlocked("Grep", {"pattern": "KEY", "glob": ".env*"})
        self.assertBlocked("Grep", {"pattern": "KEY", "glob": "*.env"})
        self.assertAllowed("Grep", {"pattern": "KEY", "path": "/app/src"})
        self.assertAllowed("Grep", {"pattern": "KEY", "glob": "*.ts"})
        self.assertAllowed("Grep", {"pattern": "KEY", "path": "/app/.env.example"})

    def test_bash_blocked(self):
        for c in ("cat .env", "cat ./config/.env.local", "head -n1 /app/.env", "source .env",
                  "grep KEY .env", "cat < .env", "echo $(cat .env)", "cat .env*",
                  "cd app && cat '.env'", 'cat ".env"', "set -a; . ./.env; set +a",
                  "cat prod.env"):
            self.assertBlocked("Bash", {"command": c})

    def test_bash_allowed(self):
        for c in ("ls -la", "cat .env.example", "git add .env.example", "echo environment",
                  "npm run env", "git commit -m 'document the .env handling'",
                  "cat src/env.ts", "export FOO=bar"):
            self.assertAllowed("Bash", {"command": c})

    def test_code_expressions_allowed(self):
        for c in ('grep -rn "process.env" src', "rg import.meta.env src",
                  r"grep -rn 'process\.env' src", r"rg 'import\.meta\.env' src",
                  "rg Deno.env src", "grep -rn '!process.env' src"):
            self.assertAllowed("Bash", {"command": c})
        # Real files stay blocked, also next to a code expression.
        for c in ("cat ./process.env", "cat config/process.env", "cat my-process.env",
                  "cat preprocess.env", "grep process.env .env"):
            self.assertBlocked("Bash", {"command": c})

    def test_catch_all_globs_allowed(self):
        for g in ("*", "**", "**/*"):
            self.assertAllowed("Grep", {"pattern": "KEY", "glob": g})
        for g in (".*", "**/.env", ".env"):
            self.assertBlocked("Grep", {"pattern": "KEY", "glob": g})

    def test_other_tools_ignored(self):
        self.assertAllowed("Write", {"file_path": "/app/.env"})
        self.assertAllowed("Glob", {"pattern": "**/.env"})

    def test_skip_and_bad_input(self):
        r = guard("Read", {"file_path": ".env"}, {"AICHEMIST_ENV_GUARD_SKIP": "1"})
        self.assertEqual(r.returncode, 0)
        r = subprocess.run(["bash", GUARD], input="not json", stdout=subprocess.PIPE,
                           stderr=subprocess.PIPE, universal_newlines=True)
        self.assertEqual(r.returncode, 0)


if __name__ == "__main__":
    unittest.main()
