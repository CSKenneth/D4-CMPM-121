# Gomu-Gomu-no-Snake

Luffy's body stretches every time he eats a purple gomu gomu fruit. Eat fruit to grow your body, obtain gears that transform 
you in different ways, and don't hit the walls. A snake game in Godot with a One Piece theme, centering around specifcally Luffy.

**Play it:** [https://cskenneth.github.io/D4-CMPM-121/]

![Screenshot of Gomu-Gomu-no-Snake](image.png)

## The game

Luffy lives on a ship deck. His neck is the snake: a straw-hat head in front and his body at the tail. Every fruit makes the neck longer, which lets him reach the next one.

## How to play
- Arrow keys steer. The game waits for your first key before anything moves.
- Eat the purple fruit to grow and score.
- Crates are walls. Hitting one, or biting your own neck, ends the run.
- Enter (or Space) starts a new run after a crash.
- Every third fruit drops a gear. Drive the head onto it to collect it. The HUD lists what is running and for how many ticks.

| Gear | What it does |
| --- | --- |
| Gear Second | everything moves twice as fast, and fruit is worth double |
| Rubber Body | you can cross your own body |
| Gear Third | four extra segments per fruit, and a wider body |
| Gear Fourth | faster, a Haki-black body, and walls bounce you aside |
| Gear Fifth | very fast, extra limbs, a white body, walls bounce, you pass through yourself, and fruit and gears fly toward you |

## Run it
deno task setup 
deno task dev
deno task test 
deno task ci 
deno task build
deno task preview
deno task art 
deno task kit 
deno task doctor 

## Requirements
Needs Deno and uv. First deno task setup and deno task art download half a gigabyte per computer. Use Wi-Fi

## Add a tile kind
1. Add a row to `Board.TILES` in `core/board.gd` 
2. Add a builder function in `tools/build_art.py` and list it in that file's `TILES`.
3. Run `deno task art`, then `deno task kit` to look at it.
4. Put it on the board in `Board.bordered()`, and add any rule it needs to `Session.tick()`.
5. Add a test and run `deno task ci`

## How it is built
The rules live in `core/` and know nothing about the screen, so `deno task test` runs them with no window. `app/` draws and plays sounds. Models and sounds are made by scripts in `tools/`. 