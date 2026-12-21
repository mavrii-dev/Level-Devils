# Bait Fall · After Wrong Way

[Room 9 turnaround](room-9.png) · [Rooms 10–15](10-15.png) · [New room concepts](16-19.png)

The diagrams for 9–15 use positions from simulated clear routes. They simplify the HUD and pit edges. The four sketches for 16–19 show design ideas. The sketches predate the playable courses and are not to scale.

## Existing campaign

Keep the surprise on the first run. Give players a visible cue they can act on when they retry. These are proposed improvements.

| Room | What the room teaches | Change to try | Playtest |
| --- | --- | --- | --- |
| [10 · Patience](room-10.png) | Wait through the second slam. | Leave the crusher's bottom stripe visible in the brief gap between slams. | A player waiting at the edge can tell when the second cycle ends. |
| [11 · Muscle Memory](room-11.png) | Walk through the third teeth. | Let the third row bend as the runner touches it. | A failed jump still triggers the ceiling. Walking through gives immediate feedback. |
| [12 · Domino Effect](room-12.png) | Keep a four-jump rhythm. | Add a thin crack during the existing pre-drop shake. | The warning remains visible with shake disabled and sound off. |
| [13 · No Safe Place](room-13.png) | Aim for the right half of the split island. | Draw a seam at world x 625 as the first island sinks. | Both halves read separately at 640 × 360. |
| [14 · One Last Thing](room-14.png) | Wait beneath the teeth before jumping to the raised door. | Flash the knob once when the door unlocks. | The flash coincides with the first safe jump. |
| [15 · Bait Fall](room-15.png) | Reverse course after the fake finish. | As the banner falls, light the left doorway before the wall enters. | The player can spot the new goal without a text prompt. |

![Six campaign layouts](10-15.png)

## Playable campaign extension

Rooms 16–19 unlock in order after room 15. Existing records carry over. The numbers below are clean runs from the automated route test at 60 physics ticks per second. Room 15 took 9.53 seconds in the same test.

![Early sketches for the four new rooms](16-19.png)

| Room | Clean run | Habit the room exploits |
|---|---:|---|
| 16 · Off Beat | 11.70 s | The first bridge trains you to repeat the same jump. The next bridge starts out of phase. Watch the two dots inside each platform. |
| 17 · Echo | 13.50 s | A ghost follows 48 ticks behind you. It destroys your landing spots, then turns out to be the only thing that can open the next passage. |
| 18 · Counterweight | 16.43 s | The first pair of lifts rewards waiting for clearance. The second pair recoils and dumps you into the pit if you wait too long. |
| 19 · Last Call | 20.03 s | The exit is directly above the start. Race your echo to the lift, resist jumping onto it, then reverse direction across a timed bridge as the wall closes in. Leave room for one last jump. |

Some harmless spikes read the direction and speed of your takeoff. A short dark mark shows where the real spikes will appear. Brake in midair to land short, or call the bluff and keep running.

Keep the first screen readable without sound. Each future room should have a longer clean route than its predecessor and a trap that punishes something the previous room taught. Add a successful input sequence to the campaign test and an intentional failure to the missteps test.
