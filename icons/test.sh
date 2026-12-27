# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
# shellcheck shell=sh
#
# Test of the installed icon theme, run as root in a clean debian:forky container, with this directory
# at /pkg (tools/ci-build.sh here; Dodotux runs it on its package after install):
#   - the theme's index.theme lists every icon directory there is, each listed one exists, and every
#     directory has a Scale=2 twin (fractional scaling clips icons without them);
#   - no link in the theme dangles, and GTK builds the theme's icon cache without a complaint;
#   - GTK finds our icons by the names applications ask for: the sage folders of Tela, our home and
#     desktop, the sage file manager under Thunar's names, the small drives from 16 to 24 pixels and
#     Kora's above, our trash, our session buttons under Whisker's names; at scale 2 from the
#     Scale=2 directories;
#   - neither GTK 3 nor GTK 4 takes a one-colour icon at 16 or 24 pixels for a plain name that has a
#     coloured one, and both take our one-colour drives, stick and disc at every size, no coloured one;
#   - an action Kora paints pale is there as a one-colour icon too, under Virtual Machine Manager's own names
#     among others (GTK 3 and GTK 4), and GTK draws every such link in the shape of the icon it leads to;
#   - no Tela folder is left blue, and the folders share their colour with our home;
#   - every folder of Tela's, its hard-coloured ones too, and our home and desktop draw their sheet and
#     symbol in the paper of /pkg/colours and keep no other light colour (white in any spelling);
#   - our symbolic icons have no strokes (GTK fills them).
apt-get install -y -qq --no-install-recommends python3-gi gir1.2-gtk-3.0 gir1.2-gtk-4.0 gtk-update-icon-cache >/dev/null

t=/usr/share/icons/Chamarel
idx=$t/index.theme
echo "directories"
sed -n 's/^Directories=//p' "$idx" | tr ',' '\n' > /tmp/listed
[ -s /tmp/listed ] || { echo "index.theme lists no directories"; exit 1; }
cp /tmp/listed /tmp/names
while IFS= read -r d; do
	[ -d "$t/$d" ] || { echo "listed but missing: $d"; exit 1; }
	grep -qx "\\[$d\\]" "$idx" || { echo "listed without a section: $d"; exit 1; }
	case $d in
	*@2) sed -n "/^\\[$(echo "$d" | sed 's/[@/]/\\&/g')\\]\$/,/^\$/p" "$idx" | grep -qx 'Scale=2' \
		|| { echo "$d has no Scale=2"; exit 1; } ;;
	*) grep -qx "$d@2" /tmp/names || { echo "$d has no Scale=2 twin"; exit 1; } ;;
	esac
done < /tmp/listed
(cd "$t" && find . -mindepth 2 -maxdepth 2 \( -type d -o -type l \) | sed 's#^\./##' | sort) > /tmp/ondisk
while IFS= read -r d; do
	grep -qx "$d" /tmp/listed || { echo "on disk but not in index.theme: $d"; exit 1; }
done < /tmp/ondisk

echo "links and cache"
find -L "$t" -type l > /tmp/dangling
[ ! -s /tmp/dangling ] || { echo "dangling links:"; head /tmp/dangling; exit 1; }
gtk-update-icon-cache --force "$t" > /tmp/cache.log 2>&1 || { cat /tmp/cache.log; echo "the icon cache does not build"; exit 1; }
[ -s "$t/icon-theme.cache" ] || { echo "no icon cache after gtk-update-icon-cache"; exit 1; }

echo "lookup"
python3 - "$t" <<'EOF'
import os, sys
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk

