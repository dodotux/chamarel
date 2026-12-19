#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
#
# Chamarel's own cases of the hook tests (docs/checks.md, "The repository's part"): the checks of
# .githooks/pre-commit-repo. Read by tools/test-hooks.sh with `.` after the core's cases, in its
# throwaway repository and with its helpers (put, commit, ok, bad); not run on its own.
command -v put >/dev/null || { echo "test-hooks-repo: read by tools/test-hooks.sh, not run on its own" >&2; exit 2; }
# A stand-in theme check that fails when stale exists at the top of the tree it is run from, or when
# it is given any argument but --check.
put tools/theme.py 'import pathlib, sys
root = pathlib.Path(__file__).resolve().parents[1]
if sys.argv[1:] != ["--check"]:
    sys.exit(f"stand-in theme check: called with {sys.argv[1:]}")
sys.exit(1 if (root / "stale").exists() else 0)'
# A stand-in for the theme tool tests that fails when tools/theme-fail exists in the snapshot.
# shellcheck disable=SC2016 # the stand-in is text; $0 must stay literal
put tools/test-theme.sh '#!/bin/sh
# Test stand-in for the theme tool tests: fails when tools/theme-fail is next to it.
[ ! -e "$(dirname "$0")/theme-fail" ]'
chmod +x tools/test-theme.sh && git add tools/test-theme.sh
git commit -q --no-verify --allow-empty -m "chore: stand-ins for the theme check and its tests"
put palette.json '{}'
commit "palette.json staged, the check passes: goes through" pass "chore: a palette"
put stale "x"
put palette.json '{"n": 3}'
commit "palette.json staged, the check fails: refused" fail "chore: a stale palette"
put palette.json '{"n": 1}'
printf 'x\n' >stale
commit "the working tree fails the check, the index does not: goes through" pass "chore: the index decides"
put stale "x"
git commit -q --no-verify --allow-empty -m "chore: a stale theme, past the hook"
put theme/gtk/a.css "x"
commit "theme/ staged with a failing check: refused" fail "chore: a theme file"
put icons/a.svg "x"
commit "icons/ staged with a failing check: refused" fail "chore: an icon"
put terminal/a.toml "x"
commit "terminal/ staged with a failing check: refused" fail "chore: a terminal theme"
put docs/d.md "x"
commit "none of the theme's paths staged: the check does not run" pass "docs: a document"
put tools/chamarel-note.txt "x"
commit "another file of tools/ staged: the check does not run" pass "chore: a note in tools"
printf '# the tool alone\n' >>tools/theme.py && git add tools/theme.py
commit "the theme tool alone staged, the theme check fails: refused" fail "chore: the theme tool alone" "the theme check failed"
git rm -q --ignore-unmatch stale
git commit -q --no-verify --allow-empty -m "chore: no stale theme"
put tools/theme-fail "x"
printf '# changed\n' >>tools/test-theme.sh && git add tools/test-theme.sh
commit "the theme tool's tests staged, they fail: refused" fail "chore: break the theme tool"
put tools/theme-fail "x"
printf '# changed\n' >>tools/theme.py && git add tools/theme.py
commit "the theme tool staged, its tests fail: refused" fail "chore: change the theme tool"
printf 'x\n' >tools/theme-fail
printf '# again\n' >>tools/theme.py && git add tools/theme.py
commit "the working tree fails the theme tool tests, the index does not: goes through" pass "chore: the index decides the tool tests"
put palette.json '{"n": 2}'
put tools/theme-fail "x"
commit "palette.json staged, not the tool: its tests do not run" pass "chore: a palette change"
git rm -q --ignore-unmatch tools/theme-fail
git commit -q --no-verify --allow-empty -m "chore: the theme tool tests pass again"
# A stand-in for the release script's tests that fails when tools/release-fail is in the snapshot.
# shellcheck disable=SC2016 # the stand-in is text; $0 must stay literal
put tools/test-release.sh '#!/bin/sh
# Test stand-in for the release script tests: fails when tools/release-fail is next to it.
[ ! -e "$(dirname "$0")/release-fail" ]'
chmod +x tools/test-release.sh && git add tools/test-release.sh
git commit -q --no-verify --allow-empty -m "chore: a stand-in for the release script tests"
put tools/release-fail "x"
put tools/release.sh "#!/bin/sh
# a release"
commit "the release script staged, its tests fail: refused" fail "chore: change the release script"
put tools/release.sh "#!/bin/sh
# a release"
commit "the release script staged, its tests pass: goes through" pass "chore: a release script"
put stale "x"
git commit -q --no-verify --allow-empty -m "chore: a stale theme again, past the hook"
put tools/release.sh "#!/bin/sh
# a release, again"
commit "the release script alone staged, the theme stale: the theme check does not run" pass "chore: only the release script"
git rm -q --ignore-unmatch stale
git commit -q --no-verify --allow-empty -m "chore: no stale theme again"
put tools/release-fail "x"
put palette.json '{"n": 4}'
commit "the theme staged, not the release script: its tests do not run" pass "chore: another palette"
