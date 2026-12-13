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