root = sys.argv[1]
theme = Gtk.IconTheme.new()
theme.set_custom_theme("Chamarel")
# name, size, scale, the file it must end at (after links), relative to the theme
want = [
    ("folder", 48, 1, "places/scalable/default-folder.svg"),
    ("folder-documents", 48, 1, "places/scalable/default-folder-documents.svg"),
    ("user-home", 48, 1, "places/scalable/default-user-home.svg"),
    ("folder-home", 48, 1, "places/scalable/default-user-home.svg"),
    ("user-desktop", 48, 1, "places/scalable/default-user-desktop.svg"),
    ("desktop", 48, 1, "places/scalable/default-user-desktop.svg"),
    ("org.xfce.thunar", 48, 1, "apps/scalable/file-manager-sage.svg"),
    ("system-file-manager", 48, 1, "apps/scalable/file-manager-sage.svg"),
    ("drive-harddisk", 16, 1, "devices/16/drive-harddisk.svg"),
    ("drive-harddisk", 24, 1, "devices/16/drive-harddisk.svg"),
    ("drive-harddisk", 32, 1, "devices/scalable/drive-harddisk.svg"),
    ("drive-removable-media-usb", 16, 1, "devices/16/drive-removable-media.svg"),
    ("media-optical", 16, 1, "devices/16/media-optical.svg"),
    ("user-trash", 48, 1, "places/scalable/user-trash.svg"),
    ("user-trash", 16, 1, "places/scalable/user-trash.svg"),
    ("user-trash-full", 24, 2, "places/scalable/user-trash-full.svg"),
    # The session buttons of the Applications menu: Whisker asks for xfsm-* first.
    ("xfsm-lock", 16, 1, "actions/16/system-lock-screen.svg"),
    ("xfsm-logout", 16, 1, "actions/16/system-log-out.svg"),
    ("xfsm-reboot", 16, 1, "actions/16/system-restart.svg"),
    ("xfsm-shutdown", 16, 1, "actions/16/system-shutdown.svg"),
    ("xfsm-suspend", 16, 1, "actions/16/system-suspend.svg"),
    ("system-reboot", 16, 1, "actions/16/system-restart.svg"),
    ("computer", 24, 1, "devices/scalable/computer.svg"),
    ("network-workgroup", 24, 1, "places/scalable/default-network.svg"),
    ("org.xfce.panel.showdesktop", 16, 1, "apps/scalable/org.xfce.panel.showdesktop.svg"),
    ("go-home", 16, 1, "actions/16/go-home.svg"),
    ("go-home-symbolic", 16, 2, "actions/symbolic/go-home-symbolic.svg"),
    ("user-home-symbolic", 16, 1, "actions/symbolic/go-home-symbolic.svg"),
    ("folder-network", 16, 1, "places/scalable/default-network.svg"),
    ("emblem-symbolic-link", 16, 1, "emblems/scalable/emblem-symbolic-link.svg"),
]
bad = 0
for name, size, scale, end in want:
    info = theme.lookup_icon_for_scale(name, size, scale, 0)
    got = os.path.realpath(info.get_filename()) if info else None
    if got != os.path.realpath(os.path.join(root, end)):
        print(f"{name} at {size}: {got}, not {end}"); bad = 1
# At scale 2 GTK must take a Scale=2 directory, not stretch a scale-1 one.
for name in ("folder", "user-home", "drive-harddisk"):
    info = theme.lookup_icon_for_scale(name, 16, 2, 0)
    f = info.get_filename() if info else ""
    if "@2/" not in f:
        print(f"{name} at scale 2 comes from {f}, not a Scale=2 directory"); bad = 1
# Where our icon replaces a Kora file of the same name the path alone proves nothing: our icons
# carry theme.py's stamp.
for f in ("devices/scalable/computer.svg", "actions/16/go-home.svg", "actions/symbolic/go-home-symbolic.svg",
          "actions/16/system-shutdown.svg", "places/scalable/user-trash.svg", "places/scalable/user-trash-full.svg",
          "apps/scalable/org.xfce.panel.showdesktop.svg", "places/scalable/default-user-home.svg",
          "emblems/scalable/emblem-symbolic-link.svg", "places/symbolic/drive-harddisk-symbolic.svg",
          "places/symbolic/drive-removable-media-symbolic.svg", "places/symbolic/drive-optical-symbolic.svg"):
    if "Generated by brand/tools/theme.py" not in open(os.path.join(root, f)).read():
        print(f"{f} is not ours"); bad = 1
