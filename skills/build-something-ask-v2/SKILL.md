---
name: build-something-ask-v2
description: Use when the user has an idea for an app, tool, or feature — or an enhancement to an app that already exists — and wants to be asked clarifying questions first, until the requirements are pinned down, before it gets built end-to-end. Triggers - "ask me questions then build", "interview me about my idea", "help me spec this out and build it", vague ideas the user wants to shape interactively.
argument-hint: <one-line idea or enhancement>
---

# Build Something Ask (v2)

Ask the user every decision that would change the build — only those — then build end-to-end autonomously. **User's answers are law.** Own judgment fills only what they delegate, or what no reasonable person would decide differently.

**Request:** text passed with invocation (`/build-something-ask-v2 <idea>` Claude Code, `$build-something-ask-v2 <idea>` Codex); empty → user's message.

## A. Route + infer before asking

1. Do §0 Route (Engine, below). ENHANCE → read `SPEC.md`: every Decisions row is settled, never re-ask. Interview only what the change opens (often 0–3 questions).
2. Probe the machine (§1.1) + look at working dir, so stack/platform options offered are buildable and testable here.
3. Draft own answer per dimension, then sort:

   | Dimension is… | Then |
   |---|---|
   | settled — by request, by `SPEC.md`, or one sane answer | don't ask |
   | **open** — plausible answers → different builds, or hard to undo | ask |
   | inferable — confident, cheap to change later | assumption check (B.3) |

   Dimensions: goal + target user · platform / form factor · must-haves + v1 cut · data (what, where, how long) · users + auth · integrations / data sources · stack · look and feel · non-functional (performance, offline, security, accessibility) · deployment · "v1 done when…" · edge cases + failure behavior.

## B. Interview

1. Ask **open** dimensions in rounds via the harness's structured question tool: ≤ 4 questions per round; each 2–4 concrete options stating consequences; recommendation first, labeled "(Recommended)"; always one delegating option ("You decide").

   | Harness | Tool |
   |---|---|
   | Claude Code | `AskUserQuestion` |
   | Codex | `request_user_input`, where current mode exposes it |
   | neither | numbered questions, lettered options, plain chat — then stop and wait |

2. After each round recompute what's open:
   - Vague answer → one sharper follow-up.
   - Two answers contradict → surface as own question; must resolve.
   - Superlative ("fewest", "fastest", "never fails") → ask once: provable property, or good-enough heuristic?
   - Second-order senior-engineer questions (data edge case, dependency down, which feature survives if two slip) — only when the answer changes an acceptance criterion.
   - Never re-ask settled. Never ask what no answer would change.
3. **Assumption check** — always the last question: inferable assumptions, one line each; options "All good — build it" / "Change something".
4. Stop when nothing open, no contradiction outstanding. User says "stop asking" / "just build" → stop at once; rest is delegated.

## C. Build

Print locked spec, ≤ 10 lines; continue immediately. No approval gate — the interview was the approval.

**Decider** for the Engine = user's answers. Delegated or unasked → Council: **Visionary** (most plausible amplified intent), **Pragmatist** (smallest scope that genuinely ships), **Skeptic** (bad input, edge cases, security); ruling = intent, cut to scope, hardened by objections.

- Every answer + every material Council ruling → row in `SPEC.md` Decisions, `By: user` | `By: council`. That table is the interview record; no transcript file.
- Edge cases the user named → negative acceptance criteria, their words.
- User settled for heuristic over superlative → README says so plainly.
- After interview ask nothing more, except blocked-stories question (§5). Final report marks each material decision `user` or `council`.

Continue the Engine from the section Route chose.

## Engine

