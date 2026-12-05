#!/bin/sh
# Checks for the qipad-star HMG-API mod: its listener (src/), its mod.json and service
# script (hmgapi-mod/qipad-star), the repository's front page, and its build.
#
#   sh tools/make-hmgapi-mod/test.sh              everything that needs no key
#   sh tools/make-hmgapi-mod/test.sh <sdk dir>    also builds with a throwaway key and checks the package
#
# <sdk dir> is the unpacked HMG-API mod SDK (it holds lib/hmgapi-engine.jar).
# Needs a JDK (javac, java) on PATH and Python 3; the build also needs dalvik-dx.jar
# (see build-hmgapi-mod.sh). One "ok" or "FAIL" line per check. Exit 0 only if every check passed.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
. "$HERE/lib.sh"
cd "$ROOT" || exit 1

MOD=hmgapi-mod/qipad-star
VERSION=2.1.0
FAILS=0
PY=$(find_python) || { echo "FAIL a working Python 3 (python or python3) is needed"; exit 1; }

# check "<what must hold>" <command...>: one line, ok when the command succeeds
check() {
    name=$1
    shift
    if "$@" >/dev/null 2>&1; then echo "ok   $name"; else echo "FAIL $name"; FAILS=$((FAILS + 1)); fi
}

says() { printf '%s\n' "$1" | grep -q -F -- "$2"; }
has() { grep -q -F -- "$2" "$1"; }
has_not() { ! grep -q -F -- "$2" "$1"; }

# ---- the listener's own checks (test/qipad/star/StarDaemonTest.java)
check_listener() {
    rm -rf build/test-classes
    mkdir -p build/test-classes
    if javac --release 8 -encoding UTF-8 -d build/test-classes $(find src test -name '*.java') 2>build/test-classes/javac.log; then
        java -cp build/test-classes qipad.star.StarDaemonTest || FAILS=$((FAILS + 1))
        java -cp build/test-classes qipad.star.PadTimerTest || FAILS=$((FAILS + 1))
    else
        echo "FAIL the listener and its tests compile (needs a JDK; see build/test-classes/javac.log)"
        FAILS=$((FAILS + 1))
    fi
}

# ---- mod.json
check_mod_json() {
    "$PY" - "$(native_path "$ROOT/$MOD/mod.json")" "$(native_path "$ROOT/$MOD/svc/stard.sh")" "$VERSION" <<'PYEOF' || FAILS=$((FAILS + 1))
import json, re, sys

mod_path, stard_path, version = sys.argv[1], sys.argv[2], sys.argv[3]
fails = 0

def check(name, cond):
    global fails
    print(("ok   " if cond else "FAIL ") + name)
    if not cond:
        fails += 1

try:
    raw = open(mod_path, "rb").read()
except OSError:
    raw = None
check("mod.json exists", raw is not None)

mod = None
if raw is not None:
    try:
        mod = json.loads(raw.decode("utf-8"))
    except ValueError:
        pass
check("mod.json parses as JSON", isinstance(mod, dict))
m = mod if isinstance(mod, dict) else {}

check("mod.json keys are exactly: id name version hmgapi authors license description repo system nemesis_conflicts provides services",
      sorted(m) == sorted("id name version hmgapi authors license description repo system nemesis_conflicts provides services".split()))
check("id is qipad-star and fits HMG-API's id rule",
      m.get("id") == "qipad-star" and re.fullmatch(r"[a-z0-9][a-z0-9-]{0,63}", str(m.get("id"))) is not None)
check("name is: Qi Pad Star Button", m.get("name") == "Qi Pad Star Button")
authors = m.get("authors")
check("authors is a list of names (HMG-API's catalogue needs it)",
      isinstance(authors, list) and bool(authors) and all(isinstance(a, str) and a for a in authors))
check("repo is this repository's address",
      m.get("repo") == "https://github.com/amc2002/hmgapi-qipad-star")
check("version %s, hmgapi >=1.0.0, license AGPL-3.0" % version,
      (m.get("version"), m.get("hmgapi"), m.get("license")) == (version, ">=1.0.0", "AGPL-3.0"))

try:
    stard = open(stard_path, encoding="utf-8").read().split("\n")
except OSError:
    stard = []
def setting(name):
    for line in stard:
        if line.startswith(name + "="):
            return line[len(name) + 1:].strip()
    return None

build = setting("BUILD")
check("svc/stard.sh has a BUILD= line", bool(build))
check("system.product is the one build stard.sh runs on",
      bool(build) and m.get("system") == {"product": [build]})
check("the old NEMESIS package is named as a conflict (nemesis_conflicts: qipad.star)",
      m.get("nemesis_conflicts") == ["qipad.star"])
check("one star entry: toggle, \"Qi pad on/off\", broadcast qipad.star.action.STAR",
      m.get("provides") == {"star_key": [
          {"id": "toggle", "title": "Qi pad on/off", "broadcast": "qipad.star.action.STAR"}]})
check("one service: stard, script svc/stard.sh, root, started with Android, restarted",
      m.get("services") == [
          {"name": "stard", "script": "svc/stard.sh", "user": "root", "start": "android", "restart": True}])
entries = (m.get("provides") or {}).get("star_key") or [{}]
star_action = setting("STAR_ACTION")
check("stard.sh STAR_ACTION is hmgapi.star.<mod id>.<star entry id> (the listener only acts on this choice)",
      bool(star_action) and star_action == "hmgapi.star.%s.%s" % (m.get("id"), entries[0].get("id")))
check("mod.json has no CR byte and ends with one LF",
      raw is not None and b"\r" not in raw and raw.endswith(b"\n") and not raw.endswith(b"\n\n"))

sys.exit(1 if fails else 0)
PYEOF
}

