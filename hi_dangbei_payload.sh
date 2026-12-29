#!/system/bin/sh
# Resident system payload: runs as root from /system/bin via the boot-shell service.
# No USB required. Self-contained: patches config, keeps system app, writes home props.
LOG=/data/log/boot_shell_root.log
PKG='com.dangbei.tvlauncher'
CLS='com.dangbei.tvlauncher.IndexActivity'
CFGS="/system/pcfg/8H57_H5/config/general_config.xml /system/pcfg/8H57_H5/65/config/general_config.xml"

apply_props() {
  setprop persist.service.homepage.pkg "$PKG"
  setprop persist.service.homepage.cls  "$CLS"
  setprop persist.service.model.pkg     "$PKG"
  setprop persist.service.model.cls      "$CLS"
  setprop persist.sys.custom.pkg        "$PKG"
  setprop persist.sys.custom.cls        "$CLS"
}

{
  echo "===== resident payload $(date) ====="
  id

  mount -o rw,remount /system && echo "remount rw ok" || echo "remount rw FAILED"

  # 1) keep DEFAULT_HOMEPAGE patched to Dangbei
  for f in $CFGS; do
    [ -f "$f" ] || continue
    [ -f "$f.bak" ] || cp -f "$f" "$f.bak"
    busybox sed -i "s#<config name=\"DEFAULT_HOMEPAGE\" value=\"[^\"]*\"#<config name=\"DEFAULT_HOMEPAGE\" value=\"$PKG/$CLS\"#" "$f"
  done

  # 2) ensure system app present; restore from /system base copy if wiped
  SYSAPP=/system/app/Dangbei
  SYSAPK=$SYSAPP/Dangbei.apk
  mkdir -p "$SYSAPP"
  if [ ! -f "$SYSAPK" ] && [ -f /system/etc/dangbei_base.apk ]; then
    cp -f /system/etc/dangbei_base.apk "$SYSAPK"
    chown root:root "$SYSAPP" "$SYSAPK"
    chmod 755 "$SYSAPP"
    chmod 644 "$SYSAPK"
    echo "restored Dangbei system app from /system/etc/dangbei_base.apk"
  fi

  mount -o ro,remount /system && echo "remount ro ok"

  # 3) customStart marker + props (persist.sys.* survives reboot)
  touch /data/ccos/customStart
  apply_props
  echo "props:"
  getprop persist.sys.custom.pkg; getprop persist.sys.custom.cls
  getprop persist.service.homepage.pkg; getprop persist.service.homepage.cls
  echo "done"
} > "$LOG" 2>&1

# 4) beat the firmware's ~20s reset of persist.service.*
(
  for t in 15 30 50 80; do
    sleep $t
    apply_props
    echo "re-applied persist.service.* at +${t}s" >> "$LOG"
  done
) &
