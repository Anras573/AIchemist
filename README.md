# AIchemist

_Transmuting raw AI capabilities into golden solutions_

A plugin for Claude Code and GitHub Copilot CLI with custom agents and skills for AI-assisted development.

## Installation

**Claude Code:**
```bash
claude plugin install aichemist
```

Or, from inside a Claude Code session:
```
/plugin install aichemist --marketplace Anras573/AIchemist
```

**GitHub Copilot CLI:**
```bash
copilot plugin install aichemist
```

See [docs/installation.md](docs/installation.md) for alternative installation methods and MCP server configuration.

## What's Included

**Agents** — Specialized agents for the Task tool:

- **Code Review** — Parallel review with Jira integration and confidence scoring
- **TypeScript/React** — Full-stack TypeScript, React, Next.js, Node.js
- **.NET** — C#/.NET with async patterns, SOLID, DDD, testing
- **DDD** — Domain-Driven Design guidance (language-agnostic)

**Skills** — Context-aware capabilities:

- **Ticket Flow** — End-to-end workflow for taking a Jira ticket from definition to reviewed implementation
- **Onboarding** — Get up to speed in a new job or codebase: repo tours, a 30/60/90-day plan, glossary, questions and weekly reviews
- **Brainstorming** — Structured design dialogue with a hard gate before any implementation
- **Beads** — AI-native task tracking with automatic sidecar storage outside your repo
- **Kanban** — Create, implement, review and close tickets on a shared Vikunja board, labelled per repo
- **Code Review** — Parallel review agents with confidence scoring and Jira integration
- **Jira** — Issue management with confirmation gates for write operations
- **Mermaid** — Generate diagrams (flowcharts, sequence, ER, C4, and more) as markdown
- **Excalidraw** — Default diagram skill: editable, hand-drawn-style diagrams on a live Excalidraw canvas (Mermaid is the fallback)
- **PostgreSQL** — Safe database querying with blocked writes by default
- **Daily Note** — Interact with your Obsidian daily note for journaling and task tracking
- **Capture** — Quick capture of thoughts and code snippets to Obsidian
- **Research** — Search your Obsidian vault for context during coding sessions
- **Playwright** — Browser automation and web testing via `playwright-cli`
- **Calendar** — Calendar queries and meeting prep briefings for Microsoft 365 (via `m365` CLI) and iCloud/CalDAV
- **Markitdown** — Convert remote URLs and local files to clean markdown
- **MemPalace** — Persistent local memory (vector + knowledge graph) across sessions
- **Setup** — Diagnose and configure the plugin's tools, environment variables and MCP servers, with confirmation
- **.NET Standards / TypeScript Standards** — Baseline coding standards, preloaded by the matching agents
- **Tool Preferences** — Consistent tool selection patterns

**Mods** — Optional Claude Code-only add-ons, installed separately; they add to the skills above and never replace them:

- **Calendar Status** — Current and next meeting in the status line, via the Calendar skill's `calendar.sh`, for Microsoft 365 or iCloud (`claude plugin install aichemist-calendar-status@aichemist`)
- **Beads Band** — In-progress and ready beads tasks above the prompt, via the Beads skill's `beads-db.sh` (`claude plugin install aichemist-beads-band@aichemist`)
- **Remember Band** — Open items (`## Next`) from the [Remember](https://github.com/Digital-Process-Tools/claude-remember) plugin's `/remember` handoff above the prompt (`claude plugin install aichemist-remember-band@aichemist`)
- **Lizard Band** — Functions above a complexity threshold in your uncommitted changes above the prompt, measured with `lizard` like the Hotspot skill (`claude plugin install aichemist-lizard-band@aichemist`)
- **PR Review Pane** — `/pr-pane` shows the PR Review Loop's state, CI and unresolved threads in a live pane (`claude plugin install aichemist-pr-review-pane@aichemist`)

See [docs/](docs/) for detailed documentation.

## Quick Start

```bash
# Review your current branch (skill auto-invoked by natural language)
# "Do a code review" or /code-review

# See your recent Jira tickets
# "Show my Jira tickets from last week" or /jira

# The agents work automatically via Task tool
# e.g., "Review this PR for DDD patterns" invokes the DDD agent
```

## Philosophy

Like the alchemists of old who sought to transform base metals into gold, AIchemist aims to refine and combine AI building blocks into powerful, practical solutions. Each component is crafted to be:

- **Composable** — Works well independently and in combination
- **Documented** — Clear purpose and usage instructions
- **Practical** — Solves real problems in daily workflows

## License

See [LICENSE](LICENSE) for details.
