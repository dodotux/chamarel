# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
# shellcheck shell=sh
#
# Test of the installed terminal themes, run as root in a clean debian:forky container with this
# directory at /pkg (tools/ci-build.sh here, after the themes of theme/ are installed: Ghostty's window
# buttons are read against Chamarel-Night's labwc frames; Dodotux runs it on its package after install).
# Ghostty and Herdr come from the Dodotux archive, as its users get them: when either is not installed,
# the archive's keyring package is fetched by a pinned address and checked against a pinned sha256 (as
# tools/ci-build.sh does), they are installed, and the keyring is purged again, so everything else
# (labwc too) comes from Debian. So a new Ghostty or Herdr in the archive is tested with the themes
# without a change here. What it checks:
#   - every file is installed where its program looks for it, or under /usr/share/chamarel;
#   - xfce4-terminal: the xfconf defaults are well-formed and hold the colours alone (font and size
#     belong to another layer of XDG_CONFIG_DIRS, which they must not override); the preset holds
#     only keys the terminal reads (a property's blurb: a misspelt key is skipped in silence), each
#     the same colour as the defaults;
#   - Ghostty finds Chamarel-Night among its themes, and it gives the terminal xfce4-terminal's
#     background; zsh's line editor takes the terminal's selection colour;
#   - the Midnight Commander skin: every colour pair it sets is one the palette checks (night: an ANSI
#     colour on the terminal background ("default"; bright black, "gray", only where nothing has to be
#     read: a graphic, 3.0), black on a colour, the light ones and the terminal's text on black), and
#     mc loads it: run in a pseudo-terminal it draws its panels (a skin that does not exist shows that
#     the check sees an error);
#   - starship reads the prompt with no warning (an unknown key shows that the check sees one), drawn
#     in a git repository with a stash and an untracked file, so git_status's formats are parsed too;
#     the stash shows as $1;
#   - Herdr's config check finds nothing to say about a config of Chamarel's part alone (an unknown key
#     shows that it speaks);
#   - headless, under Debian's labwc with software GL, with the interface font the Dodo desktop sets
#     (Noto Sans 10: a tab's label is as tall as its font's lines, so the bar's height depends on it):
#     chamarel-night.css makes Ghostty's title bar of tabs 33 px with Chamarel's three round window buttons, the circles labwc draws on every other
#     window: close the largest, 24 px apart, lighter under the pointer, faded on an inactive window;
#     one tab has no close button while two have theirs, and the first shows its own under the pointer.
# One line a check, PASS or FAIL. Exit 0 when every check passes, 1 when one fails, 2 could not check.
export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
failures=0
ok() { echo "PASS $1"; }
bad() { echo "FAIL $1${2:+: $2}"; failures=$((failures + 1)); }
cannot() { echo "test: $*: could not check" >&2; exit 2; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 130' INT TERM HUP

keyring_url=https://apt.dodotux.org/pool/main/d/dodotux-archive-keyring/dodotux-archive-keyring_0.2.0_all.deb
keyring_sum=83ccbc128e6779a146e7ae784eabccbac82761bbb41f3ecefafb17c39f8edc86
need=
command -v ghostty >/dev/null || need="$need ghostty"
command -v herdr >/dev/null || need="$need herdr"
apt-get update -qq >"$tmp/apt.log" 2>&1 || { tail -n 5 "$tmp/apt.log" >&2; cannot "apt-get update failed"; }
if [ -n "$need" ]; then
	echo "from the Dodotux archive:$need"
	apt-get install -y -qq --no-install-recommends ca-certificates curl >"$tmp/apt.log" 2>&1 ||
		{ tail -n 5 "$tmp/apt.log" >&2; cannot "could not install curl"; }
	curl -fsSL --proto =https --connect-timeout 60 --speed-limit 1024 --speed-time 60 -o "$tmp/keyring.deb" "$keyring_url" ||
		cannot "could not fetch $keyring_url"
	echo "$keyring_sum  $tmp/keyring.deb" | sha256sum -c --quiet || cannot "the keyring package is not the one pinned"
	# shellcheck disable=SC2086 # $need: package names, split on purpose
	{ apt-get install -y -qq "$tmp/keyring.deb" && apt-get update -qq &&
		apt-get install -y -qq --no-install-recommends $need &&
		apt-get purge -y -qq dodotux-archive-keyring && apt-get update -qq; } >"$tmp/apt.log" 2>&1 ||
		{ tail -n 5 "$tmp/apt.log" >&2; cannot "could not install$need from the Dodotux archive"; }
fi
# starship from Debian, as users get it; while testing does not have it (it comes and goes there), the last
# one that was in it, from Debian's own archive of old packages, checked against a pinned sha256.
starship=starship
if ! apt-get install -s -qq --no-install-recommends starship >/dev/null 2>&1; then
	case $(dpkg --print-architecture) in
	amd64) starship_sum=899943a3682b23b2e466efd3c8d560c2b2e4d70c287d27ff339871a8d8bf976a ;;
	arm64) starship_sum=fe9fc566980582d85062fcab6d5aa5ad59d4048ac6db63a7eea33cbe7b84e69b ;;
	*) cannot "Debian has no starship to install, and none is pinned for this architecture" ;;
	esac
	starship=$tmp/starship.deb
	starship_url=https://snapshot.debian.org/archive/debian/20261117T203056Z/pool/main/s/starship/starship_1.27.0-3_$(dpkg --print-architecture).deb
	echo "starship is not in Debian's testing: 1.27.0-3 from snapshot.debian.org"
	apt-get install -y -qq --no-install-recommends ca-certificates curl >"$tmp/apt.log" 2>&1 ||
		{ tail -n 5 "$tmp/apt.log" >&2; cannot "could not install curl"; }
	curl -fsSL --proto =https --retry 3 --connect-timeout 60 --speed-limit 1024 --speed-time 60 -o "$starship" "$starship_url" ||
		cannot "could not fetch $starship_url"
	echo "$starship_sum  $starship" | sha256sum -c --quiet || cannot "the starship package is not the one pinned"
