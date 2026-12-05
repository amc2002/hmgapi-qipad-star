Qi Pad Star Button 3.0.0, NEMESIS package (qipad.star)
For NEMESIS 1.17.2 or newer, without HMG-API.

NOT TESTED ON A CAR. A pre-release, built and checked on a computer against
the stock files of one head unit (CVEV.USA.0000.V015.012.260507). Version
2.1.0 (star on Phone Projection) is the tested one.

INSTALL
  0. NEMESIS must be 1.17.2 or newer (an older one refuses this package;
     2.1.0 accepted 1.17 and 1.17.1, so update NEMESIS first there).
     HMG-API must not be on the head unit: NEMESIS refuses this package
     while HMG-API is installed. (With HMG-API, use the HMG-API mod
     qipad-star: https://github.com/amc2002/hmgapi-qipad-star)
  1. Copy NEMESIS.data and the packages folder to the top level of a USB
     stick (FAT32 or exFAT). Nothing else from NEMESIS should be on the
     stick. Do not unzip packages/qipad.star.zip.
  2. Car on, in P. Plug the stick into the USB data port. NEMESIS asks
     whether to install the package: tap Yes (and Yes again if it asks to
     update an older version). When NEMESIS counts down a restart, let it
     restart (or tap Restart Now).
  3. Setup > Button > steering wheel star > Qi pad on/off (last in the
     list).
  4. Short-press the steering wheel star: the pad switches.

  No timer yet: a timer to match the HMG-API mod's is in the planning
  stage for a later version.

CAR CHECKS (please report each one)
  1. After the restart, the steering wheel star's list ends with
     "Qi pad on/off".
  2. Select it, leave the screen, open it again: still selected.
  3. Short press of the steering wheel star: the pad switches. A long press
     and the dash star do nothing to the pad.
  4. Select another choice: the star does that, the pad is left alone.
     Select None: the stock choices still work.
  5. Restart the car (and switch driver profile, if the car has them): is
     "Qi pad on/off" still selected? (The car's profile sync stores an
     unknown choice as None, so a profile switch may reset it.)
  6. The dash star's list is unchanged.
  7. During the install, the job's row shows ButtonSettings: reading
     stock (or stock cached), matching names (or names cached, same
     build), porting, checking, building, optimizing (or from cache), and
     ends with no error. If it stops, write down or photograph the message.
  8. Uninstall (below): after the restart, the list is stock again.

REMOVE
  First set the steering wheel star to another choice. Then NEMESIS
  Manager > Packages > Qi Pad Star Button (id qipad.star) > Uninstall, and let
  NEMESIS restart the head unit.
