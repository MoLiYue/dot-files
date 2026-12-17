#!/usr/bin/env bash
# Download curated wallpapers, full galleries, and public rurudo illustrations.

set -euo pipefail

WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}"
CATPPUCCIN_DIR="$WALLPAPER_DIR/catppuccin-mocha"
RURUDO_DIR="$WALLPAPER_DIR/rurudo"
export GIT_TERMINAL_PROMPT=0

download_file() {
    local url="$1" destination="$2" temporary
    if [[ -s "$destination" ]]; then
        printf '  Exists: %s\n' "${destination#"$WALLPAPER_DIR"/}"
        return 0
    fi

    printf '  Downloading: %s\n' "${destination#"$WALLPAPER_DIR"/}"
    temporary="${destination}.tmp.$$"
    rm -f -- "$temporary"
    if ! curl --fail --location --silent --show-error --retry 2 \
        --connect-timeout 15 --max-time 300 --output "$temporary" "$url"; then
        rm -f -- "$temporary"
        return 1
    fi
    if [[ ! -s "$temporary" ]]; then
        printf 'Downloaded file is empty: %s\n' "$url" >&2
        rm -f -- "$temporary"
        return 1
    fi
    mv -- "$temporary" "$destination"
}

clone_gallery() {
    local name="$1" url="$2" destination="$3" sparse_dir="${4:-}"
    local actual_origin temporary
    local -a git_options

    if [[ -d "$destination/.git" ]]; then
        actual_origin="$(git -C "$destination" remote get-url origin 2>/dev/null)" || return 1
        if [[ "$actual_origin" != "$url" && "$actual_origin" != "${url%.git}" ]]; then
            printf 'Unexpected repository at %s: %s\n' "$destination" "$actual_origin" >&2
            return 1
        fi
        printf 'Updating %s...\n' "$name"
        if [[ -n "$sparse_dir" ]]; then
            git -C "$destination" sparse-checkout set --no-cone "$sparse_dir" || return 1
        fi
        git -C "$destination" pull --ff-only
        return
    fi

    if [[ -e "$destination" ]]; then
        printf 'Refusing to replace non-repository path: %s\n' "$destination" >&2
        return 1
    fi

    printf 'Downloading %s...\n' "$name"
    temporary="${destination}.tmp.$$"
    if [[ -e "$temporary" ]]; then
        printf 'Temporary path already exists: %s\n' "$temporary" >&2
        return 1
    fi

    git_options=(clone --depth 1 --filter=blob:none)
    if [[ -n "$sparse_dir" ]]; then
        git_options+=(--sparse)
    fi
    if ! git "${git_options[@]}" -- "$url" "$temporary"; then
        rm -rf -- "$temporary"
        return 1
    fi
    if [[ -n "$sparse_dir" ]] && ! git -C "$temporary" sparse-checkout set --no-cone "$sparse_dir"; then
        rm -rf -- "$temporary"
        return 1
    fi
    if ! mv -- "$temporary" "$destination"; then
        rm -rf -- "$temporary"
        return 1
    fi
}

