# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
# shellcheck shell=sh
#
# Test of the installed themes, run as root in a clean debian:forky container, with adw-gtk3 installed
# alongside and this directory at /pkg (tools/ci-build.sh here; Dodotux runs it on its package after
# install):
#   - every theme in themes.list is installed whole: index.theme, GTK 3, GTK 4 and labwc parts;
#   - GTK 3 and GTK 4 load each theme's CSS, adw-gtk3 under it included, without a parsing error:
#     GTK skips what it cannot parse in silence, and the theme just looks wrong;
#   - the labwc themerc holds no unfilled role and no line labwc cannot read as "key: value";
#   - every title-bar button labwc looks for is there, at rest and under the pointer, active and
#     inactive, as well-formed SVG: a circle of its colour (minimize mango, maximize lagoon, close
#     flamboyant and larger), faded on an inactive window and a step lighter under the pointer, with no
#     symbol at rest and its symbol under the pointer in a darker tone of its own hue (min-sym, max-sym,
#     close-sym), as the theme's apps.css of the same palette variant names them;
#   - GTK 3 header bars are 32 px (33 with the bottom border): measured in real windows under
#     Labwc (Debian's, headless): one with a button, a search entry and room for a subtitle, one
#     with a subtitle shown, the file chooser's and one in a stack that is its window's title bar
#     (as wdisplays has it); the subtitle shown lies whole inside its bar,
#     and the close button is 20 px; a list row with a subtitle is as tall as under adw-gtk3;
#   - a selected row of a navigation sidebar, of a tree view in a sidebar (Thunar's side pane) and
#     of the places sidebar (file dialogs) starts with a 3 px bar of the theme's sel-mark, straight
#     from the row's top, then the selection colour (drawn on its own with cairo; GTK 3; their
#     contrast is theme.py's); the places row keeps both while pressed (state flag set by hand).
#     Which of the test's windows labwc treats as focused is not up to the test (present() and the
#     order of showing did not make the places window active), so a selected row under the pointer
#     in a focused GTK 3 window is read, not measured; checks whose rules differ by focus expect the
#     colour of the state the widget is in;
#   - the window's buttons of a GTK 3 and a GTK 4 title bar are read by their own shape, drawn alone:
#     the colour most of each circle has is its colour in its state (faded when the bar is unfocused,
#     a step lighter under the pointer, unfocused too, a step darker pressed); at rest, focused or not,
#     no symbol is drawn on it (no colour inside lies off the circle's) and GTK styles the symbol
#     see-through; under the pointer and pressed a symbol is drawn in a darker tone of the button's
#     own hue (the colour inside farthest from the circle's lies on the way to min-sym, max-sym or
#     close-sym, pressed *-sym-press, and GTK styles it so, whole), a GTK 3 circle's edge has no rim of black (drawn on white four
#     times over), close is wider than the other two by 3 px or more; they
#     stand 24 px apart, centre to centre (the session's layout, minimize, maximize, close);
#   - a button in a GTK 4 title bar stands in its middle, as far from the top as from the bottom (GTK 3's
#     4 px above and below is read, not measured: the test's header bars place a button in the middle
#     with or without them);
#   - a notification card as xfce4-notifyd builds one is the shell's surface and text, as the
#     Applications menu (dark in Chamarel and Chamarel-Night, light in Chamarel-Day), its body set
#     apart from its summary and its first action standing out (GTK 3, read from the style);
#   - a button in a menu the panel opens (the sound menu's previous, play and next) is the shell's
#     button with its symbol in the shell's text, not a plate of the applications' layer (GTK 3,
#     read from the style);
#   - a panel comes to rest after a change of font: a window that handles its style as xfce4-panel's does
#     (its own CSS taken off and put back on every change of style) gets no more changes once the new
#     font is in, where a transition of the theme's would start the next one for ever (GTK 3);
#   - an action's icon on a button, in a tool bar and in a menu is drawn in the text's colour, whatever is
#     painted into its file, and a program's keeps its own in the panel, in the Applications menu and in a
#     menu's submenu (GTK 3; GTK 4: on a button);
#   - the colours our own applications ask the theme for by name (hover, line, muted) are there in GTK 3
#     and GTK 4;
#   - the default button of a title bar (the file chooser's Open) is drawn in the theme's title-btn
#     with its label in title-btn-fg, a step darker under the pointer and two pressed, not in the
#     accent, which is the bar's own colour by day (GTK 3; measured in an unfocused window);
#   - GTK 4: a header bar is 33 px (32 and the bottom line, as GTK 3's) whatever stands in it: nothing
#     but the window's buttons, nothing but its title, an entry, a switch, a spin button, a drop-down,
#     a menu button, a title with a subtitle (whose glyphs lie whole inside the bar), buttons in a box,
#     a button and an entry three levels down, a button and a menu button five levels down, an entry
#     and a spin button linked with a button (all as tall as it), a stack switcher or a search entry
#     as the title, and a ladder: a button, an entry, a spin button and a switch, alone and in a
#     linked group, at each level the rules reach (1, the title, to 6); and the file chooser's bar;
#     each control and the close button stands in its
#     middle; a button, an entry, a spin button and a subtitle in a menu the bar opens, and the search
#     entry and a button of the emoji chooser an entry in the bar opens, are as tall as under adw-gtk3
#     alone (and both opened); the window's buttons are read as GTK 3's (above); it draws a
#     suggested button in the theme's accent, not in libadwaita's blue, accent text
#     (an .accent label) in the theme's accent, not darkened, and a selected navigation-sidebar row
#     in the selection colour under the pointer and while pressed. Accent text in a title bar is
#     the accent, the bar's own sea by day: rare, and left so (an override reached the bar's menus).
apt-get install -y -qq --no-install-recommends python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-gtk-4.0 libxml2-utils \
	labwc fonts-noto-core >/dev/null

themes=$(grep -v -e '^#' -e '^$' /pkg/themes.list | while read -r t _; do echo "$t"; done)
[ -n "$themes" ] || { echo "no theme in themes.list"; exit 1; }

echo "files"
for t in $themes; do
	d=/usr/share/themes/$t
	for f in index.theme gtk-3.0/gtk.css gtk-3.0/apps.css gtk-3.0/shell.css gtk-3.0/titlebars.css \
		gtk-4.0/gtk.css gtk-4.0/apps.css gtk-4.0/gtk4.css labwc/themerc; do
		[ -s "$d/$f" ] || { echo "$t: missing $f"; exit 1; }
	done
done

echo "labwc"
for t in $themes; do
	f=/usr/share/themes/$t/labwc/themerc
	! grep -n '@@' "$f" || { echo "$t: unfilled role"; exit 1; }
	rc=0; bad=$(grep -v -e '^#' -e '^$' -e '^[a-z][a-z0-9.-]*: [^ ]' "$f") || rc=$?
	[ "$rc" -le 1 ] || { echo "$t: could not read $f"; exit 2; }
	[ -z "$bad" ] || { echo "$t: lines labwc cannot read: $bad"; exit 1; }
done

echo "buttons"
for t in $themes; do
	for b in close close_hover iconify iconify_hover max max_hover max_toggled max_toggled_hover; do
		for s in active inactive; do
			f=/usr/share/themes/$t/labwc/$b-$s.svg
			[ -s "$f" ] || { echo "$t: missing button $b-$s.svg"; exit 1; }
			xmllint --noout "$f" || { echo "$t: $b-$s.svg is not well-formed"; exit 1; }
			! grep -q '@@' "$f" || { echo "$t: $b-$s.svg has an unfilled role"; exit 1; }
		done
	done
	# Each button is a circle of its colour, as the GTK title bars draw them (the colours the theme's
	# apps.css names, of the same palette variant as its labwc buttons): at rest a clean circle, no
	# symbol; under the pointer a circle a step lighter (*-hover) with its symbol whole in its own deep
	# tone (*-sym); an inactive window's circle is faded with no symbol, its hover the same lighter step
	# with the symbol; close the larger circle; each button 22 px wide in a 22 x 26
	# view box, 2 px apart (centres 24 px apart, as GTK's).
	rc=0; bad=$(python3 - "/usr/share/themes/$t" <<'EOF'
import re, sys
import xml.etree.ElementTree as ET
d = sys.argv[1]
named = dict(re.findall(r"@define-color (chamarel_[a-z_]+) (#[0-9A-Fa-f]{6});", open(d + "/gtk-3.0/apps.css").read()))
c = lambda n: named.get("chamarel_" + n, "?").upper()
want_r = {"iconify": "7", "max": "7", "max_toggled": "7", "close": "9"}
role = {"iconify": "min", "max": "max", "max_toggled": "max", "close": "close"}
bad = []
for b, r in want_r.items():
    sym = c(role[b] + "_sym")
    for s, fill, strokes_want in (("active", c(role[b]), set()), ("hover-active", c(role[b] + "_hover"), {sym}),
                                  ("inactive", c(role[b] + "_off"), set()), ("hover-inactive", c(role[b] + "_hover"), {sym})):
        name = f"{b}_hover-{s[6:]}" if s.startswith("hover") else f"{b}-{s}"
        root = ET.parse(f"{d}/labwc/{name}.svg").getroot()
        circles = [e for e in root.iter() if e.tag.endswith("circle")]
        strokes = {e.get("stroke", "").upper() for e in root.iter() if e.get("stroke")}
        if len(circles) != 1 or circles[0].get("fill", "").upper() != fill or circles[0].get("r") != r:
            bad.append(f"{name}: circle {[(e.get('fill'), e.get('r')) for e in circles]}, want {fill} r {r}")
        if strokes != strokes_want or (not strokes_want and len(list(root)) != 1):
            bad.append(f"{name}: symbol {sorted(strokes)}, want {sorted(strokes_want) or 'none'}")
        if root.get("viewBox") != "0 0 22 26" or (circles and circles[0].get("cx") != "11"):
            bad.append(f"{name}: viewBox {root.get('viewBox')}, cx {circles[0].get('cx') if circles else None}, want 0 0 22 26 and 11")
# 22 px buttons 2 px apart: their centres 24 px apart, as GTK's
rc = dict(l.split(": ", 1) for l in open(d + "/labwc/themerc").read().splitlines() if ": " in l and not l.startswith("#"))
if (rc.get("window.button.width"), rc.get("window.button.spacing")) != ("22", "2"):
    bad.append(f"themerc: button width {rc.get('window.button.width')}, spacing {rc.get('window.button.spacing')}, want 22 and 2")
print("; ".join(bad))
EOF
) || rc=$?
	[ "$rc" = 0 ] || { echo "$t: could not read its labwc buttons"; exit 2; }
	[ -z "$bad" ] || { echo "$t: labwc buttons off the theme's round buttons: $bad"; exit 1; }