# ---- the service script, as far as it can be checked off the car
check_script() {
    S=$MOD/svc/stard.sh
    check "settings.json: version 1, the timer toggle (off) and its minutes (30), both applied live" "$PY" -c '
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
s = {x.get("key"): x for x in d.get("settings", [])}
t, m = s.get("timer", {}), s.get("timer_minutes", {})
ok = (d.get("version") == 1 and list(s) == ["timer", "timer_minutes"]
      and t.get("type") == "toggle" and t.get("default") is False and t.get("apply") == "live"
      and m.get("type") == "number" and m.get("default") == 30 and m.get("apply") == "live"
      and all(x.get("title") for x in s.values()))
sys.exit(0 if ok else 1)' "$(native_path "$ROOT/$MOD/settings.json")"
    check "svc/stard.sh exists and starts with #!/system/bin/sh" [ "$(sed -n 1p "$S" 2>/dev/null)" = "#!/system/bin/sh" ]
    check "svc/stard.sh has no CR byte (the head unit's shell needs LF)" has_not "$S" "$(printf '\r')"
    check "svc/stard.sh passes the shell's syntax check" sh -n "$S"
    check "it finds its files through HMGAPI_MOD_DIR" has "$S" 'HERE=${HMGAPI_MOD_DIR:-/data/hmgapi/mods/qipad-star}'
    check "it no longer looks for its jar in the NEMESIS package folder" has_not "$S" 'HERE=/data/nemesis/apps/qipad.star'
    check "it waits while the old NEMESIS listener's jar is still there" has "$S" 'while [ -e "$OLD_JAR" ]; do'
    check "...and that jar is /data/nemesis/apps/qipad.star/lib/stard.jar" has "$S" 'OLD_JAR=/data/nemesis/apps/qipad.star/lib/stard.jar'
    WAIT_AT=$(grep -n -F 'while [ -e "$OLD_JAR" ]; do' "$S" | sed 's/:.*//')
    EXEC_AT=$(grep -n '^exec app_process' "$S" | sed 's/:.*//')
    ORDER=wrong
    if [ -n "$WAIT_AT" ] && [ -n "$EXEC_AT" ] && [ "$WAIT_AT" -lt "$EXEC_AT" ]; then ORDER=right; fi
    check "...and the wait comes before the listener is started" [ "$ORDER" = right ]
    check "it keeps the build check" has "$S" 'if [ "$(getprop ro.build.product)" != "$BUILD" ]; then'
    check "it starts the listener with six arguments, the last the star choice" has "$S" '"$DEVICE_NAME" "$KEY_CODE" "$MAX_PRESS_MS" "$COOLDOWN_MS" "$MODE" "$STAR_ACTION"'
}