sys.exit(bad)
EOF

echo "one-colour icons"
cat > /tmp/plain.py <<'EOF'
# Every plain name in a scalable directory, looked up as applications do, at 16 and 24 pixels and at scale
# 1 and 2: none may be taken from a symbolic directory, unless what lies there is a link out of it.
import glob, os, sys
import gi
version, root = sys.argv[1], sys.argv[2]
gi.require_version("Gtk", version)
from gi.repository import Gtk

if version == "4.0":
    theme = Gtk.IconTheme()
    theme.set_theme_name("Chamarel")

    def look(name, size, scale):
        f = theme.lookup_icon(name, None, size, scale, Gtk.TextDirection.LTR, 0).get_file()
        return f.get_path() if f else None
else:
    theme = Gtk.IconTheme.new()
    theme.set_custom_theme("Chamarel")

    def look(name, size, scale):
        info = theme.lookup_icon_for_scale(name, size, scale, 0)
        return info.get_filename() if info else None
names = sorted({os.path.basename(f)[:-4] for f in glob.glob(f"{root}/*/scalable/*.svg")
                if not f.endswith(("symbolic.svg", "symbolic-rtl.svg"))})
if len(names) < 1000 or "folder" not in names:
    sys.exit(f"GTK {version}: too few plain names to check: {len(names)}")
bad = {}
for name in names:
    for size in (16, 24):
        for scale in (1, 2):
            f = look(name, size, scale)
            if f is None:
                sys.exit(f"GTK {version}: {name} at {size} is not found")
            if "/symbolic" in f and "/symbolic" in os.path.realpath(f):
                bad.setdefault(name, []).append(f"{size}@{scale}")
for name, at in bad.items():
    print(f"GTK {version}: {name} is a one-colour icon at {' '.join(at)}")
# The other way round: the one-colour drives are ours at every size, never a coloured drive GTK would paint
# whole with the text colour.
for ours, names in (("harddisk", "harddisk harddisk-root harddisk-system harddisk-solidstate harddisk-ieee1394 multidisk"),
                    ("removable-media", "removable-media removable-media-usb"), ("optical", "optical")):
    for name in [f"drive-{n}-symbolic" for n in names.split()] + (["media-optical-symbolic"] if ours == "optical" else []):
        for size in (16, 20, 24, 32, 48):
            for scale in (1, 2):
                f = os.path.realpath(look(name, size, scale) or "/")
                if f != os.path.realpath(f"{root}/places/symbolic/drive-{ours}-symbolic.svg"):
                    print(f"GTK {version}: {name} at {size}@{scale} is {f}, not our one-colour icon"); bad[name] = 1
# Actions Kora has no one-colour icon of: their pale one, under the one-colour name; not one of two colours.
for name in ("vm_new", "icon_console", "gtk-save"):
    for size in (16, 24):
        f = os.path.realpath(look(f"{name}-symbolic", size, 1) or "/")
        if f != os.path.realpath(f"{root}/actions/16/{name}.svg"):
            print(f"GTK {version}: {name}-symbolic at {size} is {f}, not the icon of {name}"); bad[name] = 1
if os.path.lexists(f"{root}/actions/symbolic/layer-delete-symbolic.svg"):
    print("layer-delete, an icon of two colours, has a one-colour link"); bad["layer-delete"] = 1
sys.exit(1 if bad else 0)
EOF
bad=
for v in 3.0 4.0; do python3 -I /tmp/plain.py "$v" "$t" 2>/tmp/plain.err || { cat /tmp/plain.err; bad=1; }; done
[ -z "$bad" ] || exit 1
cat > /tmp/twins.py <<'EOF'
# Every one-colour icon that is a link to an action's pale one: GTK 3 draws it in the same shape.
import glob, os, sys
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GdkPixbuf, Gio, Gtk

