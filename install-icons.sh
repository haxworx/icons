#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
shopt -s nullglob

themes=("crazy lab" midnight atelier observatory "default elementary")
labels=("Crazy Lab" Midnight Atelier Observatory "Default Elementary")
selected=0
user_install=false
all=false
explicit_theme=false

usage() {
    printf 'Usage: %s [--user] [--theme "crazy lab"|midnight|atelier|observatory|"default elementary" | --all]\n' "$0"
}

while (($#)); do
    case $1 in
        --user) user_install=true ;;
        --theme)
            (($# >= 2)) || { usage >&2; exit 2; }
            shift
            theme=${1,,}
            theme=${theme//-/ }
            selected=-1
            for index in "${!themes[@]}"; do
                if [[ $theme == "${themes[index]}" ]]; then
                    selected=$index
                    break
                fi
            done
            ((selected >= 0)) || { usage >&2; exit 2; }
            explicit_theme=true
            ;;
        --all) all=true ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

if $all && $explicit_theme; then
    usage >&2
    exit 2
fi

if $user_install; then
    [[ $EUID != 0 ]] || exit 2
    icon_root="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
else
    if [[ $EUID != 0 ]]; then
        printf 'Run sudo %s for system installation or use --user.\n' "$0" >&2
        exit 1
    fi
    icon_root="${DESTDIR:-}/usr/share/icons"
fi

refresh_existing() {
    local source_root=$1 target=$2
    shift 2
    local destination filename icon extension size width height scale source temporary
    for destination in "$@"; do
        [[ -f $destination || -L $destination ]] || continue
        filename=${destination##*/}
        extension=${filename##*.}
        icon=${filename%.*}
        [[ -f $source_root/128x128/apps/$icon.png ]] || continue

        if [[ $extension == svg ]]; then
            source="$source_root/scalable/apps/$icon.svg"
            [[ ! -f $source ]] || install -m644 "$source" "$destination"
            continue
        fi
        [[ $extension == png || $extension == xpm ]] || continue

        size=${destination#"$target/"}
        size=${size%%/*}
        width=128
        height=128
        scale=1
        if [[ $size =~ ^([1-9][0-9]*)x([1-9][0-9]*)(@([1-9][0-9]*))?$ ]]; then
            width=${BASH_REMATCH[1]}
            height=${BASH_REMATCH[2]}
            scale=${BASH_REMATCH[4]:-1}
            source="$source_root/$size/apps/$icon.png"
        else
            if command -v magick >/dev/null &&
                size=$(magick identify -ping -format '%w %h' "$destination" 2>/dev/null) &&
                [[ $size =~ ^([1-9][0-9]*)\ ([1-9][0-9]*)$ ]]; then
                width=${BASH_REMATCH[1]}
                height=${BASH_REMATCH[2]}
            fi
            source="$source_root/${width}x${height}/apps/$icon.png"
        fi
        if [[ $extension == png && -f $source ]]; then
            cmp -s "$source" "$destination" || install -m644 "$source" "$destination"
            continue
        fi

        width=$((width * scale))
        height=$((height * scale))
        source="$source_root/512x512@2/apps/$icon.png"
        temporary=$(mktemp)
        if ! magick "$source" -resize "${width}x${height}" "$extension:$temporary" ||
            ! install -m644 "$temporary" "$destination"; then
            rm -f -- "$temporary"
            return 1
        fi
        rm -f -- "$temporary"
    done
}

refresh_cache() {
    local target=$1
    command -v gtk-update-icon-cache >/dev/null || return 0
    if [[ -f $target/index.theme ]]; then
        gtk-update-icon-cache -f "$target"
    elif [[ -f $target/icon-theme.cache ]]; then
        gtk-update-icon-cache -f -t "$target"
    fi
}

install_theme() {
    local index=$1 target=$2 name=$3
    local source_root="${themes[index]}/hicolor"
    local source directory relative size scale directories
    local sources=("$source_root"/*/apps/*)
    local source_directories=("$source_root"/*/apps)

    if ((${#sources[@]} == 0)); then
        printf 'No generated icons for %s. Run ./generate-icons.sh first.\n' "${labels[index]}" >&2
        return 1
    fi

    for source in "${sources[@]}"; do
        install -Dm644 "$source" "$target/${source#"$source_root/"}"
    done

    refresh_existing "$source_root" "$target" "$target"/*/apps/*

    if [[ $name != hicolor ]]; then
        local entries=()
        local scaled_entries=()
        for directory in "${source_directories[@]}"; do
            relative=${directory#"$source_root/"}
            if [[ $relative == *@2/apps ]]; then
                scaled_entries+=("$relative")
            else
                entries+=("$relative")
            fi
        done
        {
            printf '[Icon Theme]\nName=%s\nComment=EFL application icons\nInherits=hicolor\n' "${labels[index]}"
            directories=$(IFS=,; printf '%s' "${entries[*]}")
            printf 'Directories=%s\n' "$directories"
            directories=$(IFS=,; printf '%s' "${scaled_entries[*]}")
            printf 'ScaledDirectories=%s\n' "$directories"
            for relative in "${entries[@]}" "${scaled_entries[@]}"; do
                printf '\n[%s]\nContext=Applications\n' "$relative"
                if [[ $relative == scalable/apps ]]; then
                    printf 'Size=128\nType=Scalable\nMinSize=16\nMaxSize=1024\n'
                else
                    size=${relative%%x*}
                    scale=1
                    [[ $relative != *@2/apps ]] || scale=2
                    printf 'Size=%s\nScale=%s\nType=Fixed\n' "$size" "$scale"
                fi
            done
        } > "$target/index.theme"
    fi

    refresh_cache "$target"
    printf 'Installed %s in %s.\n' "${labels[index]}" "$target"
}

if $all; then
    for index in "${!themes[@]}"; do
        name="efl-${themes[index]// /-}"
        install_theme "$index" "$icon_root/$name" "$name"
    done
    exit
fi

install_theme "$selected" "$icon_root/hicolor" hicolor
source_root="${themes[selected]}/hicolor"
refresh_existing "$source_root" "$icon_root" "$icon_root"/*.{png,svg,xpm}
refresh_cache "$icon_root"
if $user_install; then
    legacy="$HOME/.icons"
    refresh_existing "$source_root" "$legacy" "$legacy"/*.{png,svg,xpm}
    refresh_existing "$source_root" "$legacy/hicolor" "$legacy/hicolor"/*/apps/*
    refresh_cache "$legacy"
    refresh_cache "$legacy/hicolor"
else
    prefix=${DESTDIR:-}
    local_hicolor="$prefix/usr/local/share/icons/hicolor"
    refresh_existing "$source_root" "$local_hicolor" "$local_hicolor"/*/apps/*
    refresh_cache "$local_hicolor"
    for directory in "$prefix/usr/share/pixmaps" "$prefix/usr/local/share/pixmaps" \
        "$prefix/usr/local/share/icons"; do
        refresh_existing "$source_root" "$directory" "$directory"/*.{png,svg,xpm}
        refresh_cache "$directory"
    done
    for name in clion phpstorm; do
        directory="$prefix/opt/$name/bin"
        refresh_existing "$source_root" "$directory" "$directory/$name".{png,svg,xpm}
    done
fi

if ! $user_install && [[ -z ${DESTDIR:-} && -n ${SUDO_USER:-} && $SUDO_USER != root ]]; then
    printf 'Per-user icons take precedence. To update them, run %q --user --theme %q without sudo.\n' \
        "$0" "${themes[selected]}"
fi
