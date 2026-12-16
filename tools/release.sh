#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
#
# Releases Chamarel (CONTRIBUTING.md, "How a change is released"). The newest commit of dev, once its
# lint.yml and build.yml runs from the push are green and meson.build says the version, gets the
# annotated tag v<version>. The tag is pushed (the pre-push hook checks its text first), and CI runs
# both workflows on it again: only when those are green does main move to the commit (fast-forward,
# never forced) and GitHub get a release of the tag, marked latest. Its notes name the archive of the
# tag and its sha256: what a distribution builds from. Nothing here writes CI's results or builds.
#
# What it refuses, before anything is published: a version meson.build at dev does not say; a tag of
# that name here or on the remote; a main that dev does not hold; a dev whose runs are not all green.
# After the tag is pushed: tag runs that fail or do not end in time leave the tag published and stop
# (main and the release wait; the version is spent, release the next one); a main that cannot move
# fast-forward, or a release GitHub refuses, says what to finish by hand.
#
# Usage: tools/release.sh VERSION        e.g. tools/release.sh 0.4.0
# Environment: CHAMAREL_REPO    the repository on GitHub (default dodotux/chamarel)
#              CHAMAREL_REMOTE  the remote of this clone that is that repository (default origin)
#              CHAMAREL_POLL    seconds between asks about the tag's runs (default 30)
#              CHAMAREL_WAIT    seconds to wait for them (default 3600)
# Exit: 0 released, 1 refused or stopped (said why), 2 could not.
# Needs git, gh (signed in), curl, sha256sum or shasum.
set -eu
export LC_ALL=C
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
die() { echo "release: $*" >&2; exit 2; }
no() { echo "release: $*" >&2; exit 1; }
[ "$#" = 1 ] || die "usage: tools/release.sh VERSION"
version=$1
printf '%s\n' "$version" | grep -Eqx '[0-9]+\.[0-9]+\.[0-9]+' || die "a version is three numbers, as 0.4.0: not '$version'"
tag=v$version
repo=${CHAMAREL_REPO:-dodotux/chamarel}
remote=${CHAMAREL_REMOTE:-origin}
poll=${CHAMAREL_POLL:-30}
wait=${CHAMAREL_WAIT:-3600}
case $poll$wait in *[!0-9]*) die "CHAMAREL_POLL and CHAMAREL_WAIT are numbers of seconds" ;; esac
for t in git gh curl; do command -v "$t" >/dev/null || die "$t is missing: released nothing"; done
if command -v sha256sum >/dev/null; then sum() { sha256sum <"$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null; then sum() { shasum -a 256 <"$1" | cut -d' ' -f1; }
else die "neither sha256sum nor shasum is installed: released nothing"; fi
limit=
if command -v timeout >/dev/null; then limit="timeout --foreground 60"
elif command -v gtimeout >/dev/null; then limit="gtimeout --foreground 60"; fi
work=$(mktemp -d "${TMPDIR:-/tmp}/release.XXXXXX") || die "cannot make a work directory"
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT TERM HUP

# <workflow file> <branch or tag> <commit>: "success", "none", or "<status>|<conclusion>|<run id>" of the
# first run of a push that is not a success.
state() {
	# shellcheck disable=SC2086 # $limit is empty or a command and its seconds
	$limit gh run list -R "$repo" --workflow "$1" --branch "$2" --commit "$3" --limit 100 \
		--json databaseId,event,status,conclusion -q '[.[] | select(.event == "push")]
		| if length == 0 then "none" else ((map(select(.status != "completed" or .conclusion != "success")) | .[0])
		// {status: "completed", conclusion: "success", databaseId: 0})
		| if .status == "completed" and .conclusion == "success" then "success"
		else "\(.status)|\(.conclusion // "")|\(.databaseId)" end end' ||
		die "cannot read the $1 runs of $2 from GitHub (above)"
}

echo "release: fetching $remote"
git fetch -q --no-tags "$remote" "+refs/heads/dev:refs/remotes/$remote/dev" || die "cannot fetch dev from $remote"
sha=$(git rev-parse -q --verify "refs/remotes/$remote/dev^{commit}") || die "$remote has no dev"
short=$(git rev-parse --short "$sha")
said=$(git show "$sha:meson.build" 2>/dev/null | sed -n "s/^  version: '\([^']*\)',\$/\1/p") || said=
[ "$said" = "$version" ] || no "meson.build at dev ($short) says version '$said', not $version: raise it on dev first"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null &&
	no "this clone has a tag $tag already: remove it (git tag -d $tag) or release another version"
there=$(git ls-remote --tags "$remote" "refs/tags/$tag") || die "cannot ask $remote for its tags"
[ -z "$there" ] || no "$remote has the tag $tag already: a version is released once; release another"
main=$(git ls-remote --heads "$remote" refs/heads/main) || die "cannot ask $remote for main"
main=${main%%"	"*}
if [ -n "$main" ]; then
	git merge-base --is-ancestor "$main" "$sha" 2>/dev/null ||
		no "main ($(printf '%.12s' "$main")) is not behind dev ($short): main moves only fast-forward"
fi
for w in lint.yml build.yml; do
	s=$(state "$w" dev "$sha")
	case $s in
	success) ;;
	none) no "no $w run of $short from a push to dev: was it the last commit of its push? start one: gh workflow run $w -R $repo --ref dev" ;;
	completed\|*) no "the $w run ${s##*|} of $short is ${s#completed|}: a release takes only a commit whose checks are all green" ;;
	*) no "the $w run ${s##*|} of $short is still ${s%%|*}: wait for it, then release" ;;
	esac
