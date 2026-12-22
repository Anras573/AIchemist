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

## Setup

- **Vault:** read `obsidian.preferredVault` from the config file, `${CLAUDE_PLUGIN_DATA}/config.json`. The old config file is `${CLAUDE_PLUGIN_ROOT}/config.json`.
  **If the path is not filled in, or the file or key is missing, stop and read [obsidian-setup.md](../references/obsidian-setup.md) first.** It says where else to look and how to ask the user. Don't run any other vault command until a vault is known, and don't pick one yourself or use them all.
- **CLI:** Obsidian must be running, with `obsidian` on the `PATH`. If the command is not found, see [obsidian-setup.md](../references/obsidian-setup.md) for the path per platform and the message to show.
- **Vault conventions:** on first vault interaction, check for an `AGENT.md` file at the vault root and read it if present. It describes folder structure, capture preferences, tagging taxonomy, etc., similar to how `CLAUDE.md` works for codebases. Don't prompt users to create one.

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

## Execution Steps

### 1. Parse the Request

Extract from user input:
- `text`: The content to capture
- `--note <name>`: Optional target note (otherwise defaults to daily note)
- `--tag #tag`: Optional tags (can be multiple)
- `--code`: Flag to include code context

### 2. Load Configuration

Read the preferred vault as described under **Setup**.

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

### Connection Failed

```markdown
**Obsidian connection failed**

Your capture could not be saved. Please verify Obsidian is running and retry.
```

## Additional Resources

- **In-repo reference:** See [skills/references/cli-commands.md](../references/cli-commands.md) for comprehensive CLI documentation
- **Built-in help:** Run `obsidian help` or `obsidian help <command>`
