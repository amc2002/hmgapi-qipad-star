# Changelog

Qi Pad Star Button. Test details for every version are in [docs/research.md](docs/research.md); the design and the
history of the NEMESIS package are in [docs/design.md](docs/design.md).

## NEMESIS package `qipad.star` 3.0.0 (pre-release, not tested on a car)
- A real "Qi pad on/off" entry at the end of the steering wheel star's list (Setup > Button), as in the HMG-API mod,
  at the request of NEMESIS's developer. A NEMESIS LivePatch (`[patch.1]`, dex engine) adds two methods and two calls
  to the car's ButtonSettings app (`CustomButtonSettingSWRC`): an item with the action `qipad.star.toggle` in
  `onCreate`, and its row in `initList`. Our code is in `tools/make-nemesis-package/livepatch/`.
- The pack is a fingerprint pack (`porter pack --fp`, descriptor `version=1.3`, NEMESIS 1.17.2 or newer): hashes of
  the car's code and our changes, none of the car's code.
- The listener is started with the star choice `qipad.star.toggle`: a short press switches the pad only while
  "Qi pad on/off" is selected. No timer (it reads HMG-API's settings); the listener now runs the timer only for
  HMG-API's own choices (`hmgapi.`), so the HMG-API mod is unchanged.
- `depends="!hmgapi"`: NEMESIS refuses it while HMG-API is installed (HMG-API changes the same star list).
- Checked on a computer only: porter ports the pack onto the test car's stock `ButtonSettings.odex` with no conflict.
  Two build notes: porter needs `-Dline.separator=\n` on Windows (its smali text and hashes use `\n`), and
  `initList`'s `0x7fffffff` is written in decimal, because porter reads every `0x7f` + 6 hex digits in a ported
  method as a resource id. Both were reported to NEMESIS's developer and fixed in porter for NEMESIS 1.17.3
  (hmg_nemesis 95972a1). The decimal constant stays while this package supports NEMESIS 1.17.2, because the port
  runs on the unit with that unit's porter.
- 2.1.0 users: select "Qi pad on/off" instead of Phone Projection after the update.

## NEMESIS package `qipad.star` 2.1.0 (2026-12-02)
- For NEMESIS with LivePatch (1.17 or newer; an older NEMESIS may refuse descriptor 1.2, not tested) without HMG-API, at the request of NEMESIS's developer. The same listener, run with no
  star choice: with the steering wheel star on Phone Projection, every short press switches the pad. No star-list
  entry and no timer (the HMG-API mod has both).
- Descriptor `version=1.2`; nothing written under `/system`; no LivePatch sections. Same id as the retired 1.0, which
  it replaces in place.
- The listener: an empty star choice, or `-` (what the package passes), means every short press counts and no timer
  starts. The HMG-API mod is unchanged.
- NEMESIS refuses to install it while the HMG-API mod is installed (HMG-API lists the mod in NEMESIS with
  `depends=...,!qipad.star`, from the mod's `nemesis_conflicts`; seen on the test car, 2026-12-02): remove the mod
  first. Installing it also stops a running listener, as a backstop.

## 2.1.0 (2026-12-02)
- **Timer** on the mod's HMG-API settings page: "Turn the pad off after a while" (off by default) and "Minutes (0-60)"
  (30). A star press that switches the pad on starts it; a press that switches it off cancels it. At the end the pad
  is read first and switched off only if it is still on; a countdown that ends more than 2 minutes late (head unit
  asleep, car off) is dropped.
- The package now holds `settings.json`.
- On the test car (HMG-API 1.1.0, 2026-12-02): reported "works perfectly".

## 2.0.1 (2026-11-13)
- `mod.json` gains `authors` and `repo`. The listener and the service script are those of 2.0.0.
- On the car: switches the pad on HMG-API 1.1.0-rc.2 (2026-11-16) and on HMG-API 1.1.0 (2026-12-02).

## 2.0.0 (2026-11-13)
- One HMG-API mod, `qipad-star`. The listener moved into the mod: HMG-API runs `svc/stard.sh` as a root script
  service, which starts the listener. It switches the pad only when "Qi pad on/off" is the star's saved choice
  (`persist.sys.key.swrccustom` = `hmgapi.star.qipad-star.toggle`).
- The NEMESIS package `qipad.star` is retired; the mod waits until it is uninstalled.

## 1.0.0 (mod, 2026-11-13)
- First HMG-API mod: `mod.json` only. Adds "Qi pad on/off" to the steering wheel star's list (`provides.star_key`);
  the switching still came from the NEMESIS package.

## NEMESIS package `qipad.star` (2026-11-03 to 2026-11-07, retired)
- 0.1.0 (2026-11-03): dry run, logs only. 0.2.0 and 0.2.1 (2026-11-03): live; every short press of the wheel star
  switched the pad, whatever the star was set to. 1.0 (built 2026-11-07): the same service plus a README and a store
  description. 1.1 (checks the star choice): built, never installed.
