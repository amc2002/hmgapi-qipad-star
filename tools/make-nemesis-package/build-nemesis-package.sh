#!/bin/sh
# Build the NEMESIS package qipad.star (for units with NEMESIS and no HMG-API).
#   STOCK_SMALI=... STOCK_APK_DIR=... PORTER_CP=... [FRAMEWORK_DIR=...] \
#       sh tools/make-nemesis-package/build-nemesis-package.sh
#       -> dist/qipad.star-<version>-nemesis.zip          the package (the release file)
#       -> dist/nemesis-qipad-star-<version>/              a USB stick folder: NEMESIS.data (install
#                                                          pointer), packages/qipad.star.zip, README.txt
# The package holds NEMESIS.data, README.txt, scripts/, svc/stard.sh from nemesis-package/,
# lib/stard.jar built from src/ (the same listener as the HMG-API mod, run with the star choice
# qipad.star.toggle), and files/porter/: a LivePatch fingerprint pack that adds "Qi pad on/off" to
# the steering wheel star's list in the car's ButtonSettings app (3.0.0).
#
# The pack is made from the stock app, which never goes into this repository:
#   STOCK_SMALI    the stock ButtonSettings_smali folder: `porter deodex` of the unit's
#                  /system/app/ButtonSettings.odex, with the unit's /system/framework as class path
#   STOCK_APK_DIR  a folder with the unit's ButtonSettings.apk (read for resource ids) and, for the
#                  port check, ButtonSettings.odex
#   PORTER_CP      the Java class path of NEMESIS's porter (NEMESIS Source/porter, compiled) and its
#                  smali, baksmali, dexlib2, util, antlr-runtime, stringtemplate, guava and
#                  failureaccess jars (on Windows separated by ";")
#   FRAMEWORK_DIR  optional: the unit's /system/framework; with it, the build also ports the pack onto
#                  the stock odex the way NEMESIS does on the unit (`porter device`) and stops on a
#                  conflict
# tools/make-nemesis-package/livepatch/apply_patch.py makes the patched tree from STOCK_SMALI; porter
# packs the difference as a fingerprint pack (`porter pack --fp`: hashes of the stock code, our lines
# in full, no stock code), which needs descriptor version 1.3 (NEMESIS 1.17.2 or newer).
# NEMESIS packages are not signed, so no key is needed.
# Needs a JDK (javac, java), Python 3, and the Android dx tool as a jar in DX_JAR (default
# tools/make-hmgapi-mod/dalvik-dx.jar; see build-hmgapi-mod.sh for where to get it).
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
. "$ROOT/tools/make-hmgapi-mod/lib.sh"

die() {
    echo "build-nemesis-package: $1" >&2
    exit 1
}

ID=qipad.star
NAME="Qi Pad Star Button"
VERSION=3.0.0
BUILD=CVEV.USA.0000.V015.012.260507
APP=ButtonSettings
SHORT="Adds Qi pad on/off to the wheel star list (LivePatch)"
DETAIL="Adds a Qi pad on/off choice to the steering wheel star (Setup > Button); with it selected, a short press switches the front wireless charging pad. Pre-release: not tested on a car. Not with HMG-API: use the HMG-API mod qipad-star there."
CHANGELOG="Real Qi pad on/off entry in the star list (untested)"

SRC=$ROOT/nemesis-package
DX_JAR=${DX_JAR:-$ROOT/tools/make-hmgapi-mod/dalvik-dx.jar}
command -v java >/dev/null 2>&1 || die "java is needed"
command -v javac >/dev/null 2>&1 || die "a JDK is needed (javac not found)"
PY=$(find_python) || die "Python 3 is needed (python or python3)"
[ -f "$DX_JAR" ] || die "no dalvik-dx.jar at $DX_JAR"
STOCK_SMALI=${STOCK_SMALI:-}
STOCK_APK_DIR=${STOCK_APK_DIR:-}
PORTER_CP=${PORTER_CP:-}
FRAMEWORK_DIR=${FRAMEWORK_DIR:-}
[ -n "$STOCK_SMALI" ] && [ -f "$STOCK_SMALI/com/android/buttonsettings/CustomButtonSettingSWRC.smali" ] ||
    die "set STOCK_SMALI to the stock ButtonSettings_smali folder (porter deodex; see the top of this script)"
