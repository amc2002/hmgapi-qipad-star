#!/system/bin/sh
# Runs after NEMESIS has stopped the service. Removes the compiled-code cache Android made
# for lib/stard.jar; NEMESIS deletes the package folder itself afterwards.
# Writes nothing under /system.
rm -f /data/dalvik-cache/data@nemesis@apps@qipad.star@lib@stard.jar@classes.dex
echo "$(date '+%Y-%m-%d %H:%M:%S') qipad.star uninstalled"
exit 0
