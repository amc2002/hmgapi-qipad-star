#!/system/bin/sh
# Service "stard" of the NEMESIS package qipad.star: starts the star button listener.
# NEMESIS runs this as root, restarts it if it stops, and stops it on uninstall.
# This package has no star-list entry of its own: the wheel star stays on the car's Phone
# Projection setting, and every short press switches the pad. For a "Qi pad on/off" entry in
# the star list, use the HMG-API mod qipad-star instead.
HERE=/data/nemesis/apps/qipad.star
BUILD=CVEV.USA.0000.V015.012.260507
DEVICE_NAME=daudio_wp_daudioplus_cvev_us
KEY_CODE=43
MAX_PRESS_MS=800
COOLDOWN_MS=2000

export PATH=/sbin:/vendor/bin:/system/sbin:/system/bin:/system/xbin
export LD_LIBRARY_PATH=/vendor/lib:/system/lib

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }

# The transaction numbers are only verified for this build. On any other, stay idle
# (not exit, so it is not started again and again).
if [ "$(getprop ro.build.product)" != "$BUILD" ]; then
    log "head unit build is $(getprop ro.build.product), not $BUILD: not starting"
    while true; do sleep 3600; done
fi

while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done
N=0
while true; do
    case "$(service check com.hkmc.micom.usm 2>&1)" in
        *": found"*) break ;;
    esac
    N=$((N + 1))
    [ $N = 1 ] && log "waiting for com.hkmc.micom.usm"
    sleep 2
done

# app_process needs the boot class path, in case the service did not inherit it.
if [ -z "$BOOTCLASSPATH" ] && [ -r /init.environ.rc ]; then
    while read CMD NAME VALUE; do
        [ "$CMD" = export ] && export "$NAME=$VALUE"
    done < /init.environ.rc
fi

MODE=live
[ -e "$HERE/dry-run" ] && MODE=dry

# The last argument is the star choice to require; "-" means none: every short press counts.
# ("-" rather than an empty argument, which might not survive app_process.)
export CLASSPATH=$HERE/lib/stard.jar
exec app_process /system/bin --nice-name=qipad-stard qipad.star.StarDaemon \
    "$DEVICE_NAME" "$KEY_CODE" "$MAX_PRESS_MS" "$COOLDOWN_MS" "$MODE" -
