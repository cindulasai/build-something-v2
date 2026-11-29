#!/bin/sh
# Maintainer check for v2: the shared engine is identical in both skills, and the embedded `prove` behaves.
# Run: sh test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
fast="$here/skills/build-something-fast-v2"; ask="$here/skills/build-something-ask-v2"
fail=0
ok()  { echo "ok   - $1"; }
bad() { echo "FAIL - $1"; fail=1; }
check() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else bad "$1"; fi; }

# everything from "## Engine" to end of file must be byte-identical in both skills
tailof() { sed -n '/^## Engine/,$p' "$1/SKILL.md"; }
tailof "$fast" > "${TMPDIR:-/tmp}/bs-fast.$$"; tailof "$ask" > "${TMPDIR:-/tmp}/bs-ask.$$"
check "shared engine identical in both skills" "[ -s '${TMPDIR:-/tmp}/bs-fast.$$' ] && cmp -s '${TMPDIR:-/tmp}/bs-fast.$$' '${TMPDIR:-/tmp}/bs-ask.$$'"
rm -f "${TMPDIR:-/tmp}/bs-fast.$$" "${TMPDIR:-/tmp}/bs-ask.$$"
check "each skill is a single file" "[ \"\$(ls '$fast' '$ask' | grep -c SKILL.md)\" = 2 ] && [ \"\$(ls '$fast' | wc -l | tr -d ' ')\" = 1 ]"
check "adversary brief extractable" "sed -n '/^## Adversary brief/,/^## prove script/p' '$fast/SKILL.md' | grep -q 'Report every defect'"

t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cd "$t" && git init -q . && git config user.email t@example.invalid && git config user.name t
awk '/^## prove script/{s=1;next} s&&/^```/{f++;next} s&&f==1' "$fast/SKILL.md" > prove
check "prove extracts from SKILL.md" "sh -n prove && head -1 prove | grep -q '^#!/bin/sh'"
mkdir -p app stories
printf 'echo hi\n' > app/run.sh

out=$(sh prove US-1 test -- 'sh app/run.sh'); rc=$?
check "passing check exits 0" "[ $rc -eq 0 ]"
check "evidence starts with COMMAND:" "[ \"\$(head -1 evidence/US-1/01-test.txt)\" = 'COMMAND: sh app/run.sh' ]"
check "evidence ends with EXIT_CODE: 0" "[ \"\$(tail -1 evidence/US-1/01-test.txt)\" = 'EXIT_CODE: 0' ]"
sh prove US-1 neg -- 'printf no-newline; exit 3' >/dev/null; rc=$?
check "failing check returns its exit code" "[ $rc -eq 3 ]"
check "EXIT_CODE stays on its own line" "[ \"\$(tail -1 evidence/US-1/02-neg.txt)\" = 'EXIT_CODE: 3' ]"
PROVE_DIR=adversary sh prove US-1 attack -- 'true' >/dev/null
check "PROVE_DIR redirects QA runs" "[ -f adversary/US-1/01-attack.txt ]"

board() { printf '# Board\n| ID | Story | Inc | Status | Tries |\n|----|----|----|----|----|\n| US-1 | Skeleton | 1 | %s | 0 |\n' "$1" > BOARD.md; }
story() { printf '### US-1 — Skeleton\nF: F1 · Files: app/run.sh\n%s\n' "$1" > stories/v1.md; }

board done; story '- [x] 1.1 [e2e] prints hi → test_hi · evidence/US-1/01-test.txt'
git add -A && git commit -qm "US-1: Skeleton"
check "audit rejects a closed story with no mutation run" "! sh prove audit"
sh prove US-1 mutate -- 'true' >/dev/null
check "audit passes on an honest board" "sh prove audit"
check "audit prints tier counts" "sh prove audit | grep -q 'done=1'"

