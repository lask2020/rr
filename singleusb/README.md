# VS600HD single-USB RR/DSM 7.1.1-50047 build

This repository collects the source changes used to boot and run `DSM 7.1.1-50047`
(`geminilakevs` / `VS600HD` / kernel `5.10.55+`) from **one USB flash drive**
(loader + DSM system + `/volume1`) instead of separate loader USB and SATA disk.

Tested in Proxmox VM 401 with a single USB image exposed as `usb0`, and on
physical NUC5CPYH (Braswell, BIOS PYBSWCEL.86A.0027.2015.0507.1758):
- kernel `5.10.55+`
- `/` = `/dev/sata1p1` (ext4 rw)
- `/volume1` = `/dev/sata1p3` (ext4 rw)
- `SurveillanceVisualStation` package installed and `running`
- HTTP 5000 `webapi/query.cgi` returns `200`
- shutdown powers off; VisualStation login renders over HDMI/i915

## Contents

- `patches/linux-5.10.55-kernel-singleusb.patch`
  - `drivers/scsi/sd.c`: expose USB storage as internal `/dev/sata1` when `usbasinternal` is on the kernel command line.
  - `drivers/usb/storage/scsiglue.c`, `uas.c`: fill `syno_block_info` with `pciepath`, `ata_port_no`, and `driver=ahci` for USB-attached disks.
  - `fs/namespace.c`: drop the `kexec_test_flags` restriction on `MS_MOVE`/`MS_BIND` so `switch_root` works from the RR ramdisk.
  - `lib/synolib/syno_kexec_test.c`, `arch/x86/boot/compressed/head_64.S`: replace unresolved `__DECOMPRESSION_TYPE__` build placeholder with `123456789`.
- `kernel-src/`: the six final patched kernel files, ready to copy over the Synology 7.3-86009 `linux-5.10.x` source tree.
- `configs/linux-5.10.55-geminilakevs.config`: final kernel `.config` used for the build.
- `configs/changes-from-base.diff`: config delta from the pre-single-USB `.config` (USER_NS, PARAVIRT/XEN, VGA/VT, THP, DCB, etc.).
- `patches/initrd-dsm-singleusb.patch`, `initrd-dsm/`: DSM `initrd-dsm` changes.
  - `usr/bin/disks.sh`: label-based `synoboot` discovery for RR1/RR2/RR3 (p5/p6/p7), skip `internal_slot` fallback/loader collision when `usbasinternal` is set, and generate `internal_slot@1`.
  - `linuxrc.syno.impl`: add `usb-storage` and `uas` to `USB_MODULES`, and wait for `/dev/sata1p1` before switch_root.
- `patches/rr-26.9.0-loader.patch`, `rr-src/`: RR v26.9.0 changes (`geminilakevs` platform, `VS600HD`/`VS600FL` model mapping in `boot.sh`, 50047 init/post-init addon patch files).
- `loader/user-config.yml`: the `RR1` config used (includes `usbasinternal: "true"`, `cmdline.root: /dev/sata1p1`, `platform: geminilakevs`, `model: VS600HD`; update serial/MAC for your hardware).
- `rootfs/`: DSM system-partition overlay fixes (login token, single-USB shutdown
  fix, boot-logo clear service, trimmed boot units, persistent journal).
- `RELEASE_NOTES.md`, `SHA256SUMS`: consolidated v1.2 release notes/checksums.
  Release tag: `vs600hd-1.2` (single release with two options: flash-drive image
  parts + single-file NVMe/SATA installer).
- `scripts/build-kernel.sh`, `scripts/patch-grub-efi.sh`: helper scripts.

## Build

Base kernel tree: Synology `7.3-86009` `linux-5.10.x` source, built for `geminilakevs`
with `.config` from `configs/linux-5.10.55-geminilakevs.config`.

```sh
# From the extracted Synology linux-5.10.x tree root:
patch -p1 < /path/to/patches/linux-5.10.55-kernel-singleusb.patch
cp /path/to/configs/linux-5.10.55-geminilakevs.config .config
sh /path/to/scripts/build-kernel.sh
```

The build produces:
- `arch/x86/boot/bzImage` -> `RR3/zImage-dsm`
- `drivers/usb/storage/usb-storage.ko`, `drivers/usb/storage/uas.ko` -> replace the matching modules in `initrd-dsm` and rootfs `/usr/lib/modules/`.

The `initrd-dsm` patch is applied to an extracted DSM `initrd-dsm`:
```sh
mkdir initrd-dsm && cd initrd-dsm
cpio -idm < /path/to/initrd-dsm.orig
patch -p1 < /path/to/patches/initrd-dsm-singleusb.patch
# add xhci-hcd.ko, xhci-pci.ko from rootfs /usr/lib/modules, plus rebuilt usb-storage.ko, uas.ko
find . | cpio -o -H newc -R root:root > ../initrd-dsm.new
```

## Single-USB partition layout

