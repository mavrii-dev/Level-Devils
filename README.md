# BAITFALL

**THE FLOOR IS LYING TO YOU.**

A small, complete 2D trap-platformer built with **Godot 4.7.2 + GDScript**. One room, seven
betrayals, no mercy. You walk right, the room lies to you, you die, you try again.

BAITFALL is an original game inspired by the *idea* of the trap-platformer (the "the level is
trolling you" genre popularised by Level Devil). The name, level layout, writing, logo,
backgrounds, UI and audio are all original to this project.

---

## Run it

Requirements: **Godot 4.7.x** (tested with 4.7.2-stable, Linux, GL Compatibility renderer).

```bash
# from this repository root
godot --path game            # play
godot -e --path game         # open in the editor
```

The project starts at `res://scenes/intro.tscn`. If Godot asks to import assets the
first time, let it finish, then run again.

The game renders at **640×360** and opens in a 1280×720 window with viewport stretching
and integer-friendly nearest-neighbour filtering.

### Controls

| Action | Keys |
| --- | --- |
| Move | `A` / `D` or `←` / `→` |
| Jump | `Space` |
| Pause | `Esc` (or `P`) |
| Confirm / back | `Enter` / `Esc` |
| Skip the intro | any key or click |

Gamepad: left stick / d-pad to move, south button to jump, start to pause.

### Languages

The interface ships in **English** and **简体中文**. Open **OPTIONS → LANGUAGE**
from the main menu to switch; translation is live, so every label on screen changes the
moment you press it, and the choice is saved to `user://baitfall_settings.cfg`.

How it works: the `Locale` autoload (`game/scripts/autoload/locale.gd`) holds the
English → Chinese table in code and registers it with `TranslationServer`, so Godot's
normal auto-translation covers every `.tscn` label with no extra wiring. Strings composed
in script call `Locale.t()` / `Locale.fmt()`. Chinese glyphs come from a 49 KiB subset of
the Fusion Pixel 12px typeface attached as a **fallback** to both Silkscreen faces, and
any control showing Chinese is bumped from 8 px to the CJK grid's 12 px so it stays
legible. To add or change Chinese text, edit the `ZH` table and re-run
`python3 game/tools/fonts/build_cjk_font.py --source <fusion-pixel-12px-proportional-zh_hans.ttf>`
so the subset keeps up with the new glyphs.

---

## What's in the room

**Level 01 — "House Rules"** is a single left-to-right room with a visible exit and a
steady difficulty ramp:

1. **Pop spikes** — hidden until you are right on top of them. The first one is gentle
   (two spikes, long warning); later ones are wider and faster.
2. **Crumbling floor** — two tiles over the first pit crumble after you step on them.
   Stand still and you go down with them.
3. **A fake door** — the first "exit" you see sinks into the floor and taunts you.
4. **A patrolling saw** — a moving hazard on a fixed patrol, timed to make you wait.
5. **A trapdoor** — the ledge you need to cross opens under your feet.
6. **A spring pad** — launches you onto the upper ledge (the only way up).
7. **A crusher** — hangs from a ceiling slab, shakes, then slams. Run through it or die.
8. **The real exit** — which panics and hops away the first time you reach it.

Also in the room: 3 collectible **crumbs** (tracked by the pips at the top of the screen,
they persist across deaths), 5 checkpoint lanterns, and a death counter / timer that are
only revealed on the results screen.

### Feel

- Coyote time (0.10 s) and jump buffering (0.12 s) so platforming is forgiving.
- Variable jump height (releasing early cuts the jump).
- Camera smoothing with a small shake on deaths, slams and the exit sequence.
- The hero sprite mirrors to face the direction he is moving (the pack art is drawn
  looking left, so it is flipped while heading right) and squashes/stretches on impact.
- Deaths are quick: a pixel burst, a sound, a taunt, then a respawn at the last lit
  lantern in ~0.55 s with every temporary trap reset.
- The results screen ranks your run (FLAWLESS → UNBREAKABLE) and remembers your best.

---

## Repository layout

```
game/
  project.godot          project settings, input map, autoloads, physics layers
  scenes/
    intro.tscn           opening cinematic (the bridge betrays you)
    main_menu.tscn       flame banner, logo, four icon tiles
    level_01.tscn        the room: geometry, trap instances, coins, checkpoints
    player.tscn          CharacterBody2D player
    traps/               one scene per trap (spikes, crumble, saw, spring, ...)
    UI/                  HUD, pause, settings, credits, level complete
  scripts/
    autoload/            AudioManager (pooled SFX + crossfaded music), GameManager (settings, transitions),
                         Locale (English/中文 table, language switching, CJK font fallback)
    art/                 TilePainter (the whole palette), GroundBlock, Backdrop, CameraRig
    traps/               trap behaviour (all real nodes, collision shapes and signals)
    UI/                  screen + overlay controllers
    level.gd, player.gd, intro.gd
  assets/
    sprites/levil_devil/ third-party sprite pack (see CREDITS.md)
    sprites/on_amber/    recoloured copies of the pack sprites we use
    sprites/original/    our own sprites (logo, crumb, spikes, spring, saw)
    backgrounds/         flat room vignette
    fonts/               Silkscreen + Fusion Pixel CJK subset + both OFL licences
    audio/               22 synthesised SFX + 2 music loops
    vendor/              the original asset-pack zip, unmodified
  tools/
    art/                 Python generators for every original sprite
    audio/               Python synthesiser for every sound and music loop
    fonts/               CJK subset builder (locale.gd -> FusionPixel12-zh_hans.ttf)
  tests/
    test_runner.tscn     50 automated gameplay + localisation checks
    bot_playthrough.tscn scripted full run of the level
    screenshot_*.tscn    visual QA harnesses (need a display)
```

### Physics layers

| Layer | Use |
| --- | --- |
| 1 | world geometry |
| 2 | player body / hurtbox |
| 4 | hazards |
| 8 | sensors and triggers |
| 16 | platforms |

---

## Tests

The project ships with headless checks (no display needed):

```bash
godot --headless --path game res://tests/test_runner.tscn --quit-after 6000
godot --headless --path game res://tests/bot_playthrough.tscn --quit-after 6000
```

`test_runner` boots the level and asserts 50 behaviours: landing, movement, jump,
checkpoints, coins/HUD, pit death and respawn, pop spikes, crumbling platforms, the saw,
the trapdoor, the crusher, the fake door, the spring→upper-ledge route, the exit
flee + completion overlay, plus the Chinese locale (translations, format strings, every
table glyph present in the subset font, and the 8 px → 12 px CJK size bump and restore).

`bot_playthrough` drives the real input actions through the whole room and should report
`VERDICT: COMPLETED` in roughly 17 seconds with zero deaths.

Visual QA (needs a display):

```bash
godot --path game res://tests/screenshot_level.tscn   # gameplay shots
godot --path game res://tests/screenshot_ui.tscn      # intro / menu / overlays
godot --path game res://tests/screenshot_tour.tscn    # every screen in one pass
```

They write 640×360 PNGs to `/tmp/opencode/shots`. On a shared desktop use
`xvfb-run -a --server-args="-screen 0 1280x720x24" godot ...` so real keypresses can't
leak into the captures. Append `-- zh` to `screenshot_tour.tscn` to run the whole tour in
Chinese (`/tmp/opencode/shots_zh`); the tour also presses the LANGUAGE toggle in settings
and captures the switch in both directions.

Note: `test_runner` deliberately asks for one unknown key to prove the English fallback
and the "missing zh string" warning, so a single such warning in the log is expected.

---

## Art direction

Everything is flat, warm and deliberately plain:

| Colour | Hex | Use |
| --- | --- | --- |
| room amber | `#cb8406` | gameplay field |
| menu amber | `#ffac32` | menu field |
| platform gold | `#f8c74e` | solid blocks, no outlines |
| hazard/UI red | `#6d1200` | traps, text, chrome |
| cream | `#ffeab6` | highlights, exit door |

There are no gradients, textures, rivets or parallax layers. Blocks are drawn as flat
rectangles with a two-pixel lit top edge so the silhouette does all the work, and the
hero is a small black cut-out.

### Scale

Everything is sized against the hero, who is **46 px tall** (13% of the 360 px view):

| Thing | Height | × hero |
| --- | --- | --- |
| hero | 46 | 1.00 |
| exit / fake door | 62 | 1.35 |
| checkpoint lantern | 68 | 1.48 |
| saw blade | 56 | 1.22 |
| crusher block | 82 | 1.78 |
| spike tooth | 25 | 0.54 |
| crumb | 16 | 0.35 |
| floor slab | 72 | 1.57 |

Two pack sprites were drawn at "wall" scale and towered over him, so they are resized
by `tools/art/recolor_pack.py` (door → 72×64, nearest-neighbour, palette untouched).
The spikes, spring pad, crumb and saw are drawn at hero scale from scratch by the
scripts in `game/tools/art/`, which is why the whole look can be reproduced from source.

---

## Credits

See [CREDITS.md](CREDITS.md) for asset provenance and licensing.