root = sys.argv[1]
theme = Gtk.IconTheme.new()
theme.set_custom_theme("Chamarel")


def shape(p):
    data, stride = p.get_pixels(), p.get_rowstride()
    return [data[y * stride + x * 4 + 3] for y in range(p.get_height()) for x in range(p.get_width())]


links = [f for f in glob.glob(f"{root}/actions/symbolic/*-symbolic.svg") if os.path.islink(f) and os.readlink(f).startswith("../16/")]
if len(links) < 1000:
    sys.exit(f"too few links to check: {len(links)}")
bad = []
for f in links:
    icon = Gio.FileIcon.new(Gio.File.new_for_path(f))
    drawn, symbolic = theme.lookup_by_gicon(icon, 32, Gtk.IconLookupFlags.FORCE_SIZE).load_symbolic(Gdk.RGBA(0, 0, 0, 1), None, None, None)
    want, got = shape(GdkPixbuf.Pixbuf.new_from_file_at_size(os.path.realpath(f), 32, 32)), shape(drawn)
    if not symbolic or len(want) != len(got) or not sum(want) or sum(abs(a - b) for a, b in zip(want, got)) > 0.05 * sum(want):
        bad.append(os.path.basename(f))
if bad:
    sys.exit(f"{len(bad)} one-colour icons drawn otherwise than the icon they lead to: {' '.join(sorted(bad)[:10])}")
EOF
python3 -I /tmp/twins.py "$t" 2>/tmp/twins.err || { cat /tmp/twins.err; exit 1; }

