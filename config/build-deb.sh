#!/bin/sh
# build-deb.sh OUTDIR: trashbian-config_<tag>_all.deb and the bare script
set -eu
cd "$(dirname "$0")/.."
. ./versions.env
TAG=$KERNEL-$RELEASE; OUT=$1; P=$(mktemp -d)
mkdir -p "$OUT" "$P/DEBIAN" "$P/usr/sbin" "$P/usr/lib/trashbian"; find "$P" -type d -exec chmod 755 {} +
sed "s/@TAG@/$TAG/; s/@KERNEL@/$KERNEL/; s/@SSVWRAP@/$ssvwrap/" config/trashbian-config > "$OUT/trashbian-config"
sh -n "$OUT/trashbian-config"
install -m 0755 "$OUT/trashbian-config" "$P/usr/sbin/"
install -m 0755 config/s805-update-boot "$P/usr/lib/trashbian/"
cat > "$P/DEBIAN/control" <<CTL
Package: trashbian-config
Version: $TAG
Architecture: all
Maintainer: trashelec
Section: admin
Priority: optional
Depends: curl, ca-certificates, whiptail, device-tree-compiler, python3
Homepage: https://github.com/trashelec/trashbian
Description: choose the vendor drivers of a trashbian TV box
 Menu that installs and removes the driver packages of the same release.
CTL
dpkg-deb --root-owner-group -b "$P" "$OUT/trashbian-config_${TAG}_all.deb"
