#!/system/bin/sh
# Runs after NEMESIS has copied the package; NEMESIS starts the service afterwards.
# Drops any compiled-code cache left from an earlier version so the new jar is used.
# Writes nothing under /system.
rm -f /data/dalvik-cache/data@nemesis@apps@qipad.star@lib@stard.jar@classes.dex
# If the HMG-API mod qipad-star is running, its listener started before this package's jar
# existed, so it would keep switching the pad alongside this one. Stop any running listener
# (process name qipad-stard): HMG-API restarts the mod's service, which then waits while this
# package is installed. NEMESIS (re)starts this package's own service either way.
ps | while read USER PID REST; do
    case "$REST" in
        *\ qipad-stard) kill "$PID" 2>/dev/null && echo "stopped a running qipad-stard (pid $PID)" ;;
    esac
done
if [ -e /data/nemesis/apps/qipad.star/dry-run ]; then MODE="dry run"; else MODE=live; fi
echo "$(date '+%Y-%m-%d %H:%M:%S') qipad.star installed ($MODE)"
exit 0
