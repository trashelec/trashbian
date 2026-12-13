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

Changes since 7.3.8-1: the S805 kernel package carries both NAND drivers, and
there is a second S805 image; the GPU package cannot be removed while Kodi or
RetroArch needs it.

**The S805 and S905W images have not been booted yet.** The README has the list
of what was tested.