The tested 28 GiB image (`30,064,771,072` bytes) layout:
- p1 8 GiB ext4: DSM system root
- p2 2 GiB: swap
- p3 13.7 GiB ext4: `/volume1`
- p4 extended
- p5 50 MiB FAT: RR1 (EFI/GRUB + `user-config.yml`)
- p6 50 MiB ext2: RR2 (`zImage`/`rd.gz`)
- p7 4 GiB ext4: RR3 (`initrd-rr`, `initrd-dsm`, `zImage-dsm`, addons)

Fits a real 32 GB flash drive (`32,000,000,000` bytes) with ~1.9 GB spare.

The EFI GRUB prefix must point to p5 (`(,msdos5)/boot/grub`) because p1 is now the
DSM root filesystem, not RR1. Run `scripts/patch-grub-efi.sh` against the mounted
RR1 partition before flashing.

## Flash

```sh
# On the machine holding the image:
sha256sum vs600hd-usb.img
# Write to the whole device (not a partition), e.g. /dev/rdiskN on macOS:
sudo diskutil unmountDisk /dev/diskN
sudo dd if=vs600hd-usb.img of=/dev/rdiskN bs=16m conv=sync status=progress
```

Or use the compressed archive if available (zstd -dc ... | dd ...).

## Known limitations

- This is a custom single-USB layout, not the standard RR "loader USB + internal SATA disk" flow.
- Intel Gen12/N97 requires an `iris_dri.so` Mesa stack built against DSM glibc
  (glibc 2.26) and kernel `i915` Gen12 support; this release only ships `i965_dri.so`.
  NUC5CPYH Braswell works with `i965`.
- `synopkg status SurveillanceVisualStation` may report a status-script error while
  Chromium/vsmonitor runs normally.
- `synoindex-checkpackage.service` and `SynoSwInitLed.service` are trimmed/no-op for
  boot speed; `SYNO_ENABLE_PHY_LED` warning appears on non-Synology hardware.
- Shutdown fix relies on `usbasinternal` in `/proc/cmdline`; standard loader+SATA
  builds must not skip `unbindusb.sh` unless their root is also on USB.

## Dual-bus update (NVMe + SATA, image v1.1)

Same 28 GiB image content works on SATA or NVMe:
- p1 8 GiB `SYNOROOT` ext4 root, p2 2 GiB swap, p3 13.7 GiB `SYNOVOL1` ext4 `/volume1`, p4 64 MiB ESP `RR1`, p5 `RR2`, p6 `RR3`, p7 BIOS.
- Kernel patches in `kernel-src/drivers/nvme/host/` name the NVMe namespace `sata1` and expose `driver=ahci`, `ata_port_no=0` in `syno_block_info`; DSM sees the same `/dev/sata1p1` and `/dev/sata1p3` paths as SATA.
- EFI GRUB prefix `(,gpt4)/boot/grub`; `root=auto` resolves `SYNOROOT`.
- `initrd-dsm/usr/bin/disks.sh` and `linuxrc.syno.impl` updated; `usr/syno/share/rootdevice.sh` resolves root by label.
- Restored `/etc/space` volume history so `s00_synocheckfstab` mounts `/dev/sata1p3` on `/volume1`.
- Added Mesa 20.2.6 `iris_dri.so` and `swrast_dri.so` to `SurveillanceVisualStation/.../usr/lib/prebuild/dri` (built against stretch glibc sysroot; keep `i965_dri.so`).
- VM validation (NVMe UEFI + SATA AHCI): kernel 5.10.55, `/dev/sata1p1` root, `/dev/sata1p3` `/volume1` rw, `syno-kernel-modules-load` active, `SurveillanceVisualStation` running, Chrome running with original DRM arguments.

## Consolidated release v1.2 (flash image + USB installer)

All earlier release tags were removed and consolidated into one release,
`vs600hd-1.2`:

- **Flash drive version**: `vs600hd-28g.img.xz.part00..02`; join the three parts
  into `vs600hd-28g.img.xz` and open it directly in balena Etcher (32 GB USB
  flash or larger). Boots the same disk image directly from USB.
- **USB installer version**: `vs600hd-installer.img.xz` (single file, under
  GitHub's 2 GiB limit); open directly in balena Etcher and write to a 16 GiB+
  USB flash. On first boot it downloads the image parts from the same release,
  verifies SHA256, writes the raw image to the first blank internal NVMe/SATA
  disk >= 28 GiB, and reboots. The internal disk then boots without the USB.
  Script: `installer/pre.sh`.
- Verified in VM 401: installer download/verify/write to `/dev/nvme0n1`, then
  VM stopped and USB removed; NVMe booted alone with kernel 5.10.55+, model
  `VS-600hd`, `/volume1` rw and `SurveillanceVisualStation` running (HTTPS 5001
  query API 200 at ~135 s).
- Image parts also boot directly when attached as a USB disk in VM 401, with
  the same `/dev/sata1p1` root, `/volume1`, and package-running evidence.