[ -n "$STOCK_APK_DIR" ] && [ -f "$STOCK_APK_DIR/$APP.apk" ] || die "set STOCK_APK_DIR to a folder with the stock $APP.apk"
[ -n "$PORTER_CP" ] || die "set PORTER_CP to porter's Java class path (see the top of this script)"
# porter compares and hashes smali text with "\n" line ends, as on the unit; Java on Windows would write "\r\n"
NL=$(printf '\nx')
NL=${NL%x}
porter() {
    java "-Dline.separator=$NL" -cp "$PORTER_CP" porter.Main "$@"
}

WORK=$ROOT/dist/.nemesis-work
ZIP=$ROOT/dist/$ID-$VERSION-nemesis.zip
STICK=$ROOT/dist/nemesis-qipad-star-$VERSION
rm -rf "$WORK" "$STICK" "$ZIP"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/classes" "$WORK/pkg/lib" "$WORK/pkg/svc" "$WORK/pkg/scripts" "$WORK/lp/ref/stock" "$STICK/packages"

# the listener: the same source as the HMG-API mod, compiled for Java 8, then dex for Android 4.4
(cd "$ROOT" && javac --release 8 -encoding UTF-8 -d "$(native_path "$WORK/classes")" $(find src -name '*.java'))
java -cp "$(native_path "$DX_JAR")" com.android.dx.command.Main --dex --min-sdk-version=19 \
    "--output=$(native_path "$WORK/pkg/lib/stard.jar")" "$(native_path "$WORK/classes")"

# the LivePatch: stock tree -> patched tree -> fingerprint pack in files/porter
cp -R "$STOCK_SMALI" "$WORK/lp/ref/stock/${APP}_smali"
"$PY" "$(native_path "$HERE/livepatch/apply_patch.py")" "$(native_path "$WORK/lp/ref/stock/${APP}_smali")" \
    "$(native_path "$WORK/lp/ref/patched/${APP}_smali")"
porter pack --fp "$(native_path "$WORK/lp")" "$(native_path "$WORK/pkg/files/porter")" "$(native_path "$STOCK_APK_DIR")" "$APP"
find "$WORK/pkg/files/porter" -type d -empty -delete
PACK=$(cd "$WORK/pkg/files/porter" && find . -type f | LC_ALL=C sort | tr '\n' ' ')
[ "$PACK" = "./delta/$APP.delta ./fp/$APP.ids ./fp/$APP.zip ./ref/$APP.res " ] ||
    die "the pack holds other files than a fingerprint pack's four (stock code must not ship): $PACK"
if [ -n "$FRAMEWORK_DIR" ]; then
    [ -f "$STOCK_APK_DIR/$APP.odex" ] || die "no $APP.odex in STOCK_APK_DIR for the port check"
    if ! porter device "$(native_path "$WORK/pkg/files/porter")" "$APP" "$(native_path "$STOCK_APK_DIR/$APP.odex")" \
        "$(native_path "$STOCK_APK_DIR/$APP.apk")" "$(native_path "$WORK/port.dz")" "$(native_path "$WORK/port.json")" \
        "$(native_path "$FRAMEWORK_DIR")" >"$WORK/port.log" 2>&1; then
        cat "$WORK/port.log" "$WORK/port.json" >&2 2>/dev/null || true
        die "porter could not port the pack onto the stock $APP.odex"
    fi
    echo "port check: $APP ok (porter device on the stock odex: no conflicts)"
else
    echo "port check: skipped (set FRAMEWORK_DIR to port the pack onto the stock odex)"
fi

cp "$SRC/svc/stard.sh" "$WORK/pkg/svc/"
cp "$SRC/scripts/postinstall.sh" "$SRC/scripts/preuninstall.sh" "$WORK/pkg/scripts/"
cp "$SRC/README.txt" "$WORK/pkg/"

