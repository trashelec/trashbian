Debian trixie, Linux 7.3.8, for three TV boxes.

| File | What it is |
|---|---|
| `trashbian_*_rk322x.img.xz`, `_s905w`, `_s805` | SD card image |
| `trashbian_*_s805-amlnfw.img.xz` | S805 with the wrapped NAND driver, **experimental** |
| `trashbian-config` | menu that installs the drivers you choose (already in the images) |
| `trashbian-<box>-<driver>_*.deb` | one driver each, used by `trashbian-config` |
| `linux-*.deb` | the kernel and its headers |

On a box that already runs this kernel:

```sh
curl -fLO https://github.com/trashelec/trashbian/releases/download/@TAG@/trashbian-config
sudo sh trashbian-config
```

Changes since 7.3.8-1:

- S805: the video decoder gave no frames on 7.3 (it could not open its own sysfs
  file from a workqueue); fixed.
- S805: the CPU clock is fixed at the maximum. Armbian was putting the `ondemand`
  governor back, and changing the clock could hang the box.
- S805: the kernel package carries both NAND drivers, and there is a second image,
  `s805-amlnfw`, installed and running on one box.
- S805: `install-to-internal` also runs from a USB stick, and formats the NAND in
  one go instead of leaving it busy after the first boot.
- `trashbian-config` finishes an interrupted package installation before it starts.
- The GPU package cannot be removed while Kodi or RetroArch needs it.

**Known problem:** on the S805 `reboot` sometimes does not come back; cut the
power. **The S905W image has not been booted yet.** The README has the list of
what was tested.
