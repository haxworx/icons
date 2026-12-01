# EFL icon variants

Each set contains the same 18 launcher icons. The directory names correspond to
the labels in Elaro's theme picker.

| Directory | Palette |
| --- | --- |
| Crazy Lab | Original artwork |
| Midnight | Slate and blue from Elaro's Midnight theme |
| Atelier | Warm paper and terracotta from Elaro's Porcelain theme |
| Observatory | Navy and teal from Elaro's Verdigris theme |
| Default Elementary | Neutral graphite and silver |

## Install

Install all five as selectable icon themes for your user account.

```sh
./install-icons.sh --user --all
```

Choose a theme such as **Observatory** in your desktop's icon theme settings.
Installing all themes keeps them available side by side. To copy one set of
launcher icons directly into your account's `hicolor` fallback, use:

```sh
./install-icons.sh --user --theme observatory
```

Omit `--theme` to install Crazy Lab into `hicolor`. For a system-wide install,
use `sudo ./install-icons.sh` with the same options, omitting `--user`.
Existing per-user copies take precedence over system-wide copies. Run the
`--user --theme` command as your desktop user to update those copies too.
If Enlightenment is using a named icon theme, select the matching variant in
its icon theme settings.

Reinstalling a theme refreshes existing copies of these launcher icons,
including extra raster sizes and HiDPI scales. Selecting a variant with
`--theme` also refreshes matching fallback and flat icons in the chosen
installation scope. Resizing an extra size uses ImageMagick.

## Artwork

Crazy Lab holds the existing Brave, CLion, PhpStorm, Proton Mail and Terminology
icons alongside copies of the sibling projects' launcher artwork. The sibling
sources are listed below. Their notices are in [licenses](licenses/).

| Icon | Source relative to the EFL directory |
| --- | --- |
| Eclair | `eclair/data/icons/hicolor/scalable/apps/eclair.svg` |
| Elaro | `elaro/data/images/elaro.svg` |
| Elements | `elements/data/icons/elements.svg` |
| Endorse | `endorse/data/icons/endorse.svg` |
| Engage | `engage/data/engage.svg` |
| Equation | `equation/data/equation_calculator.svg` |
| Eternity | `eternity/data/icons/eternity.svg` |
| Evisum and its CPU and memory launchers | `evisum/data/icons/` |
| Explore | `explore/data/icons/explore.svg` |
| Exposure | `exposure/data/icons/exposure.svg` |
| Scribble | `scribble/data/icons/scribble.svg` |

Encourage and Widgets use shared desktop icon names. Engage also ships an
embedded module icon, which follows the module's own artwork.

The rendered icons are included. After changing an original, regenerate the
variants with Python 3 and Pillow, then render the sizes with librsvg and
ImageMagick.

```sh
python3 recolor-icons.py
./generate-icons.sh
```
