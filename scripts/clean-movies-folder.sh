#!/usr/bin/env bash
set -euo pipefail

MOVIES_DIR="${MOVIES_DIR:-/mnt/storage-hdd/Media/Movies}"
DRY_RUN=false

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS] [MOVIES_DIR]

Remove Jellyfin metadata files (.nfo, artwork images, .trickplay, etc.) from the movies folder.

Options:
  -n, --dry-run       Show what would be removed without deleting anything
  -d, --dir <path>    Path to movies directory (default: $MOVIES_DIR)
  -h, --help          Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -d|--dir)
            if [[ $# -lt 2 ]]; then
                echo "Error: --dir requires a path argument." >&2
                exit 1
            fi
            MOVIES_DIR="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            echo "Error: Unknown option '$1'" >&2
            usage >&2
            exit 1
            ;;
        *)
            MOVIES_DIR="$1"
            shift
            ;;
    esac
done

if [[ ! -d "$MOVIES_DIR" ]]; then
    echo "Error: Movies directory '$MOVIES_DIR' does not exist." >&2
    exit 1
fi

if [[ "$DRY_RUN" == true ]]; then
    echo "=== DRY RUN MODE (no files will be deleted) ==="
fi
echo "Scanning: $MOVIES_DIR"
echo

dir_count=0
file_count=0

# 1. Remove Jellyfin metadata directories (*.trickplay, extrafanart, extrathumbs, .actors)
while IFS= read -r -d '' dir; do
    ((dir_count += 1))
    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY RUN] Would remove directory: $dir"
    else
        echo "Removing directory: $dir"
        rm -rf -- "$dir"
    fi
done < <(
    find "$MOVIES_DIR" -depth -type d \( \
        -iname "*.trickplay" -o \
        -iname "extrafanart" -o \
        -iname "extrathumbs" -o \
        -iname ".actors" \
    \) -print0
)

# 2. Remove Jellyfin metadata files (*.nfo and local artwork images)
# Matches standard Jellyfin/Kodi naming conventions:
#   - *.nfo
#   - poster, folder, cover, default, movie, fanart*, backdrop*, background*,
#     art, clearart, logo, clearlogo, banner, thumb, landscape, disc, cdart
#   - <video-name>-<artwork-type>.<ext>
# across extensions: .jpg, .jpeg, .png, .webp, .tbn
while IFS= read -r -d '' file; do
    ((file_count += 1))
    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY RUN] Would remove file: $file"
    else
        echo "Removing file: $file"
        rm -f -- "$file"
    fi
done < <(
    find "$MOVIES_DIR" -type f \
        -not -path "*/*.trickplay/*" \
        -not -path "*/extrafanart/*" \
        -not -path "*/extrathumbs/*" \
        -not -path "*/.actors/*" \
        \( \
        -iname "*.nfo" -o \
        \( \
            \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.tbn" \) \
            \( \
                -iname "poster.*" -o -iname "*-poster.*" -o \
                -iname "folder.*" -o -iname "*-folder.*" -o \
                -iname "cover.*" -o -iname "*-cover.*" -o \
                -iname "default.*" -o -iname "*-default.*" -o \
                -iname "movie.*" -o \
                -iname "fanart*.*" -o -iname "*-fanart*.*" -o \
                -iname "backdrop*.*" -o -iname "*-backdrop*.*" -o \
                -iname "background*.*" -o -iname "*-background*.*" -o \
                -iname "art.*" -o -iname "*-art.*" -o \
                -iname "clearart.*" -o -iname "*-clearart.*" -o \
                -iname "logo.*" -o -iname "*-logo.*" -o \
                -iname "clearlogo.*" -o -iname "*-clearlogo.*" -o \
                -iname "banner.*" -o -iname "*-banner.*" -o \
                -iname "thumb.*" -o -iname "*-thumb.*" -o \
                -iname "landscape.*" -o -iname "*-landscape.*" -o \
                -iname "disc.*" -o -iname "*-disc.*" -o \
                -iname "cdart.*" -o -iname "*-cdart.*" \
            \) \
        \) \
    \) -print0
)

echo
if [[ "$DRY_RUN" == true ]]; then
    echo "Dry run complete: $file_count metadata file(s) and $dir_count metadata folder(s) would be removed."
else
    echo "Cleanup complete: removed $file_count metadata file(s) and $dir_count metadata folder(s)."
fi
