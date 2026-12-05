# EV6 wireless charging pad on the steering wheel star button

A head unit mod for the Kia EV6 that lets the steering wheel star button switch the wireless phone charging pad on and off. One press, no menu.

It is an [HMG-API](https://github.com/Open-HMG/HMG-API) mod, `qipad-star`. For head units with NEMESIS and no HMG-API there is also a NEMESIS package, `qipad.star`; its 3.0.0, a pre-release not tested on a car, adds the same "Qi pad on/off" star entry through NEMESIS's LivePatch (see "NEMESIS without HMG-API" below).

**Current version: 2.1.0** ([download](https://github.com/amc2002/hmgapi-qipad-star/releases/latest)). It adds an optional timer: the pad switches itself off a set number of minutes after a star press switched it on (see "Timer" below). Installed on the test car (HMG-API 1.1.0) on 2026-12-02 and reported working. Version history: [CHANGELOG.md](CHANGELOG.md). 2.0.0 was tested on a 2023 Kia EV6 GT-Line AWD (US) with HMG-API 1.1.0-beta.1: a short press of the steering wheel star switches the pad, and only while the star is set to "Qi pad on/off" in the car's Setup > Button menu.

How it works: [docs/design.md](docs/design.md). Every test on the car: [docs/research.md](docs/research.md). Building and releasing: [docs/maintaining.md](docs/maintaining.md).

## Why

With wireless Android Auto the phone sits on the charging pad for the whole drive, and the pad charges it the whole time. The phone gets hot enough that Android Auto turns off 3D buildings and says the phone needs to cool down. With the pad switched off in the car's menu the phone is fine. The car only offers that switch several taps deep in its vehicle settings, so the pad is in practice always on or always off. The goal is to leave it off and turn it on with the star button when the phone is low.

A toggle, with one option: a timer that switches the pad off a set number of minutes after a star press switched it on (2.1.0). Nothing else is automatic.

## Car and software

- 2023 Kia EV6 GT-Line AWD, US market
- Head unit software `CV_E.USA.S5W_M.V015.012.260507` (`ro.build.product` = `CVEV.USA.0000.V015.012.260507`), Gen5W, Android 4.4
- [NEMESIS](https://github.com/xwtk/hmg_nemesis) installed on the head unit (HMG-API 1.x runs on top of it; HMG-API 2.0 is planned without NEMESIS, [Open-HMG/HMG-API#468](https://github.com/Open-HMG/HMG-API/issues/468))
- [HMG-API](https://github.com/Open-HMG/HMG-API) installed on the head unit (tested with 1.1.0-beta.1, 1.1.0-rc.2 and 1.1.0; on the test car since 2026-12-02: HMG-API 1.1.0 with NEMESIS 1.17.1)

The method numbers in this project were read from this build's own framework files. Another build must be checked again before anything is sent to the car.

## What is known

The pad switch in the car's menu is one call on the head unit's user-settings service, `com.hkmc.micom.usm`:

| Purpose | Method | Transaction code |
|---|---|---|
| Set the front pad | `setConvenience_WirelessChargingSystemFront(int)` | 130 |
| Read the front pad | `getConvenience_WirelessChargingSystemFront()` | 465 |

The value is 1 for off and 2 for on, confirmed by reading the getter from a root shell while the screen showed off, and by one write of 2 from a root shell that flipped the toggle on the screen to ON. The settings app, the framework and the service all carry that method by name, and the head unit log shows the car's micom frame leaving within 10 ms of the call. Details, evidence and the validation of the numbers are in [docs/research.md](docs/research.md).

## How it works

The mod has two parts, installed together:

1. **A choice in the car's star button list.** Through HMG-API's `provides.star_key` the mod adds "Qi pad on/off" to the car's own lists in Setup > Button. The choice itself does nothing: on a press HMG-API sends a broadcast that nothing receives. It gives the star a setting of its own. HMG-API shows the choice in the steering wheel star's list and in the head unit star's list; the listener only acts on the steering wheel star, so for the head unit star the choice does nothing.
2. **A listener.** HMG-API runs it as a root service of the mod. It watches the head unit's raw button input. On a short press of the steering wheel star (key code 43 on the main input device) it reads the car's saved star choice (the system property `persist.sys.key.swrccustom`). Only if that is this mod's choice (`hmgapi.star.qipad-star.toggle`) does it read the pad state with the getter and write the other value with the setter. With any other star setting the pad is left alone and the star does what that setting says. A long press is left to the car, and the dash star is ignored.

Full design: [docs/design.md](docs/design.md).

History: up to version 1.0 this was a NEMESIS package of its own, `qipad.star`, that did not use HMG-API. It switched the pad on every short press, whatever the star was set to, and the star had to be set to Phone Projection so that the car's own action stayed out of the way. HMG-API was two days old when that route was chosen (2026-11-02). Since version 2.0.0 (2026-11-13) the main package is the HMG-API mod; since 2026-12-02 a NEMESIS package is built again for units without HMG-API.

## Install and set up

HMG-API has to be on the head unit already: see [Installing HMG-API](https://github.com/Open-HMG/HMG-API/wiki/Installing-HMG-API).

1. Download `qipad-star-2.1.0.zip` from the [latest release](https://github.com/amc2002/hmgapi-qipad-star/releases/latest) and put it in a folder `HMGAPI/updates/` at the top of a USB stick. Do not unzip it. (The same file is in `install-sticks/hmgapi-qipad-star-2.1.0/`, already inside an `HMGAPI` folder, with a `README.txt` of the steps.)
2. In the car: HMG-API app > Check USB updates > **Install** (or **Update**, if an older version of the mod is installed). On a first install HMG-API asks to confirm the author key, which should be `e3264f78-8e52-846d-8ed6-28e59cd5f68a`.
3. Go back, press Apply if it asks, take the stick out, and press Restart unit.
4. **Set the steering wheel star to Qi pad on/off:** Setup > Button > steering wheel star > **Qi pad on/off**.
5. Short-press the wheel star: the pad switches. With any other star setting the pad is left alone.

### Timer (2.1.0, optional)

In the HMG-API app, open the Mods tab and pick Qi Pad Star Button: its settings are on its page.

- **Turn the pad off after a while** (off at first): switch it on to use the timer.
- **Minutes (0-60)** (30 at first): how long the pad stays on. 0 means no timer; more than 60 counts as 60; an empty field means 30. A typed number is saved when the field loses focus, so tap outside it afterwards.

Only a star press that switches the pad **on** starts the timer. A star press that switches it off cancels it, and switching it on again starts a new one. Switching the pad on any other way (the car's own setup screen, at start-up) starts no timer. When the time is up the mod reads the pad first and switches it off only if it is still on. If the head unit was asleep or the car was off when the time ran out, the mod leaves the pad alone. The mod does not watch the pad between presses: if you switch it off and on again from the car's own setup screen while a timer runs, the timer from the last star press still switches it off at its time. Each step shows in the mod's log, including "settings not read" if the HMG-API service could not be asked.

### Driver's door

Opening the driver's door stops charging: the pad's light goes out, and it comes back when the door is closed. Kia's EV6 Features and Functions Guide says so ("If driver door is opened, charging will be disabled"). This is the car pausing the charge, not the mod: the Wireless Charging setting stays on. Tested on the test car on 2026-12-02:

- With the door open, the listener still reads the pad as on, and a star press switches it off as usual.
- A timer that runs out while the door is open still switches the pad off, so charging does not come back when the door is closed. If the timer has not run out, charging comes back when the door is closed.
- It is not the NFC Digital Key: the test car has no Digital Key and pauses the same way. The guide ties charging to the Smart Key fob being detected inside with the doors closed ("the Smart Key Fob must be detected inside the vehicle"), and the pause is decided outside the head unit, so the mod cannot keep the pad charging with the door open.

If the NEMESIS package `qipad.star` (the retired 1.0, or the 2.1.0 below) is on the head unit, uninstall it before step 1: NEMESIS Manager > Packages > Qi Pad Star Button > Uninstall (the entry with the id `qipad.star`). As long as its listener is there, the mod's listener waits and does nothing.

If the pad does not switch: HMG-API app > Mods > Qi Pad Star Button, and scroll to Log. The listener's last lines are under "service stard" and say what it is doing.

The `README.txt` in the stick folder has the same steps in full.

To remove it: first set the wheel star to another choice. Then, in the HMG-API app, press the mod's Remove button, confirm, apply, and restart the head unit. If the star is still on "Qi pad on/off" when the mod is removed, HMG-API sets it to None at the next restart, and with None every press opens the car's button setup screen.

NEMESIS Manager lists the mod as well, with the id `hmgapi.qipad-star`: HMG-API puts every mod it installs there. It is one mod, shown in two places.

### NEMESIS without HMG-API (package `qipad.star`)

For head units that run NEMESIS and not HMG-API there is a NEMESIS package, `qipad.star`, built from the same listener. It has no timer yet: a timer to match the HMG-API mod's is in the planning stage for a later version.

**3.0.0 (pre-release, not tested on a car): a real "Qi pad on/off" entry.** A NEMESIS LivePatch adds "Qi pad on/off" to the end of the steering wheel star's list (Setup > Button), as the HMG-API mod does. With it selected, a short press of the steering wheel star switches the pad; with any other choice the pad is left alone. 3.0.0 has been built and checked on a computer only: porter, NEMESIS's own dex engine, ports the patch onto the stock `ButtonSettings.odex` of the test car's software with no conflict. It has not run on a car yet; a tester's report decides whether it becomes the main release. The stick folder's `README.txt` lists the checks to make on the car.

- It needs NEMESIS 1.17.2 or newer: the patch is a fingerprint pack (descriptor `version=1.3`), which holds hashes of the car's code and our own changes, and none of the car's code.
- Nothing under `/system` is written: NEMESIS builds the patched app on `/data`, mounts it over the stock file, and takes it away on uninstall. NEMESIS asks for a restart after installing or uninstalling.
- The entry's text is English only, and while it is selected the panel next to the list shows None's header and picture (a dex patch cannot add the app's own text or pictures).
- NEMESIS refuses to install it while HMG-API is installed (`depends="!hmgapi"`): HMG-API changes the same star list. On a unit with HMG-API, use the HMG-API mod.
- Coming from 2.1.0: select "Qi pad on/off" instead of Phone Projection after the update. 3.0.0 needs NEMESIS 1.17.2 or newer; 2.1.0 also accepted 1.17 and 1.17.1.
- Open questions for the first car test: whether the choice survives a restart and a driver profile switch (the app's profile sync, `userKeyUpload`, stores a choice it does not know as None's mode, 0x10), and whether the car's own key handling (`ModeManager.setKey(5, ...)`, whose result the app ignores) accepts the new choice. On HMG-API the same choice is saved the same way, but HMG-API also hooks the key handling.
- Before uninstalling, set the steering wheel star to another choice. Remove it: NEMESIS Manager > Packages > Qi Pad Star Button (`qipad.star`) > Uninstall.

**2.1.0 (tested): star on Phone Projection.** It has no entry of its own in the star list: set the steering wheel star to **Phone Projection** (Setup > Button), and every short press of the steering wheel star switches the pad.

- Download `qipad.star-2.1.0-nemesis.zip` from the [NEMESIS package release](https://github.com/amc2002/hmgapi-qipad-star/releases/tag/nemesis-v2.1.0), or use the stick folder `install-sticks/nemesis-qipad-star-2.1.0/` (its `NEMESIS.data` and `packages` folder go at the top of a USB stick; NEMESIS asks to install it). Its `README.txt` has the steps.
- Its descriptor is `version=1.2` (NEMESIS with LivePatch, 1.17 or newer; an older NEMESIS may refuse it, not tested). It writes nothing under `/system` and uses no LivePatch sections.
- NEMESIS refuses to install it while the HMG-API mod is installed: HMG-API lists the mod in NEMESIS as `hmgapi.qipad-star`, and the mod's `nemesis_conflicts` (`qipad.star`) goes into that listing's `depends=` as `!qipad.star`. Turning the mod off is not enough; remove it in HMG-API first. The other way round, HMG-API itself installs the mod even while this package is there, and the mod's listener then waits until the package is uninstalled.
- With Android Auto running, the first press after it connects may briefly switch the audio to Bluetooth Audio and straight back: that is the car's own Phone Projection action, seen on the test car with the 1.0 package.
- After uninstalling it, set the steering wheel star back to the choice you want (Qi pad on/off, if you use the HMG-API mod).

Up to version 1.0 this project was only this NEMESIS package; [docs/design.md](docs/design.md), section 11, tells that story. 2.1.0 replaced 1.0 in place, and 3.0.0 replaces 2.1.0 (same id).

## What is in this repository

| Folder | Contents |
|---|---|
| `docs/` | The design, the research record with every test on the car, and the notes for maintainers |
| `hmgapi-mod/qipad-star/` | The mod: `mod.json`, `settings.json` and the service script `svc/stard.sh` |
| `nemesis-package/` | The NEMESIS package `qipad.star`: its service script, install hooks and README |
| `src/` | The listener (`StarDaemon.java`), built into the mod as `lib/stard.jar` |
| `test/` | The listener's checks (`StarDaemonTest.java`, `PadTimerTest.java`) and the patch script's (`livepatch/test_apply_patch.py`) |
| `install-sticks/` | Built install sticks, ready to copy to a USB stick |
| `tools/make-hmgapi-mod/` | The build script that compiles the listener and signs and packs the mod with HMG-API's mod SDK, and the checks for both packages (`test.sh`) |
| `tools/make-nemesis-package/` | The build script for the NEMESIS package, and in `livepatch/` the star-list patch: our two methods (`qipad_methods.smali`) and the script that adds them to a stock tree (`apply_patch.py`). The stock app is not in this repository; the build reads it from the car's files (see the top of the build script) |
| `tools/capture-stick/` | Read-only USB kit that records the head unit log while the setting is flipped on the screen, and copies the framework files needed to look up the method numbers |
| `tools/read-stick/` | Read-only USB kit that asks the service for the current pad value |
| `tools/write-stick/` | USB kit that makes exactly one write (the other value), reads it back, and saves a short log |
| `tools/aidl-codes/` | Small Python reader that prints transaction codes from a head unit's own framework file |
| `tools/star-capture/` | Steps for recording the star buttons with Launchpad's port kit (the kit itself is downloaded from its releases) |
| `tools/getevent-stick/` | Read-only USB kit that tested whether `getevent` passes presses through without delay (it does not) |

The kits in `tools/` (capture, read, write, getevent) are NEMESIS run scripts: two files at the root of a FAT32 or exFAT stick, approved on screen, run as root. Apart from the write kit's single service call they only write to the stick. Each folder has its own README with the in-car steps.

## Rules this project follows

- Nothing here sends its own messages on the car's network. The toggle calls the same head unit service the car's own settings screen calls.
- No firmware files, raw head unit logs or signing keys are ever committed. The head unit log contains the car's GPS position. The findings go in the repository, the files do not.
- Every number is derived from the car's own files and checked against numbers other projects have published for the same build.
- Getter first, then one write, parked, then confirm on the screen. Never guess a transaction number against a live service.

## Credits

- [HMG-API](https://github.com/Open-HMG/HMG-API) (Open-HMG, started by VysseCodes): the mod runs on it. It adds the star-list choice, runs the listener as the mod's service, and its mod SDK signs the package. Its documentation of the car's star-button menu informed the research.
- [NEMESIS](https://github.com/xwtk/hmg_nemesis) by xwtk: the root channel and the USB run-script mechanism.
- [hkmc-coldstart-heat](https://github.com/eclipseempire/hkmc-coldstart-heat) by eclipseempire: the discovery recipe and the capture template this project's capture stick is adapted from, and the published USM codes used to validate the parser.
- [gen5w-preconditioning](https://github.com/paytondevs/gen5w-preconditioning) by paytondevs (Launchpad / Precondition): the USB kit layout the sticks here follow, the port kit used to measure the star button, and the idea of a root service reading button input. No code is copied; this project's listener is written from scratch.

## License

AGPL-3.0. See [LICENSE](LICENSE).

This is an unofficial project with no connection to Hyundai, Kia, Genesis or HKMC. You are responsible for anything you send to your car.
