Qi Pad Star Button 3.0.0 (NEMESIS package qipad.star)

NOT TESTED ON A CAR. This version is a pre-release: it was built and checked
on a computer against the stock files of one head unit, but it has not run on
a car yet. Version 2.1.0 (star on Phone Projection) is the tested one.

Switches the front wireless charging pad from the steering wheel star button,
on a 2023 US Kia EV6 (head unit software CVEV.USA.0000.V015.012.260507), with
NEMESIS and no HMG-API.

How to use it
  The package adds "Qi pad on/off" to the steering wheel star's list
  (Setup > Button), at the end of the list. Select it. Then a short press of
  the steering wheel star switches the pad on or off. With any other choice
  the pad is left alone. A long press is left to the car, and the dash star
  is ignored.

  The new entry's text is English only. While it is selected, the panel next
  to the list shows the same header and picture as None.

  No timer yet: a timer to match the HMG-API mod's (the pad switches
  itself off a set time after a star press switched it on) is in the
  planning stage for a later version.

  Coming from 2.1.0: the star was on Phone Projection, and every press
  switched the pad. After the update, select "Qi pad on/off" instead.
  3.0.0 needs NEMESIS 1.17.2 or newer; 2.1.0 also accepted 1.17 and 1.17.1.

  Open questions for the first car test: whether the car keeps the new
  choice after a restart or a driver profile switch (its profile sync
  stores a choice it does not know as None), and whether the car's own
  key handling accepts the new choice at all.

  NEMESIS refuses to install it while HMG-API is installed (HMG-API changes
  the same settings screen). On a unit with HMG-API, use the HMG-API mod
  qipad-star instead: https://github.com/amc2002/hmgapi-qipad-star

  Before uninstalling, set the steering wheel star to another choice.

How it works
  A NEMESIS LivePatch (dex engine) adds the entry to the car's Button
  settings app, /system/app/ButtonSettings.odex. Nothing under /system is
  written: NEMESIS builds a patched copy on /data and mounts it over the
  stock file, and uninstalling takes it away. The patch is a fingerprint
  pack (descriptor version 1.3): it holds no code from the car, only
  hashes of it and our own changes. NEMESIS asks for a restart after
  installing.

Needs NEMESIS 1.17.2 or newer (fingerprint packs, descriptor 1.3, came in
1.17.2; an older NEMESIS refuses the package).

The service is qipad.star/stard (NEMESIS Manager > Services). Its log is
/data/nemesis/logs/qipad.star/stard.log on the head unit.
Source and license (AGPL-3.0): https://github.com/amc2002/hmgapi-qipad-star
