#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Backport the complete Dropbear recipe and matching patches from OpenWrt 25.12.
(
    set -e
    revision=6f0284357a3d4e0ae8eb71aeb0dcd9e362ed66ef # Dropbear 2026.95
    pkg=package/network/services/dropbear
    test -f "$pkg/Makefile"
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    git init -q "$tmp"
    git -C "$tmp" remote add origin https://github.com/openwrt/openwrt.git
    git -C "$tmp" fetch --depth=1 --filter=blob:none origin "$revision"
    git -C "$tmp" checkout "$revision" -- "$pkg"
    grep -qxF 'PKG_VERSION:=2026.95' "$tmp/$pkg/Makefile"
    rm -rf "$pkg"
    mv "$tmp/$pkg" "$pkg"
)
if [ $? -ne 0 ]; then
    echo "Failed to prepare Dropbear" >&2
    exit 1
fi

# Modify default IP
sed -i 's/192.168.6.1/192.168.10.1/g' package/base-files/files/bin/config_generate

# Use the upstream HomeProxy checkout with the current firmware's LuCI framework.
homeproxy_dir="$PWD/upstream/luci-app-homeproxy"
if [ ! -d "$homeproxy_dir/.git" ]; then
  git clone --branch master --depth 1 https://github.com/immortalwrt/homeproxy.git "$homeproxy_dir" || exit 1
fi
ln -sfnT "$homeproxy_dir" package/feeds/luci/luci-app-homeproxy || exit 1
git -C "$homeproxy_dir" log -1 --format='HomeProxy upstream: %H (%cs)' || exit 1

# Modify default theme
#sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile

# Modify hostname
#sed -i 's/OpenWrt/P3TERX-Router/g' package/base-files/files/bin/config_generate

# 临时解决Rust问题
# sed -i 's/ci-llvm=true/ci-llvm=false/g' feeds/packages/lang/rust/Makefile

# add date in output file name
sed -i -e '/^IMG_PREFIX:=/i BUILD_DATE := $(shell date +%Y%m%d)' \
       -e '/^IMG_PREFIX:=/ s/\($(SUBTARGET)\)/\1-$(BUILD_DATE)/' include/image.mk

# set ubi to 122M
#sed -i 's/reg = <0x5c0000 0x7000000>;/reg = <0x5c0000 0x7a40000>;/' target/linux/mediatek/dts/mt7981b-cudy-tr3000-v1-ubootmod.dts

# disable downloading llvm from ci. needed for building from historical commits
#sed -i 's/--set=llvm.download-ci-llvm=true/--set=llvm.download-ci-llvm=false/' feeds/packages/lang/rust/Makefile

# Add OpenClash Meta
# mkdir -p files/etc/openclash/core

# wget -qO "clash_meta.tar.gz" "https://raw.githubusercontent.com/vernesong/OpenClash/core/master/meta/clash-linux-arm64.tar.gz"
# tar -zxvf "clash_meta.tar.gz" -C files/etc/openclash/core/
# mv files/etc/openclash/core/clash files/etc/openclash/core/clash_meta
# chmod +x files/etc/openclash/core/clash_meta
# rm -f "clash_meta.tar.gz"

# BIN_DIR="$GITHUB_WORKSPACE/openwrt/files/usr/bin"
# mkdir -p "$BIN_DIR"

# -------- 下载并解压 easytier ARM64 -------
# echo "Downloading easytier..."
# EASYTIER_VER="2.5.0"
# curl -L -o easytier.zip https://github.com/EasyTier/EasyTier/releases/download/v2.5.0/easytier-linux-aarch64-v${EASYTIER_VER}.zip
# TMP_DIR=$(mktemp -d)
# unzip -d "$TMP_DIR" easytier.zip
# rm "$TMP_DIR"/easytier-linux-aarch64/easytier-web-embed
# mv "$TMP_DIR"/easytier-linux-aarch64/* "$BIN_DIR/"
# chmod +x "$BIN_DIR"/easytier-*
# rm -rf "$TM
