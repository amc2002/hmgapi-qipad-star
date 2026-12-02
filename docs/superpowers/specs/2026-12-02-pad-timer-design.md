# Pad timer: design (approved 2026-12-02)

## Intent
The driver wants the front wireless charging pad to switch itself off a set number of minutes after switching it on
with the steering wheel star. The time is set on the mod's HMG-API settings page.

## Goals
- A settings toggle to use the timer, and the number of minutes (0-60) typed in.
- Only a star press that turns the pad **on** starts the timer (decided 2026-12-02).
- When the time is up the pad is switched off, the same way a star press does it.

## Non-goals
- No slider: HMG-API 1.1.0's settings page offers toggle, text, number and choice only (`SettingsForm.java`); a typed
  number is fine ("Entering a text would be fine").
- No timer when the pad is switched on any other way (the car's settings screen, at start-up). No polling of the pad.
- No on-screen countdown.

## Anti-goals
- Switching the pad off when nobody asked for it: a stale timer must never act on a pad the car or the driver
  turned on afresh.
- More than one writer to the pad.

## Constraints
- Getter first, then one write, then read back (the project's working rules).
- Settings are read with `hmgapid setting-get qipad-star`; HMG-API 1.1.0's `hmgapid` allows it for the mod's root
  service (`core/hmgapid/hmgapid.c`, the root op list). It prints only the values saved on the settings page
  (`/data/hmgapi/settings/qipad-star.json`), or `{}` before the first save: the `settings.json` defaults are NOT merged
  in (`op_setting_get`; only the app-side client library merges them), so the mod applies its own defaults. Saved form:
  `{"timer": true, "timer_minutes": 45}` (a toggle as true/false, a number as a whole number, left out when empty;
  `SettingsForm.values()`).
- A `number` field has no minimum or maximum in HMG-API 1.1.0; the mod clamps.
- The listener is one process started by `svc/stard.sh` (root, restarted if it stops); a head unit restart ends it.

## Approaches
1. **A countdown thread inside the listener (chosen).** The listener already knows when a star press turned the pad
   on and already does getter, write, read-back.
2. A timer in the shell script: two programs writing the pad. Rejected.
3. A separate HMG-API service for the timer: much more machinery for one countdown. Rejected.

## Design (version 2.1.0)
- `settings.json` (new): `timer` (toggle, default off, "Turn the pad off after a while"), `timer_minutes` (number,
  default 30, "Minutes (0-60)"). Both `"apply": "live"`.
- On each star press the listener reads the settings. If the press turns the pad on and the timer is on with minutes
  greater than 0 (clamped to 0-60), it starts a countdown, replacing any earlier one. A press that turns the pad off
  cancels the countdown.
- When the countdown ends: read the pad. On: write off, read back, log. Already off: log and leave it.
- **Late guard (my call):** if the countdown ends more than 2 minutes after its due time by the wall clock (the head unit
  slept or the car was off), it does nothing and logs "timer dropped".
- Every step is logged in the mod's log (HMG-API app > Mods > Qi Pad Star Button > Log, service stard).

## Left to the builder
- How the listener parses the settings JSON and how the countdown is scheduled (thread, timing source).
- Exact log wording.
- Tests: off-car tests for the timing rules (minutes clamping, start, cancel, replace, late guard) in the project's
  `test.sh`; a car test with a 1-minute setting.
- Docs: README (settings, how to use), design.md, research.md (the car test), CHANGELOG, maintaining.md; a GitHub
  release v2.1.0 only when the maintainer says so.
