#!/usr/bin/env bash
#
# check-skill-ops-sync.sh
#
# CI contract: when a skill's SKILL.md has an operations table (a table whose
# first column is `Type`: Read / Write / Destructive / ...), its section in
# docs/skills.md must declare the same set of operation Types. docs/skills.md
# words and merges rows more briefly, so rows are not compared one for one; what
# drifts in practice is a whole class of operation (typically Destructive or
# Interactive) added to SKILL.md and never mentioned in the docs.
#
# Skills with no such table in SKILL.md are skipped.
#
# The docs section is located through the Source-link convention: it starts at
# the line `**Source:** [`skills/<name>/SKILL.md`](...)` and ends at the next
# `## ` heading. A missing section is check-skill-docs.sh's job to report.
#
# Exit 0 if no skill has drifted; exit 1 describing each drift otherwise.
# Uses only POSIX tools (awk) so it runs on stock macOS.

set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$SCRIPT_DIR/../.." && pwd)
readonly SKILLS_DIR="$REPO_ROOT/skills"
readonly DOCS_FILE="$REPO_ROOT/docs/skills.md"

if [ ! -d "$SKILLS_DIR" ]; then
  echo "::error::skills/ directory not found at $SKILLS_DIR"
  exit 1
fi
if [ ! -f "$DOCS_FILE" ]; then
  echo "::error::docs/skills.md not found at $DOCS_FILE"
  exit 1
fi

# Read a document on stdin; print the sorted, de-duplicated Type column (first
# cell, markup stripped, lower-cased) of its first `| Type | ... |` table.
operation_types() {
  awk '
    !in_table && /^\| *Type *\|/ { in_table = 1; next }  # header row
    in_table && /^\|[-| :]+\|$/ { next }                 # separator row
    in_table && /^\|/ {
      cell = $0
      sub(/^\| */, "", cell); sub(/ *\|.*$/, "", cell)
      gsub(/[*`]/, "", cell)
      print tolower(cell)
      next
    }
    in_table { exit }                                      # first table only
  ' | sort -u
}

# Print the section of docs/skills.md that carries the Source link for $1.
docs_section() {
  awk -v src="**Source:** [\`$1\`](../$1)" '
    /^## /          { if (found) exit }
    index($0, src)  { found = 1 }
    found           { print }
  ' "$DOCS_FILE"
}

drift=()
checked=0
while IFS= read -r skill_file; do
  [ -z "$skill_file" ] && continue
  rel_path="skills/${skill_file#"$SKILLS_DIR"/}"
  skill_types=$(operation_types < "$skill_file")
  [ -z "$skill_types" ] && continue

  section=$(docs_section "$rel_path")
  [ -z "$section" ] && continue

  checked=$((checked + 1))
  docs_types=$(printf '%s\n' "$section" | operation_types)
  if [ "$skill_types" != "$docs_types" ]; then
    skill_list=$(printf '%s' "$skill_types" | paste -sd, -)
    docs_list=$(printf '%s' "$docs_types" | paste -sd, -)
    drift+=("$rel_path: SKILL.md declares [$skill_list], docs/skills.md declares [${docs_list:-none}]")
  fi
done < <(find "$SKILLS_DIR" -mindepth 2 -maxdepth 2 -path "*/SKILL.md" -type f | sort)

if [ ${#drift[@]} -gt 0 ]; then
  echo "::error title=Skill operations table drift::${#drift[@]} skill(s) have an Operations table that disagrees with docs/skills.md."
  {
    echo ""
    for d in "${drift[@]}"; do
      echo "  - $d"
    done
    echo ""
    echo "Fix: add or remove the rows so the Operations table in the docs/skills.md"
    echo "section declares the same operation Types as the SKILL.md table."
  } >&2
  exit 1
fi

echo "✓ Operations tables of $checked skill(s) match docs/skills.md"