fi
apt-get install -y -qq --no-install-recommends mc "$starship" git zsh libxml2-utils python3 >"$tmp/apt.log" 2>&1 ||
	{ tail -n 5 "$tmp/apt.log" >&2; cannot "could not install the programs the checks run"; }

echo "files"
share=/usr/share
ghostty_theme=$share/ghostty/themes/Chamarel-Night
css=$share/chamarel/ghostty/chamarel-night.css
xfconf=$share/chamarel/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml
scheme=$share/xfce4/terminal/colorschemes/chamarel-night.theme
toml=$share/chamarel/starship/chamarel-night.toml
skin=$share/mc/skins/chamarel.ini
herdr_part=$share/chamarel/herdr/chamarel-night.toml
zsh_part=$share/chamarel/zsh/chamarel-night.zsh
for f in "$ghostty_theme" "$css" "$xfconf" "$scheme" "$toml" "$skin" "$herdr_part" "$zsh_part"; do
	if [ -s "$f" ]; then ok "installed: $f"; else bad "installed: $f" "missing or empty"; fi
done

echo "xfce4-terminal"
if xmllint --noout "$xfconf" 2>"$tmp/xml.err"; then ok "the xfconf defaults are well-formed"
else bad "the xfconf defaults are well-formed" "$(head -c 200 "$tmp/xml.err")"; fi
# The colours of the defaults and of the preset, read the way each program reads its file: the
# defaults as properties of the channel, the preset as keys of its [Scheme] group, a key being the
# blurb of a property (terminal-preferences.c), so ColorCursorUseDefault is color-cursor-use-default.
cat >"$tmp/xfce.py" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
xfconf, scheme = sys.argv[1], sys.argv[2]
# Every property of xfce4-terminal whose blurb holds "Color": what a preset may set.
READ = {"ColorForeground", "ColorBackground", "ColorBackgroundVary", "ColorCursorForeground",
        "ColorCursor", "ColorCursorUseDefault", "ColorSelection", "ColorSelectionBackground",
        "ColorSelectionUseDefault", "ColorBold", "ColorBoldUseDefault", "ColorPalette",
        "ColorBoldIsBright", "ColorUseTheme", "TabActivityColor"}
props = {}
try:
    root = ET.parse(xfconf).getroot()
except (OSError, ET.ParseError) as e:
    sys.exit(f"cannot read {xfconf}: {e}")
for p in root.iter("property"):
    props[p.get("name")] = p.get("value")
keys, group = {}, None
for line in open(scheme, encoding="utf-8"):
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    if line.startswith("["):
        group = line
        continue
    if group == "[Scheme]" and "=" in line:
        k, v = line.split("=", 1)
        keys[k] = v
kebab = lambda k: re.sub(r"(?<!^)([A-Z])", r"-\1", k).lower()
what = sys.argv[3]
if what == "colours-only":
    print(" ".join(sorted(n for n in props if not (n.startswith("color-") or n.startswith("background-")))))
elif what == "unread":
    print(" ".join(sorted(k for k in keys if k != "Name" and not k.startswith("Name[") and k not in READ)))
elif what == "differ":
    out = []
    for k, v in keys.items():
        if k in READ:
            want = props.get(kebab(k))
            if want is None or want.lower() != v.lower():
                out.append(f"{k}={v} but {kebab(k)}={want}")
    print("; ".join(out) if keys.keys() & READ else "no colour in the preset")
elif what == "name":
    print(keys.get("Name", ""))
else:
    print(props.get(what, ""))
