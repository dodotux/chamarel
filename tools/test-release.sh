#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
#
# Tests tools/release.sh without GitHub and without the network: a throwaway clone whose origin is a
# local bare repository, a gh stand-in that answers about runs from files (through jq, as gh's -q does)
# and logs the releases it is asked for, a curl stand-in that writes a known archive. HOME is empty.
#
# Usage: tools/test-release.sh       exit 0 when every case behaves, 1 otherwise, 2 could not test
# Needs git, jq.
set -eu
export LC_ALL=C
root=$(cd "$(dirname "$0")/.." && pwd)
for t in git jq; do command -v "$t" >/dev/null || { echo "test-release: $t is missing: tested nothing" >&2; exit 2; }; done
work=$(mktemp -d "${TMPDIR:-/tmp}/test-release.XXXXXX")
trap 'rm -rf "$work"' EXIT
failures=0
ok() { echo "PASS $*"; }
bad() { echo "FAIL $*"; failures=$((failures + 1)); }
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT
unset CHAMAREL_REPO CHAMAREL_REMOTE CHAMAREL_POLL CHAMAREL_WAIT

mkdir -p "$work/bin" "$work/runs" "$work/home"
cat >"$work/bin/gh" <<'EOF'
#!/bin/sh
# gh stand-in: run list from $STUB_RUNS/<workflow>@<branch> (a JSON list, for the commit $STUB_SHA only;
# <file>.next replaces it after one answer; <file>.fails fails; each ask a line of <file>.asked), a
# release GitHub makes logged.
case "$1 $2" in
"run list")
	w= q= b= c= f= R=
	while [ $# -gt 0 ]; do
		case $1 in --workflow) w=$2 ;; -q) q=$2 ;; --branch) b=$2 ;; --commit) c=$2 ;; --json) f=$2 ;; -R) R=$2 ;; esac
		shift
	done
	[ "$R" = dodotux/chamarel ] || { echo "gh stand-in: no runs in '$R'" >&2; exit 1; }
	file=$STUB_RUNS/$w@$b
	printf 'asked\n' >>"$file.asked"
	[ ! -e "$file.fails" ] || { echo "gh stand-in: HTTP 502" >&2; exit 1; }
	list='[]'
	if [ -f "$file" ] && [ "$c" = "$STUB_SHA" ]; then
		list=$(cat "$file")
		[ ! -f "$file.next" ] || mv "$file.next" "$file"
	fi
	printf '%s\n' "$list" | jq -c --arg f "$f" 'map(with_entries(select(.key as $k | $f | split(",") | index($k))))' |
		jq -r "$q" ;;
"release create")
	[ -z "${STUB_RELEASE_FAILS:-}" ] || { echo "gh stand-in: HTTP 422" >&2; exit 1; }
	printf '%s\n' "$*" >>"$STUB_LOG"
	prev=
	for a in "$@"; do [ "$prev" != --notes-file ] || cp "$a" "$STUB_NOTES"; prev=$a; done ;;
