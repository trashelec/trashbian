#!/bin/bash
# build-drivers.sh BOX KERNEL_DEBS_DIR OUTDIR
# Builds every driver of BOX against the linux-headers of the same build and
# makes one .deb per driver. Runs in Debian trixie (same gcc as the kernel).
set -euo pipefail
BOX=$1; DEBS=$(realpath "$2"); mkdir -p "$3"; OUT=$(realpath "$3")
TOP=$(dirname "$(realpath "$0")"); . "$TOP/versions.env"
TAG=$KERNEL-$PKGREL
case $BOX in
	s805)   DRV="sdio wifi video audio gpu"; ARCH=arm ;;
	rk322x) DRV="wifi video gpu"; ARCH=arm ;;
	s905w)  DRV="wifi video gpu"; ARCH=arm64 ;;
	*) echo "unknown box $BOX"; exit 1 ;;
esac
if [ $ARCH = arm ]; then DEBARCH=armhf TRIPLET=arm-linux-gnueabihf; else DEBARCH=arm64 TRIPLET=aarch64-linux-gnu; fi
CROSS=$TRIPLET-; command -v ${CROSS}gcc >/dev/null || CROSS=
W=$(mktemp -d "$OUT/../work-$BOX.XXXX"); W=$(realpath "$W"); cd "$W"

# ---- headers of this very kernel, host tools rebuilt for this machine
IMG=$(ls "$DEBS"/linux-image-*.deb); IMGPKG=$(dpkg-deb -f "$IMG" Package); IMGVER=$(dpkg-deb -f "$IMG" Version)
dpkg-deb -x "$(ls "$DEBS"/linux-headers-*.deb)" hdr
K=$(ls -d "$W"/hdr/usr/src/linux-headers-*); KREL=$(cat "$K/include/config/kernel.release")
[ "${KREL%%-*}" = "$KERNEL" ] || { echo "kernel $KREL, expected $KERNEL"; exit 1; }
KM="ARCH=$ARCH CROSS_COMPILE=$CROSS"
make -C "$K" $KM olddefconfig
make -C "$K" $KM -j"$(nproc)" scripts
make -C "$K" $KM -j"$(nproc)" M=scripts/mod
[ ! -f "$K/include/generated/.armbian-build.tar.gz" ] || tar -xzf "$K/include/generated/.armbian-build.tar.gz" -C "$K"

src() { # NAME COMMIT
	git clone -q "https://github.com/trashelec/$1" "$W/$1"; git -C "$W/$1" checkout -q "$2"
	for p in "$TOP/patches/$1"/*.patch; do [ ! -e "$p" ] || git -C "$W/$1" apply -v "$p"; done; }
P=
ko() { # DRIVER FILE [NAME]
	local d="$W/pkg-$1/lib/modules/$KREL/extra"; mkdir -p "$d"
	${CROSS}strip --strip-debug -o "$d/${3:-$(basename "$2")}" "$2"
	modinfo -F vermagic "$d/${3:-$(basename "$2")}" | grep -q "^$KREL " || { echo "wrong vermagic: $2"; exit 1; }
}
ovl() { # DRIVER DTS NAME
	mkdir -p "$W/pkg-$1/usr/share/trashbian/overlays"
	dtc -@ -q -I dts -O dtb -o "$W/pkg-$1/usr/share/trashbian/overlays/$3.dtbo" "$2"; }

# ---- wifi: firmware is not embedded, so the module is GPL only
src ssvwrap "$ssvwrap"
make -C ssvwrap KDIR="$K" $KM MINIMO=1
ko wifi "$(ls ssvwrap/out/*/mod/ssvwrap-s.ko)" ssvwrap.ko

# ---- gpu
src mali-utgard-wrapper "$mali_utgard_wrapper"
make -C mali-utgard-wrapper KDIR="$K" $KM
ko gpu mali-utgard-wrapper/build/mali.ko
case $BOX in
	s805)   ML="libmali-utgard-450-r7p0-gbm.so 19b209307d9341c8d71a0b526624bd1d0363ae365870825eca940594ec0a9d6e" ;;
	rk322x) ML="libmali-utgard-400-r7p0-r1p1-gbm.so a4080756b7e0ab157aaf2a5281287ea56038c14b45aac6a7308ccd1aa9d332fa" ;;
	s905w)  ML="libmali-utgard-450-r7p0-gbm.so 6737a74dcf6abaeb072383f89698f073cd1fd204eaf811cc438638c12288ea77" ;;
