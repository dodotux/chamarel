# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 The Dodotux authors
#
# Chamarel, built and installed with meson, as any distribution packages it:
#   meson setup <builddir> [-Dtheme=false] [-Dicons=false] [-Dterminal=false] [-Dkora=<dir>] [-Dtela=<dir>]
#   meson install -C <builddir> [--destdir <dir>] [--dry-run]
# with <builddir> outside this directory, so that no file of a build, with the paths of the machine it
# was set up on, is ever packed with the source. One version for all of it: a release is a tag v<version>.
#   theme/  the GTK and labwc themes Chamarel, Chamarel-Night and Chamarel-Day (option theme)
#   icons/  the icon theme Chamarel, put together from Kora and Tela releases (option icons; kora and
#           tela name where they are unpacked, icons/components lists the ones it is made for)
#   terminal/  the themes of Ghostty, xfce4-terminal, starship, Midnight Commander, Herdr and zsh
#              (option terminal)
# Nothing is built or kept in the build directory: each part installs straight into its target from
# the sources as they are now. The files generated from palette.json (tools/theme.py) are part of the
# source.
project('chamarel',
  version: '0.6.1',
  license: ['GPL-2.0-or-later', 'GPL-3.0-only'],
  meson_version: '>= 1.0',
  default_options: ['prefix=/usr'])

sh = find_program('sh')
if get_option('theme')
  subdir('theme')
endif
if get_option('icons')
  subdir('icons')
endif
if get_option('terminal')
  subdir('terminal')
endif
