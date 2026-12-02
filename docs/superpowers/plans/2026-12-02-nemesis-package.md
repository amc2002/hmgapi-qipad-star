# NEMESIS Package Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A NEMESIS package `qipad.star` 2.1.0 (descriptor `version=1.2`) that runs this repository's listener and
switches the pad on every short press of the wheel star (star on Phone Projection), for units without HMG-API.

**Architecture:** One listener, two packages. The listener's sixth argument (star choice) may be empty: then every
short press counts and no timer starts. A new `nemesis-package/` folder holds the NEMESIS service script, hooks and
README; a new build script compiles the same `src/` into `lib/stard.jar`, writes `NEMESIS.data`, and zips it with
the existing `make_zip.py`. `test.sh` gains a NEMESIS section.

**Tech Stack:** Java 8 + dx (as the HMG-API build), POSIX sh, Python 3 zip, NEMESIS package format (`NEMESIS.data`).

**Spec:** `docs/superpowers/specs/2026-12-02-nemesis-package-design.md`

## Global Constraints

- `NEMESIS.data`: `version=1.2`, `id=qipad.star`, `name=Qi Pad Star Button`, `type=service`,
  `package-version=2.1.0`, `os="CVEV.USA.0000.V015.012.260507"`, `models="any"`, `[service.0]` `name=stard`,
  `kind=sh`, `path=svc/stard.sh`, `uid=root`, `mode=restart`, `postinstall=scripts/postinstall.sh`,
  `preuninstall=scripts/preuninstall.sh`.
- Package folder on the unit: `/data/nemesis/apps/qipad.star/`; jar at `lib/stard.jar` (the HMG-API mod waits while
  that exact file exists).
- Nothing under `/system` is written; hooks never remount.
- The HMG-API mod's behavior and its released package do not change.
- Release asset name `qipad.star-2.1.0-nemesis.zip`; tag `nemesis-v2.1.0`, not marked latest; push and release only
  when the maintainer says so.
- Tracked files pass `test.sh`'s privacy pattern; commits carry `Co-Authored-By` only.

## Review Focus