story '- [x] 1.1 prints hi'
check "audit rejects a tick with no citation" "! sh prove audit"
story '- [x] 1.1 prints hi → evidence/US-1/02-neg.txt'
check "audit rejects evidence with a non-zero exit" "! sh prove audit"
story '- [x] 1.1 prints hi → evidence/US-1/99-nope.txt'
check "audit rejects missing evidence" "! sh prove audit"
story '- [ ] 1.1 prints hi'
check "audit rejects a closed story with unticked criteria" "! sh prove audit"
story "$(printf -- '- [x] 1.1 prints hi → evidence/US-1/01-test.txt\n- [~] 1.2 looks tidy — judgment')"
check "audit rejects done with a judgment-only criterion" "! sh prove audit"
board done-self
check "audit accepts done-self with a judgment-only criterion" "sh prove audit"
board done; printf '### US-1 — Skeleton\nF: F1 · Files: app/other.sh\n- [x] 1.1 prints hi → evidence/US-1/01-test.txt\n' > stories/v1.md
check "audit rejects a story whose commit holds none of its files" "! sh prove audit"
board todo; story '- [ ] 1.1 prints hi'
check "audit ignores open stories" "sh prove audit"
printf '### US-9 — Lost\nF: F9 · Files: app/run.sh\n- [ ] 9.1 x\n' > stories/v2.md; printf '### US-10 — Later\nF: F9 · Files: app/run.sh\n- [ ] 10.1 x\n' > stories/v3.md
check "audit names the file a story missing from the board is in" "sh prove audit | grep -q 'US-9: in stories/v2.md but missing'"
rm -f stories/v2.md stories/v3.md

# mutation: a gate that really checks the arithmetic kills the mutant; a vacuous one lets it survive
cat > app/add.sh <<'X'
a=$1
b=$2
echo $(( a + b ))
X
printf '### US-2 — Add\nF: F2 · Files: app/add.sh, app/test_add.sh\n- [ ] 2.1 [e2e] 2 3 → 5\n' > stories/v2.md
printf '[ "$(sh add.sh 2 3)" = 5 ]\n' > app/check.sh
out=$(sh prove mutants US-2); rc=$?
check "mutation: real test kills the mutant" "[ $rc -eq 0 ] && echo '$out' | grep -q '1 tried, 1 killed, 0 survived'"
printf 'sh add.sh 2 3 >/dev/null\n' > app/check.sh
out=$(sh prove mutants US-2); rc=$?
check "mutation: vacuous test lets it survive" "[ $rc -ne 0 ] && echo '$out' | grep -q 'SURVIVED app/add.sh:3'"
printf 'app/add.sh | echo $(( a + b )) | equivalent for this test\n' > mutants.skip
check "mutation: mutants.skip excludes a line" "sh prove mutants US-2 | grep -q '0 candidates'"
rm mutants.skip; printf 'exit 1\n' > app/check.sh
sh prove mutants US-2 >/dev/null; rc=$?
check "mutation: refuses to run on a red gate" "[ $rc -eq 2 ]"
printf '[ "$(sh add.sh 2 3)" = 5 ]\n' > app/check.sh

