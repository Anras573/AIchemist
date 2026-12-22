# Configuration

## Auto-Configuration

AIchemist uses lazy configuration — settings are fetched and cached on first use:

- **Jira user info**: Fetched via Atlassian MCP and stored in `config.json` in the plugin's data directory (`${CLAUDE_PLUGIN_DATA}`, or `~/.config/aichemist/` in Copilot CLI), which survives plugin updates
- **No manual placeholders required**: Just install and use

> **Note:** The config file contains personal data (email, account ID) and lives outside any repository.

## MCP Servers

### Official Claude Code Integrations

For **GitHub**, **Atlassian** (Jira/Confluence), **Context7**, and **Microsoft Learn**, use the official Claude Code MCP integrations available via the Claude marketplace. These are managed via Claude Code's integrations UI, not via `.mcp.json`.

To add them, run the following slash command inside Claude Code (not your system shell):

```text
/mcp
```

These are maintained by Anthropic and provide the best integration experience. The plugin's Jira skills work seamlessly with the official Atlassian MCP server.

### Additional MCP Servers (.mcp.json)

The `.mcp.json` file configures additional MCP servers not available as official integrations.

### Local Servers (stdio)

| Server | Description | Auth Required |
| ------ | ----------- | ------------- |
| `mempalace` | Local vector + knowledge graph memory | None |
| `excalidraw` | Draws on a live Excalidraw canvas (Docker) | None |

## Skill-Specific Setup

### Vikunja (kanban)

The `kanban` skill needs your own Vikunja instance with its MCP server enabled. The plugin does not ship this server, because the address and token are yours. It needs Vikunja 2.7.0 or newer.

1. In Vikunja, go to **Settings → MCP** and create a token with write access.
2. Add the server to Claude Code:
   ```bash
   claude mcp add --transport http --scope user vikunja https://<your-vikunja>/api/v2/mcp --header "Authorization: Bearer <token>"
   ```
   For Copilot CLI, run `/mcp add` and enter a remote HTTP server named `vikunja` with the same URL and an `Authorization: Bearer <token>` header.
3. Create a project named `Development`, or tell the agent which project to use.

---

### MemPalace

MemPalace stores memories locally using ChromaDB and SQLite. No Docker, no cloud account, no API key required.

### Requirements