1. HMG-API mod and NEMESIS package both installed: only the NEMESIS listener switches the pad (the mod's listener
   waits on `/data/nemesis/apps/qipad.star/lib/stard.jar`). Test in Task 2 (the package id and jar path match the
   mod script's `OLD_JAR`).
2. The HMG-API timer setting is on while the NEMESIS package runs: no timer starts. Test in Task 1 (`timerAllowed("")`).
3. The star left on "Qi pad on/off" (or any choice): every short press still switches the pad. Test in Task 1
   (`starAllows`).
4. Another software build: the service logs and does not start the listener. Test in Task 2 (script check).
5. The retired 1.0 package installed: the same id updates it, and the hook drops the old dalvik cache entry. Test in
   Task 2 (postinstall check).

---

### Task 1: Listener: an empty star choice means every short press

**Files:**
- Modify: `src/qipad/star/StarDaemon.java`
- Test: `test/qipad/star/StarDaemonTest.java`

**Interfaces:**
- Produces: `static boolean starAllows(String saved, String wanted)` (true when `wanted` is null or empty, else
  `isOurChoice(saved, wanted)`); `static boolean timerAllowed(String wanted)` (false when `wanted` is null or empty).

- [ ] **Step 1: Failing tests** in `StarDaemonTest.main`:

```java
check("no wanted choice (NEMESIS package): every press counts", StarDaemon.starAllows("anything", ""));
check("...also with no saved value", StarDaemon.starAllows(null, ""));
check("...also when wanted is null", StarDaemon.starAllows("x", null));
check("with a wanted choice: only that choice counts", StarDaemon.starAllows(w, w) && !StarDaemon.starAllows("other", w));
check("no wanted choice: no timer", !StarDaemon.timerAllowed("") && !StarDaemon.timerAllowed(null));
check("with a wanted choice: the timer may run", StarDaemon.timerAllowed(w));
```

- [ ] **Step 2:** `sh tools/make-hmgapi-mod/test.sh <sdk>`. Expected: `FAIL the listener and its tests compile`.
- [ ] **Step 3: Implement.** `listen` uses `starAllows` instead of `isOurChoice`; the "pad left alone" log line stays
  for the wanted-choice case. `afterPress` is reached only when `timerAllowed(starAction)` (pass `starAction` down).
  The start log line says `every short press (no star-choice check)` when the choice is empty. `isOurChoice` and its
  existing tests stay unchanged.
- [ ] **Step 4:** Run `test.sh <sdk>`. Expected: all `ok`.
- [ ] **Step 5: Commit** `listener: an empty star choice switches on every short press, with no timer`.

### Task 2: The NEMESIS package and its build

**Files:**
- Create: `nemesis-package/svc/stard.sh`, `nemesis-package/scripts/postinstall.sh`,
  `nemesis-package/scripts/preuninstall.sh`, `nemesis-package/README.txt`
- Create: `tools/make-nemesis-package/build-nemesis-package.sh`
- Modify: `tools/make-hmgapi-mod/test.sh` (a NEMESIS section), `.gitattributes` if needed (LF for the new `.sh`)

**Interfaces:**
- Consumes: Task 1's empty-choice behavior; `tools/make-hmgapi-mod/lib.sh` (`native_path`, `find_python`) and
  `make_zip.py`.
- Produces: `sh tools/make-nemesis-package/build-nemesis-package.sh` (needs a JDK and `DX_JAR`, no key: NEMESIS
  packages are not signed) writing `dist/qipad.star-2.1.0-nemesis.zip` and a stick folder
  `dist/nemesis-qipad-star-2.1.0/` (`NEMESIS.data` = `[nemesis] version=1.0 type=install
  path=packages/qipad.star.zip`, plus `packages/qipad.star.zip`, the same bytes as the release zip, and `README.txt`).
  Last output line: `STICK <folder>`.

- [ ] **Step 1: Failing checks** in `test.sh` (a `check_nemesis` section, run with the other checks):
  - `nemesis-package/svc/stard.sh`: starts with `#!/system/bin/sh`, no CR byte, passes `sh -n`, has
    `HERE=/data/nemesis/apps/qipad.star`, `BUILD=CVEV.USA.0000.V015.012.260507` and the build check line, starts the
    listener with six arguments, the last `""`, and has no `OLD_JAR` wait.
  - `postinstall.sh` and `preuninstall.sh` remove `/data/dalvik-cache/data@nemesis@apps@qipad.star@lib@stard.jar@classes.dex`
    and contain no `remount` and no `/system` write.
  - The mod script's `OLD_JAR` equals `/data/nemesis/apps/qipad.star/lib/stard.jar` (Review Focus 1).
  - The build exits 0; the zip holds exactly `NEMESIS.data README.txt lib/stard.jar scripts/postinstall.sh
    scripts/preuninstall.sh svc/stard.sh`; its `NEMESIS.data` has every Global Constraints field; the stick's
    `packages/qipad.star.zip` is byte-identical to `dist/qipad.star-2.1.0-nemesis.zip`; the jar's dex has
    `qipad/star/StarDaemon` and `no star-choice check`.
  Run `test.sh <sdk>`. Expected: these `FAIL`.
- [ ] **Step 2: Implement** the four package files (script adapted from the HMG-API mod's `svc/stard.sh`: same build
  check, boot and service waits, `BOOTCLASSPATH` fallback, `MODE=live` unless `$HERE/dry-run` exists) and the build
  script (compile as `build-hmgapi-mod.sh` does; write `NEMESIS.data`; zip with `make_zip.py`).
- [ ] **Step 3:** Run `test.sh <sdk>`. Expected: all `ok`.
- [ ] **Step 4: Commit** `NEMESIS package qipad.star 2.1.0 (descriptor 1.2): every short press, star on Phone Projection`.

### Task 3: Docs and stick

**Files:**
- Modify: `README.md` (a "NEMESIS without HMG-API" section: star on Phone Projection, every short press, no timer,
  install from the stick, and "For a real Qi pad on/off entry in the star list, use the HMG-API mod"), `CHANGELOG.md`,
  `docs/design.md` (section 11 notes the 2.1.0 NEMESIS package), `docs/maintaining.md` (build and release of the
  NEMESIS package), `docs/research.md` (2.1.0 NEMESIS package, off the car), `install-sticks/README.txt`
- Create: `install-sticks/nemesis-qipad-star-2.1.0/` (from the build; `git add -f` the zip)

- [ ] **Step 1:** Write the docs; copy the stick folder.
- [ ] **Step 2:** Run `test.sh <sdk>`. Expected: all `ok` (privacy check included).
- [ ] **Step 3: Commit** `docs and stick: NEMESIS package 2.1.0`. Push, the release `nemesis-v2.1.0` (not latest)
  and a car test wait for the maintainer.
