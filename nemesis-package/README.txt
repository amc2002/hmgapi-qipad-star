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

  If the HMG-API mod is installed too, its listener waits while this package is installed, so
  only one of them switches the pad.

It writes nothing under /system and uses no LivePatch sections.
The service is qipad.star/stard (NEMESIS Manager > Services). Its log is
/data/nemesis/logs/qipad.star/stard.log on the head unit.
Source and license (AGPL-3.0): https://github.com/amc2002/hmgapi-qipad-star