PY
xfce() { python3 -I "$tmp/xfce.py" "$xfconf" "$scheme" "$1" 2>"$tmp/xfce.err"; }
r=$(xfce colours-only) || cannot "$(head -c 200 "$tmp/xfce.err")"
if [ -z "$r" ]; then ok "the xfconf defaults hold the colours alone"
else bad "the xfconf defaults hold the colours alone" "also $r"; fi
r=$(xfce unread) || cannot "$(head -c 200 "$tmp/xfce.err")"
if [ -z "$r" ]; then ok "the preset holds only keys xfce4-terminal reads"
else bad "the preset holds only keys xfce4-terminal reads" "$r"; fi
r=$(xfce name) || cannot "$(head -c 200 "$tmp/xfce.err")"
if [ -n "$r" ]; then ok "the preset has a name to be listed by"
else bad "the preset has a name to be listed by"; fi
r=$(xfce differ) || cannot "$(head -c 200 "$tmp/xfce.err")"
if [ -z "$r" ]; then ok "the preset's colours are those of the xfconf defaults"
else bad "the preset's colours are those of the xfconf defaults" "$r"; fi
bg=$(xfce color-background | tr 'A-F' 'a-f') || cannot "$(head -c 200 "$tmp/xfce.err")"
sel=$(xfce color-selection-background | tr 'A-F' 'a-f') || cannot "$(head -c 200 "$tmp/xfce.err")"
case $bg$sel in '#'??????'#'??????) ;; *) cannot "no background or selection colour in $xfconf" ;; esac

echo "Ghostty"
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config"
mkdir -p "$XDG_CONFIG_HOME/ghostty"
if ghostty +list-themes --plain >"$tmp/themes" 2>&1 && grep -q '^Chamarel-Night\b' "$tmp/themes"; then
	ok "Chamarel-Night is among Ghostty's themes"
else bad "Chamarel-Night is among Ghostty's themes" "$(grep -i chamarel "$tmp/themes" | head -n 3 | tr '\n' ' ')"; fi
printf 'theme = Chamarel-Night\n' >"$XDG_CONFIG_HOME/ghostty/config"
got=$(ghostty +show-config 2>"$tmp/show.err" | sed -n 's/^background = //p' | tr 'A-F' 'a-f') || got=
if [ "$got" = "$bg" ]; then ok "Chamarel-Night gives Ghostty the background of xfce4-terminal"
else bad "Chamarel-Night gives Ghostty the background of xfce4-terminal" "got '$got', want '$bg' $(head -c 200 "$tmp/show.err")"; fi
: >"$XDG_CONFIG_HOME/ghostty/config"

echo "zsh"
# The selection colour the line editor takes, as zsh reads it.
got=$(zsh -fc '. "$1" && print -r -- "${(j: :)zle_highlight}"' zsh "$zsh_part" 2>"$tmp/zsh.err") || got=
want="paste:bg=$sel region:bg=$sel"
if [ "$(printf '%s' "$got" | tr 'A-F' 'a-f')" = "$want" ]; then ok "zsh's line editor takes the terminal's selection colour"
else bad "zsh's line editor takes the terminal's selection colour" "got '$got', want '$want' $(head -c 200 "$tmp/zsh.err")"; fi

echo "Midnight Commander"
# Every "key = fg;bg[;attributes]" line of the colour sections (not [skin], [Lines] or a widget's
# characters), whatever the colour names: a name outside the list below, colorNNN or a capital, is
# refused with its pair. An empty fg or bg is the terminal's default, a value without ";" a colour
# on the default background; an empty value is mc's own colour for it and is skipped.
awk '/^\[/ { sec = $0; next }
	sec == "[skin]" || sec == "[Lines]" || sec ~ /^\[widget-/ { next }
	/^[[:space:]]*[A-Za-z_]+[[:space:]]*=/ {
		v = $0; sub(/^[^=]*=[[:space:]]*/, "", v); sub(/[[:space:]]+$/, "", v)
		if (v == "") next
		if (v !~ /;/) v = v ";"
		print v
	}' "$skin" >"$tmp/lines"
n=$(grep -c . "$tmp/lines") || true
[ "$n" -gt 40 ] || cannot "only $n colour lines read from the mc skin: the check below would see too little"
pairs=$(sort -u "$tmp/lines" | while IFS=';' read -r fg bg _; do
	fg=${fg:-default}; bg=${bg:-default}
	case "$fg;$bg" in
	default\;default) ;;
	red\;default | green\;default | brown\;default | blue\;default | magenta\;default | cyan\;default) ;;
	lightgray\;default | brightred\;default | brightgreen\;default | yellow\;default) ;;
	brightblue\;default | brightmagenta\;default | brightcyan\;default | white\;default | gray\;default) ;;
	black\;red | black\;green | black\;brown | black\;blue | black\;magenta | black\;cyan) ;;
	black\;lightgray | black\;white) ;;
	default\;black | lightgray\;black | white\;black) ;;
	*) echo "$fg;$bg" ;;
	esac
