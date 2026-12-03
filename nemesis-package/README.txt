Qi Pad Star Button (NEMESIS package qipad.star)

Switches the front wireless charging pad from the steering wheel star button, on a 2023 US
Kia EV6 (head unit software CVEV.USA.0000.V015.012.260507), with NEMESIS and no HMG-API.

How to use it
  Set the steering wheel star to Phone Projection (Setup > Button). Then every short press of
  the steering wheel star switches the pad on or off. A long press is left to the car, and the
  dash star is ignored.

  This package adds no entry of its own to the star list. For a real "Qi pad on/off" entry in
  the star list (and an optional timer), use the HMG-API mod qipad-star instead:
  https://github.com/amc2002/hmgapi-qipad-star

  If HMG-API is on the head unit, uninstall the HMG-API mod qipad-star first (HMG-API app >
  Mods > Qi Pad Star Button > Remove, then restart). NEMESIS refuses to install this package
  while the mod is installed: HMG-API lists the mod in NEMESIS as hmgapi.qipad-star, marked
  as not to be installed together with qipad.star, so only one of them ever switches the pad.

  With Android Auto running, the first press after it connects may briefly switch the audio
  to Bluetooth Audio and straight back: that is the car's own Phone Projection action.

  After uninstalling, set the steering wheel star back to the choice you want.

Needs NEMESIS with LivePatch (1.17 or newer). The package's descriptor is version 1.2; an older
NEMESIS may refuse it (not tested).

It writes nothing under /system and uses no LivePatch sections.
The service is qipad.star/stard (NEMESIS Manager > Services). Its log is
/data/nemesis/logs/qipad.star/stard.log on the head unit.
Source and license (AGPL-3.0): https://github.com/amc2002/hmgapi-qipad-star
