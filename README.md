# trashbian

Debian for old TV boxes: one recipe that builds the kernel and the image of
three boxes, and the vendor's own drivers as packages you install only if you
want them.

| Box | SoC | In the kernel package | Optional drivers |
|---|---|---|---|
| `s805` (MXQ) | Amlogic S805 | NAND ([amlnf](https://github.com/trashelec/amlnf)) | sdio, wifi, video, audio, gpu, bt |
| `rk322x` | Rockchip RK3228/RK3229 | NAND ([rknand-wrapper](https://github.com/trashelec/rknand-wrapper)) | wifi, video, gpu, bt |
| `s905w` | Amlogic S905W/S905X | (eMMC, mainline) | wifi, video, gpu, bt |

It uses the [Armbian build framework](https://github.com/armbian/build),
untouched and at a fixed revision. It is **not Armbian**, and the Armbian
project does not support it. The same box name is sold with many different
boards inside: expect to adapt the device tree if yours differs.

## Tested

| | S905W | RK322x | S805 |
|---|---|---|---|
| Image boots | not yet | yes, SD | yes (`s805-amlnfw`), from a USB stick with a hand-made `recovery.img` |
| `install-to-internal` from that image, boot without the card | not yet | yes | yes (`s805-amlnfw`) |
| `trashbian-config`: Wi-Fi, video, GPU | yes | yes | yes |
| Bluetooth dongle (bt) | driver only | yes | up/down and inquiry, no pairing |
| HDMI audio | - | - | sound card present, not listened to |

One unit of each. The RK322x and S905W were tested with the files of 7.3.8-1,
the S805 with builds made just before 7.3.8-2. The `s805` image was not booted.

Known problems on the S805:

- `reboot` sometimes does not come back (4 times in 38 here). Cutting the power brings it back; the NAND
  was intact every time. Cause unknown.
- Writing to an SD card was never confirmed on our unit: one card is worn out and
  the other one, good on the RK322x, gives CRC errors at any clock with two
  different drivers.
- The 0a12:0001 rev 19.15 dongle may need a power cut after `bt` is installed.

## The two S805 images

| Image | NAND driver |
|---|---|
| `s805` | [amlnf](https://github.com/trashelec/amlnf): Amlogic's driver, ported (its source was changed) |
| `s805-amlnfw` | [amlnf-wrapper](https://github.com/trashelec/amlnf-wrapper): the same driver, source untouched behind a compatibility layer |

The kernel is the same and carries both modules; `/etc/trashbian/nand-driver`
says which one `install-to-internal` puts in the boot image. The second one is
**experimental**: it is the root of one installed box since 2026-12-13, and went
through several power cuts there. Discard (TRIM) is off in it.

## Use

Write the image of your box to an SD card, boot it, and install to the internal
storage (`install-to-internal` on the S805 and RK322x, `/root/install-aml.sh` on
the S905W). Then, on the internal system:

```sh
sudo trashbian-config
```

It shows the drivers of your box, marks the ones installed, and changes only
what you change, after showing the list and asking. The same without the menu:

```sh
trashbian-config status
trashbian-config install wifi gpu
trashbian-config remove gpu
```

- The first install needs a network cable: the Wi-Fi driver comes by download.
- On the S805, `sdio`, `wifi`, `video` and `gpu` need nodes in the device tree,
  which is inside the boot image in the NAND. The script asks separately before
  rewriting it, and keeps a copy in `/var/lib/trashbian/boot.img.orig`.
- It refuses to run on another kernel than the one its packages were built for.
- It does not update the kernel.

## Firmware

The Wi-Fi firmware and the Amlogic video microcode are not in the packages.
`trashbian-config` downloads them from where they are public, checks the
sha256, and keeps a file that is already there. `libmali` is redistributed as
ARM released it, with its licence.

## How it is built

`versions.env` pins everything: kernel tag, Armbian revision and the commit of
each driver. The `build` workflow has three steps:

1. **image**: kernel and SD image of each box;
2. **drivers**: one `.deb` per driver, against the headers step 1 just made
   (`build-drivers.sh`);
3. **release**: everything under one tag, with `SHA256SUMS`.

Each driver lives in its own repository; this one only builds and packages them.

## License

GPL-2.0 for what is here. The drivers follow the licence of their repositories.