done)
if [ -z "$pairs" ]; then ok "every colour pair of the mc skin is one the palette checks"
else bad "every colour pair of the mc skin is one the palette checks" "$(echo "$pairs" | tr '\n' ' ')"; fi
# <skin name or path> <output file>: mc for three seconds in a pseudo-terminal, then killed; the
# screen it drew, without the terminal's control sequences, which split its words.
esc=$(printf '\033')
mc_run() {
	HOME=$(mktemp -d -p "$tmp") TERM=xterm-256color timeout 3 script -qec "mc --nosubshell -S $1" /dev/null >"$2.raw" 2>&1 || true
	sed "s/${esc}\[[0-9;?]*[A-Za-z]//g; s/${esc}[()][0-9A-Za-z]//g" "$2.raw" >"$2"
}
mc_run /nonexistent/skin "$tmp/mc-missing"
! grep -aq 'Left' "$tmp/mc-missing" || cannot "mc draws its panels over a skin it cannot load: the check is blind"
grep -aq 'Unable to' "$tmp/mc-missing" || cannot "mc ran without its error for a missing skin: the check is blind"
mc_run chamarel "$tmp/mc-ours"
if grep -aq 'Left' "$tmp/mc-ours"; then ok "mc loads the skin and draws its panels"
else bad "mc loads the skin and draws its panels" "$(grep -a 'Unable to' "$tmp/mc-ours" | head -c 200)"; fi

echo "starship"
# starship warns (an unknown key) or errs (a file it cannot parse) on stderr and still draws: its
# silence is the check, and a copy with an unknown key proves it speaks. It says a warning once per
# session log (~/.cache/starship), so each run gets a home of its own. A crash counts too: its exit
# code, and a Rust panic, which says neither word. Run in a repository with a stash and an untracked
# file: starship parses git_status's formats only where it draws them.
repo=$tmp/repo
{ git init -q "$repo" && git -C "$repo" -c user.name=t -c user.email=t@t commit -q --allow-empty -m t &&
	echo x >"$repo/f" && git -C "$repo" add f && git -C "$repo" -c user.name=t -c user.email=t@t stash -q &&
	true >"$repo/new"; } || cannot "could not make the test repository"
warned() {
	wh=$(mktemp -d -p "$tmp") || return 1
	rc=0
	(cd "$repo" && env -i HOME="$wh" PATH=/usr/bin:/bin TERM=xterm-256color STARSHIP_CONFIG="$1" \
		starship prompt) >/dev/null 2>"$wh.err" || rc=$?
	n=$(grep -cE 'WARN|ERROR|panicked' "$wh.err") || true
	[ "$rc" = 0 ] || n=$((n + 1))
	echo "$n"
}
# starship also warns when git takes longer than command_timeout (500 ms), which a busy runner can:
# the copies the checks read wait 10 s, so a warning speaks of the config.
{ echo 'command_timeout = 10000'; cat "$toml"; } >"$tmp/ours.toml"
{ echo 'command_timeout = 10000'; echo 'no_such_key = 1'; cat "$toml"; } >"$tmp/bad.toml"
[ "$(warned "$tmp/bad.toml")" -gt 0 ] || cannot "starship said nothing of an unknown key: the check is blind"
n=$(warned "$tmp/ours.toml")
if [ "$n" = 0 ]; then ok "starship reads the prompt with no warning"
else bad "starship reads the prompt with no warning" "$(cat "$tmp"/*.err | head -c 300)"; fi
st=$(cd "$repo" && env -i HOME="$(mktemp -d -p "$tmp")" PATH=/usr/bin:/bin TERM=xterm-256color \
	STARSHIP_CONFIG="$tmp/ours.toml" starship module git_status 2>/dev/null) || st=
case $st in *"\$1"*) ok "starship shows a stash as \$1" ;; *) bad "starship shows a stash as \$1" "'$st'" ;; esac

echo "Herdr"
# herdr config check: "config: ok" and 0 when it has nothing to say, 1 with what it would ignore.
hh=$tmp/herdr
mkdir -p "$hh/.config/herdr"
herdr_check() { HOME=$hh XDG_CONFIG_HOME=$hh/.config herdr config check >"$tmp/herdr.out" 2>&1; }
{ cat "$herdr_part"; printf 'no_such_key = 1\n'; } >"$hh/.config/herdr/config.toml"
! herdr_check || cannot "herdr config check said nothing of an unknown key: the check is blind"
cp "$herdr_part" "$hh/.config/herdr/config.toml"
if herdr_check && grep -qx 'config: ok' "$tmp/herdr.out"; then ok "Herdr's config check finds nothing to say about Chamarel's part"
else bad "Herdr's config check finds nothing to say about Chamarel's part" "$(head -c 300 "$tmp/herdr.out")"; fi

# The headless run needs software GLES2 from /dev/udmabuf: on a developer's machine without it the run
# is skipped; in CI it could not check.
if [ ! -e /dev/udmabuf ]; then
	[ "${CI:-}" != true ] || cannot "no /dev/udmabuf in this container, and CI must run Ghostty's title bar"
	echo "SKIP Ghostty's title bar: no /dev/udmabuf in this container"
	[ "$failures" = 0 ]
	exit
