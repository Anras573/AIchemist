---
name: research
description: |
  This skill should be used when the user asks to "research in vault", "search my notes", "search obsidian", "find in obsidian", "look up notes", "find notes about", "what do I have on", "search my vault for", or wants to search their Obsidian vault for relevant context, past knowledge, or notes on a topic.
version: 1.1.0
---

# Research Skill

Search your Obsidian vault for relevant context during coding sessions. Quickly surface past notes, decisions, and knowledge without leaving your workflow.

## Operations

| Request | Action |
|---------|--------|
| "research authentication patterns" | Full-text search across the vault |
| "search in my Projects folder for caching" | Search within a specific folder |
| "find the top 10 results for error handling" | Search with an increased result limit |

## Read vs Write Operations

Search operations are **read-only** — no confirmation needed. The one exception is first-use configuration: if no preferred vault is set, the skill will prompt you to select one and ask for explicit confirmation before saving to `${CLAUDE_PLUGIN_DATA}/config.json`.

## Setup

- **Vault:** read `obsidian.preferredVault` from the config file, `${CLAUDE_PLUGIN_DATA}/config.json`. The old config file is `${CLAUDE_PLUGIN_ROOT}/config.json`.
  **If the path is not filled in, or the file or key is missing, stop and read [obsidian-setup.md](../references/obsidian-setup.md) first.** It says where else to look and how to ask the user. Don't run any other vault command until a vault is known, and don't pick one yourself or use them all.
- **CLI:** Obsidian must be running, with `obsidian` on the `PATH`. If the command is not found, see [obsidian-setup.md](../references/obsidian-setup.md) for the path per platform and the message to show.
- **Vault conventions:** on first vault interaction, check for an `AGENT.md` file at the vault root and read it if present. It describes folder structure, tagging taxonomy, note types, etc., similar to how `CLAUDE.md` works for codebases. Don't prompt users to create one.

## CLI Command Reference

All commands follow the pattern:
```bash
obsidian vault=<vault-name> <command> [options]
```

| Command | Purpose | Key Options |
|---------|---------|-------------|
| `search` | Search vault (file list + match counts) | `query=<text>`, `format=json`, `path=<folder>` |
| `search:context` | Search with matching lines | `query=<text>`, `format=json`, `limit=<n>`, `path=<folder>` |
| `read` | Read a specific note | `path=<path>`, `file=<name>` |
| `files` | List files in a folder | `folder=<path>`, `ext=<extension>`, `total` |
| `vaults` | List available vaults | `verbose` |

**Notes:**
- Use `format=json` for programmatic parsing of search results
- Use `path=<folder>` to restrict search scope to a folder

## Execution Steps

### 1. Parse the Request

Extract from user input:
- `query`: The search terms
- `folder`: Optional — a folder path to restrict the search scope
- `limit`: Optional — max results to return (default: 5)

### 2. Load Configuration

Read the preferred vault as described under **Setup**.

### 3. Execute Search

```bash
# Default search — returns matching lines for result previews
obsidian vault="<preferredVault>" search:context query="<query>" format=json

# With folder filter:
obsidian vault="<preferredVault>" search:context query="<query>" path="<folder>" format=json

# With explicit result limit:
obsidian vault="<preferredVault>" search:context query="<query>" limit=<limit> format=json
```

### 4. Rank and Limit Results

Take the top N results (default: 5). The search API returns results in relevance order.

### 5. Present Results

```markdown
### Research Results: "authentication patterns"

**Found 5 relevant notes:**

---

**1. Authentication Design**
`Architecture/Auth.md`

> We decided to use JWT with refresh tokens because they allow stateless
> verification while still providing a mechanism for token revocation...

---

**2. API Security Notes**
`Projects/API/security.md`

> OAuth2 flow handles the authentication layer...

---

_Say "read 1" to see the full note, or refine your search._
```

### 6. Handle Follow-up (read N)

If the user responds with "read 1", "read 2", etc.:

```bash
obsidian vault="<preferredVault>" read path="<result-file-path>"
```

Display the complete note.

## Error Handling

### No Query Provided

```markdown
**No search query provided**

Try asking in natural language, for example:
- "Research authentication patterns"
- "Search my notes in my Projects folder for caching"
```

### No Results Found

```markdown
**No results found** for "quantum encryption"

Suggestions:
- Try broader terms: "encryption" instead of "quantum encryption"
- Check spelling
- If you filtered by folder, verify the folder name is correct
```

## Tips

- **Be specific**: "JWT refresh token rotation" finds better matches than "auth"
- **Use folder filters**: Narrow down to relevant project or topic area
- **Follow up**: Use "read N" to dive into promising results
- **Iterate**: Refine your query based on initial results

## Additional Resources

- **In-repo reference:** See [skills/references/cli-commands.md](../references/cli-commands.md) for comprehensive CLI documentation
- **Built-in help:** Run `obsidian help` or `obsidian help <command>`