# ---- what the repository's front page and the stick index tell a reader
# (DOCS_README lets the same checks be pointed at an older README to see them fail)
check_docs() {
    DOCS_README=${DOCS_README:-README.md}
    check "README.md names the HMG-API mod and the NEMESIS package" sh -c 'grep -q -F -- "It is an [HMG-API](https://github.com/Open-HMG/HMG-API) mod, \`qipad-star\`" "$1" && grep -q -F -- "a NEMESIS package, \`qipad.star\`" "$1"' _ "$DOCS_README"
    check "README.md no longer says HMG-API is not used" has_not "$DOCS_README" "Not used: an [HMG-API]"
    check "README.md tells the user to set the star to Qi pad on/off" has "$DOCS_README" "steering wheel star > **Qi pad on/off**"
    check "README.md links HMG-API at its current home (Open-HMG)" has_not "$DOCS_README" "github.com/VysseCodes/HMG-API"
    check "README.md says to uninstall the old NEMESIS package when moving to the mod" has "$DOCS_README" "NEMESIS Manager > Packages > Qi Pad Star Button > Uninstall"
    check "the stick index lists the mod's stick" has install-sticks/README.txt "hmgapi-qipad-star-$VERSION"
    check "README.md has no working notes at the top" has_not "$DOCS_README" "Picking this up"
    # Nothing in the repository names a person, a private folder or a working session.
    # (The words are put together here so that this file does not match itself.)
    PRIVATE="the own""er|own""er's|aar""on|adc""lo|scratch""pad|one""drive|personal/ev""6|next-sess""ion|hand""over"
    check "no tracked file names a person, a private folder or working notes" sh -c '! git grep -q -i -E "$1" -- . ":!LICENSE"' _ "$PRIVATE"
    check "README.md points to this repository's releases for the download" has "$DOCS_README" "github.com/amc2002/hmgapi-qipad-star/releases/latest"
}