fi
apt-get install -y -qq --no-install-recommends labwc wlrctl dbus-daemon libgl1-mesa-dri libegl-mesa0 \
	fonts-dejavu-core fonts-noto-core procps grim libglib2.0-bin >"$tmp/apt.log" 2>&1 ||
	{ tail -n 5 "$tmp/apt.log" >&2; cannot "could not install what the headless run needs"; }

echo "Ghostty's title bar"
font="Noto Sans 10"
mkdir -p "$XDG_CONFIG_HOME/gtk-4.0"
printf '[Settings]\ngtk-font-name=%s\n' "$font" >"$XDG_CONFIG_HOME/gtk-4.0/settings.ini"
run=$tmp/run
mkdir -p "$run/config" "$run/xdg"
chmod 700 "$run/xdg"
export XDG_RUNTIME_DIR="$run/xdg" WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_RENDERER=gles2 \
	WLR_RENDERER_FORCE_SOFTWARE=1 WLR_NO_HARDWARE_CURSORS=1 LIBGL_ALWAYS_SOFTWARE=1 RUN="$run"
# A second Ghostty of its own class, to take the focus from the first: labwc puts it in the top left
# corner, away from the first's buttons (Ghostty opens in the middle).
cat >"$run/config/rc.xml" <<'RC'
<?xml version="1.0"?>
<labwc_config>
  <windowRules>
    <windowRule identifier="org.dodotux.test.other"><action name="MoveTo" x="0" y="0"/></windowRule>
  </windowRules>
</labwc_config>
RC
# The title bar of chamarel-night.css, tabs in it: painted magenta here to be measured. Its window
# buttons must be the ones labwc draws on every other window: the circles' fills of Chamarel-Night's
# SVGs (theme/), at rest, under the pointer, inactive.
fill() {
	sed -n 's/.*<circle[^>]* fill="\(#[0-9A-Fa-f]\{6\}\)".*/\1/p' \
		"/usr/share/themes/Chamarel-Night/labwc/$1.svg" 2>/dev/null | head -n 1
}
min=$(fill iconify-active) max=$(fill max-active) close=$(fill close-active)
maxhover=$(fill max_hover-active)
minoff=$(fill iconify-inactive) maxoff=$(fill max-inactive) closeoff=$(fill close-inactive)
for c in "$min" "$max" "$close" "$maxhover" "$minoff" "$maxoff" "$closeoff"; do
	case $c in '#'??????) ;; *) cannot "Chamarel-Night's labwc buttons give no circle colour (is theme/ installed?)" ;; esac
done
echo "$max" >"$run/max"
echo "$maxhover" >"$run/maxhover"
echo "$closeoff" >"$run/closeoff"
cat >"$run/bar.conf" <<BAR
theme = Chamarel-Night
window-decoration = client
window-theme = ghostty
gtk-titlebar-style = tabs
gtk-custom-css = $css
window-titlebar-background = #ff00ff
confirm-close-surface = false
gtk-wide-tabs = false
BAR
# The terminal's cursor in a colour of no button: Chamarel-Night's is the minimize circle's.
echo "cursor-color = #0000FF" >>"$run/bar.conf"
# The other window: small, of its own class, with nothing of Chamarel.
cat >"$run/other.conf" <<'OTHER'
class = org.dodotux.test.other
window-width = 20
window-height = 5
confirm-close-surface = false
OTHER
# The tabs' close buttons painted green, to be seen (or not) on a shot.
printf 'tabbar tab button.tab-close-button { color: #00ff00; }\n' >"$run/green-close.css"
printf 'gtk-custom-css = %s\n' "$run/green-close.css" >>"$run/bar.conf"
# The rows of the tallest magenta column of a PPM shot (magenta under the window's light top edge
# counts: the edge is drawn over the bar; a line under the bar takes a row from it). Given a third
# argument: how many pixels have that colour (the terminal's background tells a finished frame), where
# and how many the green close buttons are, or the box of one colour's pixels.
cat >"$run/bar.py" <<'BAR'
import sys
data = open(sys.argv[1], 'rb').read()
magic, dims, depth, px = data.split(b'\n', 3)
w, h = map(int, dims.split())
if len(px) != w * h * 3:
    sys.exit('a cut-short shot: %d bytes of pixels, %d wanted' % (len(px), w * h * 3))
