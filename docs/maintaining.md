# Maintaining this project

What it takes to build, check, release and carry on with the mod. How the mod works is in [design.md](design.md); every test on a car is in [research.md](research.md).

## What you need

- A Gen5W head unit with [NEMESIS](https://github.com/xwtk/hmg_nemesis) and [HMG-API](https://github.com/Open-HMG/HMG-API), ideally a US Kia EV6 on software `CVEV.USA.0000.V015.012.260507`. Another build needs the work under "Another software build" below.
- To build:
  - A JDK (`javac`, `java`) and Python 3.
  - HMG-API's mod SDK: `hmgapi-mod-sdk-<version>.zip`, attached to each HMG-API release. Unpack it; the build takes the folder as its first argument and uses only `lib/hmgapi-engine.jar`.
  - The Android `dx` tool as a jar at `tools/make-hmgapi-mod/dalvik-dx.jar` (not committed): `com.jakewharton.android.repackaged:dalvik-dx` version 9.0.0_r3 from Maven Central, SHA-1 `df4b3258ddb4c7d531143405505a9396949bbb51`.
  - The author key (next section).

The build scripts are POSIX sh. They run on Linux and, on Windows, under Git Bash.

## The author key

HMG-API identifies a mod's author by the key its package is signed with. The mod's UUID, `e3264f78-8e52-846d-8ed6-28e59cd5f68a`, comes from that key, and a head unit takes an update only if it is signed with the key the installed version was signed with.

- The key is not in this repository and must never be. The build refuses a key that sits inside the repository.
- Whoever releases the mod needs the key. Without it, a new key gives the mod a new UUID, and everyone who has the mod installed has to remove it before installing the new one.
- A new key is made with the SDK: `java -cp <sdk dir>/lib/hmgapi-engine.jar hmgapi.engine.Signing keygen <key file>`.

## Build and check

```bash
sh tools/make-hmgapi-mod/test.sh <sdk dir>
tools/make-hmgapi-mod/build-hmgapi-mod.sh <sdk dir> <key file>
```

`test.sh` checks the listener's decision about the star choice, the timer rules (`PadTimerTest`), `mod.json`, `settings.json`, the service script, the README, and a full build with a throwaway key. As part of that it runs HMG-API's own engine from the SDK on the build machine, to see that it reads the finished stick as an installable mod and refuses it for another software build. Without `<sdk dir>` it runs everything that needs no build.

The build writes a ready-to-copy stick folder to `dist/hmgapi-qipad-star-<version>/`: the package at `HMGAPI/updates/qipad-star-<version>.zip` and a `README.txt` with the steps for the car. Its last two output lines are the mod's UUID and the stick folder.

## Releasing a version

1. Set the version in `hmgapi-mod/qipad-star/mod.json` and in `VERSION` at the top of `tools/make-hmgapi-mod/test.sh`.
2. Run `test.sh` with the SDK, then the build with the author key.
3. Replace the folder in `install-sticks/` with the new stick folder. Zips are ignored by git, so add the package with `git add -f`.
4. Update the version in the README and the test table in design.md, and add what was tested on the car to research.md.
5. Commit, then publish a GitHub release tagged `v<version>` with `qipad-star-<version>.zip` attached and its SHA-256 in the notes. The tag is the version in `mod.json` with a `v` in front, as in HMG-API's own mod repositories.

On the car, an update is installed like the first version (HMG-API app > Check USB updates > Update). Restart the head unit afterwards, so that the service runs the new version.

## The NEMESIS package

Since 3.0.0 the package carries a LivePatch fingerprint pack, made from the car's stock ButtonSettings app at build time. The stock app never goes into this repository (it is the car maker's code); the build reads it from four environment variables, described at the top of the build script:

- `STOCK_SMALI`: the stock `ButtonSettings_smali` folder, from `porter deodex <ButtonSettings.odex> <out> <framework dir>` run on the unit's files (`/system/app/ButtonSettings.odex` and `.apk`, `/system/framework`, copied off the unit with a read-only NEMESIS run script).
- `STOCK_APK_DIR`: a folder with that `ButtonSettings.apk` and `ButtonSettings.odex`.
- `PORTER_CP`: the class path of NEMESIS's porter (`NEMESIS Source/porter`, compiled with `javac --release 8`) and its jars: smali, baksmali, dexlib2 and util 2.5.2, antlr-runtime 3.5.2, stringtemplate 3.2.1, guava 27.1-android, failureaccess 1.0.1. On Windows the separator is `;`, and porter runs natively with a JDK (no WSL needed).
- `FRAMEWORK_DIR` (optional for the build, needed by `test.sh`): the unit's `/system/framework`. With it the build ports the pack onto the stock odex with `porter device`, as NEMESIS does on the unit, and stops on a conflict.

