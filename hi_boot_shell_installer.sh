#!/system/bin/sh
# One-time installer: stage resident payload, wrapper and base apk into /system.
# After this runs once, the TV no longer needs the USB stick.
LOG=/data/log/boot_shell_install.log
USB=/mnt/usb/sda1

{
  echo "===== installer $(date) ====="
  id
  mount -o rw,remount /system && echo "remount rw ok" || echo "remount rw FAILED"

  # base apk -> /system/etc (self-contained restore copy)
  mkdir -p /system/etc
  SRC_APK=/system/app/Dangbei/Dangbei.apk
  [ -f "$SRC_APK" ] || SRC_APK=$USB/dangbei_tvlauncher_8.8.1.8.apk
  if [ -f "$SRC_APK" ]; then
    cp -f "$SRC_APK" /system/etc/dangbei_base.apk
    chown root:root /system/etc/dangbei_base.apk
    chmod 644 /system/etc/dangbei_base.apk
    echo "base apk staged from $SRC_APK"
  else
    echo "WARN: no apk source"
  fi

  # resident payload
  if [ -f "$USB/hi_dangbei_payload.sh" ]; then
    cp -f "$USB/hi_dangbei_payload.sh" /system/bin/hi_dangbei_payload.sh
    chown root:root /system/bin/hi_dangbei_payload.sh
    chmod 755 /system/bin/hi_dangbei_payload.sh
    echo "payload staged"
  else
    echo "WARN: payload missing on USB"
  fi

  # backup original entry once (do not overwrite a previous backup)
  [ -f /system/bin/hisi_boot_shell.sh.orig ] || cp -f /system/bin/hisi_boot_shell.sh /system/bin/hisi_boot_shell.sh.orig

  # wrapper entry
  if [ -f "$USB/hisi_boot_shell_wrapper.sh" ]; then
    cp -f "$USB/hisi_boot_shell_wrapper.sh" /system/bin/hisi_boot_shell.sh
    chown root:root /system/bin/hisi_boot_shell.sh
    chmod 755 /system/bin/hisi_boot_shell.sh
    echo "wrapper installed"
  else
    echo "WARN: wrapper missing on USB"
  fi

  mount -o ro,remount /system && echo "remount ro ok"
  echo "install done"
} > "$LOG" 2>&1