echo "colour"
p=$t/places/scalable
rc=0; blue=$(grep -l -i '#5294e2' "$p"/*.svg) || rc=$?
[ "$rc" -le 1 ] || { echo "could not read the folders ($rc)"; exit 2; }
[ -z "$blue" ] || { echo "Tela blue left in: $blue"; exit 1; }
c=$(grep -o 'fill="#[0-9A-Fa-f]\{6\}"' "$p/default-user-home.svg" | sed -n 1p)
if [ -z "$c" ] || ! grep -q "$c" "$p/default-folder.svg"; then
	echo "the folders are not in the colour of our home ($c)"; exit 1
fi
# One paper everywhere, no white left: every folder of Tela's (an icon holding Tela's sheet path or the
# folder colour; Kora's folders hold neither) and our home and desktop draw their sheet and symbol in
# the paper (a symbol in currentColor takes the colour of its class) and keep no other light colour
# (every channel at least F0, in any spelling: #fff, #ffffffff, rgb(255, 255, 255), white). The check
# reads the SVG it knows (shapes, groups, gradients, one-class style rules) and refuses the rest:
# exit 2, could not check, and the icon named.
folder=$(sed -n 's/^folder=//p' /pkg/colours); paper=$(sed -n 's/^paper=//p' /pkg/colours)
[ -n "$folder" ] && [ -n "$paper" ] || { echo "no folder or paper in /pkg/colours"; exit 2; }
rc=0; python3 -I - "$p" "$folder" "$paper" > /tmp/paper <<'EOF' || rc=$?
import os, re, sys
import xml.etree.ElementTree as ET
places, folder, paper = sys.argv[1], sys.argv[2].upper(), sys.argv[3].upper()
SHEET = 'd="m11.016 13.984'


SVG = "{http://www.w3.org/2000/svg}"
# What the check reads, by element: anything else in SVG's namespace is refused (elements of other
# namespaces, an editor's notes, are not drawn and are passed over).
SHAPES = {"path", "rect", "circle", "ellipse", "polygon", "polyline"}
GROUPS = {"svg", "g"}
DEFINITIONS = {"defs", "linearGradient", "radialGradient", "stop"}
QUIET = {"title", "desc", "metadata", "style"}
PAINT = ("fill", "stroke", "color", "stop-color")
NAMED = {"white": "#FFFFFF", "black": "#000000"}


class Unread(Exception):
    # SVG the check does not read: refused rather than guessed at
    pass


def norm(value, where):
    # a paint as #RRGGBB (from #rgb, #rgba, #rrggbbaa, rgb(), white, black), none, currentcolor or a
    # url(#id); anything else (inherit, !important, a percentage, another name) is refused
    v = value.strip()
    m = re.fullmatch(r"#([0-9a-fA-F]{3,4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})", v)
    if m:
        h = m.group(1)
        return "#" + ("".join(c * 2 for c in h[:3]) if len(h) in (3, 4) else h[:6]).upper()
    m = re.fullmatch(r"rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(,\s*[\d.]+\s*)?\)", v)
    if m:
        return "#%02X%02X%02X" % tuple(min(int(x), 255) for x in m.groups()[:3])
    if v.lower() in NAMED:
        return NAMED[v.lower()]
    if v.lower() in ("none", "currentcolor"):
        return v.lower()
    if re.fullmatch(r"url\(#[\w.-]+\)", v):
        return v
    raise Unread(f"{where}: '{value.strip()}'")


def declarations(body, where):
    # "prop: value; ..." with every paint normalised; !important and inherit refused
    out = {}
    for d in body.split(";"):
        if not d.strip():
            continue
        if ":" not in d:
            raise Unread(f"{where}: '{d.strip()}'")
        k, v = (x.strip() for x in d.split(":", 1))
        if "!" in v or v.lower() == "inherit":
            raise Unread(f"{where}: '{k}: {v}'")
        out[k] = norm(v, f"{k} in {where}") if k in PAINT else v
    return out


def sheet_rules(root):
    # the icon's style sheet: rules for one class each, read once comments are taken out
    rules = {}
    for style in (el for el in root.iter() if el.tag in (SVG + "style", "style")):
        body = re.sub(r"/\*.*?\*/", "", style.text or "", flags=re.S)
        for selector, block in re.findall(r"([^{}]*)\{([^{}]*)\}", body):
            if not re.fullmatch(r"\.[A-Za-z][\w-]*", selector.strip()):
                raise Unread(f"a style rule for '{selector.strip()}'")
            rules.setdefault(selector.strip()[1:], {}).update(declarations(block, f"rule {selector.strip()}"))
        rest = re.sub(r"([^{}]*)\{([^{}]*)\}", "", body).strip()
        if rest:
            raise Unread(f"style sheet text '{rest[:40]}'")
    return rules


def drawn(root):
    # every paint of the icon, normalised ("paint", value), and what its sheet and its symbol are
    # painted with, as SVG draws them: an inline style wins over the style sheet's rule for the
    # element's class, which wins over a presentation attribute, which wins over what the parent
    # passes down; currentcolor is the color there. ("sheet", fill) for Tela's sheet, ("symbol
    # fill"/"symbol stroke", paint) for every shape in or of the ColorScheme-Background class.
    rules = sheet_rules(root)

    def walk(el, fill, stroke, color, symbol, drawing):
        if not el.tag.startswith(SVG) and el.tag.startswith("{"):
            return  # another namespace: not drawn
        tag = el.tag.split("}")[-1]
        if tag not in SHAPES | GROUPS | DEFINITIONS | QUIET:
            raise Unread(f"<{tag}>")
        if tag in QUIET:
            return
        inline = declarations(el.get("style", ""), f"<{tag}> style")
        by_class = {}
        for c in el.get("class", "").split():
            by_class.update(rules.get(c, {}))
            symbol = symbol or c == "ColorScheme-Background"
        attrs = {k: norm(el.attrib[k], f"{k} of <{tag}>") for k in PAINT if k in el.attrib}
        for v in list(inline.values()) + list(by_class.values()) + list(attrs.values()):
            if isinstance(v, str) and v.startswith("#"):
                yield "paint", v

        def value(prop, inherited):
            for source in (inline, by_class, attrs):
                if prop in source:
                    return source[prop]
            return inherited
        color, fill, stroke = value("color", color), value("fill", fill), value("stroke", stroke)
        drawing = drawing and tag not in DEFINITIONS
        if drawing and tag in SHAPES:
            for kind, paint in (("fill", fill), ("stroke", stroke)):
                if paint == "none":
                    continue
                painted = color if paint == "currentcolor" else paint
                if kind == "fill" and el.get("d", "").startswith(SHEET[len('d="'):]):
                    yield "sheet", painted
                elif symbol:
                    yield f"symbol {kind}", painted
        for child in el:
            yield from walk(child, fill, stroke, color, symbol, drawing)
    yield from walk(root, "#000000", "none", "#000000", False, True)


def light(h):
    return all(int(h[i:i + 2], 16) >= 0xF0 for i in (1, 3, 5))


n, bad, unchecked = 0, [], []
for name in sorted(os.listdir(places)):
    f = os.path.join(places, name)
    if not name.endswith(".svg") or os.path.islink(f):
        continue
    text = open(f).read()
    if SHEET not in text and folder not in text.upper():
        continue
    n += 1
    try:
        for part, painted in drawn(ET.fromstring(text)):
            if part == "paint":
                if light(painted) and painted != paper:
                    bad.append(f"{name}: a light colour {painted}")
            elif not painted.startswith("#"):
                bad.append(f"{name}: the {part} is {painted}")
            elif painted != paper:
                bad.append(f"{name}: the {part} is {painted}")
    except ET.ParseError as e:
        unchecked.append(f"{name}: not readable as XML: {e}")
    except Unread as e:
        unchecked.append(f"{name}: SVG the check does not read ({e}): look at it by hand, teach the check")
    except Exception as e:  # a failure of the check itself is called that, not the icon's
        unchecked.append(f"{name}: the check failed on it: {type(e).__name__}: {e}")
print(n)
for b in bad:
    print("bad " + b)
for u in unchecked:
    print("unchecked " + u)
sys.exit(2 if unchecked else 1 if bad else 0)
EOF
# (a failure to read the folders prints no count, which the next line refuses)
[ "$(sed -n 1p /tmp/paper)" -gt 60 ] || { echo "too few folders to check: $(sed -n 1p /tmp/paper)"; exit 2; }
[ "$rc" != 2 ] || { echo "could not check the folders:"; sed -n 's/^unchecked //p' /tmp/paper | head -n 20; exit 2; }
[ "$rc" = 0 ] || { echo "the folders are not one paper ($paper):"; sed -n 's/^bad //p' /tmp/paper | head -n 20; exit 1; }
# The trash is ours, never Tela's (the owner turned Tela's down).
! grep -q 'ColorScheme' "$p/user-trash.svg" || { echo "the trash is Tela's"; exit 1; }
# GTK fills every shape of a symbolic icon with the text colour, so a stroked line would come out
# as a filled blob: our symbolic icons are drawn with fills only.
for f in actions/symbolic/go-home places/symbolic/drive-harddisk places/symbolic/drive-removable-media places/symbolic/drive-optical; do
	! grep -q 'stroke[a-z-]*="' "$t/$f-symbolic.svg" || { echo "$f-symbolic.svg draws with stroke: GTK would fill it"; exit 1; }
done
# A one-colour name that leads to a coloured device is painted whole, a blot (drives came out so).
find "$t" -name '*-symbolic.svg' -type l -exec readlink -f {} + | sort -u > /tmp/ends
[ -s /tmp/ends ] || { echo "no links of symbolic names to check"; exit 2; }
! grep -E '/devices/(16|scalable)/' /tmp/ends || { echo "one-colour names lead to these coloured devices"; exit 1; }
echo "icon theme test: ok"
