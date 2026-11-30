#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

for name in brave-desktop clion phpstorm proton-mail terminology; do
    install -Dm644 "$name.svg" "hicolor/scalable/apps/$name.svg"
    for size in 16 22 24 32 36 48 64 72 96 128 192 256 512; do
        for scale in 1 2; do
            directory="${size}x${size}"
            if [[ $scale == 2 ]]; then
                directory+="@2"
            fi
            pixels=$((size * scale))
            mkdir -p "hicolor/$directory/apps"
            rsvg-convert -w "$pixels" -h "$pixels" \
                -o "hicolor/$directory/apps/$name.png" "$name.svg"
        done
    done
done
