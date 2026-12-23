# build-something v2

Free, open-source hobby project. No affiliation.

Same promise as v1 — nothing is `done` until it is proven — with the proving moved
from the model to scripts, and one spec that grows with the app instead of being
rewritten for every enhancement.

Works in **Claude Code** and **OpenAI Codex**, and in any agent that loads
`SKILL.md` skills. Each skill is still **one file**.

v1 lives in its own repository, [build-something](https://github.com/cindulasai/build-something),
and is not changed by this one. The v2 skills have their own names
(`build-something-fast-v2`, `build-something-ask-v2`), so both versions can be
installed side by side and compared.

## What changed from v1

| | v1 | v2 |
|---|---|---|
| Spec files per build | 5 (`00-seed` … `04-ledger`) | 2 living files (`SPEC.md`, `BOARD.md`) + one small `stories/v<k>.md` per version |
| Enhancing an existing build | new build folder, app copied, every spec rewritten | same folder; `SPEC.md` edited in place, new stories only |
| Test plan | implied by each story | explicit table in `SPEC.md`: unit, end-to-end, hostile-input, scenario, property, performance |
| "Are the tests real?" | Adversary subagent re-runs every story | mutation testing, built in, no model tokens |
| Ticking, board updates, commits | written by the model | one command: `sh prove close US-n` |
| Adversary subagent | once per story, plus re-checks | once per version, plus one narrow recheck |
| Existing apps not built by the skill | not handled | adopted: a `SPEC.md` is written from what exists, then enhanced |
| Design guidance | none | deep modules (Ousterhout): few modules, small interfaces, an interface map in `SPEC.md` |
| Harness | Claude Code | Claude Code, Codex, and a plain-chat fallback |

### The machine adversary

Each skill embeds a POSIX shell script, `prove`, which the build extracts with
one `awk` command — the model never retypes it. It needs nothing installed.

- `sh prove <story> <label> -- '<command>'` runs a check and records the command,
  full output and exit code under `evidence/`. Only the tail reaches the model.
- `sh prove close <story>` runs the whole test gate, then **mutation testing**:
  it flips operators and booleans in the story's code one line at a time and
  re-runs the gate. A change the tests miss is reported as `SURVIVED`, and the
  story stays open until a test catches it. On success it ticks the criteria
  with their evidence, sets the board row, and commits the story.
- `sh prove audit` checks every tick against its evidence file and exit code,
  and every closed story against its mutation run and its own commit.

The LLM Adversary still exists and still gates `done`. It now does only what a
script cannot: checks that each test asserts the right thing, uses the product
like a person, and makes a handful of hostile probes. It reports everything in
one pass, and the follow-up is a recheck of those findings only.

## What changed in v2.1

Lessons from a long real build (firmware plus a web app, 50+ stories, mutation
on every close), where most wall-clock time went to `prove close`:

- **Mutation tests only the lines a story changed** — against the merge-base
  with the default branch, or against `HEAD` for uncommitted work. Old, already
  proven code is no longer re-mutated by every story that touches its file.
  `PROVE_BASE=all` brings back whole-file mutation.
- **Environment problems are named, not reported as red tests.** A full disk
  (checked before copying `app/`, and recognised in the logs) exits `3` with
  `ENVIRONMENT`; a gate that fails and then passes on unmutated code is
  `FLAKY`; a gate that is green in place but red in the copy is told it reads
  something outside `app/` (list it in `PROVE_COPY`).
- **Faster mutant runs:** `PROVE_MUTANT_GATE` reruns a narrower gate per
  mutant (it can only add survivors, never pass a story falsely); `app/` is
  copied as a copy-on-write clone where the disk supports it; build caches
  marked with `CACHEDIR.TAG` (such as Rust's `target/`) are linked instead of
  copied and rebuilt.
- **Safer mutant runs:** each gate runs in its own process group, so a timeout
  or Ctrl-C stops everything it started; files a mutant writes are capped at
  1 GB, so an infinite loop cannot fill the disk.
- **Less ceremony:** binary files in a story are skipped, `<file> | * | <reason>`
  excuses a whole data file, and the skill says plainly when an equivalent
  mutant should just be excused instead of tested.
- **Portability:** the story-title parser no longer depends on GNU `sed`.

- **Comments are not code:** an operator inside a trailing comment (`# a + b`, `// …`, `/* … */`) is never mutated.

`sh test.sh` covers each of these (44 checks).

## Measured

One run per arm on Claude Sonnet 5.5, same two requests: build a CLI tip
calculator, then add a `--round-up` flag to it. Each request ran in a fresh
headless session.

| | v1 | v2 |
|---|---|---|
| New build — cost | $0.68 | $0.53 |
| New build — output tokens | 30,829 | 21,607 |
| New build — tokens processed (input + cache + output) | 940,000 | 746,000 |
| Enhancement — cost | $0.62 | $0.34 |
| Enhancement — output tokens | 26,114 | 9,510 |
| Enhancement — tokens processed | 1,124,000 | 536,000 |
| Enhancement lands in | a second build folder | the same build |
| Tests in the final app | 29 + a smoke script | 94 |
| Stories machine-verified | all | all, audit `ok` |

Roughly 20% cheaper on a new build and 45–50% cheaper on an enhancement, with
about three times the tests. These are single runs on one tiny app, so treat
them as a direction, not a benchmark.

Most of what remains is the harness re-reading the conversation on every step
(about 650,000 of the 746,000 tokens in the v2 build). A skill cannot remove
that; it can only take fewer steps, which is what `prove close` is for.

## Install

```bash
git clone https://github.com/cindulasai/build-something-v2.git
```

**Claude Code**

```bash
mkdir -p ~/.claude/skills
cp -r build-something-v2/skills/build-something-fast-v2 ~/.claude/skills/
cp -r build-something-v2/skills/build-something-ask-v2  ~/.claude/skills/
```

Run `/build-something-fast-v2 <idea>` or `/build-something-ask-v2 <idea>`.

**OpenAI Codex**

```bash
mkdir -p ~/.agents/skills
cp -r build-something-v2/skills/build-something-fast-v2 ~/.agents/skills/
cp -r build-something-v2/skills/build-something-ask-v2  ~/.agents/skills/
```

Mention `$build-something-fast-v2 <idea>` or `$build-something-ask-v2 <idea>`. For a
separate Adversary agent, set `multi_agent = true` under `[features]` in
`~/.codex/config.toml`. Without subagents the Adversary runs in the same
thread and stories are labeled `done-self`, never `done`.

## Use

```text
/build-something-fast-v2 build a CLI tip calculator that splits a bill among N people
/build-something-fast-v2 add a --round-up flag to the tip calculator
/build-something-ask-v2  make a tiny web dashboard that charts any CSV I drop into it
```

The second line is an enhancement: the skill finds the existing build, edits its
`SPEC.md`, adds one story file, and re-runs every earlier test on the way.

A build looks like this:

```
builds/<slug>/
  SPEC.md        the product as it is now
  BOARD.md       one row per story
  stories/v1.md  acceptance criteria, one file per version
  prove          evidence runner, mutation tester, story closer
  evidence/      proof of every check — committed
  app/           the product, its tests, and check.sh (runs every test layer)
```

## Limits

- Tested on Claude Code with Sonnet 5.5 and Haiku 5.5. The Codex path is written
  to the documented tool names but has not been run there yet.
- `prove` is a POSIX shell script. On Windows it needs Git Bash or WSL.
- Mutation testing is line-level, limited to the lines a story changed, and
  samples up to 12 changes per story (`PROVE_MUTANTS`). It shows that tests
  notice broken code, not that they cover every behavior. Code a story did not
  touch was proven by the story that wrote it.
- The skill proves behavior, not taste: look and feel are `[~]` criteria and
  cap a story at `done-self`.
- The measurements are one tiny CLI app. Web and TUI builds follow the same
  rules but were not measured.

## Maintaining

Everything from `## Engine` to the end of the file must be identical in both
`SKILL.md` files. `sh test.sh` checks that, and exercises the embedded
`prove` script.

## What changed in v2.3

- **One mutant per operator.** Every operator on a line is its own mutation candidate (before, only the first one found was tried).
- **An excuse names its operator.** A `mutants.skip` line reads `<file> | <line> | "&&" -> "||": <reason>` and excuses that mutant only. An older excuse that names no operator still covers just the line's first operator, the one it was written for. Why: in a real build, a line excused for one harmless change hid a different change on the same line that silenced every held note. An independent reviewer found it, not the tests.

## What changed in v2.2

Measured on that same build (99 story closes): mutation took 60–90% of each
close, 267 survivors were excused as equivalent, and survivors led to new
tests but almost never to a product fix. The real defects (missing code, spec
drift, unhandled input) came from the hostile criteria and the Adversary,
which mutation cannot see: it only edits code that exists. So mutation stays,
smaller:

- **At most 5 mutants per story** (was 12), logic operators (`==`, `&&`,
  `or`, booleans) first, then comparisons, then arithmetic. `PROVE_MUTANTS`
  still raises it.
- **`{tests}` in `PROVE_MUTANT_GATE`** expands to the story's test files, so a
  slow project can rerun only those per mutant (e.g.
  `PROVE_MUTANT_GATE='pytest -q -x {tests}'`); the full gate still runs once
  per close.
- **`Mutate: no — <reason>`** under a story's `F:` line skips mutation for a
  story with nothing a test can watch break (look, CSS, copy, docs); the skip
  and its reason are recorded as evidence.
- `if __name__ == "__main__":` guards and operators inside string literals
  (wording such as "volume and pan") are no longer mutated.
