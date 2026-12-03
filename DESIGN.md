# Design

Fill this in as you go. Your partner, future teammates, and the review bot read it
to learn where your project is headed. Replace each _italic prompt_.

## Target

This creature is Luffy from one piece and their main food source is a fruit called a gomu gomu frui. Luffy lives on a boat in the sea and everytime time he eats a fruit his neck or body gets longer allowing him to reach the next fruits. He lives on a wooden ship deck ringed by crates. Playing should feel like a snake game that keeps getting bigger and wilder: every third fruit drops a gear that changes the rules for a while, and the gears get stranger up to Gear Fifth.

## Menu choices

Two items from two different groups (see the D4 guide's "The menu" tab).

| Item | Group | Done when (in your words) |
| --- | --- | --- |
|Power Ups| System | Multiple power ups that affect either the player or map |
| Sound as code | Content | atleast 3 game events that play sounds |

## Words we use

Each word your project uses, what it means, and where it lives in code. A few are
already here from the starter; keep them accurate as you change things.

| Word | Meaning | In code |
| --- | --- | --- |
| cell | one square of the grid | `Vector2i` |
| session | one run at the game, from the first tick until it ends; owns the board and the dragon | `Session` in `core/session.gd` |
| tick | one step of the rules; the dragon moves one cell | `Session.tick()`, `Dragon.tick()` |
| tick scale | how long a tick takes compared to normal; below 1 is faster | `Session.tick_scale()`, `Modifiers.tick_scale` |
| tile kind | what a cell is made of, such as `floor` or `wall` | `Board.TILES`, `TILES` in `tools/build_art.py` |
| piece | one model in the kit: head, straight, turn, tail | `Kit.Piece`, `PIECES` in `tools/build_art.py` |
| Fruit | The food that the player eats | `build_art.py`|
| Growth | The rate at which a player grows | `dragon.gd`, `build_art.py` |
| score | points earned from fruit; a powerup may multiply it | `Session.score`, `Modifiers.score_multiplier` |
| powerup | a pickup that changes the rules for a while (a gear Luffy can reach) | `Powerup` in `core/powerup.gd`, classes in `core/powerups/` |
| gear | what we call a powerup in the theme (Gear Second to Gear Fifth, plus Rubber Body) | the classes in `core/powerups/` |
| pickup | a powerup lying on the board, waiting to be collected | `Session.pickup`, `Session.pickup_cell` |
| active | a powerup that has been collected and is still running | `Session.active` |
| modifiers | the knobs a powerup may turn this tick: growth, score, speed, biting | `Modifiers` in `core/modifiers.gd` |
| sfx | one sound effect, synthesized by code, named for the game event that plays it | `tools/build_sfx.py`, `sfx/`, `Sound.FILES` in `app/sound.gd` |
| wall bounce | a wall ahead turns the dragon aside instead of ending the run | `Modifiers.wall_bounce`, `Session._bounce_off_wall()` |
| magnet range | food and pickups this many cells from the head slide toward it | `Modifiers.magnet_range`, `Session._attract()` |
| sfx | one sound effect, synthesized by code, named for the game event that plays it | `tools/build_sfx.py`, `sfx/`, `Sound.FILES` in `app/sound.gd` |
| signal | an event the core announces without knowing who listens | `ate_fruit`, `powerup_collected`, `powerup_expired`, `crashed` in `core/session.gd` |


## Where things live

The rules live in `core/`, the drawing and sound live in `app/`, and the models and sounds are made by scripts in `tools/`.

Event gets from the rules to the screen in two ways:
1. **State.** `main.gd` keeps a clock and calls `session.tick()`. The core decides how fasttime runs (`session.tick_scale()`), and `main.gd` only keeps the clock. After each tick it reads what the session holds (the body, the fruit, the pickup, the active powerups, the score) and draws it. Key presses go the other way: `main.gd` turns a key into `session.steer()`.
2. **Signals.** One-time events are announced by `Session` as signals. `Sound.listen()` connects to them and plays the matching sound. The core never imports `Sound`.

## Adding a tile kind

1. Add a row to Board.TILES and indecate if it is a solid or not
2. Add a function in tools/build_art.py 
3. Run deno task art to render it and deno task preview to preview it
4. If there are rules add rule logic to session.tick
5. Test

# Powerups
**What it is.** Every third fruit, one powerup pickup appears on a free cell. Driving the head onto it collects it, and it runs for a set number of ticks (each class sets its own `duration`). The pickup is picked at random from `Powerups.all()` with the session's seeded random generator, so a test can predict it. Taking the same powerup again refreshes its timer instead of stacking.

**How it works.** `Powerup` is an interface with one method, `apply(modifiers)`. A powerup changes the `Modifiers` it is handed, and `Session` rebuilds one `Modifiers` every tick from everything active. `Session` never asks which powerup it is looking at.

**Adding another.** Make a class in `core/powerups/` that extends `Powerup`, set its `id`, `title`, `duration`, and `color`, write `apply()`, and add the class to `Powerups.all()`. If it only uses knobs that already exist on `Modifiers`, nothing else changes, and `test_a_fourth_powerup_needs_only_registration` proves that with a powerup defined inside the test. A brand-new effect (like the wall bounce) needs one new knob on `Modifiers` and one rule in `Session` that reads it.

**Tests.** `tests/powerup_test.gd` covers each gear, the timer and the refresh, the pickup spawning after every third fruit, the signals, and the magnet. The bite and wall tests each come with a control test that shows the same situation ending the run without the powerup.

**Try it.** Run `deno task dev`, press an arrow key, and eat three fruits. A glowing pickup appears and the HUD lists the gear and its remaining ticks once you collect it.

## Patterns, and what they bought us

Command - turn queue in dragon
Flyweight - the shared meshes in main.gd
Type Object - Board.TITLES as data rather than a class per tile
Strategy - each powerup is a class behind one `apply(modifiers)` method
Observer - `Session` signals drive the sounds and the HUD

## Sound as code

**What it is.** Four sound effects, each made from math by `tools/build_sfx.py` (the standard library only, no downloads): sine waves that glide in pitch, a few harmonics, and a fixed-seed noise burst for the crash, shaped by an envelope. Running the script twice writes identical files, so a sound can be reviewed in a diff and tuned by changing a number.

## One idea we carried over

Idea: Keeping core seperate from framework
Problem: rules tanged with renderin change be tested without a window
Practice: a seperated core with a adapter with a gate that checks it
Mechanism: RefCounted instead of Nodes
What changed: running the core headless got easier, since there is no browser or DOM to fake and the whole suite runs in a few seconds. Enforcing the boundary got harder: GDScript has no import graph to restrict, and every class_name is global, so the gate has to be a text scan that ignores comments and strings. 

## Sources we relied on

Claims about how Godot or Blender behaves, checked against the documentation for the
versions we run (Godot 4.7, Blender 5.2). Add a row when a decision depends on one.

| Claim | Source (link) | How we checked it |
| _what the tool does_ | _manual page or source file_ | _what we ran or looked at_ |
| glTF exporter copies a principled BSDF's unconnected base color into glTF material | https://docs.blender.org/manual/en/latest/addons/scene_gltf2.html | set skin, hat, and fruit colors in `tools/build_art.py`, ran deno task art and verified in deno task ci and den otask dev |

