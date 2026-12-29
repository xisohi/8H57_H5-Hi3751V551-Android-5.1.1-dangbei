#!/system/bin/sh
# Probe: verify boot-shell runs as root. No system change.
LOG=/data/log/boot_shell_probe.log
{
  echo "===== probe $(date) ====="
  id
  echo "--- df usb ---"
  df | grep mnt/usb
  echo "--- mounts usb ---"
  grep -i usb /proc/mounts
  echo "--- cwd ---"
  pwd
} > "$LOG" 2>&1