# Bait Fall · Arcade edition by Mavrii

Unzip into a new directory. On Kali, open a terminal inside BaitFall and run `bash play.sh`. The launcher imports assets on the first run. Alternatively import project.godot in Godot 4 and press F5. Target version 4.7.2. Headless tests run on 4.8.

A/D or Left/Right to move. Space, W or Up to jump. Hold for distance. R retries without a death. Escape pauses. On-screen touch controls appear automatically on touchscreens and mobile builds; pass `-- --touch` to the launcher to show them on desktop. The left/right pads sit together so one thumb can slide between them, and the jump pad sits under the right thumb. On Android the hardware Back button closes the pause menu while paused, opens pause while playing, closes an open menu panel, and leaves the app from the main menu.

The 30 rooms unlock in sequence. Tap the glowing cave or the room title below the island to play, or pick a lit cave to replay it. After each win the runner follows the trail to the next room. Progress lives in user://eclipse.cfg so the old campaign save is preserved. Options lets you reset this campaign after confirmation. Retries keep the room timer running. Play Again starts a new timed run.

## Wardrobe and secrets

Each room has three coins. The three dots at the top show how many you have found. Each pickup saves immediately, including on an unsuccessful attempt. Use the shirt icon beside your coin balance on the map to preview any outfit. Select Buy to purchase and wear it, or Equip to switch to an outfit you own. Back discards the preview. The original Ink skin is free. Reset Progress also clears coins and purchases.

Find all three coins in Room 01 to open The Vault and in Room 20 to open Hidden Passage. Select the corresponding portal on the map. Each secret room awards five extra coins on its first clear and returns you to the map. Neither room counts toward campaign completion.

## Editing

The numbered campaign scenes reference scripts/episode.gd. Its _build method lays out floors in a 1280 by 720 world. Negative endpoints in row() mark empty gaps. The room number selects the physics sequence. A single physics clock drives trap movement and triggers. reset_room restores all geometry on respawn. Art is drawn in episode.gd and scripts/art/backdrop.gd. The 640 by 360 viewport scales the stage and uses native-resolution HUD controls.

The player sheet and amber door come from the supplied backups. Their distribution rights are unverified. Verify permission before distribution. Rooms advance automatically. Room 15 has a fake finish and a return route. Rooms 16–19 use scripts/marathon.gd and scroll horizontally. Rooms 20–29 and the two secret rooms use scripts/afterhours.gd. Each course has its own layout and trap sequence. Look for pale bases under harmless spikes and shrinking strips on timed platforms. After three deaths the game offers a room-specific hint.

Room 30 uses scripts/gatekeeper.gd. Stand on the glowing seal until the fist locks on, then dodge sideways. Jump the shockwaves as you line up the second and third hits. Once the gate falls, enter the door in the center. A completed 19-room save continues at False Alarm.

## Tests

After importing, run these from the project folder.

    godot --headless --fixed-fps 60 tests/campaign.tscn
    godot --headless --fixed-fps 60 tests/campaign.tscn -- --fresh
    godot --headless --fixed-fps 60 tests/controller.tscn
    godot --headless --fixed-fps 60 tests/progression.tscn
    godot --headless --fixed-fps 60 tests/room_map.tscn
    godot --headless --fixed-fps 60 tests/rewards.tscn
    godot --headless --fixed-fps 60 tests/missteps.tscn
    godot --headless --fixed-fps 60 tests/display.tscn -- --touch
    godot --headless --fixed-fps 60 tests/mobile.tscn -- --touch

Campaign uses simulated actions and X thresholds. Its default run dies twice per room before solving it. Missteps tests 25 tempting mistakes and the resulting respawns, including two boss attacks. Fresh checks first-attempt solutions. Display checks touch input in headless mode and captures screenshots only when run with a graphical display. Mobile checks touch pads, multi-touch, sliding between directions, release on pause / exit / scene teardown, and Android Back handling in rooms and on the main menu. For a graphical run of the routes with snapshots in /tmp use godot --fixed-fps 60 tests/visual_routes.tscn.

## Linux build

The Linux preset exports a single self-contained 64-bit executable (`binary_format/embed_pck=true`) to `../build/linux/Baitfall.x86_64`:

    godot --headless --export-release "Linux" ../build/linux/Baitfall.x86_64

The playable download is `../build/linux/Baitfall-Linux-x64.zip`, containing `Baitfall.x86_64`, `README.txt` and the font licence texts. It only links against system libc/libm/libdl/libpthread and runs on x86_64 desktops with OpenGL 3.3+. The exported executable and the unzipped archive were smoke-tested headlessly and graphically on Linux.

## Windows build

The Windows preset exports a single self-contained 64-bit executable (`binary_format/embed_pck=true`) to `../build/windows/Baitfall.exe`:

    godot --headless --export-release "Windows" ../build/windows/Baitfall.exe

The playable download is `../build/windows/Baitfall-Windows-x64.zip`, containing `Baitfall.exe`, `README.txt` and the font licence texts. The executable is unsigned, so Windows SmartScreen may warn on first launch. It was exported and archive-tested locally but not run on a Windows machine here.

## Android build

The Android preset exports a single-signed arm64-v8a release APK to `../build/android/Baitfall.apk`. It needs the matching 4.7.2 export templates, ETC2/ASTC texture import enabled in `project.godot`, an Android SDK with build-tools `apksigner` plus platform-tools, and JDK 21. After changing assets run `godot --headless --editor --quit --import`, then export release with the keystore supplied through environment variables so secrets stay out of `export_presets.cfg`:

    GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/baitfall-release.keystore \
    GODOT_ANDROID_KEYSTORE_RELEASE_USER=baitfall \
    GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=... \
    godot --headless --export-release "Android" ../build/android/Baitfall.apk

The local build key and its credentials are documented in `../build/keystore/README.txt`. Keep that key private: future updates must be signed with the same key. The release APK was verified locally with `apksigner`, `zipalign` and `aapt2`; it has not been run on a physical Android device here. If new Chinese text is added, update `scripts/autoload/locale.gd` and rebuild the CJK subset with `tools/fonts/build_cjk_font.py`.
