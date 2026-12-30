# DSM rootfs overlay (single-USB fixes)

These files are applied to the DSM system partition (`p1`, ext4 root) of the
28 GiB single-USB image.

## Files

- `etc/synoinfo.conf`, `etc.defaults/synoinfo.conf`
  - `enable_syno_token="yes"` (fixes Web UI login hanging after redirect on `:5001`)
  - `support_disk_compatibility="no"` (keeps clean-install single-USB provisioning)
- `usr/syno/etc/unbindusb.sh`
  - skips USB unbind when `usbasinternal` is in `/proc/cmdline`; this prevents
    shutdown from unbinding the USB root/volume disk and hanging before poweroff.
- `usr/syno/lib/systemd/scripts/clear-bootlogo.sh`,
  `etc/systemd/system/clear-bootlogo.service`, and the
  `multi-user.target.wants` symlink
  - waits for Chromium (`chrome`) to start, then zeroes `/dev/fb0` so the
    fallback boot logo does not cover the VisualStation login page.
- `usr/lib/systemd/system/*.service`
  - trimmed/no-op units for faster boot: `apparmor`, `diskcompat`, `pgsql`,
    `pgsql-adapter`, `syslog-ng`, `synosysnotify`, `esynoscheduler-bootup`,
    `securityscan`, `wol`, `syno-check-normal-shutdown`,
    `syno-check-disk-compatibility`, `syno-before-upgrade-ready`,
    `synodbud_autoupdate`, `synoindex-checkpackage`, `syno-notify-*`,
    `syno_bundle_firmware_upgrade_notify`, `syno-swap`, `SynoSwInitLed`,
    `notify`.
  - `pgsql.service` and `syslog-ng.service` use `Type=oneshot` with
    `ExecStart=/bin/true` so systemd does not wait for READY=1.
- `etc/systemd/journald.conf.d/99-persistent.conf`
  - persistent journal for diagnosing shutdown/boot issues.

`etc/shadow` is not committed to this repository. The release image uses the
temporary login password documented in `RELEASE_NOTES.md`; change it after first
login.
