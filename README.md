# BAITFALL

**THE FLOOR IS LYING TO YOU.**

A small, complete 2D trap-platformer built with **Godot 4.7.2 + GDScript**. Five rooms,
many betrayals, no mercy. You walk right, the room lies to you, you die, you try again —
and the rooms get longer and harder every time the house lets you through.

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
in script call `Locale.t()` / `Locale.fmt()`. Chinese glyphs come from a 58 KiB subset of
the Fusion Pixel 12px typeface attached as a **fallback** to both Silkscreen faces, and
any control showing Chinese is bumped from 8 px to the CJK grid's 12 px so it stays
legible. To add or change Chinese text, edit the `ZH` table and re-run
`python3 game/tools/fonts/build_cjk_font.py --source <fusion-pixel-12px-proportional-zh_hans.ttf>`
so the subset keeps up with the new glyphs.

---

## What's in the rooms

The game has **five rooms** reached from the main menu: **PLAY** starts Room 01, and the
**ROOMS** tile opens a room list with each room's title and saved best run (fewest deaths,
then fastest time). Clearing any room from the results screen offers **NEXT ROOM** for
the next one; the final room hides that button and ends on the closing line. Each room is
strictly longer than the last: **3856 → 4640 → 5840 → 7040 → 8240 px** wide, with more
checkpoints, crumbs, mimics and hazards. Best runs are stored per room in
`user://baitfall_settings.cfg` (a pre-Room-02 save with only `best_deaths`/`best_time` is
migrated to Room 01's record).

**Level 01 — "House Rules"** is a single left-to-right room with a visible exit and a
steady difficulty ramp. It introduces the first wave of new deceptions: a **mirage
platform** (cream-slab art with no collision at all), **delayed landing spikes** that
burst up a beat after you touch down, an **invisible wall** that flashes a warning
silhouette when bumped, a **reactive slab** that vanishes after a short telegraph, a
**teleport pad**, and a **moving rescue platform** under the crumbling bridge:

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
they persist across deaths), 5 checkpoint lanterns, and a **visible per-level death
counter** in the HUD. The timer is only revealed on the results screen.

**Level 02 — "Second Thoughts"** is the longer, ruder follow-up. It remixes the house's
tricks and introduces the **mimic lantern** (`scenes/traps/fake_checkpoint.tscn`): from a
distance it is pixel-for-pixel an unlit checkpoint lantern, but stepping close makes its
lamp flash alarm red while a pair of hidden fangs bursts out of its base. It never becomes
a respawn point and does not belong to the `checkpoints` group. Running blind into it is
fatal; a running jump clears both the lantern and its fangs (and collects the crumb
floating over it). Room 02's route:

1. Real checkpoint 1, **hidden floor spikes**, then the first **mimic lantern** with a
   crumb hovering over it.
2. **Crumbling bridge** over a wider first pit.
3. Checkpoint 2, then a **floor-level trapdoor** immediately after a **patrolling saw** —
   two jumps in quick succession.
4. Checkpoint 3 and a **fake door** that sinks as you land.
5. **Spring pad** onto the upper route: slab → crumbling stepping stone (with the last
   crumb) → slab → drop back to the floor.
6. Checkpoint 4, **ceiling crusher**, checkpoint 5, hidden spikes, then a pit with one
   crumbling stepping stone.
7. Checkpoint 6, the last hidden spikes, a **second mimic lantern**, and the fleeing exit.

Room 02 also adds the second wave of tricks: an **action checkpoint** that only lights
when you jump inside its glow, a **gravity-flip zone** that sends you up to the ceiling
to walk over the ceiling crusher, a **fake exit** whose fangs burst out after it sinks,
a **moving platform** over the pit, a mirage slab and delayed landing spikes.

Room 02 has 3 crumbs, 6 real checkpoints and 2 mimics. It shares the same `scripts/level.gd`
controller via scene exports (`level_number`, `level_title`, `bounds`, `kill_y`).

**Level 03 — "Bad Habits"** (5840 px, clock motif) is the detention-room follow-up, built
around two new mechanics plus the house's old tricks:

1. **Conveyor belt** (`scenes/traps/conveyor_belt.tscn`) — a real treadmill sensor that
   drags a grounded player backwards while the chevrons move underfoot. You have to lean
   into it or take the upper bypass.
