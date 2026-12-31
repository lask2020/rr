# VS600HD DSM 7.1.1-50047 — Flash image + USB installer (v1.2)

One release, two ways to install. Both use the same verified disk image.

## 1. Flash drive version (boot directly from USB)

Files:
- `vs600hd-28g.img.xz.part00`
- `vs600hd-28g.img.xz.part01`
- `vs600hd-28g.img.xz.part02`

GitHub limits one release asset to 2 GiB, so the compressed image is split into three parts.

```sh
cat vs600hd-28g.img.xz.part00 vs600hd-28g.img.xz.part01 vs600hd-28g.img.xz.part02 > vs600hd-28g.img.xz
sha256sum -c SHA256SUMS
```

Then open `vs600hd-28g.img.xz` directly in balena Etcher and write it to a 32 GB (or larger) USB flash drive. The image is `30,064,771,072` bytes (28 GiB).

After writing, boot the target from the USB flash drive (UEFI). DSM and SurveillanceVisualStation run directly from it. Verified in VM 401 booting the image through `usb-storage`; single-USB layout: `/` on `/dev/sata1p1`, `/volume1` on `/dev/sata1p3`.

## 2. USB installer version (install to internal NVMe or SATA SSD)

File:
- `vs600hd-installer.img.xz` (single file, 1.8 GiB)

Open `vs600hd-installer.img.xz` directly in balena Etcher and write it to a USB flash drive (16 GiB or larger recommended; 8 GiB minimum). Boot the target board with:
- this installer USB flash, and
- a blank internal NVMe or SATA SSD of at least 28 GiB.

On first boot the installer automatically:
1. finds the first internal NVMe/SATA disk >= 28 GiB,
2. downloads the image parts from this same release (requires network/internet),
3. verifies SHA256 of the compressed image,
4. writes the raw image to the internal disk, and
5. reboots.

After the reboot starts, remove the USB flash. The internal NVMe/SATA disk has its own GPT loader partitions (`p4` ESP `RR1`, `p5` `RR2`, `p6` `RR3`, `p7` BIOS boot), so it boots without any USB drive.

Confirmed in Proxmox VM 401:
- installer downloaded parts from GitHub, verified checksum, wrote `/dev/nvme0n1`;
- after stopping the VM and removing the USB drive, the NVMe disk booted by itself;
- kernel `5.10.55+`, `Model: VS-600hd`, `/volume1` ext4 rw, `SurveillanceVisualStation` running, HTTPS 5001 query API = 200.

## Checksums

See `SHA256SUMS` in this release.

- `vs600hd-28g.img.xz` (joined parts): `1c0a724bb26d2163135880369337c57bf2308eebc422bbd309b84cc83c53ad9d`
- uncompressed `vs600hd-28g.img`: `83d36aebf47b941eee6199741b7fda5c4208a03371dd1abde952a3dc7a3e2a53`
- `vs600hd-installer.img.xz`: `d87e47d1dab813f5ccaa334f483ced59ae4dfca74dc2bec15bab3db694943505`

## First login

- Web UI: `https://<device-ip>:5001`
- User: `admin`
- Temporary password: `SynoAdmin1234` (change it immediately)

## Notes

- Do not enable automatic DSM updates on this custom 5.10.55 kernel/image.
- Old releases were consolidated into this single release and removed.
- Tested in VM 401 (UEFI, NVMe and USB). Physical NUC5CPYH hardware validation was done earlier on the previous single-USB image; re-verify on your hardware if flashing fresh.
