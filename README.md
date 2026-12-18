# Chamarel

Chamarel is the visual style of [Dodotux](https://dodotux.org), a classic desktop built on Debian:
a GTK theme, a theme for the labwc compositor and an icon theme, in the colours of one palette named
after the island of Mauritius. It installs on its own, on any distribution.

| Theme | Windows | Panels, menus, notifications |
|---|---|---|
| Chamarel | light | dark |
| Chamarel-Night | dark | dark |
| Chamarel-Day | light | light |

- **GTK 3 and GTK 4**, on top of [adw-gtk3](https://github.com/lassekongo83/adw-gtk3): GTK 3
  programs look like libadwaita ones, and header bars of both are as tall as labwc's title bars.
- **labwc**: window frames, menus and on-screen displays; the title beside the application's icon, and
  three round buttons in the island's colours, as GTK title bars draw them too.
- **Icons**: [Kora](https://github.com/bikass/kora) with the folders of
  [Tela](https://github.com/vinceliuice/Tela-icon-theme) in the palette's sage, and icons of our own for
  the session and the file manager.

## Building

Chamarel builds with meson, as a distribution packages it:

```sh
meson setup ../build -Dkora=/path/to/kora -Dtela=/path/to/tela
meson install -C ../build --destdir "$PWD/../out"
```

| Option | Default | |
|---|---|---|
| `theme` | `true` | install the GTK and labwc themes into `<datadir>/themes` |
| `icons` | `true` | install the icon theme into `<datadir>/icons/Chamarel` |
| `kora`, `tela` | `kora`, `tela` | where the Kora and Tela releases are unpacked; relative to the source |

`icons/components` lists the Kora and Tela releases the icons are made for, with the sha256 of each.
The build directory is outside the source, so no file of a build is ever packed with it. Nothing is
fetched or built there: each part installs straight from the source. The GTK themes need adw-gtk3
installed. The icon theme is put together in its target and refuses one that is there already: remove
`<datadir>/icons/Chamarel` before installing it again.

A release is a tag `v<version>`. Its GitHub release carries the archive of the tag as a file,
`chamarel-<version>.tar.gz`: that is what a distribution builds from, and the release notes give its
sha256.

## The palette

Every colour lives in `palette.json`: brand colours, the roles a theme is written in, and the
contrast each pair of roles must keep. `tools/theme.py` fills the templates (`*.in`) from it; the files
it writes are part of the source, so a build needs no Python.

A program outside Chamarel (a terminal, a panel, a login screen) can take its colours from the
palette too. It keeps a copy of a release's `palette.json` and `tools/theme.py`, laid out side by side
as here, and a targets file of its own, `{"targets": [...]}`, each target as in the palette. From its
own top directory it runs

    python3 <copy>/tools/theme.py --consumer <targets file> [--check]

The palette is read from beside the tool; the targets file and every template and output it names
are taken from the working directory. Only the consumer's templates are read and only its outputs
written: Chamarel's own templates are not needed. What only the consumer draws must be listed in the
palette's `given`, per variant. The check of a release here makes sure that every role, every
translucency a pair judges and every `alpha-decor` entry is drawn by Chamarel or given, in each variant
(pairs, `given` and `alpha-decor` are all kept per variant), so the consumer's check asks the rest: each
given entry is drawn by its templates, and each translucency they draw in a variant is judged by a pair
or an `alpha-decor` entry of that variant. `given` is written for one consumer, Dodotux, the desktop
Chamarel was made for: it holds exactly what Dodotux draws and Chamarel does not.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

GPL-2.0-or-later ([LICENSE](LICENSE)), copyright The Dodotux authors ([AUTHORS](AUTHORS)). The icon
theme installs Kora and Tela, both GPL-3.0-only ([icons/LICENSE.GPL-3](icons/LICENSE.GPL-3)); so are
the files of this repository drawn from them: `icons/index.theme`,
`icons/{icons-src,icons}/apps/scalable/file-manager-sage.svg{.in,}` (after Kora) and
`icons/{icons-src,icons}/places/scalable/default-user-{home,desktop}.svg{.in,}` (a Tela folder with our
pictures on it).
