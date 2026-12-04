#!/bin/sh
set -eu

# Cover the host's Linux virtual terminals and their screen buffers before
# starting services. Keep the runtime PTY, /dev/tty, and serial devices usable.
dev_mount_private=0
for device in /dev/console /dev/tty[0-9]* /dev/vc/* /dev/vcs* /dev/vcc/* \
  /dev/char/4:* /dev/char/5:1 /dev/char/7:*; do
  [ -c "$device" ] || continue
  case "$(stat -Lc '%t:%T' "$device")" in
    # VT devices (4:0–63), the kernel console (5:1), and screen buffers (7:*).
    4:[0-9a-f]|4:[1-3][0-9a-f]|5:1|7:*)
      if [ "$dev_mount_private" -eq 0 ]; then
        # The pod may have a shared bind mount of the host's /dev.
        mount --make-rprivate /dev
        dev_mount_private=1
      fi
      mount --bind /dev/null "$device"
      ;;
  esac
done

# todo: make it configurable
echo UTC > /etc/timezone

# mkdir -p /mnt/data
# if [ ! -e /data/data.img ]; then
#   size="${DATA_IMG_SIZE:-3G}"
#   case "$size" in
#     *G) count=$(( ${size%G} * 1024 )) ;;
#     *M) count=$(( ${size%M} )) ;;
#     *) echo "Unsupported DATA_IMG_SIZE=$size (use M or G suffix)" >&2; exit 1 ;;
#   esac
#   dd if=/dev/zero of=/data/data.img bs=1M count="$count"
#   mkfs.xfs -f -n ftype=1 /data/data.img
#   sync
# fi
# loopdev="$(losetup -f)"
# losetup "$loopdev" /data/data.img
# mount -t xfs "$loopdev" /mnt/data

mount --make-rshared /mnt/data

# Force Supervisor to treat each outer-container start as a fresh host boot.
# `/proc/stat` is mirrored from the real host kernel here, so its `btime`
# stays stable across outer-container restarts. Supervisor compares that host
# btime with the persisted /mnt/data/supervisor/config.json last_boot and may
# classify a container restart as "Detected Supervisor restart", skipping
# Home Assistant/add-on boot.
# https://github.com/qweritos/haos-one/issues/35
if [ -f /mnt/data/supervisor/config.json ]; then
  if config_json="$(jq '.last_boot = "1970-01-01T00:00:01+00:00"' /mnt/data/supervisor/config.json)"; then
    printf '%s\n' "$config_json" > /mnt/data/supervisor/config.json
  fi
fi

use_dummy_networkmanager=0
case "${USE_DUMMY_NETWORKMANAGER:-1}" in
  1|true|TRUE|yes|YES|on|ON)
    use_dummy_networkmanager=1
    ln -sf /dev/null /etc/systemd/system/NetworkManager.service
    ;;
esac

use_udev_shim="${USE_UDEV_SHIM:-auto}"
case "$use_udev_shim" in
  auto|force|off) ;;
  *) echo "Unsupported USE_UDEV_SHIM=$use_udev_shim (use auto, force, or off)" >&2; exit 1 ;;
esac

mkdir -p /etc/haos-one-compat
printf '%s\n' "$use_udev_shim" > /etc/haos-one-compat/udev-shim-mode

mkdir -p /etc/systemd/system/multi-user.target.wants
ln -sf /etc/systemd/system/haos-one-compat.service /etc/systemd/system/multi-user.target.wants/haos-one-compat.service
mkdir -p /etc/systemd/system/haos-one-compat.service.d
cat > /etc/systemd/system/haos-one-compat.service.d/override.conf <<EOF
[Service]
ExecStart=
ExecStart=/usr/bin/docker run --name haos_one_compat -e USE_DUMMY_NETWORKMANAGER=$use_dummy_networkmanager -e USE_UDEV_SHIM=$use_udev_shim -e SETUP_PORT=${SETUP_PORT:-} -v /run/dbus:/run/dbus -v /run:/host-run haos_one_compat
EOF

# Disable in-container udev; Supervisor uses host udev data and the compatibility
# monitor when the outer runtime cannot expose kernel events.
ln -sf /dev/null /etc/systemd/system/systemd-udevd.service
ln -sf /dev/null /etc/systemd/system/systemd-udevd-control.socket
ln -sf /dev/null /etc/systemd/system/systemd-udevd-kernel.socket
ln -sf /dev/null /etc/systemd/system/systemd-udev-trigger.service

# Before the first attach, a runtime PTY can be 0x0. Give rlwrap a usable
# initial size. The attach client will set its own terminal dimensions.
prepare_console() {
  [ -c /dev/console ] || return 1
  case "$(stat -Lc '%t' /dev/console)" in
    8[89a-f]) ;; # Linux Unix98 PTY slave majors 136–143 in hex.
    *) return 1 ;;
  esac
  case "$(stty -F /dev/console size 2>/dev/null)" in
    ''|0\ *|*\ 0) stty -F /dev/console rows 24 cols 80 ;;
  esac
}

if ! prepare_console; then
  ln -sf /dev/null /etc/systemd/system/ha-cli@console.service
fi

case "${DEV:-0}" in
  1|true|TRUE|yes|YES|on|ON)
    cat > /etc/systemd/system/haos-one-compat.service.d/override.conf <<EOF
[Service]
ExecStart=
ExecStart=/usr/bin/docker run --name haos_one_compat -e USE_DUMMY_NETWORKMANAGER=$use_dummy_networkmanager -e USE_UDEV_SHIM=$use_udev_shim -e SETUP_PORT=${SETUP_PORT:-} -v /run/dbus:/run/dbus -v /run:/host-run -v /opt/haos-one-compat:/opt/haos-one-compat haos_one_compat
EOF
    ;;
esac

# make rauc to start
if [ -x /usr/bin/grub-editenv ]; then
  mkdir -p /mnt/boot/EFI/BOOT
  if [ ! -f /mnt/boot/EFI/BOOT/grubenv ]; then
    grub-editenv /mnt/boot/EFI/BOOT/grubenv create
  fi
  grub-editenv /mnt/boot/EFI/BOOT/grubenv set A_OK=1
  grub-editenv /mnt/boot/EFI/BOOT/grubenv set A_TRY=0
  grub-editenv /mnt/boot/EFI/BOOT/grubenv set ORDER="A B"
  grub-editenv /mnt/boot/EFI/BOOT/grubenv set B_OK=1
  grub-editenv /mnt/boot/EFI/BOOT/grubenv set B_TRY=0
fi

exec "$@"
