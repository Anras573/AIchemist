# Onboarding Templates

Used by the `onboarding` skill. Fill in what is known and leave out lines that do not apply. Dates are `YYYY-MM-DD`.

All notes except `Plan.md` are lists that only grow at the end, so an entry can always be appended.

## Hub Notes

| Note | Starts with |
|------|-------------|
| `Plan.md` | The plan below |
| `People.md` | `# People` |
| `Glossary.md` | `# Glossary` |
| `Questions.md` | `# Questions`, and the first questions for the manager |
| `First Impressions.md` | `# First Impressions` |
| `Reviews.md` | `# Reviews` |
| `Repos/<repo>.md` | Created by the first saved tour |

## Plan

Adjust the items to the role and to what the user calls success. Fewer, concrete items beat a full list.

```markdown
---
start-date: 2027-01-04
role: <role>
---

# Onboarding Plan

**Success after 90 days:** <in the user's words, or "To be agreed with my manager">

## Before writing code

- [ ] Ask which AI tools and plugins may be used on company code
- [ ] Ask where work notes may be stored

## Days 1-30: Learn

- [ ] Get access to everything needed, and note what was hard to get
- [ ] Agree with my manager on what success looks like
- [ ] Build, test and run the main repository locally
- [ ] Take one small change all the way to production
- [ ] Meet everyone in the team, and the closest people outside it
- [ ] Follow one request through the system, end to end

## Days 31-60: Contribute

- [ ] Own a piece of work from start to finish
- [ ] Be a useful reviewer in one area
- [ ] Learn how incidents and support work
- [ ] Go through my first impressions and find the reasons behind them

## Days 61-90: Improve

- [ ] Propose one improvement, based on what I now know
- [ ] Improve the docs where I got stuck
- [ ] Review the first 90 days with my manager
```

For a lead or staff role, add these to the matching phases:

| Phase | Item |
|-------|------|
| Days 1-30 | One-to-one with each team member: what works, what gets in the way, what should not change |
| Days 1-30 | Learn who decides what, and where decisions are written down |
| Days 31-60 | Map the biggest technical risks, and check the list with the team |
| Days 61-90 | Agree on a technical direction for the next two quarters with the team and stakeholders |

## Entries

One example each for a person, a term, a question, an answer and a first impression:

```markdown
- **Mette Hansen** (Product Manager, Checkout): ask about pricing rules and release planning _(2027-01-05)_
- **OMS**: Order Management System, owns everything after payment _(2027-01-06)_
- [ ] 2027-01-06: Why do orders have two IDs? (ask: Mette)
- Answered 2027-01-12: Why do orders have two IDs? The old system is still the source for returns. (from: Mette)
- 2027-01-07: The test suite takes 40 minutes, and people push without running it
```

Repeat the question's own words in an answer entry, so that a review can match them.

## Review

```markdown
## Week 3 (2027-01-22)

- **Learned:** <one or two lines>
- **Still open:** <number> questions, the most important being <question> (ask: <name>)
- **Plan:** <done, due, slipping>
- **Next week:** <up to three things>
```

## Repo Tour

```markdown
# <repo>

_Toured <date> at commit <short hash>. <Limits, such as a shallow clone or a scope within a monorepo.>_

**In short:** <what it does, for whom, and the main technologies, in two or three sentences>

## Run it

| Step | Command | Source | Status |
|------|---------|--------|--------|
| Install | `<command>` | `<file:line>` | not run / works / fails: <reason> |
| Build | | | |
| Test | | | |
| Start | | | |

**Needs:** <runtimes, services, access, names of environment variables>

## Main parts

| Part | Responsible for | Start reading at |
|------|-----------------|------------------|
| `<folder>` | <one line> | `<file:line>` |

## One request, end to end

<What the request is.>

1. `<file:line>`: <what happens>
2. ...

**Pattern to copy:** <how a similar feature is usually built, and where its tests live>

## Where to be careful

<Hotspots, with score and why they matter. Areas without tests.>

## Who to ask

| Area | Listed as owner, or recently worked on it |
|------|-------------------------------------------|

## Not explained by the docs

- <gap, or place where docs and CI disagree>

## Questions worth asking

- <question> (ask: <name, if known>)

## A good first change

<One small, safe change that exercises build, test and review.>
```