*) echo "gh stand-in: $*" >&2; exit 1 ;;
esac
EOF
cat >"$work/bin/curl" <<'EOF'
#!/bin/sh
# curl stand-in: writes "archive of <url>" to the file -o names.
o= url=
while [ $# -gt 0 ]; do case $1 in -o) o=$2; shift ;; https://*) url=$1 ;; esac; shift; done
[ -z "${STUB_CURL_FAILS:-}" ] || { echo "curl: (22) The requested URL returned error: 404" >&2; exit 22; }
printf 'archive of %s\n' "$url" >"$o"
EOF
chmod +x "$work/bin/gh" "$work/bin/curl"

# The remote, and a clone with the release script: dev at a commit saying 0.4.0, main one behind.
git init -q --bare "$work/remote.git"
c=$work/clone
git init -q "$c"
git -C "$c" config user.name test
git -C "$c" config user.email test@example.org
git -C "$c" config commit.gpgsign false
git -C "$c" config tag.gpgsign false
mkdir -p "$c/tools"
cp "$root/tools/release.sh" "$c/tools/"
printf "project('chamarel',\n  version: '0.3.2',\n)\n" >"$c/meson.build"
git -C "$c" add -A && git -C "$c" commit -q -m "chore: 0.3.2"
older=$(git -C "$c" rev-parse HEAD)
printf "project('chamarel',\n  version: '0.4.0',\n)\n" >"$c/meson.build"
git -C "$c" commit -q -a -m "chore: 0.4.0"
dev=$(git -C "$c" rev-parse HEAD)
git -C "$c" checkout -q -b side "$older"
printf 'x\n' >"$c/side" && git -C "$c" add side && git -C "$c" commit -q -m "chore: a side commit"
side=$(git -C "$c" rev-parse HEAD)
git -C "$c" checkout -q -
git -C "$c" remote add origin "$work/remote.git"
git -C "$c" push -q origin "$dev:refs/heads/dev" "$side:refs/heads/side"
archive_sum=$(printf 'archive of https://github.com/dodotux/chamarel/archive/refs/tags/v0.4.0.tar.gz\n' |
	{ if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi; } | cut -d' ' -f1)

green='[{"databaseId":3,"event":"push","status":"completed","conclusion":"success"}]'
failed='[{"databaseId":7,"event":"push","status":"completed","conclusion":"failure"}]'
running='[{"databaseId":8,"event":"push","status":"in_progress","conclusion":""}]'
manual='[{"databaseId":9,"event":"workflow_dispatch","status":"completed","conclusion":"success"}]'
# <workflow> <branch> <runs>
runs() { printf '%s\n' "$3" >"$work/runs/$1@$2"; }
# Every case starts here: dev green, the tag's runs green, main at the older commit, no tag anywhere.
fresh() {
	rm -f "$work/runs/"* "$work/log" "$work/notes"
	runs lint.yml dev "$green"; runs build.yml dev "$green"
	runs lint.yml v0.4.0 "$green"; runs build.yml v0.4.0 "$green"
	git -C "$work/remote.git" update-ref refs/heads/main "$older"
	git -C "$work/remote.git" update-ref -d refs/tags/v0.4.0 2>/dev/null || true
	git -C "$c" tag -d v0.4.0 >/dev/null 2>&1 || true
	rm -f "$work/remote.git/hooks/pre-receive"
	unset STUB_RELEASE_FAILS STUB_CURL_FAILS
}
# <args...>: the script in the clone, as a maintainer runs it; its output in $out, its exit in $rc.
release() {
	out=$(cd "$c" && env HOME="$work/home" PATH="$work/bin:$PATH" GIT_ALLOW_PROTOCOL=file CHAMAREL_POLL=0 CHAMAREL_WAIT=5 \
		STUB_RUNS="$work/runs" STUB_SHA="$dev" STUB_LOG="$work/log" STUB_NOTES="$work/notes" \
		sh tools/release.sh "$@" 2>&1) && rc=0 || rc=$?
}
remote_main() { git -C "$work/remote.git" rev-parse -q --verify refs/heads/main || echo none; }
remote_tag() { git -C "$work/remote.git" rev-parse -q --verify refs/tags/v0.4.0 || echo none; }
released() { grep -q '^release create v0.4.0 ' "$work/log" 2>/dev/null; }
said() { printf '%s\n' "$out" | grep -qF -- "$1"; }
# <label> <want exit> <text said> <main: moved|kept> <tag: pushed|none> <release: made|none>
expect() {
	why=
	[ "$rc" = "$2" ] || why="exit $rc, want $2"
	said "$3" || why="$why; did not say '$3'"
	case $4 in moved) [ "$(remote_main)" = "$dev" ] || why="$why; main did not move" ;;
	kept) [ "$(remote_main)" = "$older" ] || why="$why; main moved" ;; esac
	case $5 in pushed) [ "$(git -C "$work/remote.git" cat-file -t refs/tags/v0.4.0 2>/dev/null)" = tag ] &&
		[ "$(git -C "$work/remote.git" rev-parse 'refs/tags/v0.4.0^{commit}')" = "$dev" ] || why="$why; no annotated tag of dev" ;;
	none) [ "$(remote_tag)" = none ] || why="$why; a tag was pushed" ;; esac
	case $6 in made) released || why="$why; no release" ;; none) ! released || why="$why; a release was made" ;; esac
	if [ -z "$why" ]; then ok "$1"; else bad "$1: $why: $(printf '%s' "$out" | tail -n 2 | tr '\n' ' ')"; fi
}

fresh; release 0.4.0
expect "a green dev is released: the tag, main, the release" 0 "sha256 $archive_sum" moved pushed made
if grep -qx -- "release create v0.4.0 -R dodotux/chamarel --verify-tag --latest --title Chamarel 0.4.0 --notes-file $(sed -n 's/.*--notes-file //p' "$work/log" | head -n 1)" "$work/log" &&
	grep -qF "https://github.com/dodotux/chamarel/archive/refs/tags/v0.4.0.tar.gz" "$work/notes" &&
	grep -qF "sha256 $archive_sum" "$work/notes"; then
	ok "the release is the tag's, marked latest, its notes name the archive and its sha256"
