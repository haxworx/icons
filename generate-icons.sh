#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
shopt -s nullglob

for theme in "crazy lab" midnight atelier observatory "default elementary"; do
    for source in "$theme"/*.svg "$theme"/*.png; do
        filename=${source##*/}
        name=${filename%.*}
        if [[ $source == *.svg ]]; then
            install -Dm644 "$source" "$theme/hicolor/scalable/apps/$name.svg"
        elif [[ -f $theme/$name.svg ]]; then
            continue
        fi
        for size in 16 22 24 32 36 48 64 72 96 128 192 256 512; do
            for scale in 1 2; do
                directory="${size}x${size}"
                if [[ $scale == 2 ]]; then
                    directory+="@2"
                fi
                pixels=$((size * scale))
                output="$theme/hicolor/$directory/apps/$name.png"
                mkdir -p -- "${output%/*}"
                if [[ $source == *.svg ]]; then
                    rsvg-convert -w "$pixels" -h "$pixels" -o "$output" "$source"
                else
                    magick "$source" -resize "${pixels}x${pixels}" "$output"
                fi
            done
        done
    done
done