if len(sys.argv) > 3 and sys.argv[3] == 'greenxy':
    # Where the green close buttons are: the mean column and row of their pixels (0 0 when none).
    ps = [((i // 3) % w, (i // 3) // w) for i in range(0, len(px), 3) if px[i + 1] > 200 and px[i] < 80 and px[i + 2] < 80]
    print(sum(p[0] for p in ps) // len(ps) if ps else 0, sum(p[1] for p in ps) // len(ps) if ps else 0)
    sys.exit()
if len(sys.argv) > 4 and sys.argv[3] == 'bbox':
    # The box of the pixels of one colour: first and last column and row, and how many (0s when none).
    c = bytes.fromhex(sys.argv[4][1:])
    ps = [((i // 3) % w, (i // 3) // w) for i in range(0, len(px), 3) if px[i:i + 3] == c]
    if not ps:
        print(0, 0, 0, 0, 0)
        sys.exit()
    xs = [p[0] for p in ps]
    ys = [p[1] for p in ps]
    print(min(xs), min(ys), max(xs), max(ys), len(ps))
    sys.exit()
if len(sys.argv) > 3 and sys.argv[3] == 'green':
    # Pixels of the tab close buttons, painted green by the test's CSS.
    print(sum(1 for i in range(0, len(px), 3) if px[i + 1] > 200 and px[i] < 80 and px[i + 2] < 80))
    sys.exit()
if len(sys.argv) > 3:
    ground = bytes.fromhex(sys.argv[3][1:])
    print(sum(1 for i in range(0, len(px), 3) if px[i:i + 3] == ground))
    sys.exit()
tall = 0
for x in range(w):
    n = 0
    for y in range(h):
        r, g, b = px[(y * w + x) * 3:(y * w + x) * 3 + 3]
        n += r > 200 and g < 60 and b > 200
    tall = max(tall, n)
print(tall)
BAR
# A frame is finished when the terminal is drawn: Chamarel-Night's background on the shot. The first
# frames paint the whole window in the bar's colour, with no terminal in it.
ground=$(sed -n 's/^background = \(#[0-9A-Fa-f]\{6\}\)$/\1/p' "$ghostty_theme")
case $ground in '#'??????) ;; *) cannot "no background in Chamarel-Night: cannot tell a finished frame" ;; esac
echo "$ground" >"$run/ground"
# The scenario runs inside labwc. No window in it has a lifetime of its own: each runs a command that
# holds it until the scenario writes that window's marker, so a slow first frame is waited for and can
# never close a window before it is seen or shot. The one clock is the scenario's deadline (150 s,
# under the 180 s timeout around labwc): every wait ends when what it waits for comes, or at the
# deadline. Ghostty is started as its desktop file starts it, one instance, so that its window takes
# actions over D-Bus.
cat >"$run/scenario.sh" <<'EOF'
deadline=$(($(date +%s) + 150))
left() { [ "$(date +%s)" -lt "$deadline" ]; }
seen() { wlrctl toplevel find app_id:com.mitchellh.ghostty 2>/dev/null; }
ghostty --gtk-single-instance=true --config-default-files=false --config-file="$RUN/bar.conf" \
	--command="sh -c 'until [ -f $RUN/release-bar ]; do sleep 0.1; done'" >"$RUN/bar.log" 2>&1 &
until seen; do left || break; sleep 0.2; done
# Shoot until a shot shows a finished frame: the terminal's background drawn (at least 1000 pixels).
ground=$(cat "$RUN/ground")
while left; do
	grim -t ppm "$RUN/bar.ppm" 2>/dev/null || :
	g=$(python3 -I "$RUN/bar.py" "$RUN/bar.ppm" "" "$ground" 2>/dev/null) || g=
	case $g in '' | *[!0-9]*) ;; *) [ "$g" -lt 1000 ] || { echo yes >"$RUN/bar-finished"; break; } ;; esac
	sleep 0.5
done
# The pointer onto the middle of the maximize circle: shoot until it lights up (its hover colour shows).
maxhover=$(cat "$RUN/maxhover")
python3 -I "$RUN/bar.py" "$RUN/bar.ppm" "" bbox "$(cat "$RUN/max")" >"$RUN/maxbox" 2>/dev/null || echo 0 0 0 0 0 >"$RUN/maxbox"
read -r x0 y0 x1 y1 n <"$RUN/maxbox" || :
case "$x0$y0$x1$y1$n" in '' | *[!0-9]*) n=0 ;; esac
if [ "$n" -gt 0 ]; then
	wlrctl pointer move -10000 -10000
	wlrctl pointer move "$(((x0 + x1) / 2))" "$(((y0 + y1) / 2))"
	# A deadline of its own inside the scenario's: a circle that never lights up leaves time for the rest.
	hover_end=$(($(date +%s) + 20))
	while left && [ "$(date +%s)" -lt "$hover_end" ]; do
		grim -t ppm "$RUN/bar-hover.ppm" 2>/dev/null || :
		h=$(python3 -I "$RUN/bar.py" "$RUN/bar-hover.ppm" "" "$maxhover" 2>/dev/null) || h=
		case $h in '' | *[!0-9]*) ;; *) [ "$h" -lt 20 ] || break ;; esac
		sleep 0.5
	done
fi
# A second tab, through the window's action on D-Bus (one instance: the app owns its name); shoot
# until a finished frame (the new tab's terminal drawn) shows the selected tab's close button, green.
gdbus call --session --timeout 10 --dest com.mitchellh.ghostty --object-path /com/mitchellh/ghostty/window/1 \
	--method org.gtk.Actions.Activate new-tab '[]' '{}' >"$RUN/newtab.log" 2>&1 && echo yes >"$RUN/newtab-ok"