else bad "the release is the tag's, marked latest, its notes name the archive and its sha256: $(tr '\n' ' ' <"$work/log")"; fi
fresh; git -C "$work/remote.git" update-ref -d refs/heads/main; release 0.4.0
if [ "$rc" = 0 ] && [ "$(remote_main)" = "$dev" ]; then ok "a first release makes main"
else bad "a first release makes main (exit $rc): $(printf '%s' "$out" | tail -n 1)"; fi

fresh; release 0.5.0
expect "a version meson.build does not say: refused, nothing published" 1 "says version '0.4.0', not 0.5.0" kept none none
fresh; release 0.4
expect "a version that is not three numbers: could not" 2 "three numbers" kept none none
fresh; git -C "$work/remote.git" update-ref refs/tags/v0.4.0 "$older"; release 0.4.0
expect "a tag of that name on the remote: refused" 1 "has the tag v0.4.0 already" kept skip none
fresh; git -C "$c" tag v0.4.0 "$older"; release 0.4.0
expect "a tag of that name in this clone: refused" 1 "this clone has a tag v0.4.0 already" kept none none
fresh; git -C "$work/remote.git" update-ref refs/heads/main "$side"; release 0.4.0
expect "a main dev does not hold: refused" 1 "is not behind dev" skip none none
fresh; runs lint.yml dev "$failed"; release 0.4.0
expect "a failed lint run of dev: refused, nothing published" 1 "the lint.yml run 7" kept none none
fresh; runs build.yml dev "$manual"; release 0.4.0
expect "a build of dev only by hand, none from the push: refused" 1 "no build.yml run" kept none none
fresh; runs build.yml dev "$running"; release 0.4.0
expect "a run of dev still going: refused" 1 "is still in_progress" kept none none
fresh; runs lint.yml v0.4.0 "$running"; runs lint.yml v0.4.0.next "$green"
release 0.4.0
expect "the tag's runs still going, then green: waits, then releases" 0 "the runs of v0.4.0 are green" moved pushed made
if [ "$(wc -l <"$work/runs/lint.yml@v0.4.0.asked")" -ge 2 ]; then ok "a run of the tag still going is asked about again"
else bad "a run of the tag still going is asked about again: asked $(wc -l <"$work/runs/lint.yml@v0.4.0.asked") times"; fi
fresh; runs build.yml v0.4.0 "$failed"; release 0.4.0
expect "a failed run of the tag: stops, the tag stays, main and the release wait" 1 "v0.4.0 stays published" kept pushed none
fresh; runs build.yml v0.4.0 "$running"
out=$(cd "$c" && env HOME="$work/home" PATH="$work/bin:$PATH" GIT_ALLOW_PROTOCOL=file CHAMAREL_POLL=1 CHAMAREL_WAIT=2 \
	STUB_RUNS="$work/runs" STUB_SHA="$dev" STUB_LOG="$work/log" STUB_NOTES="$work/notes" \
	sh tools/release.sh 0.4.0 2>&1) && rc=0 || rc=$?
expect "the tag's runs never end: stops after the wait, says how to finish" 1 "did not end in 2 s" kept pushed none
fresh; : >"$work/runs/lint.yml@dev.fails"; release 0.4.0
expect "GitHub cannot answer about the runs: could not, nothing published" 2 "cannot read the lint.yml runs" kept none none
fresh
# shellcheck disable=SC2016 # the hook is text; $ref is the hook's own
printf '#!/bin/sh\nwhile read -r _ _ ref; do case $ref in refs/tags/*) echo "no tags" >&2; exit 1 ;; esac; done\n' \
	>"$work/remote.git/hooks/pre-receive" && chmod +x "$work/remote.git/hooks/pre-receive"
release 0.4.0
if [ "$rc" = 1 ] && said "nothing was published" && [ "$(remote_tag)" = none ] &&
	! git -C "$c" rev-parse -q --verify refs/tags/v0.4.0 >/dev/null; then ok "a tag push refused: nothing published, the local tag gone"
else bad "a tag push refused: nothing published, the local tag gone (exit $rc): $(printf '%s' "$out" | tail -n 1)"; fi
fresh; export STUB_CURL_FAILS=1; release 0.4.0
expect "the archive cannot be fetched: no release, says how to finish" 1 "finish by hand: gh release create v0.4.0" moved pushed none
fresh; export STUB_RELEASE_FAILS=1; release 0.4.0
expect "GitHub refuses the release: says how to finish" 1 "GitHub refused the release" moved pushed none
fresh

echo "== $failures failed"
[ "$failures" = 0 ]
