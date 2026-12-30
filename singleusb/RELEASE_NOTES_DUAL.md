# VS600HD dual-bus (NVMe + SATA) + GPU driver image v1.1

Tag: `vs600hd-dual-1.1`

## Image
- Raw device image: `vs600hd-dual-28g.img` (28 GiB, 30064771072 bytes)
- Raw SHA256: `83d36aebf47b941eee6199741b7fda5c4208a03371dd1abde952a3dc7a3e2a53`
- Compressed (`zstd`): `vs600hd-dual-28g.img.zst` (4.4 GiB)
- Compressed SHA256: `f44c29a32a3c03b877b9df4cf88d29d49d269431a22623593aecb8fff00004dc`

Release assets are split because of GitHub's per-asset size limit:
`vs600hd-dual-28g.img.zst.part00`, `.part01`, `.part02`.

Reassemble:
```sh
cat vs600hd-dual-28g.img.zst.part* > vs600hd-dual-28g.img.zst
sha256sum vs600hd-dual-28g.img.zst
zstd -t vs600hd-dual-28g.img.zst
```
Expected compressed SHA256: `f44c29a32a3c03b877b9df4cf88d29d49d269431a22623593aecb8fff00004dc`.

## Layout
- p1 8 GiB `SYNOROOT` ext4 root
- p2 2 GiB swap
- p3 13.7 GiB `SYNOVOL1` ext4 (`/volume1`)
- p4 64 MiB ESP `RR1` (EFI/GRUB + `user-config.yml`; GRUB prefix `(,gpt4)`)
- p5 50 MiB `RR2` (`zImage`/`rd.gz`)
- p6 4 GiB `RR3` (`initrd-rr`, `initrd-dsm`, `zImage-dsm`, addons)
- p7 1 MiB BIOS boot

## What changed
- Kernel 5.10.55 NVMe namespace is exposed as `/dev/sata1` with `syno_block_info` `driver=ahci`, `ata_port_no=0`; DSM storage scripts therefore use the same paths on NVMe and SATA.
- `root=auto` resolves `SYNOROOT` by label; `/etc/space` history restored so `/dev/sata1p3 /volume1` is generated automatically.
- `disks.sh`/`linuxrc.syno.impl` updated for both bus types.
- Mesa 20.2.6 `iris_dri.so` and `swrast_dri.so` added to `SurveillanceVisualStation/usr/lib/prebuild/dri` (i965 retained); built against stretch sysroot (max GLIBC 2.17, GLIBCXX 3.4.x).
- Verified in Proxmox VM 401 with the same image as **NVMe (UEFI)** and **SATA AHCI**:
  - kernel `5.10.55+`
  - `/` on `/dev/sata1p1`, `/volume1` on `/dev/sata1p3` ext4 rw
  - `/dev/synobios` present, `syno-kernel-modules-load.service` active
  - `SurveillanceVisualStation` `running`, Chrome running with original VS600HD DRM/HDMI arguments
  - `curl -k https://<ip>:5001/webapi/query.cgi` = 200
- Remaining VM failed units: `synoindex-checkpackage.service`, `SynoSwInitLed.service`.

## Login
- Web UI: `https://<device-ip>:5001` (use HTTPS 5001)
- Account: `admin`
- Temporary password: `SynoAdmin1234` (change immediately)

## Known limitations
- ADL-N/N97 Gen12 hardware was not available for validation; kernel 5.10 `i915` support for that platform remains untested. Intel Gen8–Gen12 Mesa drivers are included; AMD/NVIDIA Mesa drivers are not included in this build.
- Physical NUC5CPYH/N97 validation has not been rerun on this image; VM NVMe and SATA paths were validated.
