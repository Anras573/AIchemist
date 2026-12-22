---
name: daily-note
description: |
  This skill should be used when the user asks to "show my daily note", "open daily note", "check daily note", "create daily note", "create today's note", "view today's note", "add to daily note", "append to daily note", "what's in my daily note", or wants to interact with today's (or a specific date's) Obsidian daily note.
version: 1.1.0
---

# Daily Note Skill

Interact with your Obsidian daily note for journaling, task tracking, and session logging.

## How daily note commands work

`daily:read` and `daily:append` both **automatically create today's daily note** (using the user's configured template) if it does not yet exist. There is no need to check for existence or create the note manually — just run the command.

## Operations

| Request | Action |
|---------|--------|
| "show today's daily note" / "create today's daily note" | `daily:read` — creates with template if needed, reads if it exists |
| "add 'content' to my daily note" | `daily:append` — creates with template if needed, then appends |
| "check daily note for 2024-01-15" | Infer path pattern from `daily:path`, substitute date, use `read path=` |

## Safety Rules

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Read daily note contents | Automatic — no confirmation needed |
| **Write** | Append/prepend content | Automatic — no confirmation needed |
| **Destructive** | Overwrite existing content | Requires explicit user confirmation — see below |

## Destructive Operation Confirmation Prompts

| Operation | Confirmation Prompt |
|-----------|---------------------|
| Overwrite existing daily note content | "This will overwrite the existing content of the daily note for <date>. Are you sure? (yes/no)" |

## Setup

- **Vault:** read `obsidian.preferredVault` from the config file, `${CLAUDE_PLUGIN_DATA}/config.json`. The old config file is `${CLAUDE_PLUGIN_ROOT}/config.json`.
  **If the path is not filled in, or the file or key is missing, stop and read [obsidian-setup.md](../references/obsidian-setup.md) first.** It says where else to look and how to ask the user. Don't run any other vault command until a vault is known, and don't pick one yourself or use them all.
- **CLI:** Obsidian must be running, with `obsidian` on the `PATH`. If the command is not found, see [obsidian-setup.md](../references/obsidian-setup.md) for the path per platform and the message to show.
- **Vault conventions:** on first vault interaction, check for an `AGENT.md` file at the vault root and read it if present. It describes folder structure, daily note patterns, tagging taxonomy, etc., similar to how `CLAUDE.md` works for codebases. Don't prompt users to create one.

## CLI Command Reference

Vault-targeted commands follow the pattern:
```bash
obsidian vault=<vault-name> <command> [options]
```

Global commands (like `vaults`) do **not** use `vault=` and are run standalone.

| Command | Purpose | Key Options |
|---------|---------|-------------|
| `daily:read` | Read today's note (creates with template if missing) | — |
| `daily:append` | Append to today's note (creates with template if missing) | `content=<text>`, `inline` |
| `daily:prepend` | Prepend to today's note (creates with template if missing) | `content=<text>`, `inline` |
| `daily:path` | Get today's daily note path (use to infer date pattern) | — |
| `read` | Read a file by exact path (used for specific dates) | `path=<path>` |
| `vaults` | List available vaults (**global command** — no `vault=`) | `verbose` |

**Notes:**
- Quote values with spaces: `content="My content here"`
- Use `\n` for newlines in content values

## Execution Steps

### 1. Load Configuration

Read the preferred vault as described under **Setup**.

### 2. Determine Target Date

- **Today** (default): use `daily:read` or `daily:append` directly — no path needed
- **Specific date**: run `daily:path` to get today's path, infer the folder/filename pattern, substitute the target date

**Example:** if `daily:path` returns `Daily Notes/2026-04-21.md`, the pattern is `Daily Notes/YYYY-MM-DD.md`. For April 10th: `Daily Notes/2026-04-10.md`.

### 3. Execute Operation

#### Read / Create today's note

`daily:read` creates the note with the user's configured template if it doesn't exist, then returns the contents. No existence check needed.

```bash
obsidian vault="<preferredVault>" daily:read
```

**Output format:**
```markdown
## Daily Note: 2026-04-21

[note contents]

---
_Path: Daily Notes/2026-04-21.md_
```

#### Append to today's note

`daily:append` also creates the note with the user's configured template if it doesn't exist. No existence check needed.

**Content safety:** Do not interpolate user-supplied content directly into the shell `content="..."` argument — special characters (`"`, `$`, `` ` ``, `\`) will break shell quoting or allow command injection. Write the content to a temp file first:

```bash
timestamp=$(date +%H:%M)
TMPFILE=$(mktemp /tmp/daily-append.XXXXXX)
printf '\n\n## [%s]\n\n%s' "$timestamp" "<user-content>" > "$TMPFILE"
obsidian vault="$preferredVault" daily:append content="$(cat "$TMPFILE")"
rm -f "$TMPFILE"
```

**Append format:**
```markdown

## [14:30]

Meeting notes from standup...
```

#### Read a specific date's note

```bash
# 1. Get today's path to infer the naming pattern
obsidian vault="$preferredVault" daily:path

# 2. Substitute the target date into the pattern and read
if obsidian vault="$preferredVault" read path="<inferred-path>"; then
  # Display the note contents
  :
else
  echo "No note found for that date. Would you like me to create one?"
fi
```

## Additional Resources

- **In-repo reference:** See [skills/references/cli-commands.md](../references/cli-commands.md) for comprehensive CLI documentation
- **Built-in help:** Run `obsidian help` or `obsidian help <command>`
