# Contributing to Chamarel

Chamarel is the visual style of the Dodotux desktop: GTK and labwc themes and an icon theme, all in the
colours of one palette. Dodotux itself lives at [dodotux/dodotux](https://github.com/dodotux/dodotux).

## Layout

| Path | What |
|---|---|
| `palette.json` | brand colours, roles, the contrast pairs, and the files generated from them |
| `theme/` | the GTK 3/4 and labwc themes: templates (`*.in`), the layers generated from them, `themes.sh`, `test.sh` |
| `icons/` | the icon theme: `assemble.sh`, our icons (`icons-src/*.in` generate `icons/`), `components` (Kora, Tela), `test.sh` |
| `terminal/` | the themes of the terminal and the programs in it (Ghostty, xfce4-terminal, starship, Midnight Commander, Herdr, zsh): a template (`*.in`) for each program and the file generated from it, `test.sh` |
| `tools/` | `theme.py` and its tests; `ci-build.sh`, `release.sh`; the rest is the check core of Dodotux ([docs/checks.md](docs/checks.md)) |
| `.githooks/`, `checks.conf`, `.core/source` | the hooks: the check core, pinned to its source, and this repository's own part (`pre-commit-repo`) |
| `.github/workflows/` | CI: `lint.yml` (the core's checks and ours), `build.yml` (build and test on amd64 and arm64) |

## Before the first commit

Set up every clone; git does not turn hooks on for you:

```sh
tools/setup-clone.sh                  # must end with "0 failed": proves the hooks run and refuse
tools/setup-clone.sh --no-word-list   # the same, for a clone without a forbidden-word list
```

The checks are those of every Dodotux repository: text rules (no Cyrillic, none of the clone's forbidden
words), secrets, shellcheck, Conventional Commits, and a pre-push check of everything a push publishes
([docs/checks.md](docs/checks.md)). This repository's own part checks the theme: every generated file is
what `palette.json` makes of its template and every pair keeps its contrast (`tools/theme.py --check`),
and runs the tests of the theme tool and of the release script when they change.

The check core is a copy: change it in [dodotux/dodotux](https://github.com/dodotux/dodotux) and bring it
here with its `tools/sync-core.sh`, never by hand; a copy that differs from its source is refused.

## Changing the theme

1. Change a template, or a role in `palette.json`; never a generated file (each says "do not edit").
2. `python3 tools/theme.py` writes the generated files again; stage them with your change.
3. `tools/ci-build.sh` builds and tests every part as CI does (docker): meson install in a clean Debian
   forky, then `theme/test.sh`, `icons/test.sh` and `terminal/test.sh`, which draw real windows under a
   headless labwc (the terminal's on Ghostty and Herdr from the Dodotux archive, as users get them).

## How a change is released

```
commit (hooks) --> push to dev --> CI: lint.yml + build.yml --> tools/release.sh --> tag, main, release
```

`main` holds what is released; open pull requests against `dev`. `tools/release.sh <version>` releases
the newest commit of `dev` once its runs are green and `meson.build` says that version: it pushes the
tag `v<version>`, waits for CI to pass on the tag too, moves `main` there (fast-forward) and makes a
GitHub release that carries the tag's archive as a file, `chamarel-<version>.tar.gz`, once the archive is
seen to hold that commit; the notes give the file's address and sha256. Stopped after the tag is
published, it is run again and goes on from the tag. Nothing reaches `main` any other way, so CI does
not run again when `main` moves: the commit has passed on `dev` and on the tag. Dodotux takes that file
as the source of its `chamarel-*` packages, and its `palette.json` and `tools/theme.py` to check its own
targets (`--consumer`, see the README).

## Rules

- **This repository is public.** No notes, session logs, machine details, e-mail addresses or secrets.
- **Licence.** New files are GPL-2.0-or-later, `Copyright (C) <year> The Dodotux authors`; files drawn
  from Kora or Tela stay GPL-3.0-only (README.md, "Licence").
- **Commits** follow [Conventional Commits](https://www.conventionalcommits.org/):
  `<type>[optional scope]: <description>`, in English, imperative mood, lowercase, no trailing period.
- **Language.** Everything here is in English.
- **Shell scripts** follow [docs/shell.md](docs/shell.md); a new test is proven check by check: each
  check is made to fail once by a needle of its own (rule 33).