# mutation scope and environment (v2.1)
printf 'a=$1\nb=$2\necho $(( a + 1 ))\n' > app/sc.sh; git add app/sc.sh && git commit -qm 'base: sc'
printf 'echo $(( a - b ))\n' >> app/sc.sh
printf 'blob \000 x + y\n' > app/blob.bin
printf '### US-9 — Scope\nF: F9 · Files: app/sc.sh, app/blob.bin\n- [ ] 9.1 x\n' > stories/v9.md
printf 'true\n' > app/check.sh
out=$(sh prove mutants US-9)
check "mutation: only the lines the story changed" "echo '$out' | grep -q 'SURVIVED app/sc.sh:4' && echo '$out' | grep -q 'of 1 candidates' && echo '$out' | grep -q 'lines changed since'"
out=$(PROVE_BASE=all sh prove mutants US-9)
check "mutation: PROVE_BASE=all mutates whole files" "echo '$out' | grep -q 'of 2 candidates' && echo '$out' | grep -q 'whole files'"
check "mutation: binary files are skipped" "! echo '$out' | grep -q blob.bin"
printf 'app/sc.sh | * | data table\n' > mutants.skip
check "mutation: '<file> | * |' excuses a whole file" "PROVE_BASE=all sh prove mutants US-9 | grep -q '0 candidates'"
rm mutants.skip
out=$(PROVE_MIN_FREE_MB=999999999 sh prove mutants US-9); rc=$?
check "mutation: low disk is an ENVIRONMENT error (exit 3), not red" "[ $rc -eq 3 ] && echo '$out' | grep -q ENVIRONMENT"
printf '[ -f "%s/flaky" ] || { touch "%s/flaky"; exit 1; }\n' "$t" "$t" > app/check.sh
out=$(sh prove mutants US-9); rc=$?
check "mutation: a gate that fails then passes is FLAKY" "[ $rc -eq 2 ] && echo '$out' | grep -q FLAKY"
printf 'gate\n' > NOTE.txt; printf '[ -f ../NOTE.txt ]\n' > app/check.sh
check "mutation: red copy names what lives outside app/" "sh prove mutants US-9 | grep -q 'outside app/'"
check "mutation: PROVE_COPY brings files beside app/" "PROVE_COPY=NOTE.txt sh prove mutants US-9 | grep -q 'SURVIVED app/sc.sh:4'"
printf 'x=1  # a + b\ny=2 /* c - d */\nz=$(( x + y ))  // e * f\n' > app/cm.sh
printf '### US-9 — Scope\nF: F9 · Files: app/cm.sh\n- [ ] 9.1 x\n' > stories/v9.md; printf 'true\n' > app/check.sh
check "mutation: operators inside trailing comments are not mutated" "PROVE_BASE=all sh prove mutants US-9 | grep -q 'of 1 candidates'"
rm -f app/cm.sh
# mutation budget (v2.2): at most 5, logic first; script guards skipped; {tests}; Mutate: no
printf 'if __name__ == "__main__":\n    x = 1 + 2\n    y = 3 - 1\n    z = 4 * 2\n    w = a + b\n    v = c - d\n    u = e + f\nok = p == q\n' > app/bud.py
printf '### US-9 — Budget\nF: F9 · Files: app/bud.py, app/test_bud.sh\n- [ ] 9.1 x\n' > stories/v9.md; printf 'true\n' > app/check.sh; printf 'true\n' > app/test_bud.sh
out=$(PROVE_BASE=all sh prove mutants US-9)
check "mutation: at most 5 mutants by default" "echo '$out' | grep -q '5 tried, 0 killed, 5 survived (of 7 candidates'"
check "mutation: logic operators are tried first" "echo '$out' | head -1 | grep -q 'SURVIVED app/bud.py:8'"
check "mutation: the __main__ guard is not mutated" "! echo '$out' | grep -q 'bud.py:1 '"
out=$(PROVE_BASE=all PROVE_MUTANT_GATE='[ "{tests}" = test_bud.sh ] && exit 0 || exit 1' sh prove mutants US-9)
check "mutation: {tests} in PROVE_MUTANT_GATE is the story's test files" "echo '$out' | grep -q '5 survived'"
printf '### US-9 — Budget\nF: F9 · Files: app/bud.py\n- [ ] 9.1 x\n' > stories/v9.md
out=$(PROVE_BASE=all PROVE_MUTANT_GATE='sh {tests}' sh prove mutants US-9); rc=$?
check "mutation: {tests} with no test file in Files is refused" "[ $rc -eq 2 ] && echo '$out' | grep -q 'no test file'"
printf '### US-9 — Budget\nF: F9 · Files: app/bud.py\nMutate: no — colours only\n- [ ] 9.1 x\n' > stories/v9.md
out=$(PROVE_BASE=all sh prove mutants US-9); rc=$?
check "mutation: 'Mutate: no — reason' skips and says why" "[ $rc -eq 0 ] && echo '$out' | grep -q 'skipped — US-9: colours only'"
printf '### US-9 — Budget\nF: F9 · Files: app/bud.py\nMutate: no\n- [ ] 9.1 x\n' > stories/v9.md
out=$(PROVE_BASE=all sh prove mutants US-9); rc=$?
check "mutation: 'Mutate: no' without a reason is refused" "[ $rc -eq 2 ]"
rm -f app/bud.py app/test_bud.sh
printf 'msg = "volume and pan"\nok = a and b\n' > app/q.py
printf '### US-9 — Quoted\nF: F9 · Files: app/q.py\n- [ ] 9.1 x\n' > stories/v9.md
check "mutation: words inside a string literal are not mutated" "PROVE_BASE=all sh prove mutants US-9 | grep -q 'of 1 candidates'"
rm -f app/q.py
printf 'if a && (b || c):\n    pass\n' > app/two.py
printf '### US-9 — Two\nF: F9 · Files: app/two.py\n- [ ] 9.1 x\n' > stories/v9.md
check "mutation: every operator on a line is its own mutant" "PROVE_BASE=all sh prove mutants US-9 | grep -q 'of 2 candidates'"
printf 'app/two.py | if a && (b || c): | "&&" -> "||": the guard is redundant here\n' > mutants.skip
out=$(PROVE_BASE=all sh prove mutants US-9)
check "mutation: an excuse naming its operator covers only that one" "echo '$out' | grep -q 'of 1 candidates' && echo '$out' | grep -q 'SURVIVED app/two.py:1  \" || \"'"
printf 'app/two.py | if a && (b || c): | legacy reason\n' > mutants.skip
check "mutation: a legacy excuse covers only the line's first operator" "PROVE_BASE=all sh prove mutants US-9 | grep -q 'SURVIVED app/two.py:1  \" || \"'"
rm -f app/two.py mutants.skip
rm -f NOTE.txt stories/v9.md app/blob.bin; git checkout -q app/sc.sh
printf '[ "$(sh add.sh 2 3)" = 5 ]\n' > app/check.sh

