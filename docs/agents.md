# Agents

Agents are specialized AI assistants invoked via the Task tool. They have focused expertise and can consult each other for cross-domain guidance.

## Code Explorer Agent

**Source:** [`agents/code-explorer.agent.md`](../agents/code-explorer.agent.md)

Read-only codebase exploration specialist for mapping patterns and architecture before implementation.

**Capabilities:**
- Track A: Finds existing features or patterns similar to what a ticket requires, tracing the full implementation path
- Track B: Maps the architecture of the area a ticket touches — entry points, data flow, extension points, consumers
- Returns 5–8 ranked key files with concrete `file:line` references
- Reports gaps, inconsistencies, and risks noticed during exploration

**Invoked by:** `ticket-flow` skill (Phase 2) as `code-explorer-agent` via Task tool, launched in parallel pairs; `onboarding` skill (`repo`, Step 2)

---

## Hotspot Agent

**Source:** [`agents/hotspot.agent.md`](../agents/hotspot.agent.md)

Complexity risk assessor that identifies high-risk files by combining cyclomatic complexity with git churn. Orders files by `avg_CCN × churn_count` and flags only those with a function above CCN 15 and at least 5 commits in 90 days.

**Capabilities:**
- Batch churn computation (single `git log` call across all input files)
- Cyclomatic complexity via `lizard --csv`
- Fixed confidence of 85: hotspots are warnings, never blockers, with at most 3 findings per review
- Returns structured `HOTSPOT_FINDING` blocks and a Risk Context table
- Graceful degradation: returns `HOTSPOT_SKIPPED` token if `lizard` is unavailable

**Invoked by:** `code-review` skill (parallel core agent); also invokable directly for refactor decisions

---

## Code Review Agent

**Source:** [`agents/code-review.agent.md`](../agents/code-review.agent.md)

Expert code reviewer with parallel agent support, Jira integration, and confidence scoring.

**Capabilities:**
- Launches parallel review agents (guidelines, bugs, security)
- Triggers file-specific agents (.NET for C# files, TypeScript/React for TS/JS files, DDD for domain models)
- Confidence scoring (0-100) with threshold filtering to reduce false positives
- Auto-detects Jira tickets from branch name or PR description
- Inline PR comments with committable suggestions

**Invoked by:** `/code-review` skill or Task tool

## TypeScript/React Agent

**Source:** [`agents/typescript-react.agent.md`](../agents/typescript-react.agent.md)

Full-stack TypeScript developer specializing in modern frontend and backend patterns.

**Expertise:**
- React, Next.js, Node.js
- React Hook Form, Zod validation
- Server Components vs Client Components
- State management patterns
- TypeScript type design and narrowing

**Invoked by:** Task tool when working with TypeScript/React code, or by the Code Review skill for TypeScript/JavaScript files

## .NET Agent

**Source:** [`agents/dotnet.agent.md`](../agents/dotnet.agent.md)

C#/.NET expert covering the full .NET ecosystem.

**Expertise:**
- Async/await patterns and avoiding deadlocks
- SOLID principles
- Domain-Driven Design implementation
- xUnit testing and mocking
- FluentResults and Result patterns
- ASP.NET Core best practices

**Invoked by:** Task tool when working with C#/.NET code, or consulted by Code Review agent

## DDD Agent

**Source:** [`agents/ddd.agent.md`](../agents/ddd.agent.md)

Domain-Driven Design expert for strategic modeling and tactical pattern review.

**Expertise:**
- Aggregate design and boundaries
- Entity vs Value Object decisions
- Invariant enforcement
- Bounded context identification
- Domain event patterns

**Language-agnostic:** Provides guidance applicable to any programming language. The repo's conventions and the `dotnet-standards` / `typescript-standards` skills decide how patterns are implemented, e.g. no repository wrapper around `DbContext` and no MediatR.

**Invoked by:** Task tool for domain modeling questions, or consulted by Code Review agent

## Simplify Agent

**Source:** [`agents/simplify.agent.md`](../agents/simplify.agent.md)

Code simplification specialist that refines recently modified code for clarity, consistency, and maintainability while preserving exact functionality.

**Expertise:**
- 17 language-agnostic rules across 6 clusters (structure & visibility, dead weight, consistency, error handling, tests, judgment calls)
- Flags single-implementation interfaces, wrappers without value, naming drift, dead code, near-duplicate tests
- Defers language-specific opinions to the .NET and TypeScript/React agents
- Runs once per invocation — does not self-chain on subsequent edits

**Invoked by:** Task tool when the user asks to simplify/tighten/clean up code, or consulted by a parent agent after a code-writing task before final handoff

## Agent Collaboration

Agents can consult each other for specialized guidance:

- Code Review agent consults .NET agent for C# reviews
- Code Review agent consults TypeScript/React agent for frontend reviews
- Code Review agent consults DDD agent for domain model reviews
- Simplify agent consults .NET agent for C# simplifications and TypeScript/React agent for frontend simplifications
- Parent agents can delegate to Simplify agent for a clarity pass before handoff