done

echo "gtk"
for v in 3.0 4.0; do
	for t in $themes; do
		python3 - "$v" "/usr/share/themes/$t/gtk-$v/gtk.css" <<'EOF'
import sys
import gi
gi.require_version("Gtk", sys.argv[1])
from gi.repository import Gtk
errors = []
provider = Gtk.CssProvider()
provider.connect("parsing-error", lambda p, section, error: errors.append(
    f"{section.get_file().get_path() if section.get_file() else '?'}: {error.message}"))
try:
    provider.load_from_path(sys.argv[2])
except Exception as e:  # GTK 3 raises on the first error as well as signalling it
    errors.append(str(e))
for e in errors:
    print(f"GTK {sys.argv[1]}: {sys.argv[2]}: {e}")
sys.exit(1 if errors else 0)
EOF
	done
done

echo "named colours"
for t in $themes; do
	for v in 3.0 4.0; do
		for c in hover line muted; do
			grep -Eqx "@define-color chamarel_$c #[0-9A-Fa-f]{6};" "/usr/share/themes/$t/gtk-$v/apps.css" ||
				{ echo "$t: GTK $v has no colour named chamarel_$c"; exit 1; }
		done
	done
done

echo "panel at rest"
panel=$(mktemp -d)
cat > "$panel/panel.py" <<'EOF'
# Print how often the style of a panel's window changed in the 1.5 s from a change of the font, and in the
# 3 s after them. The window does what xfce4-panel 4.20's does whenever its style changes
# (panel_base_window_reset_background_css): takes its own CSS off, reads the background, puts CSS back.
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import GLib, Gtk


class Panel(Gtk.Window):
    __gtype_name__ = "Panel"
    changes = 0
    css = None

    def do_style_updated(self):
        Gtk.Window.do_style_updated(self)
        self.changes += 1
        if self.css is None:
            return
        context = self.get_style_context()
        context.remove_provider(self.css)
        background = context.get_property("background-color", Gtk.StateFlags.NORMAL)
        self.css.load_from_data((".xfce4-panel.background { border-style: solid none none none; "
                                 "border-width: 1px; border-color: shade(%s, 0.7); }" % background.to_string()).encode())
        context.add_provider(self.css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)


settings = Gtk.Settings.get_default()
settings.set_property("gtk-font-name", "Noto Sans 10")
window = Panel()
window.css = Gtk.CssProvider()
for c in ("panel", "xfce4-panel"):
    window.get_style_context().add_class(c)
window.add(Gtk.Button(label="Menu"))
window.show_all()
counts = []


def change():
    counts.append(window.changes)
    settings.set_property("gtk-font-name", "Noto Sans 11")
    return False


def note():
    counts.append(window.changes)
    return False


def report():
    print(counts[1] - counts[0], window.changes - counts[1], flush=True)
    Gtk.main_quit()
    return False


GLib.timeout_add(1500, change)
GLib.timeout_add(3000, note)
GLib.timeout_add(6000, report)
Gtk.main()
EOF
for t in $themes; do
	mkdir -m 700 "$panel/$t.run"
	XDG_RUNTIME_DIR="$panel/$t.run" WLR_BACKENDS=headless WLR_RENDERER=pixman GTK_THEME=$t LANG=C.UTF-8 \
		timeout 60 labwc -s "sh -c 'python3 $panel/panel.py > $panel/$t 2>$panel/$t.err; labwc --exit'" \
		> "$panel/$t.log" 2>&1 &
done
wait
for t in $themes; do
	read -r changed after < "$panel/$t" || { echo "$t: no measure of the panel"; tail -n 5 "$panel/$t.err" "$panel/$t.log"; exit 1; }
	[ "$changed" -gt 0 ] || { echo "$t: the change of font did not reach the panel's window: nothing measured"; exit 1; }
	[ "$after" = 0 ] || { echo "$t: the panel does not come to rest after a change of font: its style changed $after times in 3 s"; exit 1; }
done

echo "icons on buttons"
icons=$(mktemp -d)
mkdir -p "$icons/data/icons/Probe/16"
# An icon theme of the test's own: a pale action and a coloured program, each with a one-colour twin, and a
# pale action without one.
cat > "$icons/data/icons/Probe/index.theme" <<'EOF'
[Icon Theme]
Name=Probe
Comment=The icons of the test
Directories=16

[16]
Size=16
Type=Scalable
MinSize=8
MaxSize=64
EOF
square() { # NAME COLOUR: an icon filled with the colour
	printf '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><path fill="%s" d="M0 0h16v16H0z"/></svg>\n' \
		"$2" > "$icons/data/icons/Probe/16/$1.svg"
}
square act '#dfdfdf'; square act-symbolic '#000000'
square prog '#ff7900'; square prog-symbolic '#000000'
square lone '#dfdfdf'
cat > "$icons/icons.py" <<'EOF'
# Print what is wrong with the icons on buttons and in menus of GTK (argument: 3.0 or 4.0), or "icons". An
# action's icon is drawn in the text's colour, whatever is painted into its file; a program's keeps its own
# in the panel, in the Applications menu and in a menu's submenu; one without a one-colour twin is drawn as
# it is. Menus are never opened: their icons are laid out and drawn by hand.
import sys
import gi
version = sys.argv[1]
gi.require_version("Gtk", version)
gi.require_version("Gdk", version)
from gi.repository import Gdk, GLib, Gtk

PROG, PALE = (255, 121, 0), (223, 223, 223)
bad = []


def hx(c):
    return "%02X%02X%02X" % c if c else "none"


def rgb(c):
    return tuple(round(v * 255) for v in (c.red, c.green, c.blue))


def judge(what, got, want):
    if got is None or want is None or max(abs(a - b) for a, b in zip(got, want)) > 2:
        bad.append(f"{what} is {hx(got)}, not {hx(want)}")


def gtk3():
    import cairo
    size = Gtk.IconSize.BUTTON

    def window(*classes, name=None):
        w = Gtk.OffscreenWindow()
        for c in classes:
            w.get_style_context().add_class(c)
        if name:
            w.set_name(name)
        box = Gtk.Box()
        w.add(box)
        return w, box

    def image_in(widget):
        if isinstance(widget, Gtk.Image):
            return widget
        found = []
        if isinstance(widget, Gtk.Container):
            widget.forall(lambda child: found.append(image_in(child)))
        return next((f for f in found if f is not None), None)

    def middle(image, lay_out=False):
        if lay_out:
            image.realize()
            image.get_preferred_size()
            place = Gdk.Rectangle()
            place.width = place.height = 16
            image.size_allocate(place)
            image.map()
        a = image.get_allocation()
        surface = cairo.ImageSurface(cairo.FORMAT_RGB24, a.width, a.height)
        image.draw(cairo.Context(surface))
        surface.flush()
        data, at = surface.get_data(), a.height // 2 * surface.get_stride() + 4 * (a.width // 2)
        return tuple(data[at + i] for i in (2, 1, 0))

    def text_of(image):
        return rgb(image.get_style_context().get_color(image.get_state_flags()))

    def menu_item(icon):
        item, image = Gtk.MenuItem(), Gtk.Image.new_from_icon_name(icon, Gtk.IconSize.MENU)
        item.add(image)
        return item, image

    app, box = window()
    toolbar, tool = Gtk.Toolbar(), Gtk.ToolButton(icon_name="act")
    toolbar.set_size_request(80, -1)
    toolbar.insert(tool, -1)
    button, lone = (Gtk.Button.new_from_icon_name(n, size) for n in ("act", "lone"))
    bar = Gtk.MenuBar()
    top, top_image = menu_item("act")
    bar.append(top)
    for w in (toolbar, button, lone, bar):
        box.add(w)
    panel, panel_box = window("xfce4-panel")
    whisker, whisker_box = window(name="whiskermenu-window")
    kept = []
    for where, b in (("the panel", panel_box), ("the Applications menu", whisker_box)):
        prog = Gtk.Button.new_from_icon_name("prog", size)
        b.add(prog)
        kept.append((where, prog))
    # Menus: the bar's own, a right click's with a submenu, and ones the panel and the Applications menu open
    menus = []
    for where, anchor, icon in (("a menu of the bar", top, "act"), ("a menu", None, "act"),
                                ("a menu the panel opens", kept[0][1], "prog"),
                                ("a menu the Applications menu opens", kept[1][1], "prog")):
        menu = Gtk.Menu()
        if anchor is top:
            top.set_submenu(menu)
        elif anchor is not None:
            menu.attach_to_widget(anchor, None)
        item, image = menu_item(icon)
        menu.append(item)
        sub = Gtk.Menu()
        item.set_submenu(sub)
        sub_item, sub_image = menu_item("prog")
        sub.append(sub_item)
        menu.show_all()
        sub.show_all()
        menus.append((menu, f"an icon in {where}", image, None if icon == "act" else PROG))
        menus.append((sub, f"a program's icon in the submenu of {where}", sub_image, PROG))
    for w in (app, panel, whisker):
        w.show_all()

    def report():
        for what, w in (("an action in a tool bar", tool), ("an action on a button", button), ("an action in a menu bar", top)):
            image = image_in(w)
            judge(what, middle(image), text_of(image))
        judge("an action without a one-colour twin", middle(image_in(lone)), PALE)
        for where, prog in kept:
            judge(f"a program's icon in {where}", middle(image_in(prog)), PROG)
        for _, what, image, want in menus:
            judge(what, middle(image, lay_out=True), want or text_of(image))
    return report