# close: one command proves, ticks, updates board, commits
printf '# Board\n| ID | Story | Inc | Status | Tries |\n|----|----|----|----|----|\n| US-1 | Skeleton | 1 | todo | 0 |\n| US-2 | Add | 1 | todo | 0 |\n' > BOARD.md
check "close refuses when no test carries the criterion ID" "! sh prove close US-2"
printf '# 2.1 adds\n[ "$(sh add.sh 2 3)" = 5 ]\n' > app/test_add.sh
printf 'sh test_add.sh\n' > app/check.sh
out=$(sh prove close US-2); rc=$?
check "close succeeds on a real test" "[ $rc -eq 0 ] && echo '$out' | grep -q 'CLOSED US-2'"
check "close ticked the criterion with evidence" "grep -q '^- \[x\] 2.1 .*evidence/US-2/.*-green.txt' stories/v2.md"
check "close set the board row to proven" "grep -q '| US-2 | Add | 1 | proven | 0 |' BOARD.md"
check "close committed the story" "git log --format=%s -1 | grep -q '^US-2: Add'"
check "close left US-1 row alone" "grep -q '| US-1 | Skeleton | 1 | todo | 0 |' BOARD.md"
sh prove status done US-2 >/dev/null
check "status sets the tier" "grep -q '| US-2 | Add | 1 | done | 0 |' BOARD.md"
check "audit passes after close + status" "sh prove audit"
printf '### US-3 — Vacuous\nF: F3 · Files: app/sub.sh, app/test_sub.sh\n- [ ] 3.1 [e2e] 5 3 → 2\n' >> stories/v2.md
printf '| US-3 | Vacuous | 1 | todo | 0 |\n' >> BOARD.md
printf 'echo $(( $1 - $2 ))\n' > app/sub.sh; printf '# 3.1\nsh sub.sh 5 3 >/dev/null\n' > app/test_sub.sh
printf 'sh test_add.sh && sh test_sub.sh\n' > app/check.sh
check "close refuses when mutants survive" "! sh prove close US-3"
check "refused close leaves the story unticked and todo" "grep -q '^- \[ \] 3.1' stories/v2.md && grep -q '| US-3 | Vacuous | 1 | todo | 0 |' BOARD.md"

[ $fail -eq 0 ] && echo "ALL PASS" || echo "SOME FAILED"
exit $fail