1. **`uv`** installed ([install guide](https://docs.astral.sh/uv/getting-started/installation/))
2. **`mempalace` package** installed:
   ```bash
   uv tool install mempalace
   ```
3. **Initialise a palace directory** (one-time setup):
   ```bash
   mempalace init ~/.mempalace
   ```

### Automatic saving

With the `mempalace` command on your `PATH`, the plugin's `Stop` and `PreCompact` hooks pass each event to MemPalace's own hook runner (`mempalace hook run`), which files your conversation in the local palace. It saves about every 15 messages and before each compaction. To turn it off, set `hooks.auto_save` to `false` in MemPalace's config. An older MemPalace without `mempalace hook` saves nothing: run `uv tool upgrade mempalace`.

### Verify the server is working

```bash
mempalace --version
mempalace status
```

---

### Markitdown

The Markitdown skill converts remote URLs and local files to clean markdown using a bundled script that runs markitdown in Docker. It is not an MCP server, so nothing starts until you convert something. No cloud account or API key is required.

### Requirements

1. **Docker** installed and running
2. **markitdown image** available locally:
   ```bash
   docker pull mcp/markitdown@sha256:9cb5f26d30b609a1d5560a090371cb9dba84fc32e7df10e5496aa22aa7b52658
   ```

### Verify it works

Test a remote URL conversion:

```bash
tools/markitdown/markitdown.sh 'https://example.com'
```

Test local file conversion:

```bash
tools/markitdown/markitdown.sh /path/to/file.pdf
```

### Local File Conversion

The script mounts the file's **parent directory** (read-only) into the container, which has no network access. Avoid running it against files in sensitive directories such as `~` or `~/.ssh`.

### Supported File Types

PDF, DOCX, PPTX, XLSX, HTML, CSV, JSON, XML, images (OCR), and plain text.

---

### Excalidraw

The Excalidraw skill draws on a live canvas through an Excalidraw MCP server. Both pieces run in Docker: the `excalidraw` MCP server is bundled in `.mcp.json` (a stdio container), and the canvas it draws on is a separate long-running container you start with a helper script.

### Requirements

1. Docker installed and running
2. The canvas container started before you use the skill:
   ```bash
   tools/excalidraw/canvas.sh start     # also: stop | status | export <file.png|file.svg>
   ```
   The canvas UI is then at <http://127.0.0.1:3000> (override the host port with `EXCALIDRAW_PORT`; it is bound to `127.0.0.1` only).

The MCP container and the canvas container talk over a shared Docker network (`aichemist-excalidraw`) that `canvas.sh start` creates, so no `host.docker.internal` setup is needed. If the canvas is not running, the `excalidraw` MCP entry fails to start and the skill falls back to Mermaid.

Images are pinned by digest: `ghcr.io/yctimlin/mcp_excalidraw` (MCP server, in `.mcp.json`) and `ghcr.io/yctimlin/mcp_excalidraw-canvas` (canvas, in `tools/excalidraw/canvas.sh`). Bump both together, and check `canvas.sh export` afterwards: it calls the canvas server's `/api/export/image` route, which is not part of the MCP tools.

### Verify the server is working

Run `tools/excalidraw/canvas.sh status`, restart Claude Code, run `/mcp` and confirm `excalidraw` is connected, then ask Claude to "draw a box in excalidraw" and check the canvas.

---

### Obsidian

The Obsidian skill uses the Obsidian CLI (Obsidian 1.12.7+ installer) to interact with your vault. No MCP server or API key is required.

### Requirements

1. **Obsidian desktop app** installed with the 1.12.7+ installer, and **Settings → General → Command line interface** turned on
2. **At least one vault** created in Obsidian
3. **Obsidian running** (the CLI communicates with the running application)

### CLI Location

The CLI is included with Obsidian:

| Platform | CLI Path |
| -------- | -------- |
| macOS | `/Applications/Obsidian.app/Contents/MacOS/obsidian-cli` |
| Linux | `~/.local/bin/obsidian` |
| Windows | `C:\Users\<username>\AppData\Local\Obsidian\obsidian.exe` |

### Optional Shell Alias

For convenience, add an alias to your shell profile:

```bash
# macOS: Add to ~/.zshrc or ~/.bashrc
alias obsidian="/Applications/Obsidian.app/Contents/MacOS/obsidian-cli"

# Linux: Add to ~/.zshrc or ~/.bashrc (adjust path if needed)
# alias obsidian="$HOME/.local/bin/obsidian"

# Windows (Git Bash/WSL): Add to ~/.bashrc
# alias obsidian="/c/Users/<username>/AppData/Local/Obsidian/obsidian.exe"
```

### First Use

On first use of Obsidian skills, you'll be prompted to select a vault if you have multiple vaults. The skill will remember your preference.

### AGENT.md File

Optionally create an `AGENT.md` file at the root of your vault to document your vault structure, conventions, and preferences. The skill will automatically read this file on first interaction to better understand your vault.

Example `AGENT.md`:
```markdown
# My Vault Guide

## Folder Structure
- `Daily Notes/` — Daily journals in YYYY-MM-DD format
- `Projects/` — Project documentation
- `Captures/` — Quick captures and fleeting notes

## Tagging Conventions
- `#dev` — Development notes
- `#meeting` — Meeting notes
- `#idea` — Ideas and brainstorming

## Daily Note Template
Daily notes use the "daily" template with sections for:
- Morning planning
- Work log
- Evening reflection
```

## Hooks

### Version Check

AIchemist ships a `SessionStart` hook (`tools/hooks/version-check.sh`, matcher `startup`) that compares the installed version with the one on the `main` branch of this repository. When a newer release exists, it shows a message with the update command. It never updates anything.

It is on by default and makes one request to `raw.githubusercontent.com` per new session, capped at 3 seconds. It stays silent when you are up to date, offline or without `curl`.

| Variable | Effect |
|----------|--------|
| `AICHEMIST_VERSION_CHECK_SKIP=1` | Disable the check (set under `env` in `settings.json`) |

### Env Guard

AIchemist ships a `PreToolUse` hook (`tools/hooks/env-guard.sh`, matcher `Read|Grep|Bash`) that stops the agent from reading `.env` files, so secrets don't end up in the conversation. A blocked call exits 2 and tells the agent to ask you for the specific value or read `.env.example` instead.

It is on by default. It blocks:

- `Read` of an env file.
- `Grep` whose `path` or `glob` targets one (`.env*`, `*.env`).
- `Bash` commands where any word names one (`cat .env`, `source .env`, `grep KEY .env.local`, `cat < .env`, `cat .env*`). Writes such as `echo X >> .env` are blocked too, as are commands that only mention one, like `git check-ignore .env`. Quoted `-m` / `--message` text is ignored, so a commit message about `.env` still works. Code such as `process.env` or `import.meta.env` is let through too, so you can search for it.

An env file is `.env`, `.env.<anything>` or `<anything>.env`. Template names hold no secrets and stay readable: `.env.example`, `.env.sample`, `.env.template`, `.env.dist`, `.env.defaults`.

This is a guard against accidents, not a security boundary: it can't see through indirection such as `cat $(echo .e)nv` or a script that reads the file. For a hard guarantee, add `Read(./.env*)` to `permissions.deny` in `settings.json` as well.

| Variable | Effect |
|----------|--------|
| `AICHEMIST_ENV_GUARD_SKIP=1` | Disable the guard (set under `env` in `settings.json`) |

Fails open without `python3` or on unparsable input.

### Commit Gate

AIchemist ships a `PreToolUse` hook (`tools/hooks/commit-gate.sh`) that runs before the agent executes `git commit` or `git push`. It runs **build → test → format check** and blocks the git command (exit 2) with the tail of each failing step's output, so the agent has to fix the problem first.

#### Opt-in

**The gate is off by default.** Hooks run without permission prompts, and the checks execute code the repository controls (`Makefile` targets, `package.json` scripts, `./gradlew`, …). Enable it only for repos you trust:

- Everywhere: set `AICHEMIST_GATE=1` (e.g. under `env` in `settings.json`).
- Per repo or globally: `git config aichemist.gate true` (add `--global` for all repos).

There is deliberately no marker file inside the repo, because an untrusted clone could ship one.

#### Languages

Detected from the repo root:

| Stack | Detected by | Build | Test | Format (check only) |
|-------|-------------|-------|------|---------------------|
| Node | `package.json` (npm/pnpm/yarn/bun via lockfile; needs `node_modules`) | `build` script | `test` script | `format:check` / `fmt:check` / `check-format` / `prettier:check` / `format-check` script, else prettier or biome if listed as a dependency |
| Python | `pyproject.toml`, `setup.py`, `requirements.txt`, … | – | `pytest`, only if the project configures it (`pytest.ini`, `[tool.pytest*]`, `conftest.py`, a `tests/` dir, …); "no tests collected" counts as a pass | `ruff format --check` if ruff is configured (`[tool.ruff]`, `ruff.toml`), else `black --check` if `[tool.black]` is set |
| Go | `go.mod` | `go build ./...` | `go test ./...` | `gofmt -l` |
| Rust | `Cargo.toml` | `cargo build` | `cargo test` | `cargo fmt --check` |
| .NET | `*.sln`, `*.csproj`, `*.fsproj` | `dotnet build` | `dotnet test` | `dotnet format --verify-no-changes` |
| Maven / Gradle | `pom.xml`, `build.gradle[.kts]` | compile / build | test | – |
| Make | `Makefile` targets | `build` | `test` / `check` | `format-check` / `fmt-check` / `check-format` / `lint-format` |

Make targets only fill steps that no language detector already provided. Formatting is never applied by the hook, only checked.

#### Behavior

- **Fails open.** No git repo, an unknown project type, a missing toolchain or missing `python3` lets the command through (missing toolchains are mentioned when something else fails).
- **Checks the working tree, not the staged snapshot.** A partial commit (`git add` of some files) can pass while the committed content is broken, and a `git push` can be blocked by uncommitted work that is not being pushed. Stage everything you intend to commit, or commit from a clean tree, if that matters.
- **Dry runs are skipped** (`git commit --dry-run`, `git push --dry-run` / `-n`), but only when the flag belongs to that git command.
- **`git -C <path>`** gates the repository at `<path>`, not the session's working directory. A `cd dir && git commit` is not followed.
- **Cached.** A passing run is remembered per working-tree content and override settings, so `git commit` followed by `git push` runs the checks once.

#### Configuration

Environment variables (set them under `env` in `settings.json`):

| Variable | Effect |
|----------|--------|
| `AICHEMIST_GATE=1` | Enable the gate (see Opt-in) |
| `AICHEMIST_GATE_SKIP=1` | Disable the gate even when enabled |
| `AICHEMIST_GATE_BUILD` / `_TEST` / `_FORMAT` | Replace the detected command for that step; set to an empty string to skip the step |

Requires `python3` (the hook skips itself if missing).

### Skill Suggester

AIchemist ships a `PreCompact`/`SessionEnd` hook (`tools/hooks/skill-suggester.sh`) that mines your session transcripts for reusable automation opportunities. It now stages two review streams in your vault: new candidate automations and concrete update proposals for existing skills/agents.

#### Requirements

**Required** (hook silently exits if missing):

- `jq`, `awk`, `sort`, `python3` — standard on macOS and most Linux distros; used by the detection pipeline.
- `obsidian` CLI — only required for actual note writes; the Obsidian plugin/CLI this repo already requires for other skills (see the **Obsidian** section above). `DRY_RUN=1` mode bypasses this check so contributors/CI can exercise detection without Obsidian installed.

**Optional**:

- `claude` CLI — when present, enables semantic analysis on eligible `SessionEnd` events:
  - semantic fallback for new skill/agent/hook ideas when regex detection found nothing, and
  - semantic update proposals that target existing skills/agents (including user-correction signals).
  Without `claude`, the hook still runs regex detection and stages deterministic pattern suggestions.

#### Vault selection (opt-in)

**This hook is opt-in.** It does not auto-pick a vault, even when you only have one — per the project's "Explicit over implicit" rule, a feature that writes to a long-lived note in your vault must be explicitly enabled. Until you configure one of the two sources below, the hook silently does nothing.

The hook checks in order:

1. `obsidian.preferredVault` in `${CLAUDE_PLUGIN_DATA}/config.json`, then `~/.config/aichemist/config.json`, then `${CLAUDE_PLUGIN_ROOT}/config.json` (where older versions kept it)
2. `$OBSIDIAN_VAULT` environment variable

To enable, set your preferred vault:

```json
{
  "obsidian": {
    "preferredVault": "My Vault"
  }
}
```

Or export `OBSIDIAN_VAULT=My\ Vault` in your shell profile.

#### Output

- **Note locations** (both in the resolved vault):
  - `AIchemist/Skill Ideas.md` — candidate new skills/agents/hooks.
  - `AIchemist/Skill Updates.md` — concrete proposals to improve existing skills/agents.
- **Entry shape (Skill Ideas)**: a top-level bullet per suggestion plus two sub-bullets for evidence and observation date, e.g.

  ```markdown
  - `workflow-git-status-edit-commit` (skill): Repeated tool workflow: Bash(git status) → Edit → Bash(git commit)
      - _evidence_: line 214 — "Bash(git status) → Edit → Bash(git commit)"
      - _observed_: 2026-05-05
  ```

  The top-level bullet carries the proposed name (backticked), kind (skill/agent/hook), and a one-line rationale; the sub-bullets give the transcript line-reference and the UTC date when the suggestion was first persisted.
- **Entry shape (Skill Updates)**: staged update proposals include target skill/agent and concrete suggested wording, e.g.

  ```markdown
  - `clarify-brainstorming-approval-gate` (skill_update): Clarify approval gate before coding to prevent premature implementation
      - _target_: `brainstorming`
      - _proposed_change_: Add a mandatory check: do not proceed to coding until the user explicitly approves the design section.
      - _evidence_: line 21 — "actually do not implement yet; show design first"
      - _observed_: 2026-05-19
  ```

- **Correction signals**: the semantic update path factors in user steering cues (e.g., “actually…”, “instead…”, changed constraints) to detect where existing guidance may be unclear.
- **Dedup**: per-vault lock during writes, plus name-based dedup against existing contents of each note.
- **Redaction**: common token prefixes (`sk-`, `ghp_`, `Bearer ...`) and credential assignments are masked before persistence. Best-effort only; review the note before sharing.

#### Disabling

The simplest way to disable is to NOT configure a vault — with no `preferredVault` and no `$OBSIDIAN_VAULT`, the hook short-circuits early and does nothing.

To disable more permanently, edit `hooks/hooks.json` and remove the two entries that invoke `tools/hooks/skill-suggester.sh`:

- Under `PreCompact`: remove the object whose `command` is `"${CLAUDE_PLUGIN_ROOT}/tools/hooks/skill-suggester.sh" 2>/dev/null; exit 0`. Leave any other entries (e.g. the mempalace command) in place.
- Under `SessionEnd`: remove the entire `SessionEnd` block if skill-suggester is the only hook registered there, otherwise remove just the skill-suggester entry.

Alternatively, `chmod -x tools/hooks/skill-suggester.sh` keeps the hook registration but prevents the script from executing.