2. **Pendulum blade** (`scenes/traps/pendulum_blade.tscn`) — a ceiling-hung saw on a
   140 px arm swinging through a 110° arc. The bob is a real circular `Area2D` hazard; it
   resets its swing every time the room does. Wait for the bob to park on the left, then
   sprint under it.
3. The rest of the room remixes hidden spikes, a trapdoor, a collapsing ridge, a saw, a
   crusher, a spring route and the fleeing exit to keep the escalation honest.

Room 03 layers on an **action checkpoint**, a **control-reversal zone** (the banner and
chevrons warn you before horizontal input flips, with an invisible wall and hidden spikes
inside it), a **teleport pad** that throws you over a hazard, a **moving rescue platform**,
a mirage slab, delayed landing spikes and another fake exit.

Room 03 has 3 crumbs, 6 real checkpoints and 4 mimics.

**Level 04 — "The House Always Wins"** (7040 px, playing-card motif) stacks the new ideas
into a card-table gauntlet:

1. **Blink platforms** (`scenes/traps/blink_platform.tscn`) — playing-card bridges that
   are solid, flicker a warning, then flip out of existence for just under a second. Three
   of them form the pit crossing over a conveyor and a pendulum gate; stand on one as it
   vanishes and the pit takes you.
2. Conveyor, pendulum, trapdoors, crumbling slabs, upper-ledge spring routes, mimics in
   the dark and a crusher finale.

Room 04 adds a **teleport pad**, a mirage slab, a **reactive vanishing slab**, a
**control-reversal zone** paired with a **fake exit**, delayed landing spikes, a
**gravity-flip zone** under the second ceiling, and a moving rescue platform.

Room 04 has 4 crumbs, 8 real checkpoints and 4 mimics.

**Level 05 — "No Way Out"** (8240 px, gate-bar motif) is the longest and meanest room:

1. **Spike wall** (`scenes/traps/spike_wall.tscn`) — a dormant gate that wakes when you
   cross its trigger and sweeps 480 px along the floor at 150 px/s. A mimic lantern sits
   right in the chase lane, so jumping blind gets you skewered; the wall retreats to dormancy
   on every respawn.
2. A final pendulum gate, five trapdoors, extra hidden spikes and the cruelest density of
   everything the earlier rooms taught you.

Room 05 opens with a fake exit right beside the spawn, then adds delayed landing spikes,
an action checkpoint, two reactive slabs, a moving bridge, a gravity-flip ceiling route,
a teleport pad, a control-reversal zone with an invisible wall and hidden spikes, and a
mirage slab before the fleeing exit.

Room 05 has 5 crumbs, 10 real checkpoints and 4 mimics. Every room shares the same
`scripts/level.gd` controller via scene exports (`level_number`, `level_title`, `bounds`,
`kill_y`, `room_color`, `motif`). All traps are ordinary nodes under `scripts/traps/` and
`scenes/traps/`, including the new mirage, reactive, moving, control, gravity, teleport,
invisible-wall, fake-exit and action-checkpoint traps. Every trap is learnable or
counterable: telegraphs precede hazards, modifiers reset on death, and each trap resets
with the room.

### Feel

- Coyote time (0.10 s) and jump buffering (0.12 s) so platforming is forgiving.
- Variable jump height (releasing early cuts the jump).
- Camera smoothing with a small shake on deaths, slams and the exit sequence.
- The hero sprite mirrors to face the direction he is moving (the pack art is drawn
  looking left, so it is flipped while heading right) and squashes/stretches on impact.
- Deaths are quick: a pixel burst, a sound, a taunt, then a respawn at the last lit
  lantern in ~0.48 s with every temporary trap reset.
- A per-level death counter stays visible in the HUD and bumps on every death; best
  runs still track fewest deaths, then fastest time.
- The results screen ranks your run (FLAWLESS → UNBREAKABLE) and remembers each room's best.

---

## Repository layout

