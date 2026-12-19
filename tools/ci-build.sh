#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
#
# Builds and tests Chamarel the way a distribution would, in a clean debian:forky container pinned by
# digest (CI's build.yml runs it on amd64 and arm64; it runs the same on a developer's machine):
#   1. adw-gtk3, which the themes import, from the Dodotux archive: its keyring package is fetched by
#      a pinned address and checked against a pinned sha256 (as docs of Dodotux tell users to), and
#      apt checks the archive with it; then the archive is removed, so the rest comes from Debian;
#   2. Kora and Tela as icons/components lists them, each checked against its sha256;
#   3. meson setup and meson install of the files git knows here, as root into the system;
#   4. theme/test.sh, icons/test.sh, then terminal/test.sh, each as root with its directory at /pkg,
#      as the package tests of Dodotux run them (the terminal's installs Ghostty and Herdr from the
#      Dodotux archive itself, the same way). A test may leave screenshots in build/test/.
# Nothing is fetched that is not checked first; a download that fails or differs stops the build.
#
# Usage: tools/ci-build.sh
# Exit: 0 built and every test passed, otherwise not.
# Needs docker and git.
set -eu
export LC_ALL=C
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
die() { echo "ci-build: $*" >&2; exit 2; }
command -v docker >/dev/null || die "docker is missing: built nothing"
command -v git >/dev/null || die "git is missing: built nothing"
image=${CHAMAREL_BUILD_IMAGE:-debian:forky@sha256:f3671d5a279b1ae356c7318ce6cdb84c600c2063d708ee97d3cce607bebfb85a}
keyring_url=https://apt.dodotux.org/pool/main/d/dodotux-archive-keyring/dodotux-archive-keyring_0.2.0_all.deb
keyring_sum=83ccbc128e6779a146e7ae784eabccbac82761bbb41f3ecefafb17c39f8edc86

work=$(mktemp -d "${TMPDIR:-/tmp}/ci-build.XXXXXX") || die "cannot make a work directory"
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT TERM HUP
# Only the files git knows: nothing untracked or ignored reaches the build.
git archive --format=tar HEAD | tar -xf - -C "$work" || die "cannot take the files of HEAD"
[ -z "$(git status --porcelain --untracked-files=no)" ] ||
	echo "ci-build: the working tree has changes HEAD does not; HEAD is built" >&2
mkdir -p build/test
dev=
if docker run --rm --device /dev/udmabuf "$image" true >/dev/null 2>&1; then dev="--device /dev/udmabuf"; fi
# shellcheck disable=SC2086 # $dev is empty or one option and its argument
docker run --rm $dev -v "$work:/src:ro" -v "$root/build/test:/test-out" -e CI="${CI:-}" \
	-e KEYRING_URL="$keyring_url" -e KEYRING_SUM="$keyring_sum" \
	-e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" "$image" sh -euc '
	export DEBIAN_FRONTEND=noninteractive
	trap "chown -R \"\$HOST_UID:\$HOST_GID\" /test-out" EXIT
	apt-get update -qq
	apt-get install -y -qq --no-install-recommends ca-certificates curl meson >/dev/null
	get() { curl -fsSL --proto =https --connect-timeout 60 --speed-limit 1024 --speed-time 60 -o "$2" "$1"; }
	echo "--- the Dodotux archive, for adw-gtk3"
	get "$KEYRING_URL" /tmp/keyring.deb
	echo "$KEYRING_SUM  /tmp/keyring.deb" | sha256sum -c --quiet
	apt-get install -y -qq /tmp/keyring.deb >/dev/null
	apt-get update -qq
	apt-get install -y -qq --no-install-recommends adw-gtk3 >/dev/null
	# Only adw-gtk3 comes from it: the archive (and its pin, which puts our own labwc over Debian'"'"'s)
	# goes again, so the tests take Debian'"'"'s labwc, as they are written for.
	apt-get purge -y -qq dodotux-archive-keyring >/dev/null
	apt-get update -qq
	echo "--- Kora and Tela"
	grep -v -e "^#" -e "^[[:space:]]*\$" /src/icons/components | while read -r name version url sum; do
		get "$url" "/tmp/$name.tar.gz"
		echo "$sum  /tmp/$name.tar.gz" | sha256sum -c --quiet
		mkdir -p "/ext/$name" && tar -xzf "/tmp/$name.tar.gz" -C "/ext/$name" --strip-components=1
		echo "$name $version"
	done
	[ -d /ext/kora ] && [ -d /ext/tela ] || { echo "icons/components names no kora or no tela"; exit 1; }
	echo "--- meson install"
	meson setup /tmp/build /src -Dkora=/ext/kora -Dtela=/ext/tela >/dev/null
	meson install -C /tmp/build >/dev/null
	for part in theme icons terminal; do
		echo "--- $part/test.sh"
		ln -sfn "/src/$part" /pkg
		sh -eu /pkg/test.sh
	done
'
echo "ci-build: built and tested"