while [ -f "$RUN/newtab-ok" ] && left; do
	grim -t ppm "$RUN/bar2.ppm" 2>/dev/null || :
	g=$(python3 -I "$RUN/bar.py" "$RUN/bar2.ppm" "" "$ground" 2>/dev/null) || g=
	c=$(python3 -I "$RUN/bar.py" "$RUN/bar2.ppm" "" green 2>/dev/null) || c=
	case $g in '' | *[!0-9]*) g=0 ;; esac
	case $c in '' | *[!0-9]*) c=0 ;; esac
	[ "$g" -lt 1000 ] || [ "$c" -lt 10 ] || break
	sleep 0.5
done
# Then the pointer over the first tab: tabs are at most 215 px wide, 220 apart, each close at its tab's
# end, so 260 px left of the second's close lies on the first while tabs are wider than ~135 px (a
# window of ~650 px or more; Ghostty opens at 800): a tab not selected shows its close button under the
# pointer, and the rule for one tab must not take it. Shoot until the green's mean has moved left;
# without the first's close, until the deadline.
xy2=$(python3 -I "$RUN/bar.py" "$RUN/bar2.ppm" "" greenxy 2>/dev/null) || xy2="0 0"
echo "$xy2" >"$RUN/green2"
x2=${xy2% *} y2=${xy2#* }
if [ -f "$RUN/newtab-ok" ] && [ "$x2" -gt 260 ]; then
	wlrctl pointer move -10000 -10000
	wlrctl pointer move "$((x2 - 260))" "$y2"
fi
while [ -f "$RUN/newtab-ok" ] && left; do
	grim -t ppm "$RUN/bar3.ppm" 2>/dev/null || :
	xy=$(python3 -I "$RUN/bar.py" "$RUN/bar3.ppm" "" greenxy 2>/dev/null) || xy="0 0"
	x=${xy% *}
	case $x in '' | *[!0-9]*) x=0 ;; esac
	[ "$x" = 0 ] || [ "$x" -ge "$((x2 - 50))" ] || break
	sleep 0.5
done
# Another Ghostty takes the focus (labwc moves it to the top left corner, by its class): shoot until the
# first window's close shows faded. The pointer first to the top left corner, off the first window's
# buttons, wherever the steps before left it.
wlrctl pointer move -10000 -10000
ghostty --gtk-single-instance=false --config-default-files=false --config-file="$RUN/other.conf" \
	--command="sh -c 'until [ -f $RUN/release-bar ]; do sleep 0.1; done'" >"$RUN/other.log" 2>&1 &
other() { wlrctl toplevel find app_id:org.dodotux.test.other 2>/dev/null; }
until other; do left || break; sleep 0.2; done
wlrctl toplevel focus app_id:org.dodotux.test.other 2>/dev/null || :
closeoff=$(cat "$RUN/closeoff")
while other && left; do
	grim -t ppm "$RUN/bar-off.ppm" 2>/dev/null || :
	n=$(python3 -I "$RUN/bar.py" "$RUN/bar-off.ppm" "" "$closeoff" 2>/dev/null) || n=
	case $n in '' | *[!0-9]*) ;; *) [ "$n" -lt 20 ] || break ;; esac
	sleep 0.5
done
: >"$RUN/release-bar"
labwc --exit
EOF
timeout 180 dbus-run-session -- labwc -C "$run/config" -s "sh $run/scenario.sh" >"$run/labwc.log" 2>&1 && rc=0 || rc=$?
[ "$rc" != 124 ] || echo "labwc ran past 180 s and was stopped"
if [ -d /test-out ]; then
	mkdir -p /test-out/terminal
	cp "$run/labwc.log" "$run/bar.log" "$run/other.log" "$run"/bar*.ppm /test-out/terminal/ 2>/dev/null || :
