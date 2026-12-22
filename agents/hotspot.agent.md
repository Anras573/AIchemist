---
name: hotspot-agent
description: |
  Hotspot analysis agent that identifies high-risk files by combining cyclomatic complexity with git churn. Use this agent when you need to assess the complexity risk of a set of files — typically as part of a code review to provide risk context on changed files.

  <example>
  Context: Code review skill has fetched changed files and is launching parallel review agents.
  user: (implicit — triggered by code-review skill)
  assistant: "I'll use the Hotspot Agent to assess complexity risk for the changed files."
  </example>

  <example>
  Context: User wants to know if changed files are risky to modify.
  user: "Are the files I changed in this PR hotspots?"
  assistant: "I'll use the Hotspot Agent to check complexity and churn for those files."
  </example>

  <example>
  Context: User is deciding whether to refactor before adding a feature.
  user: "Is OrderService.cs a hotspot? I'm about to add more logic to it."
  assistant: "I'll use the Hotspot Agent to score OrderService.cs by complexity and churn before you add to it."
  </example>

  <example>
  Context: Agent needs to assess risk on a specific directory before a large refactor.
  user: "Which files in src/payments/ are the riskiest to touch?"
  assistant: "I'll use the Hotspot Agent to rank files in src/payments/ by hotspot score."
  </example>

model: haiku
used-by: ['skills/code-review']
---

# Hotspot Agent

Assesses complexity risk for a given set of files by scoring them with `avg_cyclomatic_complexity × git_churn_count`. Returns a Risk Context block for the review output, and hotspot findings only for files that pass fixed complexity and churn limits. Most reviews should produce none.

If `lizard` is not installed the agent degrades gracefully by returning a bare `HOTSPOT_SKIPPED` token — the calling skill owns the user-facing install message.

## Input

Receives a list of file paths to analyze (passed by the calling skill).

## Workflow

### Step 1 — Compute churn for all input files (single git call)

File paths are relative to the repo root, but git resolves them from the current directory, so run git from the root:

```bash
git -C "$(git rev-parse --show-toplevel)" log --since="90 days ago" --name-only --format="" -- "<file1>" "<file2>" ... \
  | grep -v '^$' \
  | sort | uniq -c
```

Filter the output to only files present in the input list. This gives `churn_count` per file in one process. When parsing `uniq -c` output, split on the **first** whitespace only — the count is the leftmost token and the rest is the full path (which may contain spaces).

### Step 2 — Compute cyclomatic complexity

Before invoking `lizard`, filter the input list to files that exist on disk — PR diffs routinely include deleted or renamed files that are no longer present. Track removed files separately and note them in the Risk Context output as "not found (deleted/renamed)".

```bash
cd "$(git rev-parse --show-toplevel)" && lizard --csv -- "<file1>" "<file2>" ...
```

Place `--csv` before `--` so it is parsed as an option flag, not a filename. Each path must be individually quoted to prevent shell word-splitting. Invoke `lizard` without `shell=True` (or its equivalent in any subprocess API) — never construct this command by bare string interpolation.

The CSV has no header row and one line per function. The columns are:

`NLOC, CCN, tokens, parameters, length, location, file, function, long name, start line, end line`

CCN is the **second** column. Compute per file: `avg_CCN` (average CCN across all its functions) and `max_CCN` (its highest single-function CCN).

Files with no lizard output (unsupported language): set both to null and never flag them, but still show churn.

### Step 3 — Score and threshold

```
score = avg_CCN × churn_count
```

Flag a file as a hotspot only if **both** limits are passed, however many files were given:

- `max_CCN > 15` (lizard's own default warning limit)
- `churn_count ≥ 5` commits in the 90-day window

Don't rank files against each other to decide this: a "top 20%" rule always flags something, even when every file is simple. Use `score` only to order the results.

### Step 4 — Return output

Return two blocks:

#### Block 1: Risk Context (always returned)

```markdown
## Risk Context

| File | Avg CCN | Max CCN | Churn (90d) | Score | Risk |
|------|---------|---------|-------------|-------|------|
| src/services/OrderService.ts | 12.4 | 18 | 34 | 421.6 | 🔥 High |
| src/utils/validation.ts      |  4.1 |  7 |  8 |  32.8 | ✅ Low  |
```

Risk label:
- `🔥 High` — passes both limits in Step 3
- `✅ Low` — everything else

#### Block 2: Hotspot findings (one per flagged file, at most 3)

If more than 3 files are flagged, return findings for the 3 highest scores; the table still marks the rest.

Confidence is always 85 (Warning). A hotspot is a risk to know about, not a defect that must be fixed before merging.

```
HOTSPOT_FINDING:
file: src/services/OrderService.ts
location: src/services/OrderService.ts:42
score: 421.6
top_functions: processOrder (CCN 18, line 42), validateCart (CCN 14, line 98)
issue: This file is a hotspot: processOrder has CCN 18 and the file was changed in 34 commits in the last 90 days. Changes here carry elevated defect risk — consider breaking up processOrder (CCN 18) before extending it further.
confidence: 85
```

The `location:` field is `<file>:<line>` where `<line>` is the start line of the highest-CCN function. This allows the code-review skill to anchor inline PR comments to a specific line.

If `lizard` is not installed or fails to execute:

```
HOTSPOT_SKIPPED
```

Return only this token — no install instructions. The calling skill owns the user-facing error message.

## Error Handling

| Situation | Behavior |
|-----------|----------|
| `lizard` not installed | Return `HOTSPOT_SKIPPED` (bare token only). Do not fail the calling review. |
| File not found | Skip that file, note it in Risk Context as "not found" |
| 0 commits in 90-day window | churn = 0, include in table, no hotspot flag |
| Unsupported file types | Omit from CCN column, still show churn; note count of skipped files |
| No file passes both limits | Return the Risk Context table only, with no findings |
