# VS600HD single-USB image release

Release tag: `vs600hd-single-usb-1.0`

## Image

- Uncompressed: `vs600hd-singleusb-28g.img` (28 GiB, `30064771072` bytes)
- Uncompressed SHA256: `99951bd33c102d092058e729d86e33e7692fbe8b7bb2ecaea9f4ceafde67ae39`
- Compressed (`zstd`): 4.3 GiB, SHA256 `cde9e9c06f6d4bb55479c89ddd0c53084ef52c35e71a2cd0dec97b565850b9e6`
- Compressed asset is split into 3 files (GitHub release asset size limit):
  - `vs600hd-singleusb-28g.img.zst.part00`
  - `vs600hd-singleusb-28g.img.zst.part01`
  - `vs600hd-singleusb-28g.img.zst.part02`

Reassemble and verify after downloading all parts:

```sh
cat vs600hd-singleusb-28g.img.zst.part* > vs600hd-singleusb-28g.img.zst
sha256sum -c SHA256SUMS
```

Write to a real 32 GB USB flash drive (30,064,771,072 bytes image <= 32 GB drive):

```sh
# Linux
sudo dd if=vs600hd-singleusb-28g.img bs=16M conv=sync status=progress of=/dev/sdX

# macOS
sudo diskutil unmountDisk /dev/diskN
zstd -dc vs600hd-singleusb-28g.img.zst | sudo dd of=/dev/rdiskN bs=16m conv=sync
sudo diskutil eject /dev/diskN
```

## First login

- Web UI: `https://<device-ip>:5001` (port 5000 HTTP optional; use HTTPS 5001 for login)
- Temporary password: `SynoAdmin1234` — change it immediately after first login.
- SSH is disabled by default in this image; enable it in Control Panel -> Terminal & SNMP if needed.
- First boot on different hardware may show Synology "Update your data and settings"
  migration wizard; choose the update/migrate option (do not delete data) and finish setup.
- Do not enable automatic DSM updates on this custom kernel/image.

## Included fixes

- Single-USB layout: p1 root, p2 swap, p3 `/volume1`, p5 RR1, p6 RR2, p7 RR3.
- `geminilakevs` / `VS600HD` RR platform, patched 5.10.55 kernel and
  `geminilakevs_synobios` (`Model: VS-600hd`).
- Clean-install `/volume1` provisioning without manual `mkfs.ext4`.
- `enable_syno_token="yes"` fixes login spinner on HTTPS 5001.
- Shutdown fix: `unbindusb.sh` skips unbinding the single USB root/volume disk.
- Boot speed tuning: trimmed nonessential systemd units and faster initrd.
- Boot logo fallback on `/dev/fb0` for i915 hardware where `drm_tool_hd` cannot
  bind; `clear-bootlogo.service` clears it once Chromium starts so it does not
  cover the VisualStation login page.
- Verified on physical NUC5CPYH (Braswell): `/volume1` rw, SurveillanceVisualStation
  running; shutdown powers off; SSH/HTTPS 5001 reachable.

## Known limitations

- Current package ships only `i965_dri.so`; Intel Gen12/N97 requires an `iris_dri.so`
  stack built against DSM glibc (not included in this release).
- `synopkg status SurveillanceVisualStation` may report status-script error while
  Chromium/vsmonitor runs normally.
- `SYNO_ENABLE_PHY_LED` warning appears in dmesg on non-Synology hardware.
- `synoindex-checkpackage.service` and `SynoSwInitLed.service` are trimmed/no-op for
  boot speed.
