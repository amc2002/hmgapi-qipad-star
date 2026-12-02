# NEMESIS package timer: design (draft, 2026-12-02)

## Intent
The NEMESIS package `qipad.star` (2.1.0) switches the pad on every short press of the wheel star but has no timer,
because NEMESIS has no per-package settings page. The driver wants the same timer the HMG-API mod has (switch the
pad off a set number of minutes after a star press switched it on) for NEMESIS units too, set from a small settings
screen.

## Goals
- A settings screen, shipped inside the NEMESIS package as an app (`[app.0]`, `kind=apk`), opened from NEMESIS
  Manager > My Packages > Qi Pad Star Button > Launch (`05-Packages.md` section 3, `03-Debugging-Execution-Interface.md`
  section 3).
- The same two settings as the HMG-API mod: "Turn the pad off after a while" (toggle, off by default) and
  "Minutes (1-60)" (number, 30 by default). Decided 2026-12-02: minutes run 1-60, because "off" is the toggle, not 0.
  A typed 0 or negative counts as 1, over 60 counts as 60, an empty field means 30 (designer's call for the edges).
  The HMG-API mod changes the same way (its 2.1.0 says "Minutes (0-60)" with 0 = no timer) in its next release.
- The NEMESIS package's listener runs the same timer as the mod (start on a star "on" press, cancel on "off",
  getter first at the end, the 2-minute late guard, the same log lines).
- Version 2.2.0 of the NEMESIS package. The HMG-API mod is unchanged.

## Non-goals
- No tile in the car's own all-apps menu (that is what HMG-API adds; a NEMESIS-only unit opens the screen from
  NEMESIS Manager).
- No other settings, no pad state or controls on the screen, no countdown display.

## Anti-goals
- A settings app that needs root, special permissions, or anything under `/system`.
- Changing how the HMG-API mod reads its settings or behaves.

## Constraints
- Head unit: Android 4.4.2, API 19, 1920x720, 32-bit ARM. Build tools as Plex Player's Android project (Gradle 8.9,
  AGP 8.7.3, compileSdk 35, minSdk/targetSdk 19, JDK 17). Plain Android SDK widgets, no AndroidX.
- Signing: this head unit's `pm` rejects signers outside the OEM allowlist while Android is up; NEMESIS works around
  that for package installs by setting `sys.boot_completed` to 0 for the `pm install` call (`05-Packages.md` section
  3). The app can be signed with this project's own key (kept outside the repository, like the author key).
- The listener runs as root, so it can read the app's private file. The app runs as its own Android user and cannot
  write to `/data/nemesis/apps/qipad.star/`.
- The project's privacy check in `test.sh` and the public repository rules apply.

## Approaches
1. **A settings app in the package; the app saves the settings JSON in its own files folder; the listener (root)
   reads that file (chosen).** One settings format for both packages (`{"timer": true, "timer_minutes": 45}`, what
   `PadTimer.minutes` already reads), so the timer code stays as it is.
2. A USB run-script stick that writes the minutes to a file: no app, but a stick for every change. Not chosen
   (decided 2026-12-02: "1)").
3. A fixed timer length built into the package: one length won't suit everyone. Rejected.

## Design
- **App:** package name `qipad.star.settings`, one activity, dark screen in the car's style, large touch targets:
  a switch "Turn the pad off after a while", a number field "Minutes (1-60)", a short line saying the timer starts
  only when a star press switches the pad on, and a Save button. Saved to `files/settings.json` in the app's own data
  folder (`/data/data/qipad.star.settings/files/settings.json`), written atomically (temporary file, then rename).
  Opens showing the saved values (defaults when none).
- **Listener:** with no star choice (the NEMESIS package, argument `-`), the timer's settings come from that file
  instead of `hmgapid setting-get`; a missing file means the timer is off; an unreadable file is logged as
  "settings not read". `timerAllowed` no longer depends on the star choice. With a star choice (the HMG-API mod),
  nothing changes.
- **Package:** `NEMESIS.data` gains `[app.0]` `kind=apk`, `path=app/QiPadSettings.apk`,
  `package=qipad.star.settings`, `component=qipad.star.settings/.SettingsActivity`; package-version 2.2.0. Uninstall
  removes the app (`pm uninstall`, by NEMESIS).
- **Docs and tests:** README, package README, stick README, design, research, changelog; `test.sh` checks the
  descriptor's app section and the APK (package name, minSdk/targetSdk 19, signature); unit tests for the settings
  file read on the listener side.

## Decided after the builder check (designer's calls, 2026-12-02)
- **Settings survive package updates.** NEMESIS removes the old version (including `pm uninstall`) before installing
  the new one (`05-Packages.md` section 6, step 9), which would delete the app's data. `preuninstall` (root) copies
  `files/settings.json` to `/data/nemesis/backup/qipad.star/settings.json`; `postinstall` restores it into the new
  app's files folder with the app's owner and mode, then deletes the backup only on a real uninstall (as Launchpad 2.0
  keeps its settings across updates in `/data/nemesis/backup/`). If no backup exists, the timer starts off.
- **Third-party-signed APKs install through NEMESIS on this car:** Launchpad 2.0 (Precondition) is installed this way,
  `pm install` of an APK signed with its own key (its README); the test car ran it.
- **The root listener reading the app's private file:** an HMG-API root service already copies files out of an app's
  private folder on this car (Plex Player's export service). Not yet shown for a NEMESIS service. If it fails, the
  listener logs "settings not read" and starts no timer; the first car test shows which, and a fallback location is
  a follow-up.
- **Signing:** a new APK key for this project, kept outside the repository, certificate subject `CN=Qi Pad Star
  Button`. `build-nemesis-package.sh` gains a required keystore argument and needs the Android SDK and Gradle;
  `test.sh` builds with a throwaway keystore and runs the APK checks only in its build mode (with the SDK argument).
- **Car test:** on the test car, with the HMG-API mod present and stepping aside, as for 2.1.0.

## Left to the builder
- Layout details, wording of the help line, log wording.
- How the app project is laid out in the repository and how its build plugs into `build-nemesis-package.sh`.
- Whether the settings file is world-readable or read by root only (root reads it either way).
- Car test (by the driver): open the screen from NEMESIS Manager, set 1 minute, switch the pad on with the star,
  check that it goes off; change settings without a restart; uninstall removes the app.