The build runs porter with `-Dline.separator=\n`: porter hashes smali text with `\n` line ends, and Java on Windows would otherwise write `\r\n`, which fails porter's own round-trip check (and would give hashes the unit does not make). Both porter issues this package works around, the line ends and `initList`'s `0x7fffffff` read as a resource id (written in decimal by `apply_patch.py`), are fixed in porter for NEMESIS 1.17.3 (hmg_nemesis 95972a1). With a porter from that commit or later, `-Dline.separator` is no longer needed (it does no harm). Keep the decimal constant as long as the package supports NEMESIS 1.17.2: the port runs on the unit with that unit's porter. `apply_patch.py` makes the three edits by anchors and stops if any anchor is missing or appears twice, so a different software build fails loudly instead of being patched in the wrong place. Unless all four variables are set, `test.sh <sdk dir>` skips the NEMESIS build checks and says so.

`sh tools/make-nemesis-package/build-nemesis-package.sh` (the variables above, a JDK, Python 3 and `dalvik-dx.jar`; no key, NEMESIS packages are not signed) writes `dist/qipad.star-<version>-nemesis.zip` and a stick folder `dist/nemesis-qipad-star-<version>/`. `test.sh <sdk dir>` builds and checks it too. To release it: set `VERSION` in the build script and `NEM_VERSION` in `test.sh`, replace the stick folder in `install-sticks/`, and publish a GitHub release tagged `nemesis-v<version>` with the zip attached, **not marked latest**, so that the README's "latest release" links keep pointing at the HMG-API mod.

## Another software build

After a head unit software update, or on another car, the mod does nothing: HMG-API refuses it for the build, and the service script checks the build itself. Before either check is widened:

1. Read the pad's transaction numbers from that build's own framework files (research.md, sections 2 to 4; `tools/capture-stick/`, `tools/aidl-codes/`).
2. Confirm them on the car: the getter first, then one write, parked (`tools/read-stick/`, `tools/write-stick/`).
3. Measure the steering wheel star's key code and input device (research.md, "Star capture"; `tools/star-capture/`).
4. Check in HMG-API's source that the wheel star's choice is still kept in `persist.sys.key.swrccustom` and that a mod's choice is still named `hmgapi.star.<mod id>.<choice id>`.
5. Then change `BUILD` in `hmgapi-mod/qipad-star/svc/stard.sh` and `system.product` in `mod.json` together. `test.sh` fails if they differ.

## Working rules

1. Test parked. Treat every write to a vehicle service as live vehicle control.
2. Getter first, then one write, then confirm on the screen.
3. Numbers come from the car's own framework files, never from another car or from memory.
4. No CAN frames of our own. Call the service the car's own settings screen calls.
5. No firmware files, raw head unit logs or keys in the repository. The head unit log contains the car's GPS position.
6. Every on-car test gets a dated entry in research.md: what was sent, what came back, what the screen showed.
7. Code from projects without a license is not copied. Launchpad (gen5w-preconditioning) has none; the listener here was written from the public Linux input-event format.

## If the pad does not switch

The listener logs every decision. In the car: HMG-API app > Mods > Qi Pad Star Button, Log section, under "service stard". The lines say whether it is waiting for the old NEMESIS package to be uninstalled, refusing the software build, or what it read as the star's saved choice on each press.

## Open items

- Not yet recorded on the car: the first press after the car has been off overnight, after the head unit sleeps and wakes, and a long press with the choice selected.
- HMG-API's community catalogue (`catalog/` in its repository): not planned (decided 2026-11-16). A listing would also mark the author key as trusted, so installing would no longer warn about an unknown author.
- HMG-API 2.0 drops NEMESIS (Open-HMG/HMG-API#468). The mod should not need changes (research.md, section 6, last entries); re-test on the car when 2.0 ships.
- An on-screen confirmation when the pad switches. HMG-API's client library has the car's own pop-up (`HmgApi.toast`).
- A picture of its own for the star choice is not possible with HMG-API as it is (design.md, section 9).

## Upstream projects

- HMG-API: https://github.com/Open-HMG/HMG-API (`docs/mod-reference.md` is the mod reference; `core/runtime/java/hmgapi/hook/StarKey.java` shows how star choices work)
- NEMESIS: https://github.com/xwtk/hmg_nemesis
- hkmc-coldstart-heat: https://github.com/eclipseempire/hkmc-coldstart-heat (`EXTENDING.md` is the discovery recipe used for the pad command)
- gen5w-preconditioning: https://github.com/paytondevs/gen5w-preconditioning (the port kit used to measure buttons)
