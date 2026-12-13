# nand-amlnfw: S805 image that uses amlnf-wrapper (amlnfw.ko) for the NAND
# instead of the amlnf port. Both modules are in the kernel package.
function post_family_tweaks__nand_amlnfw() {
	mkdir -p "${SDCARD}/etc/trashbian"
	echo amlnfw > "${SDCARD}/etc/trashbian/nand-driver"
	# discard was never tested through the wrapper
	ln -sf /dev/null "${SDCARD}/etc/systemd/system/fstrim.timer"
	display_alert "trashbian" "NAND driver: amlnfw" "info"
}
