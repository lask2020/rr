# VS600HD USB installer image (NVMe or SATA SSD target)

Release tag: `vs600hd-installer-1.0`

This is the standard RR loader USB image, updated with the VS600HD dual-bus
kernel and initrd, for installing DSM 7.1.1-50047 onto a blank internal NVMe or
SATA SSD. Write this image to a flash drive with balena Etcher.

## Assets

- `vs600hd-installer.img.xz` (2.5 GiB, compressed; split into 2 release assets)
  - `vs600hd-installer.img.xz.part00`
  - `vs600hd-installer.img.xz.part01`
  - `SHA256SUMS`
- Uncompressed image: 3.5 GiB (`3757047808` bytes)
- Uncompressed SHA256: `59402073925559f9bb979d6863f0a4a387d3c286e6de99b6ceded10e3ab472b7`
- Compressed SHA256: `1c72eb1c5d4fc046d62f4414214925c7528176b21ca960cf1fcfc22dbb965efe`

Reassemble the compressed file before writing:

```sh
cat vs600hd-installer.img.xz.part00 vs600hd-installer.img.xz.part01 > vs600hd-installer.img.xz
sha256sum vs600hd-installer.img.xz
# 1c72eb1c5d4fc046d62f4414214925c7528176b21ca960cf1fcfc22dbb965efe
xz -t vs600hd-installer.img.xz
```

Open `vs600hd-installer.img.xz` directly in balena Etcher and write it to a USB
flash drive (4 GB or larger). Etcher supports `.img.xz` directly.

## First boot / installation

1. Boot the target machine from the USB flash drive (UEFI or legacy BIOS).
2. The RR loader starts; with the default `bootwait=120`, open either:
   - `http://<device-ip>:7681/` within 2 minutes for the RR menu (TTYD), or
   - let it continue to the DSM Web Assistant at `http://<device-ip>:5000/`
     (on a blank internal NVMe/SATA SSD it shows "Set up your Synology VS600HD now").
3. For clean installation, target disk must be blank. In Web Assistant click
   **Install** and supply the official VS600HD DSM 7.1.1-50047 PAT file
   (`VS600HD_0064.pat`) or use RR menu tools to format/install.
4. The installer image contains the custom 5.10.55+ kernel; on boot the NVMe
   namespace is exposed as `/dev/sata1` and the SATA SSD is `/dev/sata1` too, so
   the installed system consistently uses `/dev/sata1p1` root and
   `/dev/sata1p3` `/volume1`.

## Verified in Proxmox VM 401

- Loader booted UEFI from the install image with a blank 28 GiB NVMe target.
- RR `boot.sh` loaded the updated 5.10.55+ kernel/initrd.
- RR TTYD menu opened on port 7681 with a 120 s boot window.
- DSM Web Assistant opened on port 5000: "Welcome! Set up your Synology VS600HD now!"
  (`Install` button visible) while the target NVMe disk was still blank.
- Full click-through Web Assistant installation was not completed in VM 401;
  finish and validate on the target hardware before production use.

## Note

- The official VS600HD `.pat` is not redistributed here; download the matching
  DSM 7.1.1-50047 PAT for VS600HD/VS600FL from Synology Download Center.
- The separate `vs600hd-dual-1.1` release is the preinstalled single-disk image
  (raw flash to NVMe/SSD), not this installer.
