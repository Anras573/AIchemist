---
name: capture
description: |
  This skill should be used when the user asks to "capture this", "save this to obsidian", "add to obsidian", "quick capture", "capture to vault", "capture this thought", "capture this insight", "capture this code", "save this insight", "jot this down", or wants to save a thought, snippet, or note to Obsidian without interrupting their workflow.
version: 1.1.0
---

# Capture Skill

Quick capture of thoughts, code snippets, and insights to Obsidian without leaving the coding flow. Designed for minimal friction.

## Operations

| Request | Action |
|---------|--------|
| "capture this thought" | Append to daily note (default) |
| "save this to my 'Note Name' note" | Create/append to specific note |
| "capture this with tag #tag" | Capture with tags |
| "capture the current code context" | Capture with code context |

## Read vs Write Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Write** | Append to existing note | Automatic — no confirmation needed |
| **Write** | Create new note | Automatic when target doesn't exist |
| **Destructive** | Overwrite existing content | Requires explicit user confirmation — see below |

## Destructive Operation Confirmation Prompts

| Operation | Confirmation Prompt |
|-----------|---------------------|
| Overwrite existing note content | "This will overwrite the existing content of '<note-name>'. Are you sure? (yes/no)" |

## Prerequisites

### Obsidian Application

The Obsidian desktop application must be installed and running. The CLI needs the Obsidian 1.12.7+ installer: turn on **Settings → General → Command line interface** and follow the prompt, which puts `obsidian` on your `PATH`.

**CLI Location by Platform:**

| Platform | CLI Path |
|----------|----------|
| macOS | `/Applications/Obsidian.app/Contents/MacOS/obsidian-cli` |
| Linux | `~/.local/bin/obsidian` |
| Windows | `C:\Users\<username>\AppData\Local\Obsidian\obsidian.exe` |

For convenience, add an alias to your shell profile:

```bash
alias obsidian="/Applications/Obsidian.app/Contents/MacOS/obsidian-cli"
```

### Vault Setup

You need an active Obsidian vault. Use `obsidian vaults` to list available vaults.

## AGENT.md Support

On first vault interaction, check for an `AGENT.md` file at the vault root and read it if present. This file describes the user's vault conventions (folder structure, capture preferences, tagging taxonomy, etc.) — similar to how `CLAUDE.md` works for codebases. Don't prompt users to create one; just use it if present.

## CLI Command Reference

Vault-targeted commands follow the pattern:
```bash
obsidian vault=<vault-name> <command> [options]
```

Global commands (like `vaults`) do **not** use `vault=` and are run standalone.

| Command | Purpose | Key Options |
|---------|---------|-------------|
| `daily:append` | Append to daily note (creates with template if missing) | `content=<text>`, `inline` |
| `append` | Append to a specific note (file must exist) | `path=<path>`, `content=<text>`, `inline` |
| `create` | Create a new note with content | `path=<path>`, `content=<text>` |
| `read` | Check if a named note exists | `path=<path>` |
| `vaults` | List available vaults (**global command** — no `vault=`) | `verbose` |