def gtk4():
    gi.require_version("Graphene", "1.0")
    from gi.repository import Graphene
    window = Gtk.Window()
    box = Gtk.Box()
    act, lone = (Gtk.Button.new_from_icon_name(n) for n in ("act", "lone"))
    for w in (act, lone):
        box.append(w)
    window.set_child(box)
    window.present()

    def middle(image):
        paintable = Gtk.WidgetPaintable.new(image)
        w, h = paintable.get_intrinsic_width(), paintable.get_intrinsic_height()
        snapshot = Gtk.Snapshot()
        paintable.snapshot(snapshot, w, h)
        texture = image.get_native().get_renderer().render_texture(snapshot.to_node(), Graphene.Rect().init(0, 0, w, h))
        down = Gdk.TextureDownloader.new(texture)
        down.set_format(Gdk.MemoryFormat.R8G8B8A8)
        data, stride = down.download_bytes()
        at = h // 2 * stride + 4 * (w // 2)
        return tuple(data.get_data()[at:at + 3])

    def report():
        image = act.get_child()
        judge("an action on a button", middle(image), rgb(image.get_color()))
        judge("an action without a one-colour twin", middle(lone.get_child()), PALE)
    return report


if version == "4.0":
    Gtk.init()
Gtk.Settings.get_default().set_property("gtk-icon-theme-name", "Probe")
report = gtk3() if version == "3.0" else gtk4()
loop = GLib.MainLoop()


def done():
    try:
        report()
        print("; ".join(bad) or "icons", flush=True)
    finally:
        loop.quit()
    return False


GLib.timeout_add(1500, done)
loop.run()
EOF
for t in $themes; do
	mkdir -m 700 "$icons/$t.run"
	XDG_RUNTIME_DIR="$icons/$t.run" XDG_DATA_HOME="$icons/data" WLR_BACKENDS=headless WLR_RENDERER=pixman GTK_THEME=$t \
		GSK_RENDERER=cairo LANG=C.UTF-8 timeout 60 labwc -s "sh -c 'for v in 3.0 4.0; do
			python3 $icons/icons.py \$v > $icons/$t.\$v 2>$icons/$t.\$v.err; done; labwc --exit'" > "$icons/$t.log" 2>&1 &
done
wait
for t in $themes; do
	for v in 3.0 4.0; do
		read -r seen < "$icons/$t.$v" || { echo "$t: no measure of GTK $v's icons"; tail -n 5 "$icons/$t.$v.err" "$icons/$t.log"; exit 1; }
		[ "$seen" = icons ] || { echo "$t: GTK $v draws icons in the wrong colour: $seen"; exit 1; }
	done
done

echo "title bars"
run=$(mktemp -d)
mkdir -p "$run/xdg"
chmod 700 "$run/xdg"
cat > "$run/bars.py" <<'EOF'
# Print the heights of four GTK 3 header bars: one with a button, a search entry and room for a
# subtitle (the default), one showing a subtitle, the file chooser's, and one in a stack that is its
# window's title bar.
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gio, GLib, Gtk

# the window's buttons the Dodo session shows (dodo-session's gschema override)
Gtk.Settings.get_default().set_property("gtk-decoration-layout", ":minimize,maximize,close")
bars = []
for subtitle in (None, "~/Documents"):
    window = Gtk.Window()
    bar = Gtk.HeaderBar(title="Title", subtitle=subtitle, show_close_button=True)
    bar.pack_start(Gtk.Button(label="Open"))
    if subtitle is None:
        bar.pack_end(Gtk.SearchEntry())
    window.set_titlebar(bar)
    window.show_all()
    bars.append(bar)
chooser = Gtk.FileChooserDialog(title="Open", action=Gtk.FileChooserAction.OPEN, use_header_bar=1)
chooser.add_buttons("Cancel", Gtk.ResponseType.CANCEL, "Open", Gtk.ResponseType.ACCEPT)
chooser.set_default_response(Gtk.ResponseType.ACCEPT)
chooser.show_all()
chooser.set_response_sensitive(Gtk.ResponseType.ACCEPT, True)
bars.append(chooser.get_header_bar())
# A title bar that is a stack switching header bars, as wdisplays has it: the header bar in it is not
# .titlebar itself (a linked button box and a menu button in it, as there; room for a subtitle kept,
# which wdisplays turns off, so the harder case is measured)
stacked_window = Gtk.Window()
stacked = Gtk.HeaderBar(title="Displays", show_close_button=True)
zoom = Gtk.ButtonBox()
zoom.get_style_context().add_class("linked")
for b in (Gtk.Button.new_from_icon_name("zoom-out-symbolic", Gtk.IconSize.BUTTON), Gtk.Button(label="10%"),
          Gtk.Button.new_from_icon_name("zoom-in-symbolic", Gtk.IconSize.BUTTON)):
    zoom.add(b)
stacked.pack_start(zoom)
stacked.pack_end(Gtk.MenuButton())
switcher_stack = Gtk.Stack()
switcher_stack.add_named(stacked, "main")
stacked_window.set_titlebar(switcher_stack)
stacked_window.show_all()
bars.append(stacked)
# A list row with a title and a subtitle, as libhandy's action rows draw them: the squeezed
# subtitle of header bars must not reach it
row_window = Gtk.Window()
listbox = Gtk.ListBox()
row = Gtk.ListBoxRow()
box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
for text, style in (("Title", "title"), ("~/Documents", "subtitle")):
    label = Gtk.Label(label=text, xalign=0)
    label.get_style_context().add_class(style)
    box.add(label)
row.add(box)
listbox.add(row)
row_window.add(listbox)
row_window.show_all()
# A navigation sidebar with its first row selected: the row should start with a bar
side_window = Gtk.Window()
side = Gtk.ListBox()
side.get_style_context().add_class("navigation-sidebar")
for name in ("Home", "Desktop"):
    side_row = Gtk.ListBoxRow()
    side_row.add(Gtk.Label(label=name, xalign=0))
    side.add(side_row)
side_window.add(side)
side_window.show_all()
side.select_row(side.get_row_at_index(0))
# The same in a tree view, as file managers draw their side pane (Thunar): a selected row of it
# should start with the bar too.
tree_window = Gtk.Window()
pane = Gtk.ScrolledWindow()
pane.get_style_context().add_class("sidebar")
places = Gtk.ListStore(str)
for name in ("Home", "Desktop"):
    places.append([name])
tree = Gtk.TreeView(model=places, headers_visible=False)
tree.append_column(Gtk.TreeViewColumn("Place", Gtk.CellRendererText(), text=0))
pane.add(tree)
tree_window.add(pane)
tree_window.set_default_size(200, 80)
tree_window.show_all()
tree.get_selection().select_path(Gtk.TreePath(0))
# The places sidebar of GTK's file dialogs, its home selected: a rounded row in adw-gtk3
places_window = Gtk.Window()
# its own title bar with the window's buttons: the window shown last is drawn on every frame, so its
# close button is restyled when its state changes (a covered window's is not)
places_bar = Gtk.HeaderBar(title="Places", show_close_button=True)
places_window.set_titlebar(places_bar)
places_side = Gtk.PlacesSidebar()
places_side.set_location(Gio.File.new_for_path(GLib.get_home_dir()))
places_window.add(places_side)
places_window.set_default_size(220, 300)
places_window.show_all()
# Two linked toggle buttons, the first on, as a path bar or a view switcher has them; off screen,
# read through draw(), so the places window stays the one shown last
toggle_window = Gtk.OffscreenWindow()
toggles = Gtk.Box()
toggles.get_style_context().add_class("linked")
toggle_on, toggle_off = Gtk.ToggleButton(label="Grid"), Gtk.ToggleButton(label="List")
toggles.add(toggle_on)
toggles.add(toggle_off)
toggle_window.add(toggles)
toggle_window.show_all()
toggle_on.set_active(True)
# A notification card as xfce4-notifyd builds one (named XfceNotifyWindow, its summary and body
# labels named, its actions in a button box) and the Applications menu's window, the shell surface
# the card should share; off screen, read through their style.
note_window = Gtk.OffscreenWindow()
note = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
note.set_name("XfceNotifyWindow")
note_summary, note_body = Gtk.Label(label="Make zsh your shell?"), Gtk.Label(label="You can switch back.")
note_summary.set_name("summary")
note_body.set_name("body")
note_actions = Gtk.ButtonBox()
note_first, note_second = Gtk.Button(label="Make zsh my shell"), Gtk.Button(label="Not now")
note_actions.add(note_first)
note_actions.add(note_second)
for w in (note_summary, note_body, note_actions):
    note.add(w)
note_window.add(note)
note_window.show_all()
shell_window = Gtk.OffscreenWindow()
shell_menu = Gtk.Box()
shell_menu.set_name("whiskermenu-window")
shell_label = Gtk.Label(label="Menu")
shell_menu.add(shell_label)
shell_window.add(shell_menu)
shell_window.show_all()
# A menu attached to a button of the panel (.xfce4-panel.background), with a linked row of three
# buttons in one of its items, as the sound plugin's player row has its previous, play and next (adw-gtk3
# styles exactly that row): off screen, never shown, read through its style (GTK 3 styles a menu as a
# child of the widget it is attached to).
panel_window = Gtk.OffscreenWindow()
for c in ("xfce4-panel", "background"):
    panel_window.get_style_context().add_class(c)
panel_anchor = Gtk.Button(label="Sound")
panel_window.add(panel_anchor)
panel_window.show_all()
player_menu = Gtk.Menu()
player_menu.attach_to_widget(panel_anchor, None)
player_item, player_row = Gtk.MenuItem(), Gtk.Box()
player_row.get_style_context().add_class("linked")
for icon in ("media-skip-backward-symbolic", "media-playback-pause-symbolic", "media-skip-forward-symbolic"):
    player_row.add(Gtk.Button.new_from_icon_name(icon, Gtk.IconSize.BUTTON))
player_button = player_row.get_children()[1]
player_item.add(player_row)
player_menu.append(player_item)
player_menu.show_all()


def selected_row(sidebar):
    rows = []

    def walk(w):
        if isinstance(w, Gtk.ListBoxRow) and w.is_selected():
            rows.append(w)
        if isinstance(w, Gtk.Container):
            w.forall(walk)
    walk(sidebar)
    return rows[0] if rows else None


