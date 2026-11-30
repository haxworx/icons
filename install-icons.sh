#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

case ${1:-} in
    --user)
        [[ $# == 1 && $EUID != 0 ]] || exit 2
        icon_root="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
        ;;
    '')
        if [[ $EUID != 0 ]]; then
            printf 'Run sudo ./install-icons.sh for system installation.\n' >&2
            exit 1
        fi
        icon_root="${DESTDIR:-}/usr/share/icons"
        ;;
    *)
        printf 'Usage: %s [--user]\n' "$0" >&2
        exit 2
        ;;
esac

for source in hicolor/*/apps/*; do
    install -Dm644 "$source" "$icon_root/$source"
done

for name in clion phpstorm; do
    png="hicolor/128x128/apps/$name.png"
    if [[ ${1:-} == --user ]]; then
        # A flat icon can take precedence over the hicolor copy.
        for directory in "$icon_root" "$HOME/.icons"; do
            if [[ -f $directory/$name.png ]]; then
                install -m644 "$png" "$directory/$name.png"
            fi
        done
    else
        directory="${DESTDIR:-}/opt/$name/bin"
        if [[ -f $directory/$name.png ]]; then
            install -m644 "$png" "$directory/$name.png"
        fi
        if [[ -f $directory/$name.svg ]]; then
            install -m644 "hicolor/scalable/apps/$name.svg" "$directory/$name.svg"
        fi
    fi
done

if [[ -f $icon_root/hicolor/index.theme ]] && command -v gtk-update-icon-cache >/dev/null; then
    gtk-update-icon-cache -f "$icon_root/hicolor"
fi
printf 'Installed icons in %s/hicolor.\n' "$icon_root"
