# trashbian: kernel pinned to a tag, and trashbian-config in the image.
# No driver package is installed: that is the user's choice, on the box.

function post_family_config__trashbian_kernel_tag() {
	declare version
	version="$(. "${USERPATCHES_PATH}/versions.env" && echo "${KERNEL_TAG}")"
	[[ -n "${version}" ]] || exit_with_error "trashbian: no KERNEL_TAG in versions.env"
	declare -g KERNELBRANCH="tag:${version}"
	display_alert "trashbian" "kernel ${KERNELBRANCH}" "info"
}

function post_family_tweaks__trashbian_config() {
	run_host_command_logged cp "${USERPATCHES_PATH}/trashbian-config.deb" "${SDCARD}/root/trashbian-config.deb"
	run_host_command_logged chroot "${SDCARD}" apt-get -q update
	run_host_command_logged chroot "${SDCARD}" env DEBIAN_FRONTEND=noninteractive \
		apt-get -y -q install --no-install-recommends /root/trashbian-config.deb
	rm -f "${SDCARD}/root/trashbian-config.deb"
}