done
echo "release: dev $short is green and says $version"

git tag -a "$tag" -m "Chamarel $version" "$sha" || die "cannot make the tag $tag"
if ! git push -q "$remote" "refs/tags/$tag"; then
	git tag -d "$tag" >/dev/null 2>&1 || true
	no "the push of $tag was refused (above): nothing was published"
fi
echo "release: $tag is pushed; waiting for its runs"
start=$(date +%s)
while :; do
	pending=
	for w in lint.yml build.yml; do
		s=$(state "$w" "$tag" "$sha")
		case $s in
		success) ;;
		completed\|*) no "the $w run ${s##*|} of the tag $tag is ${s#completed|}: main and the release wait. $tag stays published; fix it on dev and release the next version" ;;
		*) pending="$pending $w" ;;
		esac
	done
	[ -n "$pending" ] || break
	[ $(($(date +%s) - start)) -lt "$wait" ] ||
		no "the runs of$pending on $tag did not end in $wait s: when they are green, finish by hand: git push $remote $sha:refs/heads/main, then gh release create $tag -R $repo --verify-tag --latest"
	sleep "$poll"
done
echo "release: the runs of $tag are green"

git push -q "$remote" "$sha:refs/heads/main" ||
	no "main could not move to $short (above): $tag is published, no release is made; finish by hand: gh release create $tag -R $repo --verify-tag --latest"
url=https://github.com/$repo/archive/refs/tags/$tag.tar.gz
curl -fsSL --proto =https --connect-timeout 60 --speed-limit 1024 --speed-time 60 -o "$work/archive" "$url" ||
	no "cannot fetch $url: main is at $short, no release is made; finish by hand: gh release create $tag -R $repo --verify-tag --latest"
digest=$(sum "$work/archive")
printf '%s\n' "Chamarel $version: the GTK and labwc themes and the icon theme of the Dodotux desktop." "" \
	"Build it from the archive of the tag:" "" "    $url" "    sha256 $digest" "" \
	"meson setup and meson install, as the README says." >"$work/notes"
gh release create "$tag" -R "$repo" --verify-tag --latest --title "Chamarel $version" --notes-file "$work/notes" >/dev/null ||
	no "GitHub refused the release (above): $tag is published and main is at $short; finish by hand: gh release create $tag -R $repo --verify-tag --latest"
echo "release: Chamarel $version is released"
echo "$url"
echo "sha256 $digest"
