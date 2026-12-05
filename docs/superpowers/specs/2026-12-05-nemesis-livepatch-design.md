# NEMESIS package 3.0.0: a real "Qi pad on/off" star entry through LivePatch (design, approved 2026-12-05)

## Why
NEMESIS's developer asked for a LivePatch version. The NEMESIS package 2.1.0 needs the steering wheel star set to
Phone Projection and switches the pad on every press; the HMG-API mod adds a real "Qi pad on/off" choice to the
car's star list. The aim: the NEMESIS package as close as possible to the HMG-API mod, for head units that run
NEMESIS without HMG-API.

## Goals
- A "Qi pad on/off" row in the steering wheel star's list (Setup > Button), selectable like the stock rows.
- With it selected, a short press of the steering wheel star switches the pad; with any other choice, the pad is left
  alone (the HMG-API mod's behaviour).
- Nothing under `/system` is written: the change is a NEMESIS LivePatch `dex` patch, undone by uninstalling.

Non-goals: the head-unit (dash) star list (the listener only acts on the wheel star); the timer (the approved NEMESIS
timer design follows separately); translations.

Anti-goals: breaking the stock star list or the settings screen; installing next to HMG-API (both change the same
app).

## Approaches
- **A. Replace 2.1.0: `qipad.star` 3.0.0 is the LivePatch version (chosen).** One package; 2.1.0 users get it as an
  update and switch the star from Phone Projection to "Qi pad on/off". Published as a pre-release, marked untested on
  a car, until a tester confirms it; 2.1.0 stays the Latest release meanwhile.
- B. A separate package next to 2.1.0: two NEMESIS packages to explain and maintain; no lasting gain once 3.0.0 works.
- C. Catch the stock "None" broadcast instead of patching: rejected earlier (None opens the button setup screen on a
  short press; untested).

## How (from the stock app, deodexed from a CVEV 260507 head unit; HMG-API's StarKey.java describes the same logic)
- `CustomButtonSettingSWRC` (the wheel star screen) fills `mMenuList` with `CustomItem`s in `onCreate`, then
  `initList()` shows rows only for title ids its hard-coded chain knows; a tap saves the row's action with
  `ModeManager.setKey(5, action)`; if no shown row is ticked, `initCustomKey()` resets the key to None.
- The patch adds two private methods and two calls:
  1. in `onCreate`, before `initUI`: append `CustomItem(0x51690001, 0x7f0a000d, 0x7f020038, "qipad.star.toggle")`
     (a made-up title id outside the app's 0x7f resource range: porter rejects 0x7f values the APK does not have;
     summary and icon reuse None's);
  2. in `initList`, after the stock rows: add a row "Qi pad on/off" (literal text), ticked when the saved key is
     `qipad.star.toggle`, and record its title id.
- No change to `initCustomKey`: with our action saved our row is ticked, so the reset never runs.
- The listener (unchanged) is started with the choice `qipad.star.toggle`, so it acts only while that row is selected.
- Package: descriptor `version=1.3`; `[patch.1]` `target=/system/app/ButtonSettings.odex`, `engine=dex`,
  `pack=files/porter`, `app=ButtonSettings`; a **fingerprint** pack built with NEMESIS's porter (`porter pack --fp`),
  which runs on Windows with the portable JDK; `depends="!hmgapi"`. Not a plain smali pack: that ships the whole stock
  app (the car maker's code) inside the package; a fingerprint pack "ships none of the stock code" (NEMESIS
  09-LivePatch.md), only hashes and our edits. The stock smali stays on the build machine, never in this repository.

## Costs and limits
- The row text is English only, the row is last in the list, and the right-hand panel shows None's header and picture
  while it is selected (a dex patch cannot add resources).
- Untested on a car. The README and release say so. Open on the car: which of the app's two list layouts the unit
  uses; whether a profile sync or switch puts the key back to None (build review, 2026-12-05: the tap handler's
  `userKeyUpload` stores an unknown action as mode 0x10, None's, in the profile sync value); whether the framework's
  `ModeManager.setKey(5, action)` accepts an action it does not know (the app ignores its boolean result); the
  porter port and NEMESIS's log.

## Car checks (for the tester)
1. After install and the reboot NEMESIS asks for: Setup > Button > steering wheel star lists "Qi pad on/off" (last).
2. Select it; reopen the screen: still ticked.
3. Short press of the wheel star: the pad switches; a long press and the dash star do nothing to the pad.
4. Select another choice: the pad is left alone. Select None again: the stock rows still work.
5. Restart, and switch driver profile if the car has them: is "Qi pad on/off" still selected?
6. The dash star's list is unchanged.
7. NEMESIS Manager > Logs: the LivePatch log shows the port without errors.
8. Uninstall: after the reboot, the star list is stock again.

## Left to the builder
The exact smali of the two methods (a draft exists), the pack build steps, the release text.