**Notes:**
- Quote values with spaces: `content="My content here"`
- Use `\n` for newlines in content values
- Use escaped backticks (\`) for code fences in content values

## Configuration

Store the user's preferred vault in `${CLAUDE_PLUGIN_DATA}/config.json`, which survives plugin updates:

```json
{
  "obsidian": {
    "preferredVault": "My Vault"
  }
}
```

If `${CLAUDE_PLUGIN_DATA}` was not replaced with a real path (Copilot CLI), use `~/.config/aichemist/config.json` instead. If the file or key is missing there, check `${CLAUDE_PLUGIN_ROOT}/config.json`, where older versions kept it: use a value found there and copy it to the new location. The file is shared by several skills, so change only your own keys and create the folder if needed.

**On first use**, if `obsidian.preferredVault` is not set:
1. Run `obsidian vaults verbose` to list available vaults
2. Prompt user to select one
3. Before writing, ask for explicit confirmation:
   > `I can remember your preferred Obsidian vault ("<vault-name>") for next time by saving it to config.json. Do you want me to save this preference? (yes/no)`
4. If confirmed, save selection to config.json; otherwise use the selected vault for this request only

## Execution Steps

### 1. Parse the Request

Extract from user input:
- `text`: The content to capture
- `--note <name>`: Optional target note (otherwise defaults to daily note)
- `--tag #tag`: Optional tags (can be multiple)
- `--code`: Flag to include code context

### 2. Load Configuration

Read the preferred vault from `config.json` (see **Configuration** above). If missing, follow the first-use flow above.

### 3. Determine Target Note

**If `--note` specified:**
- Without `/`: target is `Captures/<note-name>.md`
- With `/`: treat as subpath — `Captures/<note-name>.md`
  - Example: `--note "Projects/Auth"` → `Captures/Projects/Auth.md`

**Default:** Today's daily note.

### 4. Build Capture Content

Format the entry consistently:

```markdown

## [HH:MM] - Capture

[content]

**Tags:** #tag1 #tag2
**Context:** ProjectName
```

**For code captures (`--code`):**

````markdown

## [HH:MM] - Code Capture

[text content]

**File:** `src/auth/middleware.ts`
```typescript
// relevant code snippet
```

**Context:** ProjectName
````

### 5. Append to Target

**Content safety:** Do not interpolate user-supplied content directly into the shell `content="..."` argument — special characters (`"`, `$`, `` ` ``, `\`) will break shell quoting or allow command injection. Instead, write the formatted capture to a temporary file and read it back via command substitution:

```bash
TMPFILE=$(mktemp /tmp/capture.XXXXXX)
printf '%s' "<formatted-capture>" > "$TMPFILE"
```

**Daily note target** — `daily:append` creates the note if it doesn't exist, so no existence check is needed:

```bash
obsidian vault="$preferredVault" daily:append content="$(cat "$TMPFILE")"
rm -f "$TMPFILE"
```

**Named note target** — `append` requires the file to exist, so check first:

```bash
if obsidian vault="$preferredVault" read path="<note-path>" >/dev/null 2>&1; then
  # Note exists — append
  obsidian vault="$preferredVault" append path="<note-path>" content="$(cat "$TMPFILE")"
else
  # Note doesn't exist — create with full content (header + capture entry)
  FULLFILE=$(mktemp /tmp/capture-full.XXXXXX)
  printf '%s\n\n' "# <note-title>" > "$FULLFILE"
  cat "$TMPFILE" >> "$FULLFILE"
  obsidian vault="$preferredVault" create path="<note-path>" content="$(cat "$FULLFILE")"
  rm -f "$FULLFILE"
fi
rm -f "$TMPFILE"
```

### 6. Confirm Capture

```markdown
✓ Captured to **Daily Notes/2024-01-15.md**

> This auth pattern using JWT refresh tokens works well for SPAs
```

## Error Handling

### No Content Provided

```markdown
**Nothing to capture**

Try asking in natural language, for example:
- "Capture this thought: this approach handles edge cases better"
- "Save this to my 'Ideas' note: new feature concept"
```

### CLI Not Found

```markdown
**Obsidian CLI not found**

Please verify:
1. Obsidian is installed (1.12.7+ installer) and Settings → General → Command line interface is on
2. On macOS, CLI is at: `/Applications/Obsidian.app/Contents/MacOS/obsidian-cli`
3. Consider adding an alias: `alias obsidian="/Applications/Obsidian.app/Contents/MacOS/obsidian-cli"`
```

### Connection Failed

```markdown
**Obsidian connection failed**

Your capture could not be saved. Please verify Obsidian is running and retry.
```

## Platform Compatibility

Detect platform and use the appropriate CLI path:

```bash
if [[ "$OSTYPE" == "darwin"* ]]; then
  OBSIDIAN_CLI="/Applications/Obsidian.app/Contents/MacOS/obsidian-cli"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
  OBSIDIAN_CLI="obsidian"
elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
  OBSIDIAN_CLI="obsidian.exe"
fi
```

## Additional Resources

- **In-repo reference:** See [skills/references/cli-commands.md](../references/cli-commands.md) for comprehensive CLI documentation
- **Built-in help:** Run `obsidian help` or `obsidian help <command>`
