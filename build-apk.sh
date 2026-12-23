#!/bin/sh
# build-apk.sh [version] : builds luci-app-sysdiskbackup-<version>.apk, French included.
# SDK = OpenWrt SDK folder (provides apk and po2lmo).
set -e
V=${1:-1.2.0-r7}; S=$(cd "$(dirname "$0")" && pwd); K=${SDK:-/root/openwrt/sdk}
N=luci-app-sysdiskbackup; W=$(mktemp -d); R=$W/root
cp -r "$S/root" "$R"; mkdir -p "$R/www" "$R/usr/lib/lua/luci/i18n" "$R/usr/share/licenses/$N"
cp -r "$S/htdocs/." "$R/www/"; cp "$S/LICENSE" "$R/usr/share/licenses/$N/"
cp "$S/po/fr/disk-backup.po" "$W/fr.po"; cp "$S/scripts/apk-post-install" "$W/"
find "$W" -type f -exec sed -i 's/\r$//' {} +
$K/staging_dir/hostpkg/bin/po2lmo "$W/fr.po" "$R/usr/lib/lua/luci/i18n/disk-backup.fr.lmo"
chown -R 0:0 "$W"; find "$R" -type d -exec chmod 755 {} +; find "$R" -type f -exec chmod 644 {} +
chmod 755 "$R/usr/libexec/luci-disk-backup" "$R/usr/libexec/luci-gpt-relocate.uc" "$W/apk-post-install"
$K/staging_dir/host/bin/apk mkpkg --info "name:$N" --info "version:$V" --info "arch:noarch" --info "license:MIT" \
 --info "description:Create a restorable raw image of the active OpenWrt system disk on a mounted USB device" \
 --info "origin:$N" --info "maintainer:Alfly-Alyx" --info "url:https://github.com/Alfly-Alyx/$N" \
 --info "depends:luci-base" --info "tags:openwrt:section=luci" \
 --script "post-install:$W/apk-post-install" --script "post-upgrade:$W/apk-post-install" \
 --files "$R" --output "$S/$N-$V.apk"
rm -r "$W"