# descriptor 1.3: needed for a LivePatch fingerprint pack (NEMESIS 1.17.2 or newer).
# depends="!hmgapi": HMG-API changes the same star list (its StarKey hook in ButtonSettings).
cat > "$WORK/pkg/NEMESIS.data" <<DATA
[nemesis]
version=1.3
id=$ID
name=$NAME
type=application,service
package-version=$VERSION
short-desc="$SHORT"
detailed-desc="$DETAIL"
changelog="$CHANGELOG"
os="$BUILD"
models="any"
depends="!hmgapi"
postinstall=scripts/postinstall.sh
preuninstall=scripts/preuninstall.sh

[patch.1]
target=/system/app/$APP.odex
engine=dex
pack=files/porter
app=$APP
stop=com.android.buttonsettings

[service.0]
name=stard
kind=sh
path=svc/stard.sh
uid=root
mode=restart
DATA

"$PY" "$(native_path "$ROOT/tools/make-hmgapi-mod/make_zip.py")" "$(native_path "$WORK/pkg")" "$(native_path "$ZIP")"
cp "$ZIP" "$STICK/packages/$ID.zip"
printf '[nemesis]\nversion=1.0\ntype=install\npath=packages/%s.zip\n' "$ID" > "$STICK/NEMESIS.data"
cat > "$STICK/README.txt" <<TXT
Qi Pad Star Button $VERSION, NEMESIS package ($ID)
For NEMESIS 1.17.2 or newer, without HMG-API.

NOT TESTED ON A CAR. A pre-release, built and checked on a computer against
the stock files of one head unit (CVEV.USA.0000.V015.012.260507). Version
2.1.0 (star on Phone Projection) is the tested one.

INSTALL
  0. NEMESIS must be 1.17.2 or newer (an older one refuses this package;
     2.1.0 accepted 1.17 and 1.17.1, so update NEMESIS first there).
     HMG-API must not be on the head unit: NEMESIS refuses this package
     while HMG-API is installed. (With HMG-API, use the HMG-API mod
     qipad-star: https://github.com/amc2002/hmgapi-qipad-star)
  1. Copy NEMESIS.data and the packages folder to the top level of a USB
     stick (FAT32 or exFAT). Nothing else from NEMESIS should be on the
     stick. Do not unzip packages/$ID.zip.
  2. Car on, in P. Plug the stick into the USB data port. NEMESIS asks
     whether to install the package: tap Yes (and Yes again if it asks to
     update an older version). When NEMESIS counts down a restart, let it
     restart (or tap Restart Now).
  3. Setup > Button > steering wheel star > Qi pad on/off (last in the
     list).
  4. Short-press the steering wheel star: the pad switches.

  No timer yet: a timer to match the HMG-API mod's is in the planning
  stage for a later version.

CAR CHECKS (please report each one)
  1. After the restart, the steering wheel star's list ends with
     "Qi pad on/off".
  2. Select it, leave the screen, open it again: still selected.
  3. Short press of the steering wheel star: the pad switches. A long press
     and the dash star do nothing to the pad.
  4. Select another choice: the star does that, the pad is left alone.
     Select None: the stock choices still work.
  5. Restart the car (and switch driver profile, if the car has them): is
     "Qi pad on/off" still selected? (The car's profile sync stores an
     unknown choice as None, so a profile switch may reset it.)
  6. The dash star's list is unchanged.
  7. During the install, the job's row shows ButtonSettings: reading
     stock (or stock cached), matching names (or names cached, same
     build), porting, checking, building, optimizing (or from cache), and
     ends with no error. If it stops, write down or photograph the message.
  8. Uninstall (below): after the restart, the list is stock again.

REMOVE
  First set the steering wheel star to another choice. Then NEMESIS
  Manager > Packages > Qi Pad Star Button (id $ID) > Uninstall, and let
  NEMESIS restart the head unit.
TXT
echo "PACKAGE $ZIP"
echo "STICK $STICK"
