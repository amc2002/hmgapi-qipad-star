# NEMESIS package: design (approved 2026-12-02)

## Intent
NEMESIS's developer asked (Discord, 2026-12-02) for a "LivePatch compatible" version of Qi Pad Star Button for NEMESIS,
for head units that run NEMESIS without HMG-API. The chosen form is the simple one: the wheel star stays on the car's
**Phone Projection** setting and every short press switches the pad. A real "Qi pad on/off" entry in the star list
remains the HMG-API mod's job, and the docs say so.

## Goals
- A NEMESIS package, id `qipad.star`, package version 2.1.0, descriptor `version=1.2`, that runs the project's current
  listener as a root service and switches the pad on every short press of the steering wheel star.
- Built from this repository's own source (one listener, two packages).
- Docs: README section for NEMESIS users with the note "for a real Qi pad on/off entry in the star list, use the
  HMG-API mod"; changelog; design history updated; a GitHub release for the NEMESIS zip that is not marked latest.

## Non-goals
- No star-list entry under NEMESIS (that would mean a LivePatch dex patch of the car's button settings app).
- No timer: NEMESIS has no settings page to set it from.
- No NEMESIS Package Store submission by this project (it needs the maintainer's own xwtk account).

## Anti-goals
- Writing anything under `/system` (the package uses no LivePatch sections and its hooks never remount).
- Changing the HMG-API mod's behavior or its released package.

## Constraints
- NEMESIS descriptor rules (`05-Packages.md`, `09-LivePatch.md` in xwtk/hmg_nemesis): `1.2` and newer mark a package
  written for the LivePatch era (hooks must not write `/system`); a NEMESIS that does not read `1.2` refuses the package
  (LivePatch arrived in NEMESIS 1.17). The store guide still shows `1.1`.
- Same build check as the mod: software `CVEV.USA.0000.V015.012.260507` (`os=` in `NEMESIS.data`, and the service script).
- The HMG-API mod's listener waits while `/data/nemesis/apps/qipad.star/lib/stard.jar` exists, so the two never switch
  the pad together; installing the NEMESIS package on a unit with the mod hands the star to the NEMESIS package until it
  is uninstalled.
- The repository's privacy check in `test.sh` applies to every tracked file.

## Approaches
1. **Build the NEMESIS package from this repository's current listener (chosen).** One codebase; the listener's
   star-choice check is skipped when no choice is given.
2. Revive the retired 1.0 package from the private archive: two diverging listeners, and the archive must stay private.
   Rejected.
3. A separate repository: duplicated code. Rejected.

## Design
- The listener's sixth argument (the star choice) may be empty: then every short press goes on to the toggle, and the
  timer is never started (no settings source under NEMESIS). The HMG-API mod keeps passing its choice, unchanged.
- `nemesis-package/` holds the service script (`svc/stard.sh`: build check, wait for boot and for `com.hkmc.micom.usm`,
  start the listener with an empty star choice, from `/data/nemesis/apps/qipad.star/`), the install hooks (drop the
  dalvik cache entry for the jar on install and uninstall, as 1.0 did), and a README.txt.
- A build script writes `NEMESIS.data` (`version=1.2`, `id=qipad.star`, `type=service`, `package-version=2.1.0`,
  `os=` the build, `[service.0]` stard as root, restart) and the zip `qipad.star-2.1.0-nemesis.zip`, plus a USB stick
  folder (the 1.16+ `NEMESIS.data` install pointer).
- `test.sh` gains checks for the NEMESIS package: descriptor fields, the service script's build check and empty star
  choice, the zip's contents, the listener's behavior with an empty choice.
- Release: tag `nemesis-v2.1.0`, not marked latest; README links it directly.

## Left to the builder
- Exact file layout inside `nemesis-package/`, log wording, README.txt text.
- Whether the build script lives beside the HMG-API build (`tools/make-nemesis-package/`).
- Test on the car (by the driver): install the NEMESIS package with the HMG-API mod still installed, star on Phone
  Projection, short press switches the pad; uninstall; HMG-API mod works again.