main() {
    local failed=0 name

    # Do not let rotation select files while a collection is being checked out.
    if command -v systemctl >/dev/null 2>&1 \
        && systemctl --user is-active --quiet wallpaper-rotation.timer 2>/dev/null; then
        systemctl --user stop wallpaper-rotation.timer
        trap 'systemctl --user start wallpaper-rotation.timer >/dev/null 2>&1 || true' EXIT
    fi

    mkdir -p "$CATPPUCCIN_DIR" "$RURUDO_DIR"

    printf 'Installing individually selected wallpapers...\n'
    if ! download_file \
        'https://raw.githubusercontent.com/imanubdesigner/wallppuccin/main/wallpapers/alpine-twilight.webp' \
        "$CATPPUCCIN_DIR/alpine-twilight.webp"; then
        failed=1
    fi
    for name in dark-waves.jpg blue-landscape.png city-on-water.jpg cabin-2.jpg black-hole.png; do
        if ! download_file \
            "https://raw.githubusercontent.com/orangci/walls-catppuccin-mocha/master/$name" \
            "$CATPPUCCIN_DIR/$name"; then
            failed=1
        fi
    done

    if ! clone_gallery \
        'wallppuccin' \
        'https://github.com/imanubdesigner/wallppuccin.git' \
        "$CATPPUCCIN_DIR/wallppuccin" \
        '/wallpapers/'; then
        failed=1
    fi

    if ! clone_gallery \
        'walls-catppuccin-mocha' \
        'https://github.com/orangci/walls-catppuccin-mocha.git' \
        "$CATPPUCCIN_DIR/walls-catppuccin-mocha"; then
        failed=1
    fi

    # Public illustrations from rurudo's official website. Keep the original
    # files unmodified; see SOURCES.md for attribution and usage notes.
    printf 'Installing public rurudo illustrations...\n'
    while IFS='|' read -r name url; do
        if ! download_file "$url" "$RURUDO_DIR/$name"; then
            failed=1
        fi
    done <<'RURUDO_WALLPAPERS'
stigma-artwork.jpg|https://rurudot.net/wp/wp-content/uploads/2022/08/FZox1DBaQAAee2M-orig-scaled.jpg
eve-and-sugar.webp|https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-27dfb8eb.webp
summer-sky.webp|https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-998ceb7d.webp
murasaki-shion-2nd-anniversary.webp|https://rurudot.net/wp/wp-content/uploads/2020/08/img-260728-45837048.webp
eve-crimson.webp|https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-8afe63e9.webp
eve-white-garden.webp|https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-1c8e2c82.webp
eve-unreal-cover-art.jpg|https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-b3be116f.jpg
RURUDO_WALLPAPERS

    cat > "$RURUDO_DIR/SOURCES.md" <<'RURUDO_SOURCES'
# rurudo 公开插画来源

作者：**rurudo**。图片来自 [rurudo 官方网站](https://rurudot.net/)公开提供的原图，
仅保存用于本机个人壁纸，文件未经过裁剪、修改或再次发布。各作品权利属于作者及相关权利方。
请勿转载、公开再分发或二次加工；另请遵守作者的[使用指南](https://rurudot.net/guideline/)

| 本地文件 | 原始尺寸 | 官方公开图片地址 |
| --- | --- | --- |
| `stigma-artwork.jpg` | 2560×1440 | https://rurudot.net/wp/wp-content/uploads/2022/08/FZox1DBaQAAee2M-orig-scaled.jpg |
| `eve-and-sugar.webp` | 2000×1415 | https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-27dfb8eb.webp |
| `summer-sky.webp` | 2000×1349 | https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-998ceb7d.webp |
| `murasaki-shion-2nd-anniversary.webp` | 2000×1373 | https://rurudot.net/wp/wp-content/uploads/2020/08/img-260728-45837048.webp |
| `eve-crimson.webp` | 1782×1000 | https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-8afe63e9.webp |
| `eve-white-garden.webp` | 3500×1726 | https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-1c8e2c82.webp |
| `eve-unreal-cover-art.jpg` | 1920×1080 | https://rurudot.net/wp/wp-content/uploads/2026/07/img-260728-b3be116f.jpg |

相关官方作品页：

- STIGMA：https://rurudot.net/backnumber/stigma/
- 紫咲シオン 2 周年纪念插画：https://rurudot.net/works/紫咲シオン-2周年記念グッズイラスト/
- Eve UNREAL Cover Art ver.：https://rurudot.net/works/イヴ-unreal-カバーアートver/

来源最后验证：2026-12-17。
RURUDO_SOURCES

    if ((failed != 0)); then
        printf 'Some wallpapers could not be downloaded; rerun this script to retry.\n' >&2
        return 1
    fi
    printf 'Wallpapers installed under %s\n' "$WALLPAPER_DIR"
}

main "$@"
