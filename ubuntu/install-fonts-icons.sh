#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
font_dir="$data_dir/fonts/dotfiles-ubuntu"
icon_dir="$data_dir/icons"

if bash "$script_dir/verify-fonts-icons.sh" >/dev/null 2>&1; then
    echo 'The dotfiles fonts and icon themes are already available.'
    exit 0
fi

for tool in curl dpkg-deb tar unzip xz sha256sum fc-cache fc-match gtk-update-icon-cache; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Required command missing: %s\n' "$tool" >&2
        exit 1
    fi
done

for theme in Papirus Papirus-Dark; do
    destination="$icon_dir/$theme"
    if [[ ( -e "$destination" || -L "$destination" ) && ! -r "$destination/index.theme" ]]; then
        printf 'Cannot install over an existing path: %s\n' "$destination" >&2
        exit 1
    fi
done

mkdir -p -- "$data_dir"
work_dir="$(mktemp -d -- "$data_dir/.dotfiles-ubuntu.XXXXXXXX")"
trap 'rm -rf -- "$work_dir"' EXIT
cd -- "$work_dir"

download() {
    curl --fail --silent --show-error --location --proto '=https' \
        --retry 2 --connect-timeout 15 --max-time 180 \
        --output "${2:-${1##*/}}" "$1"
}

nerd_release=https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1
maple_release=https://github.com/subframe7536/maple-font/releases/download/v7.9
wenkai_release=https://github.com/lxgw/LxgwWenKai/releases/download/v1.530
ubuntu_pool=https://archive.ubuntu.com/ubuntu/pool
for archive in FiraCode JetBrainsMono NerdFontsSymbolsOnly; do
    download "$nerd_release/$archive.tar.xz"
done
download "$maple_release/MapleMono-NF-CN.zip"
download "$wenkai_release/lxgw-wenkai-v1.530.zip"
download "$ubuntu_pool/main/f/fonts-font-awesome/fonts-font-awesome_5.0.10+really4.7.0~dfsg-4.1_all.deb"
download "$ubuntu_pool/multiverse/f/fonts-jetbrains-mono/fonts-jetbrains-mono_2.242+ds-2_all.deb"
download "$ubuntu_pool/main/f/fonts-noto/fonts-noto-core_20201225-1build1_all.deb"
download "$ubuntu_pool/universe/p/papirus-icon-theme/papirus-icon-theme_20220204-1_all.deb"
sha256sum --strict --check "$script_dir/SHA256SUMS"

mkdir -p fonts/{FiraCode,JetBrainsMono,SymbolsNerdFont,MapleMonoNFCN,LXGWWenKaiMono,JetBrains,NotoSans,FontAwesome}
for package in ./*.deb; do
    dpkg-deb -x "$package" unpacked
done
tar -xf FiraCode.tar.xz -C fonts/FiraCode --wildcards \
    'FiraCodeNerdFont-*.ttf' 'FiraCodeNerdFontMono-*.ttf' LICENSE
tar -xf JetBrainsMono.tar.xz -C fonts/JetBrainsMono --wildcards \
    'JetBrainsMonoNerdFont-*.ttf' OFL.txt
tar -xf NerdFontsSymbolsOnly.tar.xz -C fonts/SymbolsNerdFont SymbolsNerdFont-Regular.ttf LICENSE
unzip -q -j MapleMono-NF-CN.zip 'MapleMono-NF-CN-*.ttf' LICENSE.txt -d fonts/MapleMonoNFCN
unzip -q -j lxgw-wenkai-v1.530.zip 'lxgw-wenkai-v1.530/LXGWWenKaiMono-*.ttf' lxgw-wenkai-v1.530/OFL.txt -d fonts/LXGWWenKaiMono

install -m 0644 unpacked/usr/share/fonts/truetype/jetbrains-mono/*.ttf fonts/JetBrains/
install -m 0644 unpacked/usr/share/fonts/truetype/noto/NotoSans-*.ttf fonts/NotoSans/
install -m 0644 unpacked/usr/share/fonts/opentype/font-awesome/FontAwesome.otf fonts/FontAwesome/
for spec in JetBrains:fonts-jetbrains-mono NotoSans:fonts-noto-core FontAwesome:fonts-font-awesome; do
    install -m 0644 "unpacked/usr/share/doc/${spec#*:}/copyright" "fonts/${spec%%:*}/copyright"
done

# Papirus-Dark links to directories in Papirus. Build both caches in place.
for theme in Papirus Papirus-Dark; do
    if [[ ! -r "$icon_dir/$theme/index.theme" ]]; then
        gtk-update-icon-cache -f "unpacked/usr/share/icons/$theme"
    fi
done

mkdir -p -- "$font_dir" "$icon_dir"
cp -a fonts/. "$font_dir/"
for theme in Papirus Papirus-Dark; do
    if [[ ! -r "$icon_dir/$theme/index.theme" ]]; then
        mv -T -n -- "unpacked/usr/share/icons/$theme" "$icon_dir/$theme"
    fi
done
fc-cache "$font_dir"
bash "$script_dir/verify-fonts-icons.sh"
