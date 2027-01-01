# Skills

Skills are context-aware capabilities that load into the main conversation when triggered by relevant user requests. Unlike agents (which run as subprocesses via Task tool), skills extend the current conversation with specialized knowledge and workflows.

## Hotspot Skill

**Source:** [`skills/hotspot/SKILL.md`](../skills/hotspot/SKILL.md)

Identifies high-risk code by combining cyclomatic complexity (via `lizard`) with git churn. Files that are both complex and frequently changed are hotspots — the intersection where bugs cluster. Also runs automatically as part of code review to add a Risk Context block on changed files.

**Trigger phrases:** "/hotspot", "should I refactor this", "is this a hotspot", "hotspot analysis", "complexity risk", "churn analysis", "is this worth refactoring", "what's the riskiest file", "cyclomatic complexity", "which files are most complex", "what should I refactor first".

**Claude Code add-on:** the optional [Lizard Band mod](mods.md#lizard-band) flags complex functions in your uncommitted changes above the prompt.

### Usage

```
/hotspot                    — full repo, top 10 by score
/hotspot <file>             — single file, function-level breakdown
/hotspot <dir>              — directory, file-level ranking
```

### Scoring

`score = avg_cyclomatic_complexity × git_churn_count (90 days)`

Files scoring in the top 20% of the scanned set are flagged as hotspots. In a code review, the [Hotspot Agent](agents.md#hotspot-agent) uses fixed limits instead, so a review of simple files flags nothing.

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | `git log`, `lizard` analysis, file reads | Automatic — no confirmation needed |

### Requirements

- `lizard` installed: macOS → `brew install lizard-analyzer`, other → `pip install lizard`
- Git repository with commit history

---

## OWASP Top 10 Skill

**Source:** [`skills/owasp-top-10/SKILL.md`](../skills/owasp-top-10/SKILL.md)

Answers questions about the OWASP Top 10 and reviews code against it using a **live fetch** from owasp.org rather than a hardcoded list. The Top 10 is revised every few years (2013, 2017, 2021, 2025) — fetching on every invocation means the skill never needs to be updated when a new edition ships.

**Trigger phrases:** "OWASP top 10", "owasp top ten", "check against owasp top 10", "review for owasp vulnerabilities", "what's the current owasp top 10", "latest owasp top 10", "owasp compliance check", "is this owasp compliant", "security review owasp".

### Workflow

| Step | Action |
|------|--------|
| 1. Discover edition | Fetch `https://owasp.org/www-project-top-ten/` to find the current edition year and its page URL |
| 2. Fetch category list | Fetch `https://owasp.org/Top10/<year>/` for the ranked list of 10 categories (ID, title, detail link) |
| 3. Present or drill in | List the categories directly, or fetch relevant category detail pages for prevention guidance during a code review |
| 4. Cite source | Always attribute the edition and URL fetched |

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | `WebFetch` against owasp.org | Automatic — no confirmation needed |

No write operations — this skill only reads from owasp.org.

### Error Handling

Never falls back to a hardcoded or training-data list presented as current. If a fetch fails, it says so and asks to retry or for a URL, rather than guessing.

### Integration with Other Skills

Pairs with **`security-review`** (fetch current categories, then run the scan) and **`code-review`** (its security agent can consult live category data instead of training knowledge).

---

## MermaidJS Diagrams Skill

**Source:** [`skills/mermaid/SKILL.md`](../skills/mermaid/SKILL.md)

Generates MermaidJS diagrams as fenced code blocks in Markdown. Diagrams render natively in GitHub, VS Code, Obsidian, and most modern Markdown viewers — no external tooling required.

> **Excalidraw is preferred.** The [Excalidraw skill](#excalidraw-diagrams-skill) is the default for diagram requests; this skill is used only when the user specifically asks for Mermaid, or when Excalidraw is not available.

**Trigger phrases:** "mermaid diagram", "add a mermaid diagram", "mermaid flowchart", "mermaid sequence diagram", "as mermaid code", "mermaid block", "mermaid syntax", "mermaid class diagram", "mermaid ER diagram", "mermaid C4 diagram". Also the fallback for generic diagram requests when Excalidraw is unavailable.

### Supported Diagram Types

| Type | Use case |
|------|----------|
| Flowchart | Logic flows, decision trees, process maps |
| Sequence diagram | API calls, service interactions, message flows |
| Class diagram | Domain models, OOP structures |
| Entity-relationship | Database schemas |
| State diagram | State machines, lifecycles |
| C4 context | System architecture overviews |

### Behavior

1. Asks one clarifying question at a time (skipped if the request is already specific)
2. Selects the most appropriate diagram type
3. Generates the diagram with a syntax validation pass before presenting
4. Offers to embed in an existing file or save to `docs/diagrams/<topic>.md`

### Operations

| Type | Behavior |
|------|----------|
| Generate & preview | Automatic — shown inline in the conversation |
| Embed in file / save to `docs/diagrams/` | Requires explicit confirmation |

Integrates with the Brainstorming skill — offers to generate diagrams for architecture, data model, interaction flow, and state lifecycle sections of a spec.

---

## Excalidraw Diagrams Skill

**Source:** [`skills/excalidraw/SKILL.md`](../skills/excalidraw/SKILL.md)

Draws diagrams on a live Excalidraw canvas through the `excalidraw` MCP server. Produces editable, hand-drawn-style diagrams that can be exported as `.excalidraw` / `.excalidraw.md` files, images, or shareable links. This is the **default diagram skill**. The Mermaid skill is used instead only when the user specifically asks for Mermaid, or when Excalidraw is not available (it falls back automatically and says why).

**Trigger phrases:** "create a diagram", "draw a flowchart", "sequence diagram", "architecture diagram", "visualise this", "diagram this flow", "draw in excalidraw", "excalidraw diagram", "sketch this", "whiteboard this", "hand-drawn diagram", "export to excalidraw", "save as .excalidraw", "share an excalidraw link".

### Behavior

1. Asks one clarifying question at a time (skipped if the request is already specific)
2. Reads the server's diagram design guide, then draws zones, labeled shapes, bound arrows, and annotations
3. Takes a canvas screenshot and fixes overlaps or clipped labels before presenting
4. Offers to export to a file, image, or shareable link

### Operations

| Type | Behavior |
|------|----------|
| Draw on canvas / screenshot | Automatic |
| Clear a non-empty canvas | Requires explicit confirmation |
| Export to file / image (default `docs/diagrams/<topic>.excalidraw`) | Requires explicit confirmation |
| Shareable excalidraw.com link | Requires explicit confirmation (uploads the diagram externally) |

### Requirements

- Docker, with the canvas container started via `tools/excalidraw/canvas.sh start` so the bundled `excalidraw` MCP server can connect — see [Configuration](configuration.md#excalidraw)

Integrates with the Brainstorming skill and hands off to the Mermaid skill when a text-based diagram is the better fit.

---

## Ticket Flow Skill

**Source:** [`skills/ticket-flow/SKILL.md`](../skills/ticket-flow/SKILL.md)

End-to-end workflow for taking a Jira ticket from definition to reviewed implementation. Combines codebase exploration, assumptions checking, and code review into a single guided flow with explicit approval gates.

**Trigger phrases:** "work on ticket", "start ticket", "implement ticket", "pick up PROJ-123", "let's do PROJ-123", or any Jira issue key with intent to implement.

### Phases

| Phase | Goal | Gate |
|-------|------|------|
| **1. Load Ticket** | Fetch Jira ticket + search Obsidian vault for related notes | Confirm understanding before exploring |
| **2. Codebase Exploration** | Parallel agents trace existing patterns and architecture | Confirm findings before checking assumptions |
| **3. Assumptions Check** | Surface what the ticket doesn't say; decompose scope if needed | All `[CONFIRM]` items resolved before implementing |
| **4. Implement** | Build following patterns discovered in Phase 2 | Explicit approval required to start |
| **5. Review** | `/code-review` against the changes | Explicit approval required to push |

### Behavior

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Fetch Jira ticket, explore codebase, search Obsidian | Automatic — no confirmation needed |
| **Write** | Create/update files, run implementation | Requires explicit approval at phase gate |
| **Destructive** | Overwriting existing logic | Requires explicit confirmation |

### How it relates to other skills

Ticket Flow orchestrates existing skills rather than replacing them — it calls the Jira skill to load the ticket, the Research skill to search Obsidian, and the `/code-review` skill as a hard gate in Phase 5. Think of it as the glue between your tools for the specific case of working a ticket end-to-end.

---

## Onboarding Skill

**Source:** [`skills/onboarding/SKILL.md`](../skills/onboarding/SKILL.md)

Helps you get up to speed in a new job, team or codebase. Keeps a hub of notes (plan, people, glossary, questions, first impressions) in a place you choose, and gives guided tours of repositories.

**Trigger phrases:** "/onboarding", "I'm starting a new job", "help me onboard", "onboarding plan", "30/60/90 plan", "give me a tour of this repo", "repo tour", "I'm new to this codebase", "log this for onboarding", "add to my glossary", "add this to my open questions", "log a first impression", "onboarding review", "what have I learned this week".

### Usage

| Command | Action |
|---------|--------|
| `/onboarding start` | Creates the hub with a 30/60/90-day plan, and reports what the plugin's own hooks save |
| `/onboarding repo [path]` | Tours a repo: how to run it, main parts, one request end to end, hotspots, who to ask, gaps in the docs. Works without a hub |
| `/onboarding log <text>` | Files a term, person, question, answer or first impression |
| `/onboarding review` | Weekly check-in: learned, still open, plan status, next focus |

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Explore the repo, git history, hotspot analysis, read the hub | Automatic — no confirmation needed |
| **Write** | Append an entry with `log` | Automatic — reports what was filed where |
| **Write** | Create the hub, save its location, save a tour or review, tick off a question, run the repo's own commands | Requires explicit user confirmation |
| **Destructive** | Overwrite an existing hub note or repo tour | Requires explicit user confirmation |

### Work data

The hub location is stored as `onboarding` in `config.json` and is never taken from `obsidian.preferredVault`. People notes hold only name, role, area and what to ask about. The skill does not store its findings in MemPalace, but [MemPalace's hooks](configuration.md#mempalace) work on whole sessions: check whether you want them on at work.

### Requirements

- `git`
- Optional: `lizard` for the hotspot section, and the Obsidian CLI if the hub is in a vault (a plain folder works too)

---

## AI Sparring Skill

**Source:** [`skills/ai-sparring/SKILL.md`](../skills/ai-sparring/SKILL.md)

An experienced AI engineer to argue with. Finds the weak point in an idea or design that uses LLMs, RAG, agents or MCP, explains AI engineering concepts through what you already know, and plays a sceptical colleague so that you can practise.

**Trigger phrases:** "/ai-sparring", "spar with me", "AI sparring", "challenge my AI design", "poke holes in this agent", "do I need an agent for this", "is RAG right for this", "rehearse my AI pitch", "explain this AI concept".

### Usage

| Command | Action |
|---------|--------|
| `/ai-sparring [challenge] <idea or design>` | Names the weakest assumption, asks one question at a time, ends with a verdict: build, simplify, test first or drop |
| `/ai-sparring explain <concept>` | Explains it through search, event-driven systems or databases, says where the comparison breaks down, and checks understanding |
| `/ai-sparring rehearse <topic> [audience]` | Plays a business owner, SAP specialist, SRE or security reviewer, then gives feedback. Works in Danish too |

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Read files you point to, look up documentation | Automatic — no confirmation needed |
| **Write** | Log a question or term with `/onboarding log` | Only when you ask |

It writes no code: use [brainstorming](#brainstorming-skill) for a feature you are about to build. Model training and classical ML are out of scope.

### Work data

The skill does not store the conversation in MemPalace, but [MemPalace's hooks](configuration.md#mempalace) work on whole sessions: check whether you want them on at work.

---

## Brainstorming Skill

**Source:** [`skills/brainstorming/SKILL.md`](../skills/brainstorming/SKILL.md)

Structured design dialogue that ensures intent, requirements, and approach are understood before any implementation begins. Enforces a hard gate — no code is written until a design is approved.

**Trigger phrases:** "I want to build", "let's add", "how should I implement", "I'm thinking of", "new feature", "let's create", "design this", "help me plan", "should I use X or Y".

### Behavior

| Phase | What Happens |
|-------|-------------|
| **Explore** | Reads project context (files, docs, commits) before asking anything |
| **Clarify** | Asks one question at a time to understand purpose, constraints, and success criteria |
| **Approaches** | Proposes 2–3 options with trade-offs and a recommendation |
| **Design** | Presents design section by section, gets approval after each |
| **Spec** | Writes and commits the approved design to `docs/specs/YYYY-MM-DD-<topic>.md` |
| **Handoff** | Transitions to the appropriate implementation agent |

The spec written to disk is the primary artifact. Implementation follows from it.

### Key Principles

- **One question at a time** — never stacks multiple questions
- **YAGNI ruthlessly** — cuts anything not explicitly requested
- **Hard gate** — no implementation until the spec is written and the user approves it

---

## Danish Writing Skill

**Source:** [`skills/danish-writing/SKILL.md`](../skills/danish-writing/SKILL.md)

Makes Danish text read as if a Dane wrote it, not like a translation from English. The agent plans and drafts directly in Danish, then checks the draft against a list of common translation tells (split compounds, English capitalization, translated idioms, false friends, English typography, stiff noun-heavy phrasing).

**Trigger phrases:** "write in Danish", "in Danish", "skriv på dansk", "på dansk", "translate to Danish", "oversæt til dansk", "Danish email", "dansk mail", "dansk tekst", "ret mit danske", "make this sound more Danish", "lyder som en oversættelse".

### Workflow

| Step | Action |
|------|--------|
| 1. Load references | Read `references/examples.md` (user's before/after pairs, highest priority) and `references/checklist.md` |
| 2. Settle register | Reader, channel, and form of address (*du* / *I* / *De*) |
| 3. Plan in Danish | Key points as Danish notes; take the meaning from English sources, not the sentence structure |
| 4. Write | Compose directly in Danish: short main clauses, active voice, verbs over nouns |
| 5. Revise | Go through the checklist, rewrite whole sentences that sound translated, then do a read-aloud test |
| 6. Deliver | Danish text only, with no English parallel unless asked |

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Read `references/checklist.md` and `references/examples.md` | Automatic, no confirmation needed |
| **Write** | Save the finished text to a file | Only when the user asks |

### Improving it over time

`skills/danish-writing/references/examples.md` holds real before/after pairs from your own edits. Add one whenever you fix agent-written Danish. A few pairs teach the agent your style better than generic rules.

---

## Beads Task Tracking Skill

**Source:** [`skills/beads/SKILL.md`](../skills/beads/SKILL.md)

AI-native task tracking using [Beads](https://github.com/steveyegge/beads) (`bd`), a distributed, git-backed graph issue tracker. Storage defaults to a sidecar directory outside the repo so no beads files are committed unless the repo has explicitly initialized beads.

**Trigger phrases:** "track tasks with beads", "use bd", "add a beads task", "show ready tasks", "claim a task", "list bd tasks", "create a bd issue", "show my tasks", "what's ready to work on", "update task status", or beads task IDs like `bd-a1b2`.

**Claude Code add-on:** the optional [Beads Band mod](mods.md#beads-band) shows your in-progress and ready tasks above the prompt.

### Prerequisites

1. **`bd` CLI:** Install via one of:
   - `brew install beads` (macOS/Linux — recommended)
   - `npm install -g @beads/bd`
   - `go install github.com/steveyegge/beads/cmd/bd@latest`

2. **Dolt:** Bundled with beads — no separate installation needed.

### Storage Modes

| Mode | When | Storage Location |
|------|------|-----------------|
| **In-repo** | The repo has its own initialized `<repo-root>/.beads/` | `<repo-root>/.beads/` |
| **Sidecar** (default) | The repo has no `.beads/` database | `~/.local/share/aichemist/beads/<repo-name>/` (override with `AICHEMIST_BEADS_HOME`) |
| **Legacy sidecar** | Neither of the above, but an older `~/.beads/<repo-name>/` exists | `~/.beads/<repo-name>/` |

Sidecar mode keeps beads data out of your repo entirely. If two repos share the same name, the second sidecar gets the parent directory's name appended (e.g. `…/beads/my-app-work/`). The rules live in [`tools/beads/beads-db.sh`](../tools/beads/beads-db.sh), which the skill runs once per session. See `skills/beads/references/storage-modes.md` for full details.

Sidecars moved out of `~/.beads` because bd 1.x keeps its own state there and refuses to `bd init` inside a `.beads` directory. Existing `~/.beads/<repo-name>/` sidecars are still used.

### Core Operations

| Operation | Command |
|-----------|---------|
| Show unblocked tasks | `bd ready --json` |
| List all tasks | `bd list --json` |
| Create a task | `bd create "title"` |
| View task details | `bd show bd-a1b2 --json` |
| Claim a task (atomic) | `bd update bd-a1b2 --claim` |
| Update status | `bd update bd-a1b2 --status done` |
| Add dependency | `bd dep add bd-child bd-parent` |
| Search | `bd search "query" --json` |

All commands require `--db "$BD_DB"` to target the correct database regardless of working directory. The table above omits it for brevity.

### Write Operations

Non-destructive writes (create, update, dep add) execute directly. Destructive operations (`bd delete`, `bd gc`, `bd purge`, `bd compact`) require explicit confirmation before execution.

### Configuration

No configuration file needed. Storage is auto-detected each session. To integrate beads workflow reminders into a project's `CLAUDE.md`:

```bash
bd --db "$BD_DB" setup claude --stealth
```

---

## Kanban Skill

**Source:** [`skills/kanban/SKILL.md`](../skills/kanban/SKILL.md)

Lets agents create, implement, review and close tickets on a [Vikunja](https://vikunja.io) board shared by all your git repos. Tickets move through To-Do → In progress → Review → Done, and each carries a label named after its repo, created when first needed.

**Trigger phrases:** "create a ticket", "file a ticket", "show the tickets", "what's on the board", "implement the next ticket", "pick up a ticket", "review the tickets", "close the ticket", "implement and close it", "kanban", "Vikunja".

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | List projects, columns, tickets, labels, comments | Automatic |
| **Write** | Create a requested ticket or its repo label, comment, move between To-Do, In progress and Review | Automatic when it is part of what the user asked for |
| **Write** | File a ticket the user did not ask for | Confirm: "Create this ticket?" (show title and description) |
| **Write** | Add the `blocked` or `reviewed` label to a ticket | Automatic as part of implementing or reviewing |
| **Write** | Move to Done | Only when the user asks ("close it", "implement and close it"). Passing review is not enough |
| **Write** | Create the project or a column | Confirm: "Create [name] on your Vikunja instance?" |
| **Destructive** | Delete a ticket, label, column or project | Confirm: "Delete [name]?" |

### Requirements

- Vikunja 2.7.0 or newer with MCP enabled, connected as an MCP server named `vikunja` ([setup](configuration.md#vikunja-kanban))

---

## Jira Skill

**Source:** [`skills/jira/SKILL.md`](../skills/jira/SKILL.md)

Jira integration for searching, viewing, creating, and managing issues.

**Trigger phrases:** "search Jira tickets", "get ticket details", "check ticket status", "find my tickets", "what am I working on", "create a Jira issue", "update a ticket", "add a comment", "move ticket to done", or Jira issue keys like `PROJ-123`.

### Read vs Write Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Search, view details, list projects, get transitions | Automatic — no confirmation needed |
| **Write** | Create, update, transition, comment, log work | Requires explicit user confirmation |

### Read Operations

- Search issues using JQL
- Fetch issue details by key
- List accessible projects
- Get available status transitions
- Look up user account IDs

### Write Operations (Confirmation Required)

Before any write operation, you'll see a confirmation prompt:

| Operation | Confirmation |
|-----------|--------------|
| Create issue | "Create this Jira issue?" with details shown |
| Update issue | "Update [ISSUE-KEY]?" with changes shown |
| Transition | "Move [ISSUE-KEY] from '[current]' to '[new]'?" |
| Add comment | "Add comment to [ISSUE-KEY]?" with text shown |
| Log work | "Log [time] on [ISSUE-KEY]?" |

### Configuration

On first use, the skill prompts to fetch and cache your Atlassian user info. This enables faster queries using `currentUser()` in JQL.

Config is stored at `${CLAUDE_PLUGIN_DATA}/config.json` (`~/.config/aichemist/config.json` in Copilot CLI), which survives plugin updates.

## Playwright Skill

**Source:** [`skills/playwright/SKILL.md`](../skills/playwright/SKILL.md)

Browser automation and web testing using `playwright-cli` — token-efficient alternative to Playwright MCP.

**Trigger phrases:** "test this page", "automate the browser", "take a screenshot of", "check this UI", "fill out this form", "test the flow on", "click through", "scrape this page", "use playwright", "browser test", "open a browser", "navigate to".

### Why CLI over MCP

`playwright-cli` avoids loading large tool schemas and accessibility trees into the model context. Use Playwright MCP only for exploratory automation or long-running autonomous workflows where persistent state matters more than token cost.

### Prerequisites

```bash
npm install -g @playwright/cli@latest
```

### Operations

| Type | Operation | Behavior | Confirmation Prompt |
|------|-----------|----------|---------------------|
| **Read** | snapshot, screenshot, console, network | Automatic | — |
| **Write** | open, goto, click, fill, type, upload | Automatic for automation flows | — |
| **Destructive** | close-all | Requires explicit confirmation | "Close all browser sessions? This discards all in-memory state." |
| **Destructive** | cookie-clear | Requires explicit confirmation | "Clear all cookies for the current session?" |
| **Destructive** | localstorage-clear | Requires explicit confirmation | "Clear all localStorage for the current session?" |
| **Destructive** | kill-all | Requires explicit confirmation | "Kill all browser processes?" |

### Sessions

playwright-cli keeps the browser in memory by default. Use named sessions (`-s=name`) for project isolation or parallel automation. Set `PLAYWRIGHT_CLI_SESSION` env var to default a session for the current workspace.

---

## PostgreSQL Query Skill

**Source:** [`skills/postgresql/SKILL.md`](../skills/postgresql/SKILL.md)

PostgreSQL database querying with safe defaults that block write operations.

**Trigger phrases:** "query postgres", "run SQL", "check database", "show tables", "describe table", "query database", "execute SQL query", "list tables", "show indexes", "database schema".

### Prerequisites

1. **Environment variable:** `POSTGRES_URL` must be set with connection string
   ```
   postgresql://user:password@host:port/database
   ```

2. **psql client:** Must be installed
   - macOS: `brew install postgresql` or `brew install libpq`
   - Linux: `apt-get install postgresql-client`

### Read vs Write Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | SELECT, EXPLAIN (without ANALYZE on writes), \d commands | Automatic — no confirmation needed |
| **Write** | INSERT, UPDATE, DELETE, DROP, TRUNCATE, ALTER, CREATE, COPY, GRANT, REVOKE, REFRESH, CALL, DO | **BLOCKED by default** |
| **Admin** | pg_cancel_backend, pg_terminate_backend, VACUUM, REINDEX, CLUSTER | Requires confirmation |

### Read Operations

- Run SELECT queries
- Explain query plans (EXPLAIN without ANALYZE)
- Describe tables (`\d table_name`)
- List tables, indexes, views (`\dt`, `\di`, `\dv`)
- List schemas, functions, roles

**Note:** `EXPLAIN ANALYZE` actually executes the query. `EXPLAIN ANALYZE DELETE...` will delete rows! Treat as write operation.

### Write Operations (Blocked by Default)

Write operations are blocked for safety. To enable writes, explicitly say:
- "enable writes"
- "I want to modify data"
- "allow write operations"

When enabled, write operations still require confirmation before execution.

### Output Formats

- **Default:** Markdown tables
- **On request:** JSON output

### Configuration

No configuration file needed — uses `POSTGRES_URL` environment variable directly.

## Code Review Skill

**Source:** [`skills/code-review/SKILL.md`](../skills/code-review/SKILL.md)

Comprehensive code review using parallel specialized agents, confidence-based filtering, Jira integration, and optional inline PR comments.

**Trigger phrases:** "review my code", "do a code review", "review this PR", "review this pull request", "check my changes", "review changes against main", "review against develop", "post review comments", "review and comment on PR", "code review with Jira context", "review my branch".

### Options

| Option | Description | Default |
|--------|-------------|---------|
| `--comment` | Post findings as inline PR comments | Off (local output only) |
| `--base <branch>` | Base branch for comparison (ignored when PR exists) | `main` |
| `--ticket <KEY>` | Manually specify Jira ticket | Auto-detect from branch/PR |

### Features

**Parallel Review Agents:**
- Guidelines agent — checks code style and project conventions
- Bugs agent — identifies logic errors and potential bugs
- Security agent — scans for security vulnerabilities

**File-Triggered Agents:**
- .NET agent — invoked for C#/F# files
- TypeScript/React agent — invoked for TypeScript/JavaScript files
- DDD agent — invoked when domain model files are detected

**Confidence Scoring:**
- Each finding includes a confidence score (0–100)
- Default threshold: 80 — findings below this are filtered out
- Remaining findings are checked by one validator per group (security, bugs, everything else)
- Reduces false positives and noise

**Jira Integration:**
- Auto-detects Jira tickets from branch name or PR description
- Links review context to ticket acceptance criteria

**Inline PR Comments:**
- With `--comment`, posts findings directly to the PR
- Includes committable code suggestions where applicable

### Behavior

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Fetch diff, gather guidelines, read PR details, fetch Jira ticket | Automatic |
| **Write** | Post inline PR comments, post summary comment | Requires explicit confirmation (or `--comment` flag) |

---

## Tool Preferences Skill

**Source:** [`skills/tool-preferences/SKILL.md`](../skills/tool-preferences/SKILL.md)

Guidance for selecting between equivalent tools when multiple options exist (e.g., `gh` CLI vs GitHub MCP tools).

**Purpose:** Ensures consistent, efficient tool selection across all agents.

### Key Preferences

| Domain | Preference |
|--------|------------|
| GitHub operations | Prefer `gh` CLI over GitHub MCP tools |
| Git operations | Prefer native `git` commands |
| Jira/Confluence | Use Atlassian MCP tools |
| Documentation | Use MCP tools (Context7, Microsoft Learn) |
| Browser automation | Prefer `playwright-cli` over Playwright MCP |

### Why These Preferences?

- **`gh` CLI:** Already authenticated, uses local repo state, predictable output, better error messages
- **Native git:** Respects local hooks (pre-commit, pre-push), maintains local/remote sync
- **MCP for docs:** Curated, up-to-date content more reliable than web searches
- **`playwright-cli`:** Token-efficient — avoids loading large tool schemas and accessibility trees into context

### Exceptions

Use GitHub MCP tools when CLI lacks functionality:
- Inline PR review comments (line-specific)
- Pending review management
- File contents at specific ref without cloning

Use Playwright MCP for:
- Exploratory automation requiring persistent state and rich introspection
- Long-running autonomous workflows where continuous browser context outweighs token cost

## Calendar Skill

**Source:** [`skills/calendar/SKILL.md`](../skills/calendar/SKILL.md)

Read-only calendar integration for **Microsoft 365** (via the `m365` CLI, `@pnp/cli-microsoft365`) and **iCloud** or other CalDAV servers. Fetches events and generates meeting preparation briefings. Both backends sit behind [`tools/calendar/calendar.sh`](../tools/calendar/calendar.sh), with the same commands and output.

**Trigger phrases:** "my calendar", "what's on my schedule", "what meetings do I have", "today's agenda", "what's coming up", "next meeting", "prepare me for my next meeting", "meeting prep", "brief me on".

**Claude Code add-on:** the optional [Calendar Status mod](mods.md#calendar-status) uses this skill's setup to show your next meeting in the status line.

### Prerequisites

`python3` in `PATH`, plus **one** backend. `calendar.sh` uses Microsoft 365 when its variables are set, otherwise CalDAV; `CALENDAR_PROVIDER=msgraph|caldav` chooses explicitly.

**Microsoft 365**

1. **Environment variables** in your shell profile:
   ```bash
   export MSGRAPH_APP_ID=<your-azure-app-id>
   export MSGRAPH_TENANT_ID=<your-azure-tenant-id>
   ```
2. **Authenticated once** via browser OAuth:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/tools/calendar/calendar.sh login
   ```
   Tokens are cached by `m365` and auto-refreshed. The script falls back to `npx` automatically if `m365` is not installed globally — install it for faster startup:
   ```bash
   npm install -g @pnp/cli-microsoft365
   ```

**iCloud (CalDAV)**

1. Create an **app-specific password** at [account.apple.com](https://account.apple.com) → Sign-In and Security → App-Specific Passwords (iCloud doesn't accept your Apple ID password over CalDAV).
2. **Environment variables** in your shell profile:
   ```bash
   export CALDAV_USERNAME=<your-apple-id-email>
   export CALDAV_PASSWORD_CMD='security find-generic-password -s icloud-caldav -w'  # or CALDAV_PASSWORD=<app-specific-password>
   ```
   For another CalDAV server (Fastmail, Nextcloud, Radicale), also set `CALDAV_URL`.
3. **Check it:** `${CLAUDE_PLUGIN_ROOT}/tools/calendar/calendar.sh check`

Without `--calendar-id`, CalDAV reads every event calendar on the account (iCloud has no default calendar). Recurring events are expanded by the server, or by the script when a server doesn't.

### Operations

Calendar queries are read-only — no confirmation needed. Microsoft 365's authentication (`login`/`logout`) is a one-time setup step that manages local credentials.

| Workflow | What it does |
|----------|-------------|
| Today's schedule | Events from 00:00–23:59 today, grouped and formatted |
| Upcoming events | Next 7 days by default, grouped by day |
| Next meeting | First event in the next 2 hours (extends to end of day if none) |
| Meeting prep / briefing | Full event detail including body — agenda, action items, and attendees extracted from the description (HTML for Microsoft 365, plain text for CalDAV) |

### Meeting Prep Workflow

The primary high-value workflow. Given a meeting subject or time:

1. Fetches the matching event from `get-events`
2. Retrieves full body via `get-event-detail`
3. Strips HTML boilerplate (Microsoft 365); extracts agenda items, pre-reads, and action items
4. Presents a structured brief with join link, attendees, and suggested prep

### Cross-Skill Integrations

- **Daily Note** — Offer to append today's schedule after fetching it
- **Capture** — Offer to save a meeting brief to `Meeting Notes/[Subject]` in Obsidian
- **Jira** — If a meeting body mentions issue keys, offer to fetch their current status

## MemPalace Memory Skill

**Source:** [`skills/mempalace/SKILL.md`](../skills/mempalace/SKILL.md)

Persistent local memory backed by ChromaDB (vector search) and a SQLite knowledge graph. No Docker, no API key, no cloud account required. Automatically stores and retrieves context across sessions.

**Trigger phrases:** "remember this", "store in memory", "what do you know about X", "search memory", "forget this", "clear memory". Also activates automatically during tasks — see below.

### Prerequisites

1. **`uv`** installed ([install guide](https://docs.astral.sh/uv/getting-started/installation/))
2. **`mempalace` package** installed:
   ```bash
   uv tool install mempalace
   ```
3. **Initialise a palace directory** (one-time setup):
   ```bash
   mempalace init ~/.mempalace
   ```

### Wing/Room Architecture

Memory is organised spatially — wings are broad domains, rooms are specific topics within them.

| Wing | Stores |
|------|--------|
| `wing_user` | User preferences, corrections, personal conventions |
| `wing_code` | Codebase-specific discoveries, architectural decisions, file responsibilities, known quirks |
| `wing_agent` | Agent observations and diary entries |
| `wing_team` | Team and project context |

Both `wing_user` and `wing_code` are always searched together when fetching context.

### Auto-Fetch Behavior

The skill searches memory automatically — without being asked — before any non-trivial task, before making recommendations, when encountering unfamiliar files or modules, and when discussing technologies or debugging errors. Results are silently incorporated into reasoning.

### Auto-Store Behavior

The skill stores to memory automatically — without confirmation — when the user states a preference, corrects the agent, makes an architectural decision, or when a codebase discovery is made.

### Operations

| Type | Operations | Behavior | Confirmation |
|------|------------|----------|--------------|
| **Read** | `mcp__mempalace__mempalace_search`, `mcp__mempalace__mempalace_kg_query`, `mcp__mempalace__mempalace_status`, `mcp__mempalace__mempalace_list_wings`, `mcp__mempalace__mempalace_list_rooms` | Automatic | — |
| **Write** | `mcp__mempalace__mempalace_add_drawer` | Auto-store: automatic; explicit user request: confirmation required | "Store this in memory?" with content summary, target wing, and room |
| **Destructive** | `mcp__mempalace__mempalace_delete_drawer` | Confirmation required | "Delete this from memory?" with drawer ID, wing, and room |

---

## Daily Note Skill

**Source:** [`skills/daily-note/SKILL.md`](../skills/daily-note/SKILL.md)

Interact with your Obsidian daily note for journaling, task tracking, and session logging.

**Trigger phrases:** "show my daily note", "open daily note", "check daily note", "create daily note", "create today's note", "view today's note", "add to daily note", "append to daily note", "what's in my daily note".

### Operations

| Request | Action |
|---------|--------|
| "show today's daily note" | Retrieve and display today's note |
| "create today's daily note" | Create today's note |
| "add 'content' to my daily note" | Append content with timestamp |
| "check daily note for 2024-01-15" | Access a specific date's note |

### Behavior

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | Read daily note contents | Automatic — no confirmation needed |
| **Write** | Append/prepend content; create the note if it doesn't exist | Automatic |
| **Destructive** | Overwrite existing content | Requires explicit confirmation |

---

## Capture Skill

**Source:** [`skills/capture/SKILL.md`](../skills/capture/SKILL.md)

Quick capture of thoughts, code snippets, and insights to Obsidian without leaving the coding flow.

**Trigger phrases:** "capture this", "save this to obsidian", "add to obsidian", "quick capture", "capture this thought", "capture this insight", "capture this code", "save this insight", "jot this down".

### Operations

| Request | Action |
|---------|--------|
| "capture this thought" | Append to today's daily note (default) |
| "save this to my 'Note Name' note" | Capture to a specific note |
| "capture this with tag #tag" | Capture with tags |
| "capture the current code context" | Capture with code context |

Captures are formatted with a timestamp header, content, optional tags, and project context.

### Behavior

| Type | Operations | Behavior |
|------|------------|----------|
| **Write** | Append to existing note | Automatic |
| **Write** | Create note (target doesn't exist) | Automatic |
| **Destructive** | Overwrite existing content | Requires explicit confirmation |

---

## Research Skill

**Source:** [`skills/research/SKILL.md`](../skills/research/SKILL.md)

Search your Obsidian vault for relevant context during coding sessions. Quickly surface past notes, decisions, and knowledge without leaving your workflow.

**Trigger phrases:** "research in vault", "search my notes", "search obsidian", "find in obsidian", "look up notes", "find notes about", "what do I have on", "search my vault for".

### Operations

| Request | Action |
|---------|--------|
| "research authentication patterns" | Full-text search across vault |
| "search in Projects/ for caching" | Search within a specific folder |
| "find top 10 results for error handling" | Return more results (default: 5) |

Results show title, path, and a matching excerpt. Follow up with "read 1" to open the full note.

### Behavior

Search operations are read-only — no confirmation needed. Exception: on first use, the skill prompts you to select a vault and saves the preference to `${CLAUDE_PLUGIN_DATA}/config.json`.

---

## Markitdown Skill

**Source:** [`skills/markitdown/SKILL.md`](../skills/markitdown/SKILL.md)

Convert remote web pages, documents, and local files to clean, structured markdown with [`tools/markitdown/markitdown.sh`](../tools/markitdown/markitdown.sh).

**Trigger phrases:** "convert this URL to markdown", "fetch page as markdown", "get this page as markdown", "convert this webpage", "summarize this URL", "turn this page into markdown", "fetch and convert", "convert this file to markdown", "convert this PDF to markdown", "convert this document to markdown", "convert this DOCX to markdown".

### Prerequisites

1. **Docker** installed and running
2. **markitdown image** pulled: `docker pull mcp/markitdown@sha256:9cb5f26d30b609a1d5560a090371cb9dba84fc32e7df10e5496aa22aa7b52658`

### Operations

| Request | Action |
|---------|--------|
| "convert https://example.com to markdown" | Fetch and convert a remote URL |
| "get the Anthropic docs page as markdown" | Fetch a docs page |
| "convert this data URI to markdown" | Convert inline base64 content |
| "convert /path/to/report.pdf to markdown" | Convert a local file |

### URI Support

| Type | Example |
|------|---------|
| HTTPS URL | `https://docs.anthropic.com/...` |
| HTTP URL | `http://example.com` |
| Data URI | `data:text/html;base64,<content>` |
| Local file | `reports/q3.pdf` |

### Behavior

| Type | Behavior |
|------|----------|
| Remote URL conversion | Automatic — no confirmation needed |
| Local file conversion | Automatic — no confirmation needed |

### When to Prefer Markitdown Over WebFetch

Use markitdown when the page contains tables (preserved as markdown), points to a PDF or Office document, or you need structured output for downstream processing. Use plain WebFetch for quick text extraction from simple HTML pages.

### Integration

Chains naturally with the **Capture** skill (save converted content to Obsidian) and the **Research** skill (find related vault notes after converting).

---

## Obsidian Vault Management Skill

**Source:** [`skills/obsidian/SKILL.md`](../skills/obsidian/SKILL.md)

General-purpose Obsidian vault management for tasks, tags, properties, file operations, templates, and link analysis.

**Trigger phrases:** "list my tasks", "show incomplete tasks", "mark task done", "list all tags", "find notes tagged", "set the status property", "read frontmatter", "move this note", "rename this file", "delete this note", "list templates", "show backlinks", "find orphaned notes".

> Does **not** handle daily notes, quick capture, or vault search — those are the Daily Note, Capture, and Research skills.

### Operations

| Request | Action |
|---------|--------|
| "list my tasks" / "show incomplete tasks" | List tasks from today's daily note (default) |
| "mark task 2 done" | Mark a specific task as done (idempotent — stays done if already complete) |
| "list all tags" / "find notes tagged #auth" | Tag lookup |
| "set the status property to done" | Set frontmatter property |
| "move this note to Archive" | Move or rename a file |
| "delete this note" | Delete (to trash, with confirmation) |
| "show backlinks for this note" | Link analysis |

### Behavior

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | List tasks/tags/links, read properties, read templates | Automatic — no confirmation needed |
| **Write** | Update task status (toggle / done / todo / custom status) | Requires explicit user confirmation |
| **Write** | Set or remove properties | Requires explicit user confirmation |
| **Destructive** | Delete notes | Requires explicit user confirmation |
| **Destructive** | Permanently delete notes | Requires explicit user confirmation with stricter prompt |

---

## Obsidian Prerequisites (all Obsidian skills)

1. **Obsidian desktop app:** 1.12.7+ installer, with **Settings → General → Command line interface** turned on
2. **Obsidian running:** The CLI communicates with the running application
3. **At least one vault:** Created and configured in Obsidian

Vault preference is stored in `${CLAUDE_PLUGIN_DATA}/config.json` on first use. All Obsidian skills read from the same config key (`obsidian.preferredVault`).

### AGENT.md (Recommended)

Create an `AGENT.md` file at your vault root to give Claude context about your vault conventions — folder structure, daily note patterns, tagging taxonomy, capture preferences, etc. The skills read this file automatically on first vault interaction.

```markdown
# Vault Context for AI Assistants

## Folder Structure
- `Daily Notes/` - Daily journal entries (YYYY-MM-DD.md format)
- `Projects/` - Active project notes, one folder per project
- `Captures/` - Quick captures, inbox for processing

## Daily Note Conventions
- Path: `Daily Notes/YYYY-MM-DD.md`
- Sections: Tasks, Log, Reflections

## Tagging System
- `#status/active`, `#status/archived`
- `#type/meeting`, `#type/decision`
```

---

## PR Review Loop Skill

**Source:** [`skills/pr-review-loop/SKILL.md`](../skills/pr-review-loop/SKILL.md)

Self-scheduling polling loop that autonomously drives the GitHub Copilot PR review cycle. Detects review state, clusters and classifies comments, applies fixes with confidence-based gating, replies and resolves threads, then extracts lessons into `CLAUDE.md` and personal memory. Each fix is checked against a check that is first shown to fail without it (a "scratch break"), and replies say whether the fix was verified.

**Trigger phrases:** "pr review loop", "/pr-review-loop", "drive copilot review", "review loop", "start review loop", "copilot review loop", "run review loop".

**Claude Code add-on:** the optional [PR Review Pane mod](mods.md#pr-review-pane) shows this loop's state, CI and unresolved threads in a live pane (`/pr-pane`).

### State Machine

| State | Condition | Action |
|-------|-----------|--------|
| `WAITING` | No Copilot review newer than last push | Schedule next poll tick |
| `REVIEWING` | New review with unresolved threads | Fix → push → re-request review |
| `DONE` | New review, all threads resolved | Extract lessons, exit loop |

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | PR state, review timestamps, unresolved threads | Automatic |
| **Write** | Edit files (AUTO-FIX clusters) | Automatic |
| **Write** | Edit files (SHOW-FIRST clusters) | Requires approval |
| **Write** | Commit and push fixes | Requires explicit confirmation |
| **Write** | Append lessons to `CLAUDE.md` | Automatic |
| **Write** | Commit `CLAUDE.md` lessons to branch | Requires explicit confirmation |
| **Write** | Post replies, resolve threads | Automatic after the confirmed push succeeds |
| **Write** | Append to `REVIEW_LESSONS.md` (repo root, untracked) | Automatic after gitignore confirmation |
| **Write** | Update global gitignore (`core.excludesfile`) | Requires explicit confirmation |

### Requirements

- Claude Code (uses `ScheduleWakeup` for polling — not available on other Claude surfaces)
- `gh` CLI authenticated
- Open PR on current branch with GitHub Copilot code review enabled

---

## PR Review Loop (Copilot) Skill

**Source:** [`skills/pr-review-loop-copilot/SKILL.md`](../skills/pr-review-loop-copilot/SKILL.md)

Copilot-compatible manual-tick PR review loop for GitHub Copilot CLI. Keeps the same review/fix/resolve/learn workflow as `pr-review-loop`, but removes Claude-only scheduling and runtime sentinels. Includes the same scratch-break verification of each fix.

**Trigger phrases:** "pr review loop copilot", "/pr-review-loop-copilot", "run copilot review loop", "process copilot review comments", "manual review loop", "review loop tick".

### State Machine

| State | Condition | Action |
|-------|-----------|--------|
| `WAITING` | No Copilot review newer than last push | Print status and stop; user reruns skill later |
| `REVIEWING` | New review with unresolved threads | Fix → push → re-request review |
| `DONE` | New review, all threads resolved | Extract lessons, exit |

### Operations

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | PR state, review timestamps, unresolved threads | Automatic |
| **Write** | Edit files (AUTO-FIX clusters) | Automatic |
| **Write** | Edit files (SHOW-FIRST clusters) | Requires approval |
| **Write** | Commit and push fixes | Requires explicit confirmation |
| **Write** | Post replies, resolve threads | Automatic after the confirmed push succeeds |
| **Write** | Append lessons to `CLAUDE.md` | Automatic |
| **Write** | Commit `CLAUDE.md` lessons to branch | Requires explicit confirmation |
| **Write** | Append to `REVIEW_LESSONS.md` (repo root, untracked until gitignore confirmed) | Automatic after gitignore confirmation |
| **Write** | Update global gitignore (`core.excludesfile`) | Requires explicit confirmation |

### Requirements

- GitHub Copilot CLI session with this plugin installed
- `gh` CLI authenticated
- `jq` installed and on `$PATH`
- Open PR on current branch with GitHub Copilot code review enabled

---

## .NET Development Skill

**Source:** [`skills/dotnet-dev/SKILL.md`](../skills/dotnet-dev/SKILL.md)

Personal C#/.NET conventions to apply when writing, generating, reviewing, or scaffolding .NET code — distilled from [`Anras573/DnDSessionPlanner`](https://github.com/Anras573/DnDSessionPlanner) (ASP.NET Core minimal APIs, vertical-slice architecture, EF Core with the specification pattern, xunit + NSubstitute). Where it overlaps the [.NET Standards skill](#net-standards-skill), the standards win.

**Trigger phrases:** "write this in C#", "write some C#", "add a minimal API endpoint", "add an entity", "add a domain model", "strongly-typed ID", "add a specification", "write xunit tests", "how do I structure a .NET feature", ".editorconfig for a C# project".

### Reference files

| File | Covers |
|------|--------|
| [`references/style-and-formatting.md`](../skills/dotnet-dev/references/style-and-formatting.md) | Project settings, language-feature preferences, naming rules, copyable `.editorconfig` |
| [`references/domain-modeling.md`](../skills/dotnet-dev/references/domain-modeling.md) | Sealed entities, private constructors + static `Create()` factories, strongly-typed IDs |
| [`references/minimal-api-endpoints.md`](../skills/dotnet-dev/references/minimal-api-endpoints.md) | Internal static endpoint classes with `HandleAsync`, route registration, background services |
| [`references/data-access.md`](../skills/dotnet-dev/references/data-access.md) | `DbContext` + specification pattern (no repository wrapper) |
| [`references/testing.md`](../skills/dotnet-dev/references/testing.md) | xunit + NSubstitute conventions, behavior-named AAA tests, integration test setup |

### Behavior

Guidance-only skill — no automated read/write operations. It loads conventions into context so generated or reviewed C# code matches the user's style; it never edits files on its own beyond what's asked. Existing repo conventions (a target project's own `.editorconfig`/`CLAUDE.md`) take precedence over this skill.

---

## .NET Standards Skill

**Source:** [`skills/dotnet-standards/SKILL.md`](../skills/dotnet-standards/SKILL.md)

Baseline C#/.NET standards: design rules, visibility, error handling, async, formatting and testing. Preloaded by the .NET agent, and loaded in the main conversation when C# code is written or reviewed. A repo's own conventions take precedence; these standards take precedence over the .NET Development skill.

**Trigger phrases:** ".NET standards", "C# coding standards", "C# conventions", "does this follow our .NET rules".

Guidance only, with no read or write operations.

---

## TypeScript Standards Skill

**Source:** [`skills/typescript-standards/SKILL.md`](../skills/typescript-standards/SKILL.md)

Baseline TypeScript, React, Next.js and Node.js standards: types, components, hooks, error handling, formatting and testing. Preloaded by the TypeScript/React agent, and loaded in the main conversation when TypeScript or JavaScript is written or reviewed. A repo's own conventions take precedence.

**Trigger phrases:** "TypeScript standards", "TypeScript conventions", "React conventions", "does this follow our TypeScript rules".

Guidance only, with no read or write operations.

---

## Scratchpad Skill

**Source:** [`skills/scratchpad/SKILL.md`](../skills/scratchpad/SKILL.md)

A local HTML scratchpad for working through plans, options and decisions with the agent. The agent writes **markdown pages**; [`tools/scratchpad/scratchpad.sh`](../tools/scratchpad/scratchpad.sh) renders them on a local server (`127.0.0.1`), and you leave section comments and answer decision cards in the browser. The agent picks the feedback up as a batch, replies in threads and updates the pages. Chat shrinks to a status line and a link.

**Trigger phrases:** "start a scratchpad", "open a scratchpad", "use the scratchpad", "put this in the scratchpad", "check the scratchpad", "any comments on the scratchpad", "collaborate in the browser", "let's work in an HTML scratchpad", "show me this as a page I can comment on".

### Prerequisites

Python 3.7+ in `PATH` (`python3`, `python`, or `py -3` on Windows). No packages to install. Pads are stored in `~/scratchpads/<yyyy-mm-dd>-<topic>/`; export `SCRATCHPAD_HOME` to use another folder. On Windows PowerShell use [`tools/scratchpad/scratchpad.ps1`](../tools/scratchpad/scratchpad.ps1) in place of `scratchpad.sh` — same commands.

The pad folder is plain markdown plus a `comments.jsonl` log, so it can be opened in Obsidian as a read-only viewer; use the [Capture skill](#capture-skill) to promote finished pages into a vault.

### Operations

All commands write only inside `SCRATCHPAD_HOME` and bind the server to `127.0.0.1`. Nothing is deleted or sent anywhere, so none of them need confirmation.

| Command | What it does |
|---------|--------------|
| `new <topic>` | Create the pad folder; prints the pad name, path and URL |
| `start [--port N]` | Start the local server if it is not running (idempotent; default port 4747, falls back to the next free one) |
| `stop` / `status` | Stop the server / show whether it is running |
| `pages [--pad NAME]` | List the pad's pages with their URLs |
| `inbox [--pad NAME] [--all]` | Show unhandled comments and decision answers (`--all` includes handled ones) |
| `wait [--pad NAME] [--quiet S] [--timeout S]` | Block until you have been quiet for `--quiet` seconds (default 10), then print the batch; prints "no items" after `--timeout` seconds (default 600) |
| `reply [--pad NAME] <id> <text...>` | Add a threaded reply to a comment (`-` as the text reads it from stdin) |
| `done [--pad NAME] <id>...` | Mark items handled |
| `check [--pad NAME]` | Report malformed decision blocks, detached comments and unreadable log lines |

### Images and diagrams

Pages can show images saved in the pad folder: `![Retry flow](retry-flow.svg)` (`.svg`, `.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`; plain file names only). Remote URLs and other paths render as links, so opening a page never fetches from another host. For Excalidraw diagrams the agent runs `tools/excalidraw/canvas.sh export <pad>/<name>.png`; export again after changing the diagram. Mermaid code blocks are not rendered.

### Decision blocks

```markdown
:::decision retry-limit
proposal: Cap retries at 3
alternative: Unlimited with exponential backoff
pick: proposal
:::
```

Rendered as a card with the agent's pick highlighted and two answer buttons. Your answer arrives in the inbox as `d-N`; once the agent has rewritten the page and marked it handled, the card shows as resolved.

### Key Principles

- **The agent writes markdown, never HTML** — the tool does the rendering, so no tokens are spent on UI
- **Feedback is batched** — `wait` returns after you have been quiet, so you can keep reviewing while the agent works
- **Comments anchor to headings** — renaming a heading detaches its comments (shown at the bottom of the page until handled)
- **The log is append-only** — page edits can never lose feedback

Inspired by Nick Tune's post [Moving to HTML-based collaboration with agents](https://nick-tune.me/blog/2026-11-21-moving-to-html-based-collaboration-with-agents/). Design ideas only; this implementation is independent.

---

## Setup Skill

**Source:** [`skills/setup/SKILL.md`](../skills/setup/SKILL.md)

Gets the plugin working on a machine. Diagnoses missing tools, environment variables and MCP servers, then installs and configures them **after confirmation**. It builds on [`tools/bootstrap/bootstrap-machine.sh doctor`](../tools/bootstrap/bootstrap-machine.sh) for dependencies and adds the per-user configuration the bootstrap does not cover (database URL, calendar credentials, Obsidian vault, commit gate).

**Trigger phrases:** "set up aichemist", "setup aichemist", "configure aichemist", "configure the plugin", "set up this plugin", "aichemist doctor", "check my aichemist setup", "what do I need to install", "what environment variables does aichemist need", "why isn't the calendar working", "fix my plugin setup".

### Operations

| Request | Action |
|---------|--------|
| "check my aichemist setup" | Read-only diagnosis of tools, variables and MCP servers |
| "set up aichemist" | Pick integrations, diagnose, then fix each gap with confirmation |
| "set up the calendar" | Same flow for one integration |

### Behavior

| Type | Operations | Behavior |
|------|------------|----------|
| **Read** | `doctor`, `command -v`, check whether a variable is set (never its value), read settings | Automatic — no confirmation needed |
| **Write** | Install tools, `docker pull`, `mempalace init` | Requires explicit user confirmation |
| **Write** | Set `env` entries in `settings.json`, edit a shell profile, `git config`, write `obsidian.preferredVault` | Requires explicit user confirmation, with the exact change shown first |
| **Interactive** | `calendar.sh login` (opens a browser), `gh`/`m365` auth | Tells you what will happen, then runs only after you confirm |

Secrets are never written to `settings.json` or printed; the skill uses commands that print them (e.g. `CALDAV_PASSWORD_CMD`) instead.

### Requirements

- macOS for `bootstrap-machine.sh doctor`; Windows uses `bootstrap-machine.ps1`. On Linux the skill checks each tool by hand.