fi
tall=0
if [ -s "$run/bar.ppm" ]; then tall=$(python3 -I "$run/bar.py" "$run/bar.ppm" 2>&1) || tall=0; fi
if [ "$tall" = 33 ]; then ok "with chamarel-night.css the title bar holding the tabs is 33 px"
else bad "with chamarel-night.css the title bar holding the tabs is 33 px" "$tall rows; $(tail -n 2 "$run/bar.log" 2>/dev/null | tr '\n' ' ')"; fi
# Chamarel's three circles at rest, as labwc's: each colour drawn, close the largest, 24 px apart.
# box SHOT COLOUR: b0 b1 b2 b3 bn = first and last column and row of the colour's pixels, how many.
box() {
	python3 -I "$run/bar.py" "$1" "" bbox "$2" >"$run/box" 2>/dev/null || echo 0 0 0 0 0 >"$run/box"
	read -r b0 b1 b2 b3 bn <"$run/box" || :
	case "$b0$b1$b2$b3$bn" in '' | *[!0-9]*) b0=0 b1=0 b2=0 b3=0 bn=0 ;; esac
}
box "$run/bar.ppm" "$min"; mx0=$b0 mx1=$b2 mn=$bn
box "$run/bar.ppm" "$max"; xx0=$b0 xx1=$b2 xn=$bn
box "$run/bar.ppm" "$close"; cx0=$b0 cx1=$b2 cn=$bn
if [ "$mn" -ge 20 ] && [ "$xn" -ge 20 ] && [ "$cn" -ge 20 ]; then ok "its window buttons are Chamarel's three circles"
else bad "its window buttons are Chamarel's three circles" "pixels of minimize $min: $mn, maximize $max: $xn, close $close: $cn"; fi
mw=$((mx1 - mx0 + 1)) xw=$((xx1 - xx0 + 1)) cw=$((cx1 - cx0 + 1))
d1=$(((xx0 + xx1 - mx0 - mx1) / 2)) d2=$(((cx0 + cx1 - xx0 - xx1) / 2))
if [ "$mn" -gt 0 ] && [ "$xn" -gt 0 ] && [ "$cn" -gt 0 ] && [ "$cw" -ge $((mw + 3)) ] && [ "$cw" -ge $((xw + 3)) ] &&
	[ "$d1" -ge 23 ] && [ "$d1" -le 25 ] && [ "$d2" -ge 23 ] && [ "$d2" -le 25 ]; then
	ok "close is the largest, and the buttons stand 24 px apart"
else bad "close is the largest, and the buttons stand 24 px apart" "widths $mw $xw $cw, centres $d1 and $d2 px apart"; fi
# Under the pointer the maximize circle lights up a step, its own colour gone (no veil over it).
if [ -s "$run/bar-hover.ppm" ]; then
	box "$run/bar-hover.ppm" "$maxhover"; hn=$bn
	box "$run/bar-hover.ppm" "$max"; rn=$bn
else hn=0 rn=0; fi
if [ "$hn" -ge 20 ] && [ "$rn" -lt 5 ]; then ok "under the pointer a button lights up as labwc's"
else bad "under the pointer a button lights up as labwc's" "pixels of $maxhover: $hn, of $max still: $rn"; fi
# Another window took the focus: the three circles fade as labwc's on an inactive window.
if [ -s "$run/bar-off.ppm" ]; then
	box "$run/bar-off.ppm" "$minoff"; on=$bn
	box "$run/bar-off.ppm" "$maxoff"; xon=$bn
	box "$run/bar-off.ppm" "$closeoff"; con=$bn
else on=0 xon=0 con=0; fi
if [ "$on" -ge 20 ] && [ "$xon" -ge 20 ] && [ "$con" -ge 20 ]; then ok "an inactive window's buttons fade as labwc's"
else bad "an inactive window's buttons fade as labwc's" "pixels of $minoff: $on, $maxoff: $xon, $closeoff: $con; $(tail -n 2 "$run/other.log" 2>/dev/null | tr '\n' ' ')"; fi
# The rule for one tab: one tab has no close button, two have theirs.
g1=$(python3 -I "$run/bar.py" "$run/bar.ppm" "" green 2>&1) || g1=
if [ ! -f "$run/bar-finished" ]; then bad "one tab has no close button" "no finished frame was shot"
elif [ "$g1" = 0 ]; then ok "one tab has no close button"
else bad "one tab has no close button" "'$g1' green pixels"; fi
if [ -f "$run/newtab-ok" ]; then
	g2=$(python3 -I "$run/bar.py" "$run/bar2.ppm" "" green 2>&1) || g2=
	case $g2 in '' | *[!0-9]*) g2=0 ;; esac
	if [ "$g2" -ge 10 ]; then ok "with two tabs the selected one has its close button"
	else bad "with two tabs the selected one has its close button" "$g2 green pixels"; fi
	# The first's close shows under the pointer: the green's mean lies left of the second's close.
	x2=$(cut -d' ' -f1 "$run/green2" 2>/dev/null) || x2=0
	xy3=$(python3 -I "$run/bar.py" "$run/bar3.ppm" "" greenxy 2>&1) || xy3="0 0"
	x3=${xy3% *}
	case $x2 in '' | *[!0-9]*) x2=0 ;; esac
	case $x3 in '' | *[!0-9]*) x3=0 ;; esac
	if [ "$x2" -gt 260 ] && [ "$x3" -gt 0 ] && [ "$x3" -lt "$((x2 - 50))" ]; then ok "with two tabs the first one shows its close button under the pointer"
	else bad "with two tabs the first one shows its close button under the pointer" "green at x $x3, the second's close at x $x2"; fi
else
	bad "with two tabs the selected one has its close button" "no second tab: $(head -c 300 "$run/newtab.log" 2>/dev/null)"
	bad "with two tabs the first one shows its close button under the pointer" "no second tab"
fi
[ "$failures" = 0 ]