```
game/
  project.godot          project settings, input map, autoloads, physics layers
  scenes/
    intro.tscn           opening cinematic (the bridge betrays you)
    main_menu.tscn       flame banner, logo, five icon tiles (PLAY / ROOMS / OPTIONS / CREDITS / QUIT)
    level_01.tscn        Room 01: geometry, trap instances, coins, checkpoints
    level_02.tscn        Room 02: longer layout, remixed traps, two mimic lanterns
    level_03.tscn        Room 03: conveyor belt, pendulum blade, clock theme
    level_04.tscn        Room 04: blink card bridges, conveyor, pendulum, cards theme
    level_05.tscn        Room 05: chasing spike wall, pendulum finale, bars theme
    player.tscn          CharacterBody2D player
    traps/               one scene per trap (spikes, crumble, saw, spring, mimic lantern, ...)
    UI/                  HUD, pause, settings, credits, rooms panel, level complete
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
    test_runner.tscn     168 automated gameplay, trap, progression, menu + localisation checks
    bot_playthrough.tscn scripted full run of Room 01
    bot_playthrough_l2.tscn scripted full run of Room 02
    bot_playthrough_l3.tscn scripted full run of Room 03
    bot_playthrough_l4.tscn scripted full run of Room 04
    bot_playthrough_l5.tscn scripted full run of Room 05
    screenshot_tour.tscn visual QA tour (need a display)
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
godot --headless --path game res://tests/test_runner.tscn --quit-after 25000
godot --headless --path game res://tests/bot_playthrough.tscn --quit-after 15000
godot --headless --path game res://tests/bot_playthrough_l2.tscn --quit-after 15000
godot --headless --path game res://tests/bot_playthrough_l3.tscn --quit-after 15000
godot --headless --path game res://tests/bot_playthrough_l4.tscn --quit-after 15000
godot --headless --path game res://tests/bot_playthrough_l5.tscn --quit-after 15000
```

`test_runner` asserts 168 behaviours across all five rooms: landing, movement, jump,
checkpoints, coins/HUD, pit death and respawn, pop spikes, crumbling platforms, the saw,
the trapdoor, the crusher, the fake door, the spring→upper-ledge routes, the exit
flee + completion overlay, Room 02's mimic lantern (disguise → telegraph → fangs → death
without becoming a checkpoint → reset), the new Room 03–05 mechanics (pendulum swing,
kill under the pivot and reset; conveyor drag; blink platform timing/fall/reset; spike
wall trigger, sweep, kill and retreat), per-room room boots, strictly increasing widths,
trap/checkpoint/mimic counts, motif checks, per-room records and the NEXT ROOM button,
old single-room record migration, the main-menu rooms panel (all five titles, best runs,
live language switch, choosing Rooms 02 and 05), the new trap mechanics and placements
(delayed landing spikes, reactive/moving/mirage platforms, teleport, invisible wall,
control zone, gravity flip, fake exit fangs, action checkpoint, HUD death counter), plus
the Chinese locale (translations,
format strings, every table glyph present in the subset font, and the 8 px → 12 px CJK
size bump and restore). The runner snapshots and restores your saved best runs and
language.

`bot_playthrough` drives the real input actions through Room 01 (`VERDICT: COMPLETED`,
zero deaths); `bot_playthrough_l2` does the same for Room 02 (zero deaths, 3/3 crumbs);
`bot_playthrough_l3`, `_l4` and `_l5` complete Rooms 03–05 with zero deaths, using the
shared `tests/bot_route.gd` logic for saws, pendulums, blink platforms and inverted
controls.

Visual QA (needs a display):

```bash
godot --path game res://tests/screenshot_level.tscn   # gameplay shots
godot --path game res://tests/screenshot_ui.tscn      # intro / menu / overlays
godot --path game res://tests/screenshot_tour.tscn    # every screen in one pass
```

They write 640×360 PNGs to `/tmp/opencode/shots`. On a shared desktop use
`xvfb-run -a --server-args="-screen 0 1280x720x24" godot ...` so real keypresses can't
leak into the captures. The tour covers the intro, menu, settings, credits, all five rooms'
set pieces (including the pendulum, conveyor, blinking cards and spike-wall chase), pause,
completion overlays and the five-room panel. Append `-- zh` to
`screenshot_tour.tscn` to run the whole tour in Chinese (`/tmp/opencode/shots_zh`); the
tour also presses the LANGUAGE toggle in settings and captures the switch in both
directions, then restores the tour's language for the Room 02 shots.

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
| Room 03 field | `#b06f10` | clock-themed detention room |
| Room 04 field | `#8c3a20` | card-table room |
| Room 05 field | `#4f3a1e` | gate-bar final room |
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
