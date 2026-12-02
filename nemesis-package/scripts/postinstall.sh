#!/system/bin/sh
# Runs after NEMESIS has copied the package; NEMESIS starts the service afterwards.
# Drops any compiled-code cache left from an earlier version so the new jar is used.
# Writes nothing under /system.
rm -f /data/dalvik-cache/data@nemesis@apps@qipad.star@lib@stard.jar@classes.dex
if [ -e /data/nemesis/apps/qipad.star/dry-run ]; then MODE="dry run"; else MODE=live; fi
echo "$(date '+%Y-%m-%d %H:%M:%S') qipad.star installed ($MODE)"
exit 0
