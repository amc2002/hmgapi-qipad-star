#!/bin/sh
# Build the NEMESIS package qipad.star (for units with NEMESIS and no HMG-API).
#   sh tools/make-nemesis-package/build-nemesis-package.sh
#       -> dist/qipad.star-<version>-nemesis.zip          the package (the release file)
#       -> dist/nemesis-qipad-star-<version>/              a USB stick folder: NEMESIS.data (install
#                                                          pointer), packages/qipad.star.zip, README.txt
# The package holds NEMESIS.data, README.txt, scripts/, svc/stard.sh from nemesis-package/, and
# lib/stard.jar built from src/ (the same listener as the HMG-API mod, run with no star choice).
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
VERSION=2.1.0
BUILD=CVEV.USA.0000.V015.012.260507
SHORT="Wheel star (on Phone Projection) switches the Qi pad"
DETAIL="Every short press of the steering wheel star switches the front wireless charging pad, with the star set to Phone Projection. For a real Qi pad on/off entry in the star list, use the HMG-API mod qipad-star."

SRC=$ROOT/nemesis-package
DX_JAR=${DX_JAR:-$ROOT/tools/make-hmgapi-mod/dalvik-dx.jar}
command -v java >/dev/null 2>&1 || die "java is needed"
command -v javac >/dev/null 2>&1 || die "a JDK is needed (javac not found)"
PY=$(find_python) || die "Python 3 is needed (python or python3)"
[ -f "$DX_JAR" ] || die "no dalvik-dx.jar at $DX_JAR"

WORK=$ROOT/dist/.nemesis-work
ZIP=$ROOT/dist/$ID-$VERSION-nemesis.zip
STICK=$ROOT/dist/nemesis-qipad-star-$VERSION
rm -rf "$WORK" "$STICK" "$ZIP"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/classes" "$WORK/pkg/lib" "$WORK/pkg/svc" "$WORK/pkg/scripts" "$STICK/packages"

# the listener: the same source as the HMG-API mod, compiled for Java 8, then dex for Android 4.4
(cd "$ROOT" && javac --release 8 -encoding UTF-8 -d "$(native_path "$WORK/classes")" $(find src -name '*.java'))
java -cp "$(native_path "$DX_JAR")" com.android.dx.command.Main --dex --min-sdk-version=19 \
    "--output=$(native_path "$WORK/pkg/lib/stard.jar")" "$(native_path "$WORK/classes")"

cp "$SRC/svc/stard.sh" "$WORK/pkg/svc/"
cp "$SRC/scripts/postinstall.sh" "$SRC/scripts/preuninstall.sh" "$WORK/pkg/scripts/"
cp "$SRC/README.txt" "$WORK/pkg/"

# descriptor 1.2: written for NEMESIS's LivePatch era (no /system writes from hooks)
cat > "$WORK/pkg/NEMESIS.data" <<DATA
[nemesis]
version=1.2
id=$ID
name=$NAME
type=service
package-version=$VERSION
short-desc="$SHORT"
detailed-desc="$DETAIL"
os="$BUILD"
models="any"
depends=""
postinstall=scripts/postinstall.sh
preuninstall=scripts/preuninstall.sh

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
Qi Pad Star Button $VERSION, NEMESIS package ($ID), for NEMESIS with LivePatch (1.17 or newer)
without HMG-API. (Descriptor version 1.2: an older NEMESIS may refuse it; not tested.)

INSTALL
  0. Only if HMG-API is on the head unit with the mod qipad-star: remove the mod first
     (HMG-API app > Mods > Qi Pad Star Button > Remove, then restart). NEMESIS refuses
     to install this package while that mod is installed.
  1. Copy NEMESIS.data and the packages folder to the top level of a USB stick (FAT32 or
     exFAT). Nothing else from NEMESIS should be on the stick. Do not unzip packages/$ID.zip.
  2. Car on, in P. Plug the stick into the USB data port. NEMESIS asks whether to install the
     package: tap Yes (and Yes again if it asks to update an older version).
  3. Setup > Button > steering wheel star > Phone Projection.
  4. Short-press the steering wheel star: the pad switches.

  With Android Auto running, the first press after it connects may briefly switch the audio
  to Bluetooth Audio and straight back (the car's own Phone Projection action).

  For a "Qi pad on/off" entry in the star list (and an optional timer), use the HMG-API mod
  qipad-star instead: https://github.com/amc2002/hmgapi-qipad-star

REMOVE
  NEMESIS Manager > Packages > Qi Pad Star Button (id $ID) > Uninstall. Then set the
  steering wheel star back to the choice you want.
TXT
echo "PACKAGE $ZIP"
echo "STICK $STICK"
