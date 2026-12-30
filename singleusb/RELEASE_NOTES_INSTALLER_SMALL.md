# VS600HD USB installer (small, single-file Etcher image) v1.1

Release tag: `vs600hd-installer-1.1`

## Image

- File: `vs600hd-installer-small.img.xz` (single file, 1.8 GiB, under GitHub's 2 GiB asset limit)
- Uncompressed raw image: `vs600hd-installer-small.img` (2.4 GiB, 2516582400 bytes)
- Uncompressed SHA256: `e0cfd13092e96206ccbea9985d776040143d34f038e17684d65c0cd5fca18422`
- Compressed SHA256: `b14da9557d55e603e8d94ffd134207fc7d68909aa6dd64530eca9406fb9ec5ba`

Open `vs600hd-installer-small.img.xz` directly in balena Etcher and write it to a
4 GB (or larger) USB flash drive. No concatenation step is required.

Verify before flashing:
```sh
sha256sum vs600hd-installer-small.img.xz
# b14da9557d55e603e8d94ffd134207fc7d68909aa6dd64530eca9406fb9ec5ba
xz -t vs600hd-installer-small.img.xz
```

## What is inside

- MBR partition layout (same as the original RR loader USB; GRUB prefix `(,msdos1)`):
  - p1 50 MiB FAT RR1 (GRUB + `user-config.yml`, `bootwait: 120`)
  - p2 50 MiB RR2 (`zImage`/`rd.gz`)
  - p3 2.2 GiB ext4 RR3 (fresh filesystem, no stale deleted blocks)
- p3 contains the updated 5.10.55+ `zImage-dsm` (NVMe namespace mapped to `/dev/sata1`),
  updated `initrd-dsm`, RR `initrd-rr`/`bzImage-rr`, `addons`, `modules`, `lkms`, `cks`,
  and the bundled `-.pat` payload.
- Smaller than the 3.5 GiB v1.0 installer because the RR3 filesystem was rebuilt on
  a 2.2 GiB partition and stale previous backup blocks were removed.

## Usage

1. Write with balena Etcher to USB flash.
2. Boot target machine from USB.
3. Within 120 s open `http://<device-ip>:7681/` for the RR menu (TTYD), or let it
   continue to DSM Web Assistant on `http://<device-ip>:5000/`.
4. On a blank NVMe or SATA SSD, Web Assistant shows "Welcome! Set up your Synology
   VS600HD now!" with an `Install` button. Supply official `VS600HD_0064.pat`
   (DSM 7.1.1-50047) from Synology Download Center when prompted.
5. The installed system uses `/dev/sata1p1` as root and `/dev/sata1p3` as `/volume1`
   for both NVMe (renamed by the custom 5.10.55 kernel) and SATA.

## Verified in Proxmox VM 401

- Booted the smaller image via UEFI from USB with a blank 28 GiB NVMe target.
- RR TTYD menu opened at `t=51s` on port 7681; bootwait is 120 s.
- Previous 3.5 GiB installer (same kernel/initrd/userspace) also showed DSM Web
  Assistant on port 5000 with Install button.

## Limitation

Full click-through Web Assistant installation with PAT upload and post-install
boot was not completed in VM 401; verify on the target hardware before production.