# ---- the build, with a throwaway key
check_build() {
    SDK=$1
    JAR=$(native_path "$SDK/lib/hmgapi-engine.jar")
    BUILD_SH=$HERE/build-hmgapi-mod.sh
    STICK=$ROOT/dist/hmgapi-qipad-star-$VERSION
    ZIP=$STICK/HMGAPI/updates/qipad-star-$VERSION.zip
    T=$(mktemp -d "${TMPDIR:-/tmp}/qipad-star-test.XXXXXX") || { echo "FAIL a work folder under ${TMPDIR:-/tmp}"; FAILS=$((FAILS + 1)); return; }
    trap 'rm -rf "$T" "$STICK" "$ROOT/dist/x.key" "$ROOT/dist/x.key.pub" "$ROOT/$MOD/stray.txt"' EXIT

    check "a throwaway key can be made with the SDK" java -cp "$JAR" hmgapi.engine.Signing keygen "$(native_path "$T/test.key")"

    # the build, run from another folder, with an SDK path that may hold spaces
    OUT=$(cd / && sh "$BUILD_SH" "$SDK" "$T/test.key" 2>&1)
    RC=$?
    check "the build exits 0 when run from /" [ "$RC" -eq 0 ]
    UUID_LINE=$(printf '%s\n' "$OUT" | tail -n 2 | head -n 1)
    STICK_LINE=$(printf '%s\n' "$OUT" | tail -n 1)
    check "its second-to-last line is: UUID <uuid>" expr "$UUID_LINE" : 'UUID [0-9a-f-]\{36\}$'
    check "its last line is: STICK <folder>/hmgapi-qipad-star-$VERSION" expr "$STICK_LINE" : "STICK ..*hmgapi-qipad-star-$VERSION\$"
    UUID=${UUID_LINE#UUID }

    # Python's zipfile, not unzip: unzip is not on every Windows shell.
    ENTRIES=$("$PY" -c 'import sys, zipfile; print("\n".join(zipfile.ZipFile(sys.argv[1]).namelist()))' "$(native_path "$ZIP")" 2>/dev/null | tr -d '\r' | LC_ALL=C sort | tr '\n' ' ')
    check "the zip holds exactly: manifest.json, signature, lib/stard.jar, mod.json, settings.json, svc/stard.sh" [ "$ENTRIES" = "META-HMGAPI/manifest.json META-HMGAPI/signature lib/stard.jar mod.json settings.json svc/stard.sh " ]
    check "its entries are sorted, dated 2026-01-01 00:00:00, mode 0644, with no folder entries" "$PY" -c '
import sys, zipfile
i = zipfile.ZipFile(sys.argv[1]).infolist()
names = [x.filename for x in i]
ok = bool(i) and names == sorted(names) and all(
    x.date_time == (2026, 1, 1, 0, 0, 0) and not x.filename.endswith("/") and (x.external_attr >> 16) & 0o777 == 0o644
    for x in i)
sys.exit(0 if ok else 1)' "$(native_path "$ZIP")"
    mkdir "$T/unz"
    "$PY" -m zipfile -e "$(native_path "$ZIP")" "$(native_path "$T/unz")" 2>/dev/null
    check "mod.json in the zip is byte-identical to the source" cmp "$T/unz/mod.json" "$ROOT/$MOD/mod.json"
    check "svc/stard.sh in the zip is byte-identical to the source" cmp "$T/unz/svc/stard.sh" "$ROOT/$MOD/svc/stard.sh"
    check "settings.json in the zip is byte-identical to the source" cmp "$T/unz/settings.json" "$ROOT/$MOD/settings.json"
    check "lib/stard.jar holds a classes.dex with the listener's star-choice check and the pad timer" "$PY" -c '
import sys, zipfile
dex = zipfile.ZipFile(sys.argv[1]).read("classes.dex")
ok = dex[:4] == b"dex\n" and all(s in dex for s in (b"persist.sys.key.swrccustom", b"pad left alone", b"qipad/star/StarDaemon", b"setting-get", b"timer dropped", b"settings not read"))
sys.exit(0 if ok else 1)' "$(native_path "$T/unz/lib/stard.jar")"
    check "the manifest names qipad-star, $VERSION and the printed UUID" "$PY" -c '
import json, sys
m = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if (m.get("id"), m.get("version"), m.get("uuid")) == ("qipad-star", sys.argv[3], sys.argv[2]) else 1)' "$(native_path "$T/unz/META-HMGAPI/manifest.json")" "$UUID" "$VERSION"
    check "the unzipped package verifies against the printed UUID" java -cp "$JAR" hmgapi.engine.Signing verify "$(native_path "$T/unz")" "$UUID"

    "$PY" "$(native_path "$HERE/make_zip.py")" "$(native_path "$T/unz")" "$(native_path "$T/a.zip")" >/dev/null 2>&1
    "$PY" "$(native_path "$HERE/make_zip.py")" "$(native_path "$T/unz")" "$(native_path "$T/b.zip")" >/dev/null 2>&1
    check "make_zip.py gives the same bytes for the same folder" cmp "$T/a.zip" "$T/b.zip"

    R=$STICK/README.txt
    check "the stick README shows the UUID" has "$R" "$UUID"
    check "the stick README calls the UUID what the app calls it (author key)" has "$R" "author key"
    check "the stick README has the update step (Check USB updates)" has "$R" "Check USB updates"
    check "the stick README names the app's restart button (Restart unit)" has "$R" "Restart unit"
    check "the stick README says to uninstall the old NEMESIS package first" has "$R" "NEMESIS Manager > Packages > Qi Pad Star Button > Uninstall"
    check "the stick README says how to set the star (Qi pad on/off)" has "$R" "steering wheel star > Qi pad on/off"
    FRESH_AT=$(grep -n '^INSTALL$' "$R" | sed 's/:.*//')
    OLD_AT=$(grep -n '^IF THE OLD NEMESIS PACKAGE IS STILL ON THE HEAD UNIT$' "$R" | sed 's/:.*//')
    ORDER=wrong
    if [ -n "$FRESH_AT" ] && [ -n "$OLD_AT" ] && [ "$FRESH_AT" -lt "$OLD_AT" ]; then ORDER=right; fi
    check "the stick README gives the plain install first, the old-package case after it" [ "$ORDER" = right ]
    check "the stick README says where the app shows the listener's log (Mods > Qi Pad Star Button > Log)" has "$R" "HMG-API app > Mods > Qi Pad Star Button, and scroll to Log"
    check "the stick README says the choice does nothing for the head unit's own star" has "$R" "head unit star"

    # HMG-API's own engine, on this machine, reading the stick as the car would
    if [ -n "${HMGAPI_ENGINE_CHECK:-yes}" ]; then
        mkdir "$T/root"
        SCAN=$(HMGAPI_HOST=1 HMGAPI_ROOT="$(native_path "$T/root")" HMGAPI_USB_DIRS="$(native_path "$STICK")" \
            HMGAPI_PRODUCT=$(sed -n 's/^BUILD=//p' "$ROOT/$MOD/svc/stard.sh") \
            java -cp "$JAR" hmgapi.engine.Engine usb-scan 2>&1)
        check "HMG-API's engine reads the stick as an installable mod (status new)" says "$SCAN" '"status": "new"'
        check "...named qipad-star" says "$SCAN" '"id": "qipad-star"'
        SCAN=$(HMGAPI_HOST=1 HMGAPI_ROOT="$(native_path "$T/root")" HMGAPI_USB_DIRS="$(native_path "$STICK")" \
            HMGAPI_PRODUCT=CVEV.USA.0000.V015.012.999999 \
            java -cp "$JAR" hmgapi.engine.Engine usb-scan 2>&1)
        check "...and refuses it on another software build" says "$SCAN" '"status": "refused"'
    fi

    # refusals: exit 1, one plain line, nothing written
    rm -rf "$STICK"
    mkdir -p "$ROOT/dist"
    cp "$T/test.key" "$ROOT/dist/x.key" 2>/dev/null
    cp "$T/test.key.pub" "$ROOT/dist/x.key.pub" 2>/dev/null
    OUT=$(sh "$BUILD_SH" "$SDK" "$ROOT/dist/x.key" 2>&1)
    RC=$?
    check "a key inside the repository is refused: exit 1" [ "$RC" -eq 1 ]
    check "...and the message says 'outside the repository'" says "$OUT" "outside the repository"
    # the same key file, reached through the repository folder's name in capitals
    ALT=$(dirname "$ROOT")/$(basename "$ROOT" | tr '[:lower:]' '[:upper:]')/dist/x.key
    if [ "$ALT" != "$ROOT/dist/x.key" ] && [ -f "$ALT" ]; then   # only where the file system ignores case (Windows, macOS)
        OUT=$(sh "$BUILD_SH" "$SDK" "$ALT" 2>&1)
        RC=$?
        check "a key inside the repository, its path typed in another case, is refused: exit 1" [ "$RC" -eq 1 ]
        check "...and the message says 'outside the repository'" says "$OUT" "outside the repository"
    fi
    rm -f "$ROOT/dist/x.key" "$ROOT/dist/x.key.pub"

    echo "not part of the mod" > "$ROOT/$MOD/stray.txt"
    OUT=$(sh "$BUILD_SH" "$SDK" "$T/test.key" 2>&1)
    RC=$?
    rm -f "$ROOT/$MOD/stray.txt"
    check "a file that is not part of the mod, left in the mod folder, is refused: exit 1" [ "$RC" -eq 1 ]
    check "...and the message names the file" says "$OUT" "stray.txt"

    OUT=$(sh "$BUILD_SH" "$SDK" "$T/nope.key" 2>&1)
    RC=$?
    check "a key that does not exist is refused: exit 1" [ "$RC" -eq 1 ]
    check "...and the message says 'no key at'" says "$OUT" "no key at"

    cp "$T/test.key" "$T/alone.key"
    OUT=$(sh "$BUILD_SH" "$SDK" "$T/alone.key" 2>&1)
    RC=$?
    check "a key without its .pub file is refused: exit 1" [ "$RC" -eq 1 ]
    check "...and the message says 'no public key at'" says "$OUT" "no public key at"

    mkdir "$T/emptysdk"
    OUT=$(sh "$BUILD_SH" "$T/emptysdk" "$T/test.key" 2>&1)
    RC=$?
    check "a folder that is not the SDK is refused: exit 1" [ "$RC" -eq 1 ]
    check "...and the message names lib/hmgapi-engine.jar" says "$OUT" "lib/hmgapi-engine.jar"

    OUT=$(DX_JAR="$T/no-dx.jar" sh "$BUILD_SH" "$SDK" "$T/test.key" 2>&1)
    RC=$?
    check "a missing dalvik-dx.jar is refused: exit 1" [ "$RC" -eq 1 ]
    check "...and the message names dalvik-dx" says "$OUT" "dalvik-dx"

    check "no refused build wrote a stick folder" [ ! -e "$STICK" ]
    check "the build left no work folder behind" [ ! -e "$ROOT/dist/.work" ]
}

