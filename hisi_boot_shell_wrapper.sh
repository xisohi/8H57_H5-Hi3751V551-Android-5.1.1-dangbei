#!/system/bin/sh
# Replacement entry for the boot-shell service (original saved as hisi_boot_shell.sh.orig).
# Runs the resident /system payload directly; does NOT read from USB any more.
LOG_FILE="/data/log/boot_shell_log.txt"
mkdir -p /data/log

if [ -f /system/bin/hi_dangbei_payload.sh ]; then
  . /system/bin/hi_dangbei_payload.sh
fi

am broadcast -a com.hisilicon.android.hiRMService.bootShellFinished