esac
CC=${CROSS}gcc sh "$TOP/files/mali/add-libmali.sh" "$W/pkg-gpu" $TRIPLET $ML trashbian-$BOX-gpu
install -D -m 0755 "$TOP/files/clear-execstack.py" pkg-gpu/usr/lib/trashbian/clear-execstack.py

# ---- video and the rest
case $BOX in
s805)
	src amlsdio-wrapper "$amlsdio_wrapper"; make -C amlsdio-wrapper KDIR="$K" $KM
	ko sdio "$(find amlsdio-wrapper/build -name aml_sdio_w.ko)"
	ovl sdio amlsdio-wrapper/dt/aml_sdio-s805-mxq.dtso 10-aml-sdio
	src amports-s805 "$amports_s805"; make -C amports-s805 KDIR="$K" $KM
	ko video "$(find amports-s805/build -name amvdecw.ko)"
	ovl video "$TOP/files/s805/video/cma-s805-mxq.dtso" 20-cma-video
	ovl gpu "$TOP/files/s805/video/cma-s805-mxq.dtso" 20-cma-gpu
	src amlaudio-s805 "$amlaudio_s805"; make -C amlaudio-s805 KDIR="$K" $KM
	ko audio "$(find amlaudio-s805/build -name amlaudiow.ko)" ;;
rk322x)
	src rkmpp-wrapper "$rkmpp_wrapper"; make -C rkmpp-wrapper KDIR="$K" $KM
	ko video rkmpp-wrapper/build/rkmppw-s.ko rkmppw.ko
	ovl video rkmpp-wrapper/dts/rk3229-mpp.dts rk3229-mpp ;;
s905w)
	# the CMA glue needs mm/cma.h, which the headers package does not carry
	mkdir -p "$K/mm"; curl -fsSL -o "$K/mm/cma.h" "https://raw.githubusercontent.com/gregkh/linux/$KERNEL_TAG/mm/cma.h"
	# without UCODE= the microcode is not embedded
	src amvdec-wrapper "$amvdec_wrapper"; make -C amvdec-wrapper KDIR="$K" $KM
	for k in $(find amvdec-wrapper/build/infra amvdec-wrapper/build/media -name '*.ko'); do ko video "$k"; done
	ovl video amvdec-wrapper/dts/gxl-amvdec.dts gxl-amvdec ;;
esac

# ---- one package per driver
desc() { case $1 in
	sdio)  echo "Amlogic SD and SDIO host driver" ;;
	wifi)  echo "iComm SSV6051/SSV6256 Wi-Fi driver (firmware not included)" ;;
	video) echo "vendor hardware video decoder" ;;
	audio) echo "Amlogic I2S/HDMI audio driver" ;;
	gpu)   echo "ARM Mali Utgard r7p0: kernel driver and libmali (GBM)" ;; esac; }