# ---- the NEMESIS package (nemesis-package/, tools/make-nemesis-package/)
NEM=nemesis-package
NEM_VERSION=3.0.0
NEM_JAR=/data/nemesis/apps/qipad.star/lib/stard.jar
NEM_CACHE=/data/dalvik-cache/data@nemesis@apps@qipad.star@lib@stard.jar@classes.dex
check_nemesis() {
    S=$NEM/svc/stard.sh
    check "nemesis: svc/stard.sh starts with #!/system/bin/sh" [ "$(sed -n 1p "$S" 2>/dev/null)" = "#!/system/bin/sh" ]
    check "nemesis: svc/stard.sh has no CR byte" has_not "$S" "$(printf '\r')"
    check "nemesis: svc/stard.sh passes the shell's syntax check" sh -n "$S"
    check "nemesis: it runs from NEMESIS's package folder" has "$S" 'HERE=/data/nemesis/apps/qipad.star'
    check "nemesis: it keeps the build check" has "$S" 'if [ "$(getprop ro.build.product)" != "$BUILD" ]; then'
    check "nemesis: ...for CVEV.USA.0000.V015.012.260507" has "$S" 'BUILD=CVEV.USA.0000.V015.012.260507'
    check "nemesis: it starts the listener with six arguments, the last its own star choice (3.0.0)" has "$S" '"$DEVICE_NAME" "$KEY_CODE" "$MAX_PRESS_MS" "$COOLDOWN_MS" "$MODE" qipad.star.toggle'
    check "nemesis: ...not '-' any more (every press)" has_not "$S" '"$MODE" -'
    check "nemesis: it does not wait for its own jar" has_not "$S" 'OLD_JAR'
    for H in postinstall preuninstall; do
        F=$NEM/scripts/$H.sh
        check "nemesis: $H.sh drops the dalvik cache entry of the jar" has "$F" "rm -f $NEM_CACHE"
        check "nemesis: $H.sh never remounts" has_not "$F" "remount"
        check "nemesis: $H.sh passes the shell's syntax check" sh -n "$F"
    done
    check "nemesis: postinstall stops a running listener (the HMG-API mod's, which then waits)" has "$NEM/scripts/postinstall.sh" 'qipad-stard) kill "$PID"'
    check "nemesis: the mod waits on the jar this package installs" has "$MOD/svc/stard.sh" "OLD_JAR=$NEM_JAR"
    check "nemesis: README.txt says the package adds Qi pad on/off to the star list (3.0.0)" has "$NEM/README.txt" 'adds "Qi pad on/off" to the steering wheel star'"'"'s list'
    check "nemesis: README.txt says 3.0.0 is not tested on a car" has "$NEM/README.txt" "NOT TESTED ON A CAR"
    check "nemesis: README.txt no longer asks for Phone Projection" has_not "$NEM/README.txt" "Set the steering wheel star to Phone Projection"
    check "nemesis: README.txt says to pick another star choice before uninstalling" has "$NEM/README.txt" "Before uninstalling, set the steering wheel star to another choice"
    check "nemesis: README.txt says HMG-API must not be on the unit (depends !hmgapi)" has "$NEM/README.txt" "NEMESIS refuses to install it while HMG-API is installed"
    # LivePatch (3.0.0): our patch sources only; the stock app stays on the build machine
    LP=tools/make-nemesis-package/livepatch
    check "nemesis: the patch script and our methods are in $LP" [ -f "$LP/apply_patch.py" -a -f "$LP/qipad_methods.smali" ]
    check "nemesis: the only smali file in the repository is our methods" [ "$(git ls-files '*.smali' | tr -d '\r')" = "$LP/qipad_methods.smali" ]
    check "nemesis: our methods file holds no class (only methods)" has_not "$LP/qipad_methods.smali" ".class "
    check "nemesis: no porter pack or stock tree is in the repository" [ -z "$(git ls-files | grep -E '(_smali/|/fp/|\.delta$|\.res$|\.odex$|\.apk$)')" ]
    check "nemesis: apply_patch.py passes its own checks" "$PY" "$(native_path "$ROOT/test/livepatch/test_apply_patch.py")"
    check "README.md says the NEMESIS package 3.0.0 is not tested on a car" has "$DOCS_README" "not tested on a car"
    # HMG-API lists the mod in NEMESIS with depends=!qipad.star (mod.json nemesis_conflicts), so
    # NEMESIS refuses this package while the mod is installed (car, 2026-12-02), and 3.0.0 also refuses
    # HMG-API itself (depends="!hmgapi"): never claim the two can be installed together
    check "nemesis: README.txt no longer says both can be installed" has_not "$NEM/README.txt" "installed too"
    check "README.md says NEMESIS refuses the package while the mod is installed" has "$DOCS_README" "NEMESIS refuses to install it while the HMG-API mod is installed"
    check "README.md no longer says both can be installed" has_not "$DOCS_README" "If the HMG-API mod is installed as well"
    check "the mod still names qipad.star in nemesis_conflicts" has "$MOD/mod.json" '"nemesis_conflicts": ["qipad.star"]'
    check "README.md explains the driver's door pause (car run 2026-12-02)" has "$DOCS_README" "### Driver's door"
}