def selection_bar(selected):
    # "bar" when the widget, drawn on its own with its selected row on top, has 3 px of the theme's
    # sel-mark at the row's start, then the selection colour GTK resolves
    import cairo
    if selected is None:
        return "norow"
    a = selected.get_allocation()
    surface = cairo.ImageSurface(cairo.FORMAT_RGB24, a.width, a.height)
    cr = cairo.Context(surface)
    cr.set_source_rgb(1, 0, 1)  # magenta where GTK draws nothing: the row's margin
    cr.paint()
    selected.draw(cr)
    surface.flush()
    # Read 2 px below the row's top, from where the row is drawn (adw-gtk3 gives sidebar rows a
    # margin): above the glyphs of its label, which start at the bar's edge
    data, stride, y = surface.get_data(), surface.get_stride(), 2
    line = [tuple(data[y * stride + 4 * x + i] for i in (2, 1, 0)) for x in range(min(a.width, 16))]
    start = next((x for x, p in enumerate(line) if p != (255, 0, 255)), 0)
    px = line[start:start + 4]
    def named(name):
        found, c = selected.get_style_context().lookup_color(name)
        return tuple(round(v * 255) for v in (c.red, c.green, c.blue)) if found else None
    sel, mark = named("theme_selected_bg_color"), named("chamarel_sel_mark")
    hexes = "".join("%02X%02X%02X," % p for p in px)
    # How far the bar stands from the selection is theme.py's to check (pairs in palette.json)
    if len(px) < 4 or set(px[:3]) != {mark} or px[3] != sel:
        return f"nobar({hexes}sel:{hx(sel)},mark:{hx(mark)})"
    return "bar"


def hx(c):
    return "%02X%02X%02X" % c if c else "none"


def css(widget, prop):
    c = widget.get_style_context().get_property(prop, widget.get_state_flags())
    return "%02X%02X%02X" % tuple(round(v * 255) for v in (c.red, c.green, c.blue))


def notify_card():
    # "notify" when the card is the shell's surface (the Applications menu's) with its text, the
    # body set apart from the summary, and the first action standing out from the second and the card
    card, surface = css(note, "background-color"), css(shell_menu, "background-color")
    summary, body, text = css(note_summary, "color"), css(note_body, "color"), css(shell_label, "color")
    first, second = css(note_first, "background-color"), css(note_second, "background-color")
    # the card's own colour too: what GTK draws from it (a value's trough, borders) is the shell's
    own = css(note, "color")
    if card == surface and summary == text and own == text and body != summary and first not in (second, card):
        return "notify"
    return f"nonotify(card:{card},menu:{surface},summary:{summary},own:{own},text:{text},body:{body},first:{first},second:{second})"


def menu_button():
    # "menubutton" when a button in a menu the panel opens is the shell's button (a notification's
    # second action is one) with its symbol in the shell's text, not a plate of the applications' layer
    plate, want = css(player_button, "background-color"), css(note_second, "background-color")
    symbol, text = css(player_button.get_image(), "color"), css(shell_label, "color")
    if plate == want and symbol == text:
        return "menubutton"
    return f"nomenubutton(plate:{plate},btn:{want},symbol:{symbol},text:{text})"


def pixels(b):
    # the widget drawn alone on black: a function of (x, y) giving the colour there
    import cairo
    a = b.get_allocation()
    surface = cairo.ImageSurface(cairo.FORMAT_RGB24, a.width, a.height)
    b.draw(cairo.Context(surface))
    surface.flush()
    data, stride = surface.get_data(), surface.get_stride()
    return lambda x, y: tuple(data[y * stride + 4 * x + i] for i in (2, 1, 0))


def named(widget, name):
    ok, c = widget.get_style_context().lookup_color(name)
    return tuple(round(v * 255) for v in (c.red, c.green, c.blue)) if ok else None


def bar_button(bar, style):
    found = [w for w in buttons(bar, []) if w.get_style_context().has_class(style)]
    return found[0] if found else None


BUTTONS = {"minimize": ("chamarel_min", "chamarel_min_off"), "maximize": ("chamarel_max", "chamarel_max_off"),
           "close": ("chamarel_close", "chamarel_close_off")}
HOVER = {"chamarel_min": "chamarel_min_hover", "chamarel_max": "chamarel_max_hover", "chamarel_close": "chamarel_close_hover"}
PRESS = {"chamarel_min": "chamarel_min_press", "chamarel_max": "chamarel_max_press", "chamarel_close": "chamarel_close_press"}


