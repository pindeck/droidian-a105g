# droidian-a105g

Droidian 101 (API 30 / Halium 11, `arm64`) port for the **Samsung Galaxy A10 (`SM-A105G`, Exynos 7884B)**, reusing the Android 11 / LineageOS 18.1 vendor partition and a patched `pindeck/Eureka-Kernel-R16` kernel.

## Status
- [x] Kernel compiled with Halium 11 + systemd configs (`CONFIG_MALI_TMIX=y`, `CONFIG_ION_EXYNOS=y`, `CONFIG_EXYNOS_DECON_FB=y`, `CONFIG_EXYNOS_DECON_LCD_S6D7AT0B_A10=y`)
- [x] Booting Droidian 101 from loop-mounted `/data/rootfs.img` (without wiping Android `userdata`)
- [x] Fixed `systemd-journald` hang (`s2mu005-charger` `kmsg` feedback loop via `ReadKMsg=no`)
- [x] Fixed `exynos-sysmmu` display read page fault (`A10_DEFER_DEPTH 2` ring buffer in `decon_core.c`)
- [x] Fixed network namespace kernel Oops on `polkitd` (`net/ipv4/ping.c`: `__initdata` -> `__net_initdata` on `ping_v4_net_ops`)
- [x] Auto-booting straight into **Phosh** (`~1:17` cold boot) via `a10-halium.service` + `graphical.target`
- [x] Live display (`hwcomposer` + Mali-G71 GLES 3.2), `scale = 2` (`360x760` logical on `720x1520`), and touchscreen (`sec_touchscreen` via `systemd-logind` / `libinput`)
- [ ] Audio, Wi-Fi, Bluetooth, brightness slider, modem/SIM

## Key Fixes
1. **DECON/SysMMU IOVA lifetime (`drivers/video/fbdev/exynos/dpu_7885/decon_core.c`):** Defers `decon_free_dma_buf()` using a 2-slot ring buffer (`A10_DEFER_DEPTH 2`) on DSI `decon0` so previously scanned-out DMA buffers aren't unmapped while still in flight.
2. **NetNS Oops (`net/ipv4/ping.c`):** Changes `ping_v4_net_ops` from `__initdata` to `__net_initdata` so `free_initmem()` doesn't leave a freed entry in `pernet_list` that crashes `setup_net()`/`ops_init()` when systemd launches `PrivateNetwork=yes` services (e.g. `polkitd`).
3. **Minimal Android 11 LXC bring-up (`scripts/a10-halium-start.sh`):** Mounts `selinuxfs` inside the Android container using the explicit path `/system/bin/mount` (needed under systemd's minimal `PATH`) and waits for both `vndservicemanager` and `android.hardware.graphics.composer@2.1-service`.
4. **Graphics permissions (`overlay/etc/udev/rules.d/99-a10-graphics.rules`):** Sets `0666` on `/dev/ion` and `/dev/mali0` so `phoc` (uid `32011`) doesn't fail `ion_open` with `Permission denied`.
5. **Display scale:** Set `scale = 2` under `[output:HWCOMPOSER-1]` in `/usr/share/phosh/phoc.ini`.
6. **Systemd default target & override:**
   - `ln -sf /dev/null /etc/systemd/system/phosh.service.d/40-droid-wait.conf`
   - `systemctl set-default graphical.target`
   - `systemctl enable a10-halium.service phosh.service`

Default Droidian 101 PIN/password: `1234`.

## Partition Map (`SM-A105G`)
- `system`: `/dev/mmcblk0p25` (system-as-root)
- `vendor`: `/dev/mmcblk0p26`
- `cache`: `/dev/mmcblk0p28` (`ext4`, persistent logs)
- `userdata`: `/dev/mmcblk0p32` (stores `/data/rootfs.img`)

## Layout
- `kernel/` — Clean patch against `pindeck/Eureka-Kernel-R16` (no `A10_IOVA` debug spam) and `config.halium11.R16`
- `initrd/` — Custom initramfs `init` script (RNDIS `04e8:6863` / `192.168.2.15`, Android mounts, `switch_root` wrapper)
- `overlay/` — `systemd-journald` fix, `/dev/ion` & `/dev/mali0` udev rule, `a10-halium.service`, `phosh.service.d` drop-ins, `phoc.ini` snippet
- `scripts/` — `start-minimal-lxc.sh` (manual) and `a10-halium-start.sh` (auto-boot)

## Releases / Large Images
Large binaries (`rootfs.img.gz`, `halium-boot-*.img`) are excluded from git and distributed via GitHub Releases / Gofile.