check_nemesis_build() {
    NB=$ROOT/tools/make-nemesis-package/build-nemesis-package.sh
    if [ -z "${STOCK_SMALI:-}" ] || [ -z "${STOCK_APK_DIR:-}" ] || [ -z "${PORTER_CP:-}" ] || [ -z "${FRAMEWORK_DIR:-}" ]; then
        echo "SKIP nemesis build checks: set STOCK_SMALI, STOCK_APK_DIR, PORTER_CP and FRAMEWORK_DIR (see build-nemesis-package.sh)"
        return
    fi
    NZIP=$ROOT/dist/qipad.star-$NEM_VERSION-nemesis.zip
    NSTICK=$ROOT/dist/nemesis-qipad-star-$NEM_VERSION
    T2=$(mktemp -d "${TMPDIR:-/tmp}/qipad-nemesis-test.XXXXXX") || { echo "FAIL nemesis: a work folder"; FAILS=$((FAILS + 1)); return; }
    rm -rf "$NSTICK" "$NZIP"
    OUT=$(cd / && sh "$NB" 2>&1)
    RC=$?
    check "nemesis: the build exits 0" [ "$RC" -eq 0 ]
    check "nemesis: its last line is: STICK <folder>/nemesis-qipad-star-$NEM_VERSION" expr "$(printf '%s\n' "$OUT" | tail -n 1)" : "STICK ..*nemesis-qipad-star-$NEM_VERSION\$"
    NENT=$("$PY" -c 'import sys, zipfile; print("\n".join(zipfile.ZipFile(sys.argv[1]).namelist()))' "$(native_path "$NZIP")" 2>/dev/null | tr -d '\r' | LC_ALL=C sort | tr '\n' ' ')
    check "nemesis: the zip holds exactly the 6 files of 2.1.0 and the 4 of the fingerprint pack" [ "$NENT" = "NEMESIS.data README.txt files/porter/delta/ButtonSettings.delta files/porter/fp/ButtonSettings.ids files/porter/fp/ButtonSettings.zip files/porter/ref/ButtonSettings.res lib/stard.jar scripts/postinstall.sh scripts/preuninstall.sh svc/stard.sh " ]
    check "nemesis: the pack ships no stock code (no line in fp/ButtonSettings.zip is an instruction)" "$PY" -c '
import io, re, sys, zipfile
fp = zipfile.ZipFile(io.BytesIO(zipfile.ZipFile(sys.argv[1]).read("files/porter/fp/ButtonSettings.zip")))
op = re.compile(rb"^\s+(invoke-|const|[is]get|[is]put|aget|aput|return|move|if-|goto|new-|check-cast|throw|\.line )", re.M)
bad = [n for n in fp.namelist() if op.search(fp.read(n))]
sys.exit(1 if bad or len(fp.namelist()) < 1000 else 0)' "$(native_path "$NZIP")"
    check "nemesis: the delta holds our row text and action" "$PY" -c '
import sys, zipfile
d = zipfile.ZipFile(sys.argv[1]).read("files/porter/delta/ButtonSettings.delta")
sys.exit(0 if b"Qi pad on/off" in d and b"qipad.star.toggle" in d and b"addQiPadRow" in d else 1)' "$(native_path "$NZIP")"
    check "nemesis: the build ran porter's port of the pack on the captured stock odex, with no conflict" says "$OUT" "port check: ButtonSettings ok"
    check "nemesis: NEMESIS.data has every descriptor field" "$PY" -c '
import sys, zipfile
d = zipfile.ZipFile(sys.argv[1]).read("NEMESIS.data").decode("utf-8")
want = ["[nemesis]", "version=1.3", "id=qipad.star", "name=Qi Pad Star Button", "type=application,service",
        "package-version=" + sys.argv[2], "depends=\"!hmgapi\"",
        "os=\"CVEV.USA.0000.V015.012.260507\"", "models=\"any\"", "postinstall=scripts/postinstall.sh",
        "preuninstall=scripts/preuninstall.sh", "[patch.1]", "target=/system/app/ButtonSettings.odex", "engine=dex",
        "pack=files/porter", "app=ButtonSettings", "stop=com.android.buttonsettings",
        "[service.0]", "name=stard", "kind=sh", "path=svc/stard.sh", "uid=root", "mode=restart"]
lines = [l.strip() for l in d.splitlines()]
short = [l for l in lines if l.startswith("short-desc=")]
detail = [l for l in lines if l.startswith("detailed-desc=")]
change = [l for l in lines if l.startswith("changelog=")]
if not (short and len(short[0]) - len("short-desc=") - 2 <= 64 and detail and len(detail[0]) - len("detailed-desc=") - 2 <= 256
        and change and len(change[0]) - len("changelog=") - 2 <= 64):
    sys.exit(1)
sys.exit(0 if all(w in lines for w in want) and "\r" not in d else 1)' "$(native_path "$NZIP")" "$NEM_VERSION"
    check "nemesis: svc/stard.sh in the zip is byte-identical to the source" "$PY" -c '
import sys, zipfile
sys.exit(0 if zipfile.ZipFile(sys.argv[1]).read("svc/stard.sh") == open(sys.argv[2], "rb").read() else 1)' "$(native_path "$NZIP")" "$(native_path "$ROOT/$NEM/svc/stard.sh")"
    check "nemesis: the jar holds the listener with the no-choice mode" "$PY" -c '
import io, sys, zipfile
jar = zipfile.ZipFile(io.BytesIO(zipfile.ZipFile(sys.argv[1]).read("lib/stard.jar")))
dex = jar.read("classes.dex")
sys.exit(0 if dex[:4] == b"dex\n" and b"qipad/star/StarDaemon" in dex and b"no star-choice check" in dex else 1)' "$(native_path "$NZIP")"
    check "nemesis: the stick's install pointer names packages/qipad.star.zip" has "$NSTICK/NEMESIS.data" "path=packages/qipad.star.zip"
    check "nemesis: ...as an install (type=install)" has "$NSTICK/NEMESIS.data" "type=install"
    check "nemesis: the stick's package is byte-identical to the release zip" cmp "$NSTICK/packages/qipad.star.zip" "$NZIP"
    check "nemesis: the stick has README.txt" [ -f "$NSTICK/README.txt" ]
    check "nemesis: the build left no work folder behind" [ ! -e "$ROOT/dist/.nemesis-work" ]
    rm -rf "$T2"
}

check_listener
check_mod_json
check_script
check_docs
check_nemesis
[ $# -ge 1 ] && check_build "$1"
[ $# -ge 1 ] && check_nemesis_build

if [ "$FAILS" -eq 0 ]; then echo "ALL OK"; exit 0; fi
echo "FAILED"
exit 1