OLD=tvbox-$([ $BOX = s905w ] && echo gxl || echo $BOX)-drivers
for d in $DRV; do
	P=$W/pkg-$d; N=trashbian-$BOX-$d; F=$TOP/files/$BOX/$d
	mkdir -p "$P/DEBIAN" "$P/etc/modprobe.d" "$P/etc/modules-load.d"; chmod 755 "$P" "$P/DEBIAN"
	install -m 0644 "$F/modprobe" "$P/etc/modprobe.d/$N.conf"
	install -m 0644 "$F/modules" "$P/etc/modules-load.d/$N.conf"
	UNITS=
	for u in "$F"/*.service; do [ -e "$u" ] || continue
		install -D -m 0644 "$u" "$P/usr/lib/systemd/system/$(basename "$u")"; UNITS="$UNITS $(basename "$u")"; done
	for r in "$F"/*.rules; do [ -e "$r" ] || continue
		install -D -m 0644 "$r" "$P/usr/lib/udev/rules.d/$(basename "$r")"; done
	DEP="$IMGPKG (= $IMGVER)"; PROV=
	[ $d != gpu ] || DEP="$DEP, libdrm2, python3"
	[ $BOX-$d != s805-wifi ] || DEP="$DEP, trashbian-s805-sdio"
	# Kodi and RetroArch depend on the old package's name: the GPU answers for it,
	# so that it cannot be removed from under them
	[ $d != gpu ] || PROV="Provides: $OLD"
	{ echo "Package: $N"; echo "Version: $TAG"; echo "Architecture: $DEBARCH"; echo "Maintainer: trashelec"
	  echo "Section: kernel"; echo "Priority: optional"; echo "Depends: $DEP"; echo "Recommends: trashbian-config"
	  echo "Conflicts: $OLD (<< 8)"; [ -z "$PROV" ] || echo "$PROV"
	  echo "Homepage: https://github.com/trashelec/trashbian"
	  echo "Description: $(desc $d), for $KREL"
	  echo " Built against this exact kernel. Use trashbian-config to install it: it also"
	  echo " gets the firmware and puts the driver's nodes in the device tree."; } > "$P/DEBIAN/control"
	{ echo '#!/bin/sh'; echo 'set -e'; echo '[ "$1" = configure ] || exit 0'
	  echo "depmod $KREL"
	  [ $d != gpu ] || { echo "python3 /usr/lib/trashbian/clear-execstack.py /usr/lib/$TRIPLET/mali/libmali.so"; echo ldconfig; }
	  [ -z "$UNITS" ] || echo "systemctl enable$UNITS >/dev/null 2>&1 || true"; } > "$P/DEBIAN/postinst"
	[ -z "$UNITS" ] || printf '#!/bin/sh\nset -e\n[ "$1" != remove ] || systemctl disable%s >/dev/null 2>&1 || true\n' "$UNITS" > "$P/DEBIAN/prerm"
	DM='[ "$1" != remove ] || [ ! -d /lib/modules/'$KREL' ] || depmod '$KREL
	if [ -f "$P/DEBIAN/postrm" ]; then sed -i "s#^set -e\$#set -e\n${DM//&/\\&}#" "$P/DEBIAN/postrm"
	else printf '#!/bin/sh\nset -e\n%s\n' "$DM" > "$P/DEBIAN/postrm"; fi
	for s in preinst postinst prerm postrm; do [ ! -f "$P/DEBIAN/$s" ] || { chmod 755 "$P/DEBIAN/$s"; sh -n "$P/DEBIAN/$s"; }; done
	find "$P" -type d -exec chmod 755 {} +
	dpkg-deb --root-owner-group -b "$P" "$OUT/${N}_${TAG}_$DEBARCH.deb"
	dpkg-deb -I "$OUT/${N}_${TAG}_$DEBARCH.deb"; dpkg-deb -c "$OUT/${N}_${TAG}_$DEBARCH.deb"
done

# ---- bt: that repository knows how to package itself
src btusb-csr1915 "$btusb_csr1915"; cd btusb-csr1915
make KDIR="$K" $KM
P=$W/pkg-bt; mkdir -p "$P/DEBIAN"; make install-files DESTDIR="$P" KREL="$KREL"
${CROSS}strip --strip-debug "$P/lib/modules/$KREL/updates/btusb_csr1915.ko"
for s in postinst postrm; do sed "s/@KREL@/$KREL/g" debian/$s > "$P/DEBIAN/$s"; chmod 755 "$P/DEBIAN/$s"; done
printf '%s\n' "Package: btusb-csr1915-$KREL" "Version: 2" "Architecture: $DEBARCH" "Maintainer: trashelec" \
	"Section: kernel" "Priority: optional" "Depends: $IMGPKG (= $IMGVER)" "Homepage: https://github.com/trashelec/btusb-csr1915" \
	"Description: driver for the CSR Bluetooth clone 0a12:0001 rev 19.15 ($KREL)" \
	" Takes only that dongle over from btusb; other dongles are not touched." > "$P/DEBIAN/control"
find "$P" -type d -exec chmod 755 {} +
dpkg-deb --root-owner-group -b "$P" "$OUT/btusb-csr1915-${KREL}_2_$DEBARCH.deb"
ls -la "$OUT"
