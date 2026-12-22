# Obsidian Setup (shared)

Used by the `obsidian`, `daily-note`, `capture` and `research` skills. Read it when the preferred vault is not set yet, or when the `obsidian` command is missing.

The skill that sent you here names two paths, because only a skill's own text has them filled in: its **config file** and the **old config file**.

## Preferred Vault

The config file holds the vault under `obsidian.preferredVault`:

```json
{
  "obsidian": {
    "preferredVault": "My Vault"
  }
}
```

1. If the config file path still shows a `${...}` placeholder (Copilot CLI), use `~/.config/aichemist/config.json` instead.
2. If the file or key is missing, check the old config file, where older versions kept it. Use a value found there and copy it to the config file.
3. The file is shared by several skills, so change only your own keys, and create the folder if needed.

**On first use**, if no value is found:

1. Run `obsidian vaults verbose` to list available vaults
2. Prompt the user to select one
3. Before writing, ask for explicit confirmation:
   > `I can remember your preferred Obsidian vault ("<vault-name>") for next time by saving it to config.json. Do you want me to save this preference? (yes/no)`
4. If confirmed, save the selection to the config file; otherwise use the selected vault for this request only

## Obsidian CLI

The Obsidian desktop application must be installed and running. The CLI needs the Obsidian 1.12.7+ installer: turn on **Settings → General → Command line interface** and follow the prompt, which puts `obsidian` on the `PATH`.

If `obsidian` is not on the `PATH`, call it by its full path:

| Platform | CLI path |
|----------|----------|
| macOS | `/Applications/Obsidian.app/Contents/MacOS/obsidian-cli` |
| Linux | `~/.local/bin/obsidian` |
| Windows (Git Bash / MSYS2) | `$LOCALAPPDATA/Obsidian/obsidian.exe` |

The user can make this permanent with an alias in their shell profile, for example on macOS:

```bash
alias obsidian="/Applications/Obsidian.app/Contents/MacOS/obsidian-cli"
```

If the command is found nowhere, show:

```markdown
**Obsidian CLI not found**

Please verify:
1. Obsidian is installed (1.12.7+ installer) and running
2. Settings → General → Command line interface is on
```
