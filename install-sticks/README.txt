Ready-to-copy install sticks.

hmgapi-qipad-star-2.1.0  The HMG-API mod "Qi Pad Star Button" (qipad-star): the "Qi pad on/off"
                       choice in the star lists, the listener that switches the pad, and the
                       optional timer. Copy its HMGAPI folder to the top of a USB stick and
                       install it from the HMG-API app (Check USB updates). Its own README.txt
                       has the steps. Built 2026-12-02; reported working on the test car.
                       After installing: Setup > Button > steering wheel star > Qi pad on/off.

nemesis-qipad-star-2.1.0 The NEMESIS package qipad.star, for NEMESIS without HMG-API: every short
                       press of the steering wheel star switches the pad, with the star set to
                       Phone Projection. No star-list entry and no timer (use the HMG-API mod
                       for those). Copy NEMESIS.data and the packages folder to the top of a
                       USB stick; NEMESIS asks to install it. Built 2026-12-02.

nemesis-qipad-star-3.0.0 PRE-RELEASE, NOT TESTED ON A CAR. The NEMESIS package qipad.star 3.0.0,
                       for NEMESIS 1.17.2 or newer without HMG-API: a LivePatch adds
                       "Qi pad on/off" to the steering wheel star's list, and a short press
                       switches the pad while it is selected. Copy NEMESIS.data and the
                       packages folder to the top of a USB stick; NEMESIS asks to install it.
                       Its README.txt lists the checks to make on the car. No timer yet
                       (one to match the HMG-API mod's is planned). Built 2026-12-05.

The same packages are attached to the GitHub releases (v2.1.0, nemesis-v2.1.0 and the
pre-release nemesis-v3.0.0).
Built with tools/make-hmgapi-mod/build-hmgapi-mod.sh and
tools/make-nemesis-package/build-nemesis-package.sh. Design: docs/design.md.
