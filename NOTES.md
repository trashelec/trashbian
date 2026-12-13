Debian trixie, Linux 7.3.8, for three TV boxes.

| File | What it is |
|---|---|
| `trashbian_*_s805.img.xz`, `_rk322x`, `_s905w` | SD card image |
| `trashbian-config` | menu that installs the drivers you choose (already in the images) |
| `trashbian-<box>-<driver>_*.deb` | one driver each, used by `trashbian-config` |
| `linux-*.deb` | the kernel and its headers |

On a box that already runs this kernel:

```sh
curl -fLO https://github.com/trashelec/trashbian/releases/download/7.3.8-1/trashbian-config
sudo sh trashbian-config
```

Tested on one S905W and one RK322x box that were already running this kernel:
Wi-Fi, video decoder and GPU. The RK322x SD image boots. **The S805 packages are
only built, and the S805 and S905W images have not been booted yet.** See the README.
