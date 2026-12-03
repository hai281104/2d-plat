# STRIKE PROTOCOL

A fast-paced **2D Martial Arts Parkour Action-Platformer** built in **Haxe + Heaps.io** (HashLink DirectX & SDL), driven by 22 high-FPS character animation sheets (`res/sprites/Male_spritesheet_*.png`).

## Features

- **Full Parkour Movement**: Run, jump, double-jump, coyote time, jump buffering, variable jump height, crouch & crouch-walk, **wall-slide & wall-jump** on grip walls, **climbable ropes**, one-way catwalks, and **invincible dodge rolls** with holographic afterimages (capable of attack-canceling).
- **Martial Arts Combat System**:
  - **4-Hit Punch Combo** (`J` / `Z` / Left Click): Jab → Cross → Uppercut → Heavy Straight Finisher.
  - **3-Hit Kick & Guard-Break Combo** (`K` / `X` / Right Click): Low Sweep → High Snap Kick → **360° Spinning Tornado Kick** (breaks enemy energy shields and hits both sides; also usable in mid-air!).
  - **Backstab CRITs** (`1.5×` damage when striking foes from behind), hitstop impact freezes, screen shake, and directional camera bumps.
  - **Rally HP** (recover recently lost HP by striking enemies aggressively) & **Focus Surge** (`F` / `Q` to consume Focus energy and heal).
- **3 Multi-Tier Cyber-Dojo Sectors**:
  1. **Sector 01 — Neon Rooftops**: Rooftop catwalks, hanging climbable cable, security lever unlocking the exit laser gate.
  2. **Sector 02 — Cyber Foundry**: Wall-jump chimney shaft, rope crossings over plasma hazards, dual security switches.
  3. **Sector 03 — Obsidian Spire**: Grand multi-tier arena culminating in the 2-phase **Apex Master Boss** fight.
- **4 Enemy Archetypes**: *Striker*, *Bruiser* (frontal Energy Shield — dodge behind or Spin Kick to Guard Break), *Acrobat* (evasive dodge rolls & leaps), and the *Apex Master* boss.

## Controls

| Action | Keys |
| :--- | :--- |
| Move Left / Right | `A` / `D` or `Left` / `Right` |
| Jump / Double-Jump / Wall-Jump | `Space` / `W` / `Up` |
| Climb Rope | `W` / `S` (or `Up` / `Down`) while overlapping a hanging cable |
| Crouch / Drop Through Catwalk | `S` / `Down` (`S + Space` on catwalks) |
| 4-Hit Punch Combo | `J` / `Z` / Left Mouse Button |
| 3-Hit Kick & Shield-Break Spin | `K` / `X` / Right Mouse Button |
| Dodge Roll (i-frames) | `Shift` / `L` / `C` |
| Interact (Pull Lever / Exit Portal) | `E` |
| Focus Surge Heal (50+ Focus) | `F` / `Q` |
| Pause | `Esc` |

## Build & Run

Requires [Haxe 4.3+](https://haxe.org/), [HashLink](https://hashlink.haxe.org/), and `heaps` + `hldx` (Windows DirectX) or `hlsdl` (SDL/OpenGL).

```powershell
# DirectX (Windows)
haxe build.dx.hxml
hl bin/strike_protocol_dx.hl

# SDL / OpenGL (cross-platform)
haxe build.sdl.hxml
hl bin/strike_protocol.hl
```

On Windows with the local toolchain, you can also run `run.cmd`.

## Credits

- Character animation template sheets by [Pixel Moon Studio](https://pixel-moon-studio.itch.io/).
- Engine: [Heaps.io](https://heaps.io/).