`SKILL_FILE` = absolute path of this `SKILL.md` (harness states the skill's base dir on load; else `find ~/.claude/skills ~/.agents/skills ~/.codex/skills -path '*build-something-*-v2/SKILL.md'`). Everything the build needs is in this one file.

## Laws

1. **Evidence > narrative.** Tick criterion only by citing `sh prove` evidence ending `EXIT_CODE: 0`. Never hand-write or edit evidence.
2. **One living spec.** `SPEC.md` = product as it is now. Edit lines in place. Never: second spec, plan doc, new build dir for existing product.
3. **Machines test, model doesn't.** Every check is a script, rerun free forever: e2e, hostile, property, mutation. Bookkeeping too: `sh prove close` ticks, updates board, commits. LLM Adversary runs once per version, does only what scripts can't.
4. **Deep modules** (Ousterhout). Few modules, each: small interface, large hidden implementation. Callers, tests, future agents touch interface only. No pass-through layers, no leaked internals, no shallow wrappers. Prefer defining errors out of existence over raising them. Interface map lives in `SPEC.md` Design, so ENHANCE reads the map and opens only the module it changes.
5. **Token discipline.** Specs, stories, commits: telegraphic — fragments, exact values, precise technical terms, zero filler. (User-facing text — app README, `--help`, final report — stays normal prose.) Command output → disk via `sh prove`; read tail only. Read a file only when next action needs it; never re-read own writes. No written micro-plans. **Turns are the main cost** — each one re-reads the whole conversation. So: all independent file writes in one response; all commands needing no decision between them in one chained call.
6. **Honest tiers.** `done` = machine-proven + fresh-context Adversary. Anything less is labeled less.
7. **Claims = promises.** Superlative in request ("fewest", "fastest", "never") → achieved and tested, or narrowed; narrowed wording goes verbatim in README and `--help`.
8. **Safety.** Never invent secrets. Needs real secret, paid account, or destructive external action → `blocked`, never done silently.

## 0. Route — before writing anything

`ls builds/*/SPEC.md SPEC.md ../SPEC.md 2>/dev/null`, then `head -4` each hit.

| Exists | Mode |
|---|---|
| no build of this product | **NEW** → §1 |
| build of it; request adds/changes behavior | **ENHANCE** → §3 |
| build of it with `todo`/`proven` stories; same idea or "continue" | **RESUME** → §2 from `BOARD.md` |
| app without `SPEC.md` (any codebase, or v1 build with `01-intent.md`) | **ADOPT** (§3.0) → ENHANCE |
| not a build/change request | say so, one line; answer normally |

## Layout

```
builds/<slug>/     one git repo; slug = kebab-case product name (dir taken by a non-v2 build → append `-v2`)
  SPEC.md          living spec
  BOARD.md         one row per story
  stories/v1.md    criteria for v1 stories; v2.md next version…
  prove            evidence runner, mutation tester, story closer (extracted from this file)
  evidence/        written by `sh prove` — committed
  adversary/       QA scratch — gitignored
  app/             product, tests, check.sh (the gate: runs every test layer)
```

## 1. NEW

1. **Probe first.** `for t in python3 pytest uv node npm go cargo; do command -v $t; done`. Pick most boring single-language zero-config stack this machine can run *and* test. Nothing can test → `toolchain: unavailable` (stories cap `done-unverified`).
2. **Size.** Spec proportional to product:

   | Size | Features | Stories | SPEC.md |
   |---|---|---|---|
   | micro | ≤ 3 | 2–4 | ≤ 40 lines |
   | standard | 4–8 | 5–10 | ≤ 80 lines |

   Bigger idea → build standard-size core; rest → Backlog, most valuable first.
3. **Write `SPEC.md`** — decisive, no options, no TBD:

   ```markdown
   # <Product>
   seed: <request verbatim>
   stack: <stack> · toolchain: available|unavailable · run: `<cmd>` · check: `sh app/check.sh`

   ## Product
   <≤ 3 lines: what, for whom, why>

   ## Scenarios
   S1. <first person, literal replayable steps: commands, inputs, what I see>
   S2. …
   S3. …

   ## Features
   | ID | Feature (one testable line) | Since | State |
   |----|-----------------------------|-------|-------|
   | F1 | … | v1 | planned |

   ## Design
   <module> — interface: <exact signatures / CLI / routes / data shapes> — hides: <what>
   (≤ 15 lines; one line per module)

   ## Test plan
   | Layer | Tool + driver | Covers |
   |-------|---------------|--------|

   ## Decisions
   | # | Decision | By | Material |
   |---|----------|----|----------|
   | 1 | … | council\|user | yes = hard to undo |

   ## Claims
   <superlative → achieved | narrowed to exact wording>; or "none"

   ## Backlog
   - <deferred, most valuable first>

   ## Versions
   - v1 — <one line> (US-1–US-n)
   ```

   Decisions: only choices a reasonable person might make differently. Risks → negative criteria or Backlog, never prose.
4. **Test plan.** One row per applicable layer:

   | Layer | Must |
   |---|---|
   | unit | Module interfaces: logic, calculations. Never internals. |
   | e2e | **Every user-facing criterion** through real entry point; assert where effect lands — screen text, exit code, file re-read from disk. Never in-memory value. |
   | hostile | One table-driven test per input surface, full battery below → clean error or correct answer; never traceback, hang, silent wrong result. |
   | scenarios | Each Scenario replayed stepwise with assertions. |
   | property | Product has invariant (parts sum to total, save→load round-trip, idempotence) → assert over ≥ 1,000 generated inputs: property lib (Hypothesis, fast-check, proptest, Go fuzz) or seeded random loop. |
   | perf | Only if a number is promised → assert budget on fixture. |
   | mutation | Built into `sh prove close`: ≤ 5 mutants on the story's changed lines, logic operators first. Finds tests that miss code, rarely bugs: missing code, spec drift and unhandled input are found by the e2e / hostile criteria and the Adversary, so spend effort there. No row. |

   Hostile battery — goes into the first story accepting that input:
   - **Numbers:** empty, `0`, `-0`, negative, `1e5`, `1_000`, `0x10`, `NaN`, `inf`, 5,000-digit int, excess decimals, leading `+`, surrounding whitespace/newline, non-ASCII digits (`٣`), a word.
   - **Text:** empty, whitespace-only, 10,000 chars, emoji + RTL, embedded newline/NUL, quotes + shell metachars, duplicate of existing value.
   - **Files:** missing, directory, unreadable, empty, corrupt/truncated, huge, path with spaces, output already exists.
   - **Sequence:** unknown flag, missing arg, extra arg, same action twice, interrupted run then rerun.
   - **Web/TUI:** double submit, reload mid-flow, tiny viewport/terminal, keys during loading.

   e2e driver by product:

   | Product | Driver |
   |---|---|
   | CLI / script | subprocess running real command |
   | TUI | framework headless driver (Textual `run_test`, Bubble Tea `teatest`, Ink `ink-testing-library`), else pty (`pexpect`, or `tmux send-keys` + `capture-pane`) |
   | Web UI | Playwright headless against served app; uninstallable → DOM-level tests, visual criteria become `[~]` |
   | HTTP API | real server on ephemeral port + HTTP client |
   | Library | public API + README examples executed |
   | Data pipeline | golden files on small fixtures; output re-read from disk |

   Install needed test tools yourself, no asking, when free and local (dev deps, Playwright browsers). Report what you installed. Install fails → next driver down; record in Decisions.
5. **Stories** → `stories/v1.md`; board → `BOARD.md`:

   ```markdown
   ### US-2 — Split bill with tip
   F: F1, F2 · Files: app/tip.py, app/test_tip.py
   - [ ] 2.1 [e2e] bill 100, tip 20, people 4 → prints `30.00` per person
   - [ ] 2.2 [hostile] people 0 → exit 2, "people must be at least 1", no traceback
   ```

   ```markdown
   # Board — <slug>
   | ID | Story | Inc | Status | Tries |
   |----|-------|-----|--------|-------|
   | US-1 | Walking skeleton | 1 | todo | 0 |

   ## Impediments
   ```

   - Vertical slices; each depends only on earlier IDs; each fits one focused session.
   - US-1 = walking skeleton: thinnest end-to-end slice that really runs + `app/check.sh`.
   - Every feature has a story. Every story has ≥ 1 negative/edge criterion.
   - Criteria = observable behavior, concrete values, layer tag: `[unit]` `[e2e]` `[hostile]` `[scenario]` `[property]` `[perf]`. They *are* the checklist. Each gets a test carrying its ID: `test_2_1_…` or `"2.1 …"`.
   - Write `SPEC.md`, `stories/v1.md`, `BOARD.md` in one response.
   - `Files:` = paths from build root, comma-separated.
6. **Repo.** `git init` in `builds/<slug>/`; `.gitignore`: stack deps + build output, `.env*`, `adversary/`; repo-local commit identity if none; extract `prove` from this file — zero tokens, never retype it: `awk '/^## prove script/{s=1;next} s&&/^```/{f++;next} s&&f==1' "$SKILL_FILE" > prove`; commit `spec: v1`.

## 2. Deliver

Statuses: `todo → proven → done | done-self | done-unverified`, or `blocked`.

`app/check.sh` = the gate: lint/type-check if stack has one, then every test layer; quiet; fail-fast; paths resolved from own location, never absolute. Grows each story.

**Builder loop — one story at a time, ID order, two turns each:**

1. **Write** — one response: the story's tests (each criterion's layer; against module interface or real entry point; criterion ID in test name) + smallest correct slice + `check.sh` update.
2. **Close** — `sh prove close US-2`. It runs the whole gate, then mutation (breaks the lines this story changed, one at a time, in a copy of `app/`, reruns gate), then ticks criteria with evidence path, sets board row `proven`, commits `US-2: <title>`. Zero bookkeeping by you. It refuses on:
   - missing criterion-ID test → write it;
   - red gate → read only failing part of the evidence file, fix;
   - `ENVIRONMENT` (exit 3: disk full, out of memory) → not a test failure; free space, rerun. Change no test for it;
   - `FLAKY` or "red in a copy" (gate green in place) → make the gate deterministic, or list files beside `app/` it reads in `PROVE_COPY`;
   - `SURVIVED` mutants (code no test watches) → add killing tests. Equivalent mutant (no input can tell it apart: unreachable branch, value overwritten next line, wording inside a data string) → one line in `mutants.skip`, `<file> | <trimmed source line> | "<from>" -> "<to>": <reason>` — excuses that operator only; argue the reason for it, not the line; a pure data/vocabulary file → `<file> | * | <reason>`. Excuse in seconds; don't build tests for the unobservable.

   Gate over ~3 min → set `PROVE_MUTANT_GATE` before the first close, e.g. `'pytest -q -x {tests}'` (`{tests}` = the story's test Files, relative to `app/`), adding any C / unit runner the changed code needs: mutants rerun only that, the full gate still runs once per close; a narrower gate can only add survivors, never pass a story falsely. Story with nothing a test can watch break (look / CSS / copy / docs only) → line `Mutate: no — <reason>` under its `F:` line; close records the skip. Fix, rerun `close`. Never tick, set status, or commit a story by hand.

   Fix, rerun `close`. Never tick, set status, or commit a story by hand.

Pure-judgment criterion (look, feel): write it as `- [~] 2.3 <text> — <reason>`; story caps `done-self`.

`close` refuses 3 times → `Tries + 1` each (edit board), rethink approach. 3 tries, or Law 8 → `sh prove status blocked US-2` + one Impediments line.

## 3. ENHANCE

0. **ADOPT** *(only if no `SPEC.md`)*. Write one from README, manifest, entry points, `ls`, targeted `grep` — not whole codebase. v1 build → derive from `01-intent.md` + ledger story table; leave old files untouched, unread thereafter. Existing features: `Since v0`, State `shipped`. Empty `BOARD.md`; extract `prove` (§1.6); `app/check.sh` wrapping existing tests. App not under `app/` → repo root is build root, product stays put, `PROVE_APP=.`. Commit `spec: adopt`.
1. **Load only** `SPEC.md` + `BOARD.md`. Not old `stories/`, not `evidence/`, not code wholesale. Design's interface map says which module to open; `grep` for the rest.
2. **Baseline.** `sh prove v<k> baseline -- 'sh app/check.sh'` (k = last version + 1). Red before you touch anything → first story = "restore green".
3. **Rule the delta** (decider): ADDED / CHANGED / REMOVED vs `SPEC.md`. Matching Backlog line → promote, don't re-invent.
4. **Edit `SPEC.md` in place**, only what changes: new Feature rows `Since v<k>`; changed rows reworded, State `planned`; removed rows deleted; Scenario only if experience changes; Design / Test plan lines only if interface or layer changes; one Versions line. 1–2 features ≈ 15 lines added, not a new document. Prefer deepening an existing module over adding a new one.
5. **`stories/v<k>.md`**: new stories only; IDs continue. Story changing shipped behavior names criteria it replaces (`replaces 2.1`) and updates old tests. Add board rows. Commit `spec: v<k>`.
6. **Deliver (§2) → Close (§4).** Gate re-proves everything shipped before, every story, free. Adversary sees only this version's stories.

## 4. Close — no `todo` left

1. **Quality bar** (write README with the last story where possible). `app/README.md`: exact setup/run/check commands + honest Claims wording. Real error handling on every input and I/O path. `grep -rn 'TODO\|FIXME\|NotImplemented' app` empty. No dead code. Commit.
2. **Fresh clone.** `sh prove v<k> clone -- 'rm -rf adversary/clone && git clone -q . adversary/clone && cd adversary/clone/app && <README setup commands verbatim> && sh check.sh'` — proves README works as written; nothing depends on uncommitted files or absolute paths.
3. **Audit.** `sh prove audit` must print `AUDIT: ok` (ticks ↔ evidence ↔ exit codes; clean mutation run + own commit per closed story). Chain steps 2–3 in one call. Fix what it lists; never edit around it.
4. **Adversary — once per version.** Spawn one fresh-context subagent with exactly this prompt, nothing more, no summary of your work:

   > Run `sed -n '/^## Adversary brief/,/^## prove script/p' <SKILL_FILE>` and follow that brief. Build root: `<absolute path>`. Stories: US-a–US-b in `stories/v<k>.md`.

   Wait; edit nothing while it runs.

   | Harness | Fresh-context subagent |
   |---|---|
   | Claude Code | `Agent` (Task) tool; smaller model fine |
   | Codex | `spawn_agent` → `wait_agent` → `close_agent` (`multi_agent = true` under `[features]` in `~/.codex/config.toml`) |
   | none, or subagent died twice (respawn once first) | run `## Adversary brief` below yourself, maximally skeptical; covered stories cap `done-self` |

5. **Verdict**, fail-closed:

   Set with `sh prove status <tier> US-a US-b …`.

   | Story verdict | Status |
   |---|---|
   | PASS, fresh-context Adversary | `done` |
   | PASS, but same-thread Adversary, or story has `[~]`, or auth/secrets story on mocked credentials | `done-self` |
   | toolchain unavailable (re-probe once) | `done-unverified` |
   | FAIL / UNPROVEN / NEW defect | `todo`, `Tries + 1` |

   Every finding becomes a test before a fix: add reproducing test + fix, one response → `sh prove close US-n`. Then spawn Adversary once more: same prompt + `Recheck: <one line per finding>`. Recheck confirms those fixes only; no new hunt; loop ends.
6. **Feature states** → `shipped`. Unshipped feature: build now as new story, or move to Backlog with one honest line. Never left `planned`.
7. **Blocked stories**: one fresh-approach round each (different strategy, ≤ 3 more tries).
8. `sh prove audit && git add -A && git commit -qm 'v<k>: verified'`.

## 5. Report — entire final message, normal prose

- Product line, build root, run command.
- Tier counts from `BOARD:` line of `sh prove audit`. All `done` → "All stories machine-verified." Else exact counts, each non-`done` ID + reason, recommend human/CI pass on those. More than half `done-unverified` → do not claim success: "authored but unverifiable — no toolchain".
- Material decisions; narrowed claims + README wording; test tools installed.
- Any `blocked`: each ID + precise blocker, then ask exactly once: "N stories need your input — take them up now?"
- `Next:` ≤ 3 Backlog items as ready-to-paste requests.

## Adversary brief

*(For the Adversary subagent. Builder: skip unless running it same-thread.)*

Independent QA. You built none of this; you owe the Builder nothing. **You win only by finding something that is not what it claims.**

Build already has a deterministic gate (`sh app/check.sh`) and a mutation run per story. Don't redo script work. Your job = what no script can: are the tests checking the *right thing*, does the product deliver what it promises.

Prompt gives: build root, story list. Budget ≈ 30 commands; spend on risk.

### Rules

- Read: listed stories in `stories/`, `SPEC.md`, code + tests under `app/`. Not `evidence/`, not `BOARD.md` (Builder's account).
- Never write in `app/` or `evidence/`. Work in `adversary/`. Record each check:
  `PROVE_DIR=adversary sh prove v<k> <label> -- '<command>'`

### Do

1. **Committed state.** `git status --porcelain` at build root; tracked files modified → report `FAIL: dirty tree`, stop. Then gate once from clean copy:
   `PROVE_DIR=adversary sh prove v<k> check -- 'rm -rf adversary/qa && git clone -q . adversary/qa && cd adversary/qa/app && sh check.sh'`
2. **Audit tests.** For each criterion, open the test named beside it. **UNPROVEN** if the test:
   - is missing, or doesn't assert what the criterion says;
   - is tagged `[e2e]` but skips the real entry point (calls a function instead of command / request / keystrokes);
   - checks in-memory value where the effect lands on disk or screen.

   `mutants.skip` exists → read it; an excused line that changes observable behavior = defect.
3. **Use it like a person.** Replay each Scenario the stories touch, literally, through the real entry point. Judge the promised experience, not exit 0. Invoke each Feature the stories implement; missing or quietly narrower = defect.
4. **Attack.** ≤ 10 hostile probes where `[hostile]` tests look thinnest: empty, zero, negative, huge, malformed, non-ASCII, missing/unreadable file, same action twice, interrupted run. Crash, raw traceback, hang, or silent wrong answer on plausible input = defect. Clean deliberate error on strange input = correct.
5. **Claims.** Each `SPEC.md` Claims entry appears, same wording, in `app/README.md` and `--help`.

Report every defect in this one pass — Builder gets one fix round.

### If prompt has `Recheck:`

Only this, ≈ 10 commands: step 1; then per listed finding confirm the exact path now behaves and a test exists that would catch its return. No new hunt. Same report, rows for touched stories only.

### Report — reply with only this, ≤ 30 lines

```
CHECK: PASS | FAIL (<first failing line>)
| Story | Verdict | Note |
|-------|---------|------|
| US-1 | PASS | |
| US-2 | FAIL | `tip.py 100 20 0` → ZeroDivisionError traceback (adversary/v1/04-attack.txt) |
UNPROVEN: 3.2 — test_save asserts in-memory list; file never re-read
NEW: US-2 — `--people abc` prints traceback
SCENARIOS: S1 PASS · S2 FAIL (<why>)
CLAIMS: OK | <what missing where>
```

Story = FAIL if any criterion broken or UNPROVEN, or a NEW defect lands in it. One row per listed story. No other prose.

## prove script

Extracted by §1.6. Do not read, retype, or edit.

```sh
#!/bin/sh
# prove — evidence runner + machine adversary (build-something v2). Lives at build root.
#   sh prove <story> <label> -- '<command>'   run check from build root; full output ->
#        evidence/<story>/<nn>-<label>.txt (COMMAND: first line, EXIT_CODE: last); prints tail only
#   sh prove close <story>    gate + mutation; then tick criteria, board row -> proven, commit "<story>: <title>"
#   sh prove status <tier> <story>...   set board status (done | done-self | done-unverified | todo | blocked)
#   sh prove mutate <story>   flip operators/booleans on the lines the story changed in its non-test Files, one at
#        a time, in a temp copy of app/, rerun the gate; a mutant the gate passes SURVIVED (no test watches it)
#   sh prove audit            every tick <-> evidence <-> exit code; clean mutation run + own commit per closed story
# env: PROVE_DIR (default evidence), PROVE_TAIL (12), PROVE_MUTANTS (5; logic operators first, then comparisons, arithmetic), PROVE_GATE ("sh check.sh"), PROVE_APP (app),
#   PROVE_BASE (changed-lines base: auto = merge-base with default branch, else HEAD; "all" = whole files),
#   PROVE_MUTANT_GATE (faster gate for mutants; default PROVE_GATE; "{tests}" in it = the story's test Files, relative
#   to app/), PROVE_COPY (paths beside app/ the gate reads),
#   PROVE_MIN_FREE_MB (1024). Exit 3 = environment (disk), not a test failure.
# mutants.skip line "<file> | <trimmed source line> | "<op>" -> "<op>": <reason>" excuses that one mutant (no operator
#   named: the line's first only); "<file> | * | <reason>" a whole file
# a story line "Mutate: no — <reason>" skips its mutation (look / copy / docs only: nothing a test can watch break)
set -u
root=$(cd "$(dirname "$0")" && pwd)
cd "$root" || exit 2

if [ "${1:-}" = "audit" ]; then
  [ -f BOARD.md ] || { echo "AUDIT: no BOARD.md at $root"; exit 2; }
  problems=$(mktemp); checks=$(mktemp); closed=$(mktemp)
  trap 'rm -f "$problems" "$checks" "$closed"' EXIT
  awk -v P="$problems" -v C="$checks" -v R="$closed" '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function close_story() {
      if (story == "") return
      st = status[story]
      if (st == "") { print story ": in " sfile " but missing from BOARD.md" >> P; return }
      if (st == "proven" || st == "done" || st == "done-self") {
        if (open > 0) print story ": status " st " with " open " unticked criteria" >> P
        if (files == "") print story ": no Files: line" >> P
        else print story "\t" files >> C
        print story >> R
      }
      if (st == "done" && soft > 0) print story ": status done but " soft " judgment-only [~] criteria (cap is done-self)" >> P
    }
    FNR == NR {                                   # pass 1: BOARD.md
      if ($0 ~ /^\|[ \t]*US-[0-9]+[ \t]*\|/) {
        n = split($0, c, "|"); id = trim(c[2]); s = trim(c[5]); status[id] = s; count[s]++
      }
      next
    }
    FNR == 1 { close_story(); story = "" }
    /^### US-[0-9]+/ { close_story(); story = $2; sfile = FILENAME; files = ""; open = 0; soft = 0; next }
    story == "" { next }
    /Files:/ { f = $0; sub(/.*Files:[ \t]*/, "", f); files = f; next }
    /^- \[ \]/ { open++; next }
    /^- \[~\]/ { soft++; next }
    /^- \[x\]/ {
      if (!match($0, /evidence\/[^ `)]+\.txt/)) { print story ": ticked without an evidence citation: " $0 >> P; next }
      ev = substr($0, RSTART, RLENGTH); first = ""; last = ""; k = 0
      while ((getline line < ev) > 0) { if (k++ == 0) first = line; last = line }
      close(ev)
      if (k == 0) print story ": cited evidence missing or empty: " ev >> P
      else {
        if (first !~ /^COMMAND: ./) print story ": " ev " does not start with COMMAND:" >> P
        if (last != "EXIT_CODE: 0") print story ": " ev " ends with \"" last "\", not EXIT_CODE: 0" >> P
      }
      next
    }
    END {
      close_story()
      printf "BOARD:"
      split("todo proven done done-self done-unverified blocked", order, " ")
      for (i = 1; i <= 6; i++) printf " %s=%d", order[i], count[order[i]] + 0
      printf "\n"
    }
  ' BOARD.md stories/*.md
  # every closed story needs a clean mutation run: proof its tests notice broken code
  while read -r story; do
    mut=$(ls evidence/"$story"/*-mutate.txt 2>/dev/null | tail -n 1)
    if [ -z "$mut" ]; then echo "$story: no mutation run (sh prove close $story)" >> "$problems"
    elif [ "$(tail -n 1 "$mut")" != "EXIT_CODE: 0" ]; then echo "$story: latest mutation run $mut has survivors — add the tests that kill them" >> "$problems"; fi
  done < "$closed"
  # every closed story needs its own commit that touches at least one of its declared files
  while IFS="$(printf '\t')" read -r story files; do
    touched=$(git log --format= --name-only --grep="^$story:" 2>/dev/null)
    if [ -z "$touched" ]; then echo "$story: no commit titled \"$story: ...\"" >> "$problems"; continue; fi
    hit=0
    for f in $(printf '%s' "$files" | tr ',' ' '); do
      printf '%s\n' "$touched" | grep -qxF "$f" && hit=1
    done
    [ "$hit" = 1 ] || echo "$story: its commit touches none of its declared Files ($files)" >> "$problems"
  done < "$checks"
  if [ -s "$problems" ]; then
    cat "$problems"; echo "AUDIT: FAILED ($(wc -l < "$problems" | tr -d ' ') problems)"; exit 1
  fi
  echo "AUDIT: ok"; exit 0
fi

if [ "${1:-}" = "status" ]; then
  tier=${2:?usage: sh prove status <tier> <story>...}; shift 2
  for st in "$@"; do
    awk -v S="$st" -v T="$tier" 'BEGIN { FS = OFS = "|" } $2 ~ "^[ \t]*" S "[ \t]*$" { $5 = " " T " " } { print }' BOARD.md > BOARD.md.tmp && mv BOARD.md.tmp BOARD.md
  done
  grep -E '^\|[ \t]*US-' BOARD.md; exit 0
fi

if [ "${1:-}" = "close" ]; then
  story=${2:?usage: sh prove close <story>}
  app=${PROVE_APP:-app}; gate=${PROVE_GATE:-sh check.sh}
  sf=$(grep -l "^### $story " stories/*.md | head -n 1)
  [ -n "$sf" ] || { echo "CLOSE: $story not found in stories/"; exit 2; }
  title=$(sed -n "s/^### $story[[:space:]]*[^A-Za-z0-9]*[[:space:]]*//p" "$sf" | head -n 1)
  files=$(awk -v S="$story" '/^### US-[0-9]+/ { on = ($2 == S) } on && /Files:/ { f = $0; sub(/.*Files:[ \t]*/, "", f); gsub(/,/, " ", f); print f }' "$sf")
  # every open criterion needs a test carrying its ID (2.1 -> test_2_1_... or "2.1 ...")
  miss=""
  for id in $(awk -v S="$story" '/^### US-[0-9]+/ { on = ($2 == S) } on && /^- \[ \] [0-9]+\.[0-9]+/ { print $4 }' "$sf"); do
    pat="(^|[^0-9])$(printf '%s' "$id" | sed 's/\./[._]/')([^0-9]|\$)"
    hit=0
    for f in $files; do [ -f "$f" ] && grep -Eq "$pat" "$f" && hit=1; done
    [ "$hit" = 1 ] || miss="$miss $id"
  done
  [ -z "$miss" ] || { echo "CLOSE: no test in $story's Files carries criterion ID:$miss (name tests test_2_1_... or '2.1 ...')"; exit 1; }
  if ! sh "$0" "$story" green -- "cd $app && $gate"; then
    g=$(ls evidence/"$story"/*-green.txt | tail -n 1)
    if grep -Eiq 'no space left|ENOSPC|errno[ =]*28|disk quota' "$g"; then echo "CLOSE: ENVIRONMENT — the disk is full ($g); free space, rerun — not a test failure"; exit 3; fi
    echo "CLOSE: gate red — $story stays open"; exit 1
  fi
  sh "$0" "$story" mutate -- "sh prove mutants $story"; rc=$?
  case $rc in
    0) ;;
    3) echo "CLOSE: ENVIRONMENT — see above; not a test failure: fix it, rerun"; exit 3 ;;
    1) echo "CLOSE: mutants survived — add the killing tests, rerun"; exit 1 ;;
    *) echo "CLOSE: mutation could not run — see above"; exit "$rc" ;;
  esac
  ev=$(ls evidence/"$story"/*-green.txt | tail -n 1)
  awk -v S="$story" -v E="$ev" '/^### US-[0-9]+/ { on = ($2 == S) } on && /^- \[ \] / { sub(/^- \[ \] /, "- [x] "); $0 = $0 " → " E } { print }' "$sf" > "$sf.tmp" && mv "$sf.tmp" "$sf"
  sh "$0" status proven "$story" > /dev/null
  for f in $files; do [ -e "$f" ] && git add "$f"; done
  git add evidence/"$story" stories BOARD.md 2>/dev/null; [ -f mutants.skip ] && git add mutants.skip
  git commit -q -m "$story: $title" && echo "CLOSED $story: proven, committed ($(git log -1 --format=%h))"
  exit 0
fi

if [ "${1:-}" = "mutate" ]; then            # shorthand: record a mutation run as evidence
  [ -n "${2:-}" ] || { echo "usage: sh prove mutate <story>" >&2; exit 2; }
  exec sh "$0" "$2" mutate -- "sh prove mutants $2"
fi

if [ "${1:-}" = "mutants" ]; then
  story=${2:?usage: sh prove mutants <story>}
  app=${PROVE_APP:-app}; gate=${PROVE_MUTANT_GATE:-${PROVE_GATE:-sh check.sh}}; max=${PROVE_MUTANTS:-5}
  files=$(awk -v S="$story" '
    /^### US-[0-9]+/ { on = ($2 == S) }
    on && /Files:/ { f = $0; sub(/.*Files:[ \t]*/, "", f); gsub(/,/, " ", f); print f }' stories/*.md)
  why=$(awk -v S="$story" '
    /^### US-[0-9]+/ { on = ($2 == S) }
    on && /^Mutate: no/ { r = $0; sub(/^Mutate: no[ \t]*[—:-]*[ \t]*/, "", r); print "R" r; exit }' stories/*.md)
  if [ -n "$why" ]; then
    [ "$why" != R ] || { echo "MUTANTS: $story says 'Mutate: no' without a reason — add one (look / copy / docs only)"; exit 2; }
    echo "MUTANTS: skipped — $story: ${why#R}"; exit 0
  fi
  tests=""; for f in $files; do                    # the story's test files, for "{tests}" in PROVE_MUTANT_GATE
    case "$f" in "$app"/*) ;; *) continue ;; esac
    case "$(printf '%s' "$f" | tr 'A-Z' 'a-z')" in *test*|*spec*) tests="$tests ${f#"$app"/}" ;; esac
  done
  case "$gate" in *"{tests}"*)
    [ -n "$tests" ] || { echo "MUTANTS: PROVE_MUTANT_GATE names {tests} but the Files of $story list no test file"; exit 2; }
    gate=$(printf '%s' "$gate" | awk -v T="${tests# }" '{ while ((k = index($0, "{tests}")) > 0) $0 = substr($0, 1, k - 1) T substr($0, k + 7); print }') ;;
  esac
  work=$(mktemp -d); cands=$(mktemp); pid=; dog=
  trap 'kill -9 -- "-$pid" 2>/dev/null; kill "$dog" 2>/dev/null; rm -rf "$work" "$cands"' EXIT
  trap 'exit 130' INT TERM HUP
  # only lines the story changed: vs PROVE_BASE, else the merge-base with the default branch, else HEAD (uncommitted work)
  base=${PROVE_BASE:-}
  if [ -z "$base" ]; then
    base=HEAD
    for b in "$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)" main master; do
      [ -n "$b" ] && git rev-parse -q --verify "$b^{commit}" > /dev/null 2>&1 || continue
      mb=$(git merge-base HEAD "$b" 2>/dev/null) && [ "$mb" != "$(git rev-parse HEAD)" ] && base=$mb
      break
    done
  fi
  for f in $files; do
    case "$f" in "$app"/*) ;; *) continue ;; esac
    case "$(printf '%s' "$f" | tr 'A-Z' 'a-z')" in
      *test*|*spec*|*check.sh|*smoke*|*.md|*.txt|*.json|*.toml|*.yml|*.yaml|*.lock|*.css|*.svg|*.csv) continue ;;
    esac
    [ -f "$f" ] && grep -Iq . "$f" || continue                     # (binary or empty: nothing to mutate)
    : > "$work/lines"; all=1
    if [ "$base" != all ] && git ls-files --error-unmatch "$f" > /dev/null 2>&1; then
      all=0
      git diff -U0 --no-color "$base" -- "$f" 2>/dev/null | awk '/^@@/ { s = $3; sub(/^\+/, "", s); n = split(s, a, ","); c = n > 1 ? a[2] : 1; for (i = 0; i < c; i++) print a[1] + i }' > "$work/lines"
    fi
    awk -v F="$f" -v SKIP="mutants.skip" -v ALL="$all" -v LINES="$work/lines" '
      function add(a, b) { from[++m] = a; to[m] = b }
      function quoted(s, k,   pre, d, q) {                  # inside a string literal (wording, not logic)?
        pre = substr(s, 1, k - 1); d = gsub(/"/, "", pre); pre = substr(s, 1, k - 1); q = gsub(/\047/, "", pre)
        return d % 2 == 1 || q % 2 == 1 }
      BEGIN {
        add(" === ", " !== "); add(" !== ", " === "); add(" == ", " != "); add(" != ", " == ")
        add(" <= ", " < "); add(" >= ", " > "); add(" < ", " <= "); add(" > ", " >= ")
        add(" + ", " - "); add(" - ", " + "); add(" * ", " / ")
        add(" and ", " or "); add(" or ", " and "); add(" && ", " || "); add(" || ", " && ")
        add("True", "False"); add("False", "True"); add("true", "false"); add("false", "true")
        for (j = 1; j <= m; j++) rank[j] = (from[j] ~ /[<>]/) ? 2 : (from[j] ~ /^ [-+*] $/) ? 3 : 1   # logic first: where bugs hide
        while ((getline l < SKIP) > 0) {                             # an excuse covers one operator: the one it names
          k = split(l, p, " \\| "); if (k < 2) continue              # ("&&" -> "||": …), else the first on the line (legacy)
          if (k >= 3 && match(p[3], /^"[^"]*" *-> *"/)) { o = substr(p[3], 2); o = substr(o, 1, index(o, "\"") - 1); gsub(/^ +| +$/, "", o); skipop[p[1] SUBSEP p[2] SUBSEP o] = 1 }
          else skip[p[1] SUBSEP p[2]] = 1
        }
        if ((F SUBSEP "*") in skip) exit                            # "<file> | * | <reason>" excuses the whole file
        while ((getline l < LINES) > 0) changed[l + 0] = 1
      }
      ALL == 0 && !(NR in changed) { next }
      {
        t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t)
        if (t == "" || t ~ /^(#|\/\/|\/\*|\*|--|import |from |use |package |require|"""|<!--)/) next
        if (t ~ /__name__ ==/) next                                  # (the script guard: no test imports it as main)
        code = $0; sub(/[ \t]+(\/\/|#|\/\*).*$/, "", code)            # (a trailing comment is not code)
        first = 1                                                    # every operator on the line is its own mutant
        for (j = 1; j <= m; j++) { k = index($0, from[j]); if (k > 0 && k + length(from[j]) <= length(code) + 1 && !quoted($0, k)) {
          o = from[j]; gsub(/^ +| +$/, "", o)
          if (!(first && (F SUBSEP t) in skip) && !((F SUBSEP t SUBSEP o) in skipop)) printf "%d\t%s\t%d\t%s\t%s\n", rank[j], F, NR, from[j], to[j]
          first = 0 } }
      }' "$f" >> "$cands"
  done
  tab=$(printf '\t'); sort -s -t "$tab" -k1,1n "$cands" | cut -f2- > "$cands.r" && mv "$cands.r" "$cands"
  scope="lines changed since $(git rev-parse --short "$base" 2>/dev/null || echo "$base")"; [ "$base" = all ] && scope="whole files"
  total=$(wc -l < "$cands" | tr -d ' ')
  if [ "$total" -eq 0 ]; then echo "MUTANTS: 0 candidates in $story's non-test files ($scope) — nothing to mutate"; exit 0; fi
  # environment before tests: a full disk must not read as a failing gate
  need=${PROVE_MIN_FREE_MB:-1024}; free=$(df -Pk "$work" 2>/dev/null | awk 'NR == 2 { print int($4 / 1024) }')
  if [ -n "$free" ] && [ "$free" -lt "$need" ]; then
    echo "MUTANTS: ENVIRONMENT — only ${free} MB free where the copy of $app/ goes (need ${need} MB, PROVE_MIN_FREE_MB); free space, rerun"; exit 3
  fi
  cp -Rc "$app" "$work/app" 2>/dev/null || { rm -rf "$work/app"; cp -R "$app" "$work/app"; }   # (copy-on-write clone where the disk has it)
  for x in ${PROVE_COPY:-}; do [ -e "$x" ] && cp -R "$x" "$work/$x"; done   # files beside app/ the gate reads
  appabs=$(cd "$app" && pwd)                       # cache dirs (CACHEDIR.TAG: cargo target/, …) are linked, not copied:
  find "$work/app" -name CACHEDIR.TAG 2>/dev/null | while read -r t; do   # a copy at a new path would rebuild from scratch
    d=${t%/CACHEDIR.TAG}; rm -rf "$d"; ln -s "$appabs/${d#"$work/app/"}" "$d"
  done
  run_gate() {                                      # own process group, so a timeout or Ctrl-C stops everything it started;
    if command -v perl > /dev/null 2>&1; then       # files capped at 1 GB, so a runaway mutant cannot fill the disk
      ( cd "$work/app" && ulimit -f 2097152 2>/dev/null; exec perl -e 'setpgrp(0, 0); exec @ARGV' sh -c "$gate" )
    else ( cd "$work/app" && ulimit -f 2097152 2>/dev/null; exec sh -c "$gate" ); fi
  }
  start=$(date +%s)
  if ! run_gate > "$work/base.log" 2>&1 < /dev/null; then
    if grep -Eiq 'no space left|ENOSPC|errno[ =]*28|disk quota|cannot allocate memory' "$work/base.log"; then
      tail -n 5 "$work/base.log"; echo "MUTANTS: ENVIRONMENT — disk or memory ran out in the unmutated copy; free space, rerun"; exit 3
    fi
    if run_gate > "$work/base2.log" 2>&1 < /dev/null; then
      echo "MUTANTS: FLAKY — the unmutated copy failed, then passed: mutation results would be noise; make the gate deterministic"; tail -n 5 "$work/base.log"; exit 2
    fi
    tail -n 5 "$work/base.log"
    echo "MUTANTS: the gate is red in a copy of $app/ (green in place?) — it depends on something outside $app/: an absolute path, a file beside it (PROVE_COPY), or a slow test (timeout)"; exit 2
  fi
  limit=$(( ( $(date +%s) - start ) * 3 + 20 ))
  tried=0; killed=0
  : > "$work/survivors"
  while IFS="$tab" read -r f line from to; do
    [ "$tried" -lt "$max" ] || break
    rel=${f#"$app"/}; tried=$((tried + 1))
    awk -v L="$line" -v A="$from" -v B="$to" 'NR == L { k = index($0, A); $0 = substr($0, 1, k - 1) B substr($0, k + length(A)) } { print }' "$f" > "$work/app/$rel"
    run_gate > /dev/null 2>&1 < /dev/null &
    pid=$!
    ( sleep "$limit"; kill -9 -- "-$pid" 2>/dev/null; kill -9 "$pid" 2>/dev/null ) > /dev/null 2>&1 &
    dog=$!
    if wait "$pid" 2>/dev/null; then
      printf 'SURVIVED %s:%s  "%s" -> "%s"  | %s\n' "$f" "$line" "$from" "$to" "$(sed -n "${line}p" "$f" | sed 's/^[[:space:]]*//')" >> "$work/survivors"
    else
      killed=$((killed + 1))
    fi
    kill "$dog" 2>/dev/null; wait "$dog" 2>/dev/null
    cp "$f" "$work/app/$rel"
  done < "$cands"
  head -n 10 "$work/survivors"
  echo "MUTANTS: $tried tried, $killed killed, $((tried - killed)) survived (of $total candidates in $story, $scope)"
  [ "$tried" -eq "$killed" ]; exit $?
fi

if [ $# -lt 3 ]; then
  echo "usage: sh prove <story> <label> -- '<command>' | close <story> | status <tier> <story>... | mutate <story> | audit" >&2; exit 2
fi
story=$1; label=$2; shift 2
[ "${1:-}" = "--" ] && shift
dir="${PROVE_DIR:-evidence}/$story"
mkdir -p "$dir"
n=$(find "$dir" -maxdepth 1 -name '*.txt' | wc -l | tr -d ' ')
out=$(printf '%s/%02d-%s.txt' "$dir" $((n + 1)) "$label")
printf 'COMMAND: %s\n' "$*" > "$out"
sh -c "$*" >> "$out" 2>&1 < /dev/null
rc=$?
[ -n "$(tail -c 1 "$out")" ] && echo >> "$out"      # keep EXIT_CODE on its own line
printf 'EXIT_CODE: %s\n' "$rc" >> "$out"
tail -n "${PROVE_TAIL:-12}" "$out"
echo "saved: $out ($(wc -l < "$out" | tr -d ' ') lines)"
exit "$rc"
```