def circle_of(at, w, h):
    # A round button drawn on black, read by its own shape, not at points: (the colour most of its
    # circle has, the colour inside it farthest from that - where its symbol is drawn, darker or
    # lighter -, the circle's width along its middle row). Only pixels well inside the circle count,
    # away from its smoothed edge.
    cx, cy = w / 2, h / 2
    row = [x for x in range(w) if any(at(x, h // 2))]
    width = row[-1] - row[0] + 1 if row else 0
    r = width / 2 - 1.5
    inside = [at(x, y) for y in range(h) for x in range(w) if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r]
    if not inside:
        return None, None, width
    common = max(set(inside), key=inside.count)
    return common, max(inside, key=lambda p: sum(abs(a - b) for a, b in zip(p, common))), width


def on_line(p, circle, fg, alpha):
    # True when the pixel p lies on the way from the circle's colour to the symbol's as drawn over it
    # (fg at alpha over the circle), more than half of the way and within 12 of that line: the
    # symbol is drawn in its colour, smoothed or whole, not in another one
    want = tuple(f * alpha + c * (1 - alpha) for f, c in zip(fg, circle))
    d = [w - c for w, c in zip(want, circle)]
    dd = sum(v * v for v in d)
    if dd == 0:
        return False
    t = sum((q - c) * v for q, c, v in zip(p, circle, d)) / dd
    off = sum((q - (c + t * v)) ** 2 for q, c, v in zip(p, circle, d)) ** 0.5
    return t >= 0.5 and off <= 12


def button_wants(widget, flags, on, off, lookup):
    # what a window's button should show in its state: its circle, and its symbol's colour and
    # opacity (none at rest, focused or not; a darker tone of its own hue, whole, under the pointer,
    # a step deeper pressed)
    state = ("press" if flags & Gtk.StateFlags.ACTIVE else "hover" if flags & Gtk.StateFlags.PRELIGHT
             else "backdrop" if flags & Gtk.StateFlags.BACKDROP else "rest")
    circle = lookup(widget, {"backdrop": off, "hover": HOVER[on], "press": PRESS[on]}.get(state, on))
    sym = lookup(widget, on + ("_sym_press" if state == "press" else "_sym"))
    return state, circle, (sym, 1.0 if state in ("hover", "press") else 0.0)


def judge_buttons(read):
    # "wbuttons" when each of minimize, maximize and close is a circle of its colour in its state,
    # its symbol is drawn on it as its state wants: at rest none (no colour inside lies more than 6
    # off the circle's, and GTK styles the symbol see-through), under the pointer and pressed in its
    # own darker tone (the colour inside farthest from the circle's lies on the way to fg over the
    # circle, and GTK styles the symbol so, whole),
    # its edge lies between the circle's colour and white (drawn on white: no rim of black) and close
    # is wider than the other two by 3 px or more
    widths = {}
    for cls, (state, circle, (fg, alpha), symbol, edge, got, dark, width) in read.items():
        if circle is None or fg is None:
            return f"no{cls}colours"
        if got != circle:
            return f"nocircle({cls},{state},{hx(got)},want:{hx(circle)})"
        if alpha == 0:
            if dark is None or max(abs(a - b) for a, b in zip(dark, got)) > 6:
                return f"symbolatrest({cls},{state},{hx(dark)},circle:{hx(got)})"
            if symbol is None or symbol[1] > 0.01:
                return f"symbolstyledatrest({cls},{state},{symbol})"
        else:
            if dark is None or not on_line(dark, got, fg, alpha):
                return f"nosymboldrawn({cls},{state},{hx(dark)},circle:{hx(got)},want:{hx(fg)}/{alpha})"
            if symbol is None or symbol[0] != fg or abs(symbol[1] - alpha) > 0.01:
                return f"nosymbol({cls},{state},{symbol},want:{hx(fg)}/{alpha})"
        off, worst = off_white_line(edge, got) if edge else (None, None)
        if off is None or off > 10:
            return f"norim({cls},{state},edge:{hx(worst)},off:{off if off is None else round(off)},circle:{hx(got)})"
        widths[cls] = width
    if not all(widths["close"] >= widths[c] + 3 for c in ("minimize", "maximize")):
        return "noclosewider(" + ",".join(f"{c}:{w}" for c, w in widths.items()) + ")"
    return "wbuttons"


def window_buttons(bar):
    read = {}
    for cls, (on, off) in BUTTONS.items():
        b = bar_button(bar, cls)
        if b is None:
            return f"no{cls}button"
        state, circle, wanted = button_wants(b, b.get_state_flags(), on, off, named)
        image = b.get_child()
        symbol = None
        if isinstance(image, Gtk.Image):
            sc = image.get_style_context()
            c = sc.get_color(sc.get_state())
            symbol = (tuple(round(v * 255) for v in (c.red, c.green, c.blue)), c.alpha)
        a = b.get_allocation()
        read[cls] = (state, circle, wanted, symbol, edge_on_white(b)) + circle_of(pixels(b), a.width, a.height)
    return judge_buttons(read)


def edge_on_white(b):
    # The circle's edge, the button drawn on white four times over (its fading band, 0.6 px, then
    # spans pixels whatever the button's width): the pixels along the middle row from the first that
    # is not white, at most 12 of them (3 px of the button). Faded in its own colour, the edge lies
    # between the circle's colour and white; faded through black (a rim), it falls off that line,
    # on a dark circle too, where it can still be lighter than the circle.
    import cairo
    a = b.get_allocation()
    k = 4
    surface = cairo.ImageSurface(cairo.FORMAT_RGB24, a.width * k, a.height * k)
    cr = cairo.Context(surface)
    cr.set_source_rgb(1, 1, 1)
    cr.paint()
    cr.scale(k, k)
    b.draw(cr)
    surface.flush()
    data, stride = surface.get_data(), surface.get_stride()
    y = a.height * k // 2
    row = [tuple(data[y * stride + 4 * x + i] for i in (2, 1, 0)) for x in range(a.width * k)]
    start = next((x for x, px in enumerate(row) if px != (255, 255, 255)), None)
    return None if start is None else row[start:start + 12]


def off_white_line(edge, circle):
    # the edge pixel farthest from the line from the circle's colour to white: (distance, pixel)
    d = [255 - c for c in circle]
    dd = sum(v * v for v in d) or 1
    worst = (-1.0, None)
    for p in edge:
        t = min(1, max(0, sum((q - c) * v for q, c, v in zip(p, circle, d)) / dd))
        off = sum((q - (c + t * v)) ** 2 for q, c, v in zip(p, circle, d)) ** 0.5
        worst = max(worst, (off, p))
    return worst


def window_gap(bar):
    # "gap24" when the window's buttons (minimize, maximize, close) stand 24 px apart, centre to centre
    found = [w for w in buttons(bar, []) if w.get_style_context().has_class("titlebutton") and w.get_visible()]
    centres = sorted(w.get_allocation().x + w.get_allocation().width / 2 for w in found)
    gaps = [round(b - a) for a, b in zip(centres, centres[1:])]
    return "gap24" if len(gaps) == 2 and all(g == 24 for g in gaps) else "nogap(" + ",".join(map(str, gaps)) + ")"


def toggle_border():
    # "toggle" when the toggle that is on is drawn with sel-border in its first 3 px (adw-gtk3 gives a
    # button a transparent border, the inset line lies inside it) and the selection colour 6 px in,
    # both at half its height, and the one beside it, off, is not the selection colour
    on, off = pixels(toggle_on), pixels(toggle_off)
    sel, border = named(toggle_on, "theme_selected_bg_color"), named(toggle_on, "chamarel_sel_border")
    h, h_off = toggle_on.get_allocation().height // 2, toggle_off.get_allocation().height // 2
    edge, inside, beside = [on(x, h) for x in range(3)], on(6, h), off(6, h_off)
    if border not in edge or inside != sel or beside == sel:
        return f"notoggle(edge:{'/'.join(hx(p) for p in edge)},in:{hx(inside)},off:{hx(beside)},sel:{hx(sel)},border:{hx(border)})"
    return "toggle"


def default_button(bar):
    found = [w for w in buttons(bar, []) if w.get_style_context().has_class("suggested-action")]
    return found[0] if found else None


def title_button(b, name, word, label=False):
    # word when the bar's default (suggested) button is drawn in the named colour: read 6 px in from
    # its start, at half its height, away from its label; with label, its label's colour too
    import cairo
    if b is None:
        return "nobutton"
    a = b.get_allocation()
    surface = cairo.ImageSurface(cairo.FORMAT_RGB24, a.width, a.height)
    b.draw(cairo.Context(surface))
    surface.flush()
    data, stride = surface.get_data(), surface.get_stride()
    at = (a.height // 2) * stride + 4 * 6
    px = tuple(data[at + i] for i in (2, 1, 0))
    ok, c = b.get_style_context().lookup_color(name)
    want = tuple(round(v * 255) for v in (c.red, c.green, c.blue)) if ok else None
    if px != want:
        return f"no{word}({hx(px)},want:{hx(want)},on:{b.get_sensitive()})"
    if label:
        lab = b.get_child()
        sc = lab.get_style_context()
        c = sc.get_property("color", sc.get_state())
        got = tuple(round(v * 255) for v in (c.red, c.green, c.blue))
        ok, c = b.get_style_context().lookup_color("chamarel_title_btn_fg")
        want = tuple(round(v * 255) for v in (c.red, c.green, c.blue)) if ok else None
        if got != want:
            return f"no{word}label({hx(got)},want:{hx(want)})"
    return word


def labels(widget, found):
    if isinstance(widget, Gtk.Label):
        found.append(widget)
    if isinstance(widget, Gtk.Container):
        widget.forall(lambda child: labels(child, found))
    return found


def buttons(widget, found):
    if isinstance(widget, Gtk.Button):
        found.append(widget)
    if isinstance(widget, Gtk.Container):
        widget.forall(lambda child: buttons(child, found))
    return found


def report():
    # The subtitle shown in the second bar: "inside" when all of it lies within the bar
    subtitle = [l for l in labels(bars[1], []) if l.get_style_context().has_class("subtitle")]
    # and whole: its glyphs (the ink of its text, where the label draws it) end at least 2 px above
    # the bar's bottom border; a label's own place can fit while its text runs into the border
    where = "missing"
    if subtitle:
        _, text_y = subtitle[0].get_layout_offsets()
        ink, _ = subtitle[0].get_layout().get_pixel_extents()
        bar = bars[1].get_allocation()
        top, bottom = text_y + ink.y, text_y + ink.y + ink.height
        inside = top >= bar.y and bottom <= bar.y + bar.height - 1 - 2  # border, 2 px of air
        where = "inside" if inside else f"cut(text:{top}..{bottom},bar:{bar.y}..{bar.y + bar.height})"
    # The close button of the first bar
    close = [w for w in buttons(bars[0], []) if w.get_style_context().has_class("close")]
    close = close[0].get_allocated_height() if close else "missing"
    out = [" ".join(str(b.get_allocated_height()) for b in bars), where, close,
           row.get_allocated_height(), selection_bar(side.get_row_at_index(0)), selection_bar(tree),
           selection_bar(selected_row(places_side)), window_gap(places_bar), toggle_border()]
    # Measures a frame after their state is set (GTK restyles a widget whose state changed on its
    # next frame): the chooser's Open (it turns Open off again until a file is chosen, so it is
    # switched on first), with its label, then under the pointer and pressed; the places row pressed.
    chooser.set_response_sensitive(Gtk.ResponseType.ACCEPT, True)
    open_button = default_button(bars[2])
    places_row = selected_row(places_side)
    places_buttons = [bar_button(places_bar, c) for c in ("minimize", "maximize", "close")]
    places_max = bar_button(places_bar, "maximize")
    steps = [
        (None, None, lambda: window_buttons(places_bar)),
        (places_bar, Gtk.StateFlags.BACKDROP, lambda: window_buttons(places_bar)),
        (None, None, lambda: title_button(open_button, "chamarel_title_btn", "titlebtn", label=True)),
        (open_button, Gtk.StateFlags.PRELIGHT, lambda: title_button(open_button, "chamarel_title_btn_hover", "titlehover", label=True)),
        (open_button, Gtk.StateFlags.ACTIVE, lambda: title_button(open_button, "chamarel_title_btn_active", "titleactive", label=True)),
        (places_row, Gtk.StateFlags.ACTIVE, lambda: selection_bar(places_row) if places_row is not None else "norow"),
        (places_buttons, Gtk.StateFlags.BACKDROP | Gtk.StateFlags.PRELIGHT, lambda: window_buttons(places_bar)),
        (places_max, Gtk.StateFlags.PRELIGHT, lambda: window_buttons(places_bar)),
        (places_max, Gtk.StateFlags.PRELIGHT | Gtk.StateFlags.ACTIVE, lambda: window_buttons(places_bar)),
        (None, None, notify_card),
        (None, None, menu_button),
    ]

    def in_state():
        widget, flag, read = steps.pop(0)
        out.append(read())
        # a step's widget is one widget or a list of them (each set and unset alike)
        for w in widget if isinstance(widget, list) else [widget] if widget is not None else []:
            w.unset_state_flags(flag)
        if not steps:
            print(*out, flush=True)
            Gtk.main_quit()
            return False
        if steps[0][0] is not None:
            # the chooser may have turned Open off again since: on before each state
            chooser.set_response_sensitive(Gtk.ResponseType.ACCEPT, True)
            nxt = steps[0][0]
            for w in nxt if isinstance(nxt, list) else [nxt]:
                w.set_state_flags(steps[0][1], False)
        return True
    GLib.timeout_add(500, in_state)


def when_laid_out(tries=[75]):
    # measure once every bar has its height, asked every 200 ms after the first 1.5 s, 15 s at most
    tries[0] -= 1
    if tries[0] > 0 and any(b.get_allocated_height() <= 1 for b in bars + [places_bar]):
        return True
    report()
    return False


GLib.timeout_add(1500, lambda: GLib.timeout_add(200, when_laid_out) and False)
Gtk.main()
EOF
cat > "$run/accent4.py" <<'EOF'
# Print twenty words: "accent" when GTK 4 draws a suggested button in the theme's accent colour
# (the middle of a button without a label is its background), "hb33" when the window's header bar is
# 33 px, "centred" when a button in it stands in its middle, "wbuttons" when its window buttons are
# their round colours, clean at rest, and close is the widest, "text" when an .accent label is in the accent colour
# (the middle of a large "I", inside its stem), "bars" when the header bars of more windows, each
# with something else in it, are 33 px, "middle" when those things and the close button stand in
# their bars' middle, "subin" when a subtitle's glyphs lie inside its bar, "gap24" when the window's
# buttons stand 24 px apart, "wbuttons" for the window buttons of a dialog's bar (.default-decoration);
# then "sel" for a selected row of a navigation sidebar under the pointer and while pressed when it
# keeps the selection colour (read at its end, away from the label), "wbuttons" for the window buttons
# of an unfocused bar (faded colours), for all three under the pointer in it, for maximize under the
# pointer (a step lighter, whole symbols) and pressed (a step darker), and for the dialog's bar unfocused and under the
# pointer in it; else what was drawn. Last, the
# heights of a button, an entry, a spin button and a subtitle in a menu a header bar opens, by
# commas, and then of the search entry and a button of the emoji chooser an entry in a bar opens.
import gi
gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
gi.require_version("Graphene", "1.0")
from gi.repository import Gdk, GLib, Graphene, Gtk

# the interface font the Dodo session sets (dodo-session's gschema override): heights and the place of
# a button in a title bar follow the font's metrics
Gtk.Settings.get_default().set_property("gtk-font-name", "Noto Sans 10")
# and the window's buttons it shows
Gtk.Settings.get_default().set_property("gtk-decoration-layout", ":minimize,maximize,close")
# Header bars with something else at their start, or a title with a subtitle, one window each, shown
# before the window whose states are measured (the window shown last is drawn on every frame)
matrix = []


def matrix_bar(name, item=None, title=None, window_buttons=True, controls=None):
    # controls: what should stand in the bar's middle (the item itself unless named)
    w = Gtk.Window()
    b = Gtk.HeaderBar(show_title_buttons=window_buttons)
    if item is not None:
        b.pack_start(item)
    if title is not None:
        b.set_title_widget(title)
    w.set_titlebar(b)
    w.set_child(Gtk.Label(label=name))
    w.present()
    matrix.append((name, b, controls if controls is not None else [item] if item is not None else []))


def boxed(*children, style=None):
    box = Gtk.Box(spacing=6 if style is None else 0)
    if style is not None:
        box.add_css_class(style)
    for child in children:
        box.append(child)
    return box


matrix_bar("plain")
# and one with only its title, not even the window's buttons: its height is the bar's own
matrix_bar("bare", window_buttons=False)
bar_entry = Gtk.Entry()
matrix_bar("entry", bar_entry)
matrix_bar("switch", Gtk.Switch())
matrix_bar("spin", Gtk.SpinButton.new_with_range(0, 100, 1))
drop = Gtk.DropDown.new_from_strings(["One", "Two"])
matrix_bar("drop", drop, controls=[drop.get_first_child()])
titles = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, valign=Gtk.Align.CENTER)
subtitle = Gtk.Label(label="~/Documents")
subtitle.add_css_class("subtitle")
titles.append(Gtk.Label(label="Title", css_classes=["title"]))
titles.append(subtitle)
matrix_bar("sub", title=titles)
# Controls deeper in the bar: buttons in a box, a button and an entry three levels down (a revealer,
# a box), a button and a menu button's five levels down (a revealer, a box, a linked group), an
# entry and a spin button in a linked group with a button, a stack switcher and a search entry as
# the title
nested = [Gtk.Button(label="A"), Gtk.Button(label="B")]
matrix_bar("nested", boxed(*nested), controls=nested)
deep = [Gtk.Button(label="Deep"), Gtk.Entry()]
matrix_bar("deep", Gtk.Revealer(reveal_child=True, child=boxed(*deep)), controls=deep)
deeper_menu = Gtk.MenuButton(label="More")
deeper = [Gtk.Button(label="Deeper"), deeper_menu]
matrix_bar("deeper", Gtk.Revealer(reveal_child=True, child=boxed(boxed(*deeper, style="linked"))),
           controls=[deeper[0], deeper_menu.get_first_child()])
linked = [Gtk.Entry(), Gtk.SpinButton.new_with_range(0, 9, 1), Gtk.Button(label="Go")]
matrix_bar("linked", boxed(*linked, style="linked"), controls=linked)
stack = Gtk.Stack()
stack.add_titled(Gtk.Label(label="1"), "day", "Day")
stack.add_titled(Gtk.Label(label="2"), "week", "Week")
switcher = Gtk.StackSwitcher(stack=stack)
matrix_bar("switcher", title=switcher, controls=[switcher.get_first_child()])
title_entry = Gtk.SearchEntry()
matrix_bar("titleentry", title=title_entry, controls=[title_entry])
# A ladder: for each level the rules reach (1 to 6 below the box of the bar's middle and ends), a
# bar with a button, an entry, a spin button and a switch at that level, and a linked group of the
# same but the switch (a pill of its own, never linked) one level up, so its members are at that level
# too; at level 1 each stands as the title.
linked_groups = [linked]


def controls():
    return [Gtk.Button(label="B"), Gtk.Entry(), Gtk.SpinButton.new_with_range(0, 9, 1), Gtk.Switch()]


def nest(widget, times):
    for _ in range(times):
        widget = boxed(widget)
    return widget


for make in controls():
    matrix_bar(f"title-{make.get_css_name()}", title=make, controls=[make])
group = controls()[:3]
matrix_bar("title-linked", title=boxed(*group, style="linked"), controls=group)
linked_groups.append(group)
for level in range(2, 7):
    # (no linked group at level 2: one level up is the bar's end itself; title-linked has its
    # members at level 2)
    alone, group = controls(), (controls()[:3] if level > 2 else [])
    w = Gtk.Window()
    b = Gtk.HeaderBar()
    # what is packed at the bar's start stands at level 2
    if level == 2:
        for c in alone:
            b.pack_start(c)
    elif level == 3:
        b.pack_start(boxed(*alone))
        b.pack_start(boxed(*group, style="linked"))
    else:
        # a box at level - 2 holds the box of the controls and the linked group, both at level - 1
        b.pack_start(nest(boxed(boxed(*alone), boxed(*group, style="linked")), level - 4))
    w.set_titlebar(b)
    w.set_child(Gtk.Label(label=f"level {level}"))
    w.present()
    matrix.append((f"level{level}", b, alone + (group if level > 2 else [])))
    if level > 2:
        linked_groups.append(group)
# A menu the bar opens, with a button, an entry, a spin button and a subtitle in it: their sizes stay
# libadwaita's
menu = Gtk.MenuButton(label="Menu")
in_menu = [Gtk.Button(label="Item"), Gtk.Entry(), Gtk.SpinButton.new_with_range(0, 9, 1),
           Gtk.Label(label="~/Documents", css_classes=["subtitle"])]
menu_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
for widget in in_menu:
    menu_box.append(widget)
menu.set_popover(Gtk.Popover(child=menu_box))
matrix_bar("menu", menu, controls=[menu.get_first_child()])
window = Gtk.Window()
box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
button = Gtk.Button()
button.add_css_class("suggested-action")
button.set_size_request(60, 30)
side = Gtk.ListBox()
side.add_css_class("navigation-sidebar")
side.append(Gtk.Label(label="Home", xalign=0))
side.set_size_request(160, -1)
label = Gtk.Label(label="I")
label.add_css_class("accent")
label.add_css_class("probe")
big = Gtk.CssProvider()
big.load_from_string("label.probe { font-size: 96px; font-weight: bold; }")
Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), big, Gtk.STYLE_PROVIDER_PRIORITY_USER)
box.append(label)
box.append(button)
box.append(side)
bar = Gtk.HeaderBar()
bar_open = Gtk.Button(label="Open")
bar_open.add_css_class("suggested-action")
bar.pack_end(bar_open)
window.set_titlebar(bar)
window.set_child(box)
# A bar of the kind GTK 4's own dialogs have (about, print, colour chooser): .default-decoration
dwindow = Gtk.Window(title="Dialog")
dbar = Gtk.HeaderBar()
dbar.add_css_class("default-decoration")
dwindow.set_titlebar(dbar)
dwindow.present()
window.present()
side.select_row(side.get_row_at_index(0))
loop = GLib.MainLoop()


def centred4(bar, b):
    # "centred" when the button stands as far below the bar's top as above its bottom: the window's
    # 1 px edge lies over the bar's first row, so the space above starts under it; the bar's bottom
    # shade is a faint 7 % and reads as part of the space below (GTK 3's bottom line is a real one)
    ok, r = b.compute_bounds(bar)
    if not ok:
        return "nobounds"
    above, below = round(r.get_y()) - 1, bar.get_height() - round(r.get_y() + r.get_height())
    return "centred" if above == below else f"nocentred(above:{above},below:{below})"


def find_close(widget):
    # the close button of the bar's window controls
    if isinstance(widget, Gtk.Button) and widget.has_css_class("close"):
        return widget
    child = widget.get_first_child()
    while child is not None:
        found = find_close(child)
        if found is not None:
            return found
        child = child.get_next_sibling()
    return None


def drawn(widget, x, name, word):
    w, h = widget.get_width(), widget.get_height()
    snapshot = Gtk.Snapshot()
    Gtk.WidgetPaintable.new(widget).snapshot(snapshot, w, h)
    rect = Graphene.Rect().init(0, 0, w, h)
    texture = widget.get_native().get_renderer().render_texture(snapshot.to_node(), rect)
    down = Gdk.TextureDownloader.new(texture)
    down.set_format(Gdk.MemoryFormat.R8G8B8A8)
    data, stride = down.download_bytes()
    data = data.get_data()
    at = (h // 2) * stride + 4 * x(w)
    px = tuple(data[at:at + 3])
    found, c = widget.get_style_context().lookup_color(name)
    want = tuple(round(v * 255) for v in (c.red, c.green, c.blue)) if found else None
    return word if px == want else "no%s(%02X%02X%02X,want:%s)" % ((word,) + px + ("%02X%02X%02X" % want if want else "none",))


def find_style(widget, style):
    # the first button of the given class in a bar's window controls
    if isinstance(widget, Gtk.Button) and widget.has_css_class(style):
        return widget
    child = widget.get_first_child()
    while child is not None:
        found = find_style(child, style)
        if found is not None:
            return found
        child = child.get_next_sibling()
    return None


def bars33():
    bad = [f"{name}:{b.get_height()}" for name, b, _ in matrix if b.get_height() != 33]
    return "bars" if not bad else "nobars(" + ",".join(bad) + ")"


def middle():
    found = [(name, b, c) for name, b, controls in matrix for c in controls] + [("close", bar, find_close(bar))]
    bad = [f"{name}:{centred4(b, c)}" for name, b, c in found if centred4(b, c) != "centred"]
    # and what stands in a linked group as tall as the button beside it
    for n, group in enumerate(linked_groups):
        sizes = {c.get_height() for c in group}
        if len(sizes) != 1:
            bad.append(f"linked{n}:" + "/".join(map(str, sorted(sizes))))
    return "middle" if not bad else "nomiddle(" + ",".join(bad) + ")"


def subin():
    # the subtitle's glyphs (the ink of its text, where the label draws it) start under the window's
    # 1 px edge and end 2 px above the bar's last row at least, as GTK 3's
    b = [b for name, b, _ in matrix if name == "sub"][0]
    ok, r = subtitle.compute_bounds(b)
    _, y = subtitle.get_layout_offsets()
    ink, _ = subtitle.get_layout().get_pixel_extents()
    top = round(r.get_y()) + y + ink.y
    bottom = top + ink.height
    return "subin" if ok and top >= 1 and bottom <= b.get_height() - 1 - 2 else f"cut({top}..{bottom},bar:{b.get_height()})"


def gap24(bar):
    found = [find_style(bar, s) for s in ("minimize", "maximize", "close")]
    if None in found:
        return "nowindowbuttons"
    centres = []
    for b in found:
        ok, r = b.compute_bounds(bar)
        centres.append(r.get_x() + r.get_width() / 2)
    gaps = [round(b - a) for a, b in zip(centres, centres[1:])]
    return "gap24" if all(g == 24 for g in gaps) else "nogap(" + ",".join(map(str, gaps)) + ")"


def image_pixels(image):
    # an image drawn alone at its own size, its padding and background included (get_width() is its
    # content box only: drawn at that size the whole image would be scaled down), transparent around
    # it: (a function of (x, y) giving its colour, black where nothing is drawn, as GTK 3's are read
    # on black; width; height)
    paintable = Gtk.WidgetPaintable.new(image)
    w, h = paintable.get_intrinsic_width(), paintable.get_intrinsic_height()
    snapshot = Gtk.Snapshot()
    paintable.snapshot(snapshot, w, h)
    texture = image.get_native().get_renderer().render_texture(snapshot.to_node(), Graphene.Rect().init(0, 0, w, h))
    down = Gdk.TextureDownloader.new(texture)
    down.set_format(Gdk.MemoryFormat.R8G8B8A8)
    data, stride = down.download_bytes()
    data = data.get_data()
    return (lambda x, y: tuple(data[y * stride + 4 * x + i] for i in range(3)) if data[y * stride + 4 * x + 3] else (0, 0, 0)), w, h


def looked_up(widget, name):
    found, c = widget.get_style_context().lookup_color(name)
    return tuple(round(v * 255) for v in (c.red, c.green, c.blue)) if found else None


BUTTONS = {"minimize": ("chamarel_min", "chamarel_min_off"), "maximize": ("chamarel_max", "chamarel_max_off"),
           "close": ("chamarel_close", "chamarel_close_off")}
HOVER = {"chamarel_min": "chamarel_min_hover", "chamarel_max": "chamarel_max_hover", "chamarel_close": "chamarel_close_hover"}
PRESS = {"chamarel_min": "chamarel_min_press", "chamarel_max": "chamarel_max_press", "chamarel_close": "chamarel_close_press"}


def on_line(p, circle, fg, alpha):
    # True when the pixel p lies on the way from the circle's colour to the symbol's as drawn over it
    # (fg at alpha over the circle), more than half of the way and within 12 of that line: the
    # symbol is drawn in its colour, smoothed or whole, not in another one
    want = tuple(f * alpha + c * (1 - alpha) for f, c in zip(fg, circle))
    d = [w - c for w, c in zip(want, circle)]
    dd = sum(v * v for v in d)
    if dd == 0:
        return False
    t = sum((q - c) * v for q, c, v in zip(p, circle, d)) / dd
    off = sum((q - (c + t * v)) ** 2 for q, c, v in zip(p, circle, d)) ** 0.5
    return t >= 0.5 and off <= 12


def window_buttons(bar):
    # as GTK 3's (bars.py): each button's image is its circle, clean at rest, with its symbol drawn
    # in a darker tone of its own hue under the pointer and pressed; close the widest (no gradient here, so no
    # rim to look for)
    read = {}
    for cls, (on, off) in BUTTONS.items():
        b = find_style(bar, cls)
        image = b.get_first_child() if b is not None else None
        if image is None:
            return f"no{cls}button"
        flags = b.get_state_flags()
        state = ("press" if flags & Gtk.StateFlags.ACTIVE else "hover" if flags & Gtk.StateFlags.PRELIGHT
                 else "backdrop" if flags & Gtk.StateFlags.BACKDROP else "rest")
        circle = looked_up(b, {"backdrop": off, "hover": HOVER[on], "press": PRESS[on]}.get(state, on))
        fg = looked_up(b, on + ("_sym_press" if state == "press" else "_sym"))
        if circle is None or fg is None:
            return f"no{cls}colours"
        alpha = 1.0 if state in ("hover", "press") else 0.0
        c = image.get_color()
        symbol = tuple(round(v * 255) for v in (c.red, c.green, c.blue))
        at, w, h = image_pixels(image)
        cx, cy = w / 2, h / 2
        row = [x for x in range(w) if any(at(x, h // 2))]
        width = row[-1] - row[0] + 1 if row else 0
        r = width / 2 - 1.5
        inside = [at(x, y) for y in range(h) for x in range(w) if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r]
        if not inside:
            return f"nocircle({cls},{state},empty)"
        got = max(set(inside), key=inside.count)
        dark = max(inside, key=lambda p: sum(abs(a - b) for a, b in zip(p, got)))
        if got != circle:
            return "nocircle(%s,%s,%02X%02X%02X,want:%02X%02X%02X)" % ((cls, state) + got + circle)
        if alpha == 0:
            if max(abs(a - b) for a, b in zip(dark, got)) > 6:
                return "symbolatrest(%s,%s,%02X%02X%02X,circle:%02X%02X%02X)" % ((cls, state) + dark + got)
            if c.alpha > 0.01:
                return "symbolstyledatrest(%s,%s,%.2f)" % (cls, state, c.alpha)
        elif not on_line(dark, got, fg, alpha):
            return "nosymboldrawn(%s,%s,%02X%02X%02X,circle:%02X%02X%02X,want:%02X%02X%02X/%.1f)" % ((cls, state) + dark + got + fg + (alpha,))
        elif symbol != fg or abs(c.alpha - alpha) > 0.01:
            return "nosymbol(%s,%s,%02X%02X%02X/%.2f,want:%02X%02X%02X/%.2f)" % ((cls, state) + symbol + (c.alpha,) + fg + (alpha,))
        read[cls] = width
    if not all(read["close"] >= read[c] + 3 for c in ("minimize", "maximize")):
        return "noclosewider(" + ",".join(f"{c}:{w}" for c, w in read.items()) + ")"
    return "wbuttons"


def find_css(widget, name):
    # the first widget below this one (or itself) whose CSS node has the given name
    if widget.get_css_name() == name:
        return widget
    child = widget.get_first_child()
    while child is not None:
        found = find_css(child, name)
        if found is not None:
            return found
        child = child.get_next_sibling()
    return None


def heights(widgets):
    return ",".join(str(w.get_height()) if w is not None else "0" for w in widgets)


def in_emoji():
    # the heights of the emoji chooser's search entry and its first button (it hangs under the
    # entry's text, inside the bar, as a popover; its cells are named emoji)
    emoji = find_css(bar_entry, "popover")
    return heights([find_css(emoji, "entry"), find_css(emoji, "button")] if emoji is not None else [None, None])


def report():
    menu.popup()
    out = [drawn(button, lambda w: w // 2, "accent_bg_color", "accent"),
           "hb33" if bar.get_height() == 33 else f"nohb33({bar.get_height()})",
           centred4(bar, bar_open),
           window_buttons(bar),
           drawn(label, lambda w: w // 2, "accent_color", "text"),
           bars33(), middle(), subin(), gap24(bar), window_buttons(dbar)]
    # The row under the pointer, then pressed: each state is set, then drawn on a later frame,
    # when GTK has restyled the row. Then the window's buttons of an unfocused bar, all three under
    # the pointer in it, maximize under the pointer; the same two of the default-decoration bar.
    row = side.get_row_at_index(0)
    maximize = find_style(bar, "maximize")
    buttons = [find_style(bar, c) for c in ("minimize", "maximize", "close")]
    dbuttons = [find_style(dbar, c) for c in ("minimize", "maximize", "close")]
    steps = [
        (row, Gtk.StateFlags.PRELIGHT, lambda: drawn(row, lambda w: w - 8, "theme_selected_bg_color", "sel")),
        (row, Gtk.StateFlags.ACTIVE, lambda: drawn(row, lambda w: w - 8, "theme_selected_bg_color", "sel")),
        (bar, Gtk.StateFlags.BACKDROP, lambda: window_buttons(bar)),
        (buttons, Gtk.StateFlags.BACKDROP | Gtk.StateFlags.PRELIGHT, lambda: window_buttons(bar)),
        (maximize, Gtk.StateFlags.PRELIGHT, lambda: window_buttons(bar)),
        (maximize, Gtk.StateFlags.PRELIGHT | Gtk.StateFlags.ACTIVE, lambda: window_buttons(bar)),
        (dbar, Gtk.StateFlags.BACKDROP, lambda: window_buttons(dbar)),
        (dbuttons, Gtk.StateFlags.BACKDROP | Gtk.StateFlags.PRELIGHT, lambda: window_buttons(dbar)),
    ]

    def in_state():
        widget, flag, read = steps.pop(0)
        out.append(read())
        # a step's widget is one widget or a list of them (each set and unset alike)
        for w in widget if isinstance(widget, list) else [widget] if widget is not None else []:
            w.unset_state_flags(flag)
        if not steps:
            # the menu, then, closed, the emoji chooser: one popup holds the pointer at a time
            out.append(heights(in_menu))
            menu.popdown()
            find_css(bar_entry, "text").activate_action("misc.insert-emoji", None)

            # read once the chooser is up and laid out (its heights the same two ticks running, none
            # 0), or give up after 10 s
            seen = {"last": None, "tries": 50}

            def emoji_done():
                now = in_emoji()
                seen["tries"] -= 1
                if (now != seen["last"] or "0" in now.split(",")) and seen["tries"] > 0:
                    seen["last"] = now
                    return True
                out.append(now)
                print(*out, flush=True)
                loop.quit()
                return False
            GLib.timeout_add(200, emoji_done)
            return False
        nxt = steps[0][0]
        for w in nxt if isinstance(nxt, list) else [nxt] if nxt is not None else []:
            w.set_state_flags(steps[0][1], False)
        return True
    row.set_state_flags(steps[0][1], False)
    GLib.timeout_add(300, in_state)
    return False


def when_laid_out(tries=[75]):
    # measure once every bar has its height (the ladder is many windows): asked every 200 ms after
    # the first 1.5 s, 15 s at most
    tries[0] -= 1
    if tries[0] > 0 and any(b.get_height() == 0 for _, b, _ in matrix + [("", bar, None)]):
        return True
    report()
    return False


GLib.timeout_add(1500, lambda: GLib.timeout_add(200, when_laid_out) and False)
loop.run()
EOF
cat > "$run/chooser4.py" <<'EOF'
# Print the height of the header bar of GTK 4's own file chooser, the dialog every program gets
# (Chrome's among them). On its own: it comes up late and would cover the windows accent4.py draws.
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import GLib, Gtk

Gtk.Settings.get_default().set_property("gtk-font-name", "Noto Sans 10")
# (with a header bar whatever the setting for dialogs says)
chooser = Gtk.FileChooserDialog(title="Open", action=Gtk.FileChooserAction.OPEN, use_header_bar=1)
chooser.present()
loop = GLib.MainLoop()


def report():
    print(chooser.get_titlebar().get_height(), flush=True)
    loop.quit()
    return False


GLib.timeout_add(1500, report)
loop.run()
EOF
measure() { # THEME: the measures, in $run/THEME
	rc=0
	XDG_RUNTIME_DIR="$run/xdg" WLR_BACKENDS=headless WLR_RENDERER=pixman GTK_THEME=$1 LANG=C.UTF-8 \
		GSK_RENDERER=cairo timeout 60 labwc -s "sh -c 'python3 $run/bars.py > $run/$1 2>$run/$1.err;
			python3 $run/accent4.py > $run/$1.4 2>$run/$1.4.err;
			python3 $run/chooser4.py > $run/$1.c 2>$run/$1.c.err; labwc --exit'" \
		> "$run/labwc.log" 2>&1 || rc=$?
}
# The list row under adw-gtk3 alone, which Chamarel should not change
measure adw-gtk3
read -r _ _ _ _ _ _ adw_row _ < "$run/adw-gtk3" || { echo "no measure under adw-gtk3 (labwc exit $rc)"; exit 1; }
# and the heights of the controls in a menu and in the emoji chooser a GTK 4 header bar opens, the
# last two of its measures
adw_menu=$(awk '{ print $(NF - 1) }' "$run/adw-gtk3.4")
adw_emoji=$(awk '{ print $NF }' "$run/adw-gtk3.4")
case ,$adw_menu,$adw_emoji, in *,,* | *,0,*) echo "no GTK 4 popup measure under adw-gtk3: '$adw_menu' '$adw_emoji'"
	tail -n 5 "$run/adw-gtk3.4.err"; exit 1 ;; esac
for t in $themes; do
	measure "$t"
	read -r room shown chooser stacked subtitle close row mark tree places gap toggle wclose wclosed titlebtn titlehover titleactive press \
		wclosehb whover wpress notify menubtn < "$run/$t" || {
		echo "$t: no measure of the header bars (labwc exit $rc)"; tail -n 5 "$run/$t.err"; exit 1; }
	bad=
	[ "$room" = 33 ] || bad="$bad; a header bar with room for a subtitle is $room px"
	[ "$shown" = 33 ] || bad="$bad; a header bar showing a subtitle is $shown px"
	[ "$chooser" = 33 ] || bad="$bad; the file chooser's header bar is $chooser px"
	[ "$stacked" = 33 ] || bad="$bad; a header bar in a stack that is the title bar is $stacked px"
	[ "$subtitle" = inside ] || bad="$bad; the subtitle shown is not whole inside its bar: $subtitle"
	[ "$close" = 20 ] || bad="$bad; the close button is $close px, not 20"
	[ "$row" = "$adw_row" ] || bad="$bad; a list row with a subtitle is $row px, $adw_row under adw-gtk3"
	[ -z "$bad" ] || { echo "$t: GTK 3 title bars, 33 px expected (32 and the bottom border)$bad"; exit 1; }
	[ "$mark" = bar ] || { echo "$t: a selected sidebar row has no 3 px bar of its own colour at its start: $mark"; exit 1; }
	[ "$tree" = bar ] || { echo "$t: a selected row of a sidebar tree view has no 3 px bar at its start: $tree"; exit 1; }
	[ "$places" = bar ] || { echo "$t: a selected row of the places sidebar has no straight 3 px bar at its start: $places"; exit 1; }
	[ "$toggle" = toggle ] || { echo "$t: a toggle that is on has no border of sel-border around the selection colour: $toggle"; exit 1; }
	[ "$gap" = gap24 ] || { echo "$t: the window's buttons of a GTK 3 title bar are not 24 px apart: $gap"; exit 1; }
	[ "$wclose" = wbuttons ] || { echo "$t: GTK 3 window buttons at rest are off their round colours, soft symbols or sizes: $wclose"; exit 1; }
	[ "$wclosed" = wbuttons ] || { echo "$t: GTK 3 window buttons of an unfocused window are off their faded colours or symbols: $wclosed"; exit 1; }
	[ "$wclosehb" = wbuttons ] || { echo "$t: GTK 3 window buttons of an unfocused window under the pointer are off their lighter step or whole symbols: $wclosehb"; exit 1; }
	[ "$whover" = wbuttons ] || { echo "$t: GTK 3 window buttons with maximize under the pointer are off: $whover"; exit 1; }
	[ "$wpress" = wbuttons ] || { echo "$t: GTK 3 window buttons with maximize pressed are off its darker step or whole symbol: $wpress"; exit 1; }
	[ "$titlebtn" = titlebtn ] || { echo "$t: the default button of a title bar is off the theme's title-btn: $titlebtn"; exit 1; }
	[ "$titlehover" = titlehover ] || { echo "$t: the default button of a title bar under the pointer is off title-btn-hover: $titlehover"; exit 1; }
	[ "$titleactive" = titleactive ] || { echo "$t: the default button of a title bar pressed is off title-btn-active: $titleactive"; exit 1; }
	[ "$press" = bar ] || { echo "$t: a selected places row while pressed loses its bar or colour: $press"; exit 1; }
	if [ "$notify" = notify ]; then echo "PASS $t: notification card"
	else echo "FAIL $t: notification card: not the shell's surface and text, or its first action does not stand out: $notify"; exit 1; fi
	if [ "$menubtn" = menubutton ]; then echo "PASS $t: a button in a menu the panel opens"
	else echo "FAIL $t: a button in a menu the panel opens (the sound menu's player) is not the shell's button with its symbol in the shell's text: $menubtn"; exit 1; fi
	read -r accent hb4 centred4 wclose4 text4 bars4 middle4 subin4 gap4 dwclose4 hover4 press4 wclosed4 wclosehb4 whover4 \
		wpress4 dwclosed4 dwclosehb4 menu4 emoji4 \
		< "$run/$t.4" || { echo "$t: no GTK 4 measure"; tail -n 5 "$run/$t.4.err"; exit 1; }
	[ "$bars4" = bars ] || { echo "$t: a GTK 4 header bar with something else in it is not 33 px: $bars4"; exit 1; }
	[ "$middle4" = middle ] || { echo "$t: something in a GTK 4 title bar is not in its middle: $middle4"; exit 1; }
	[ "$subin4" = subin ] || { echo "$t: a subtitle in a GTK 4 title bar is not whole inside it: $subin4"; exit 1; }
	[ "$gap4" = gap24 ] || { echo "$t: the window's buttons of a GTK 4 title bar are not 24 px apart: $gap4"; exit 1; }
	[ "$wclosehb4" = wbuttons ] || { echo "$t: GTK 4 window buttons of an unfocused window under the pointer are off their lighter step or whole symbols: $wclosehb4"; exit 1; }
	[ "$whover4" = wbuttons ] || { echo "$t: GTK 4 window buttons with maximize under the pointer are off: $whover4"; exit 1; }
	[ "$wpress4" = wbuttons ] || { echo "$t: GTK 4 window buttons with maximize pressed are off its darker step or whole symbol: $wpress4"; exit 1; }
	[ "$dwclose4" = wbuttons ] || { echo "$t: GTK 4 window buttons of a dialog's bar (.default-decoration) at rest are off: $dwclose4"; exit 1; }
	[ "$dwclosed4" = wbuttons ] || { echo "$t: GTK 4 window buttons of an unfocused dialog's bar (.default-decoration) do not fade: $dwclosed4"; exit 1; }
	[ "$dwclosehb4" = wbuttons ] || { echo "$t: GTK 4 window buttons of an unfocused dialog's bar under the pointer are off their lighter step or whole symbols: $dwclosehb4"; exit 1; }
	read -r chooser4 < "$run/$t.c" || { echo "$t: no measure of GTK 4's file chooser"; tail -n 5 "$run/$t.c.err"; exit 1; }
	[ "$chooser4" = 33 ] || { echo "$t: the header bar of GTK 4's file chooser is $chooser4 px, not 33"; exit 1; }
	case ,$menu4,$emoji4, in *,,* | *,0,*) echo "$t: a menu a GTK 4 title bar opens or its emoji chooser did not open: '$menu4' '$emoji4'"; exit 1 ;; esac
	[ "$menu4" = "$adw_menu" ] || {
		echo "$t: a button, entry, spin button and subtitle in a menu a GTK 4 title bar opens are $menu4 px, $adw_menu under adw-gtk3"; exit 1; }
	[ "$emoji4" = "$adw_emoji" ] || {
		echo "$t: the search entry and a button of the emoji chooser an entry in a GTK 4 title bar opens are $emoji4 px, $adw_emoji under adw-gtk3"; exit 1; }
	[ "$accent" = accent ] || { echo "$t: GTK 4 draws a suggested button off the theme's accent: $accent"; exit 1; }
	[ "$hb4" = hb33 ] || { echo "$t: a GTK 4 header bar is not 33 px (32 and the bottom line, as GTK 3's): $hb4"; exit 1; }
	[ "$centred4" = centred ] || { echo "$t: a button of a GTK 4 title bar is not in its middle: $centred4"; exit 1; }
	[ "$wclose4" = wbuttons ] || { echo "$t: GTK 4 window buttons at rest are off their round colours, soft symbols or sizes: $wclose4"; exit 1; }
	[ "$text4" = text ] || { echo "$t: GTK 4 draws accent text off the theme's accent: $text4"; exit 1; }
	[ "$hover4" = sel ] || { echo "$t: GTK 4: a selected sidebar row under the pointer loses its colour: $hover4"; exit 1; }
	[ "$wclosed4" = wbuttons ] || { echo "$t: GTK 4 window buttons of an unfocused window are off their faded colours or symbols: $wclosed4"; exit 1; }
	[ "$press4" = sel ] || { echo "$t: GTK 4: a selected sidebar row while pressed loses its colour: $press4"; exit 1; }
done
echo "theme test: ok"
