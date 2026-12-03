Qi Pad Star Button 2.1.0, NEMESIS package (qipad.star), for NEMESIS with LivePatch (1.17 or newer)
without HMG-API. (Descriptor version 1.2: an older NEMESIS may refuse it; not tested.)

INSTALL
  0. Only if HMG-API is on the head unit with the mod qipad-star: remove the mod first
     (HMG-API app > Mods > Qi Pad Star Button > Remove, then restart). NEMESIS refuses
     to install this package while that mod is installed.
  1. Copy NEMESIS.data and the packages folder to the top level of a USB stick (FAT32 or
     exFAT). Nothing else from NEMESIS should be on the stick. Do not unzip packages/qipad.star.zip.
  2. Car on, in P. Plug the stick into the USB data port. NEMESIS asks whether to install the
     package: tap Yes (and Yes again if it asks to update an older version).
  3. Setup > Button > steering wheel star > Phone Projection.
  4. Short-press the steering wheel star: the pad switches.

  With Android Auto running, the first press after it connects may briefly switch the audio
  to Bluetooth Audio and straight back (the car's own Phone Projection action).

  For a "Qi pad on/off" entry in the star list (and an optional timer), use the HMG-API mod
  qipad-star instead: https://github.com/amc2002/hmgapi-qipad-star

REMOVE
  NEMESIS Manager > Packages > Qi Pad Star Button (id qipad.star) > Uninstall. Then set the
  steering wheel star back to the choice you want.
