# Nebula Drift

A 2D space exploration roguelike built in **Godot 4**. Procedural galaxy generation, dynamic combat system, and shader-based nebula visuals.

![Nebula Drift](https://img.shields.io/badge/Godot-4.6-blue?style=flat&logo=godot-engine)
![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Procedural Galaxy Generation** — Each run generates a unique galaxy with 12-24 star systems using seeded simplex noise with domain warping
- **Real-time Nebula Shaders** — Custom GLSL shaders with layered FBM noise, faction-colored nebulas, and twinkling starfields
- **Dynamic Faction AI** — 5 factions with territorial control, relationship tracking, and dynamic diplomacy based on player actions
- **Roguelike Permadeath** — Meta-progression system: credits unlock permanent upgrades that persist between runs
- **Multi-engineer Combat** — WASD movement, mouse/space shooting, boost ability, shields with recharge
- **4 Enemy Types** — Drones, Fighters, Bombers, and Elites with distinct AI behaviors
- **Procedural Loot** — Credits, fuel, shield cells, and scrap dropped by enemies

## Controls

| Key | Action |
|-----|--------|
| W / A / S / D | Move ship |
| Space / Left Click | Shoot |
| Shift | Boost (consumes fuel) |
| E | Interact (station) |
| M | Toggle galaxy map |
| Esc | Pause |

## Build & Run

1. Install [Godot 4.6+](https://godotengine.org/)
2. Open Godot, click **Import**, and select the `project.godot` file
3. Click **Import & Edit**
4. Press **F5** or click the play button to run

### Optional: Specific Seed
Enter a seed in the main menu to replay the same galaxy layout.

## Project Structure

```
nebula-drift/
├── scripts/
│   ├── galaxy_generator.gd    # Procedural galaxy with seeded noise
│   ├── game_manager.gd        # Run state, meta-progression, save/load
│   ├── player_ship.gd         # Movement, shooting, upgrades
│   ├── enemy_ship.gd          # 4 enemy types with AI
│   ├── faction_system.gd      # Diplomacy & faction relations
│   ├── projectile.gd          # Bullets (player & enemy)
│   ├── pickup.gd              # Loot drops
│   ├── star_system_spawner.gd # Spawns enemies/pickups per system
│   ├── hud.gd                 # UI, minimap, galaxy map
│   ├── camera_follow.gd       # Smooth camera with lookahead
│   └── main_menu.gd           # Title screen
├── scenes/
│   ├── main_menu.tscn
│   ├── main.tscn              # Gameplay scene
│   ├── player_ship.tscn
│   ├── enemy_ship.tscn
│   ├── projectile.tscn
│   ├── pickup.tscn
│   ├── station.tscn
│   └── jump_gate.tscn
├── shaders/
│   ├── nebula.gdshader        # Domain-warped FBM nebula
│   └── starfield.gdshader     # Parallax stars with twinkle
└── project.godot
```

## Meta-Progression Upgrades

Spend credits at stations to permanently upgrade:

| Upgrade | Effect per level (max 5) |
|---------|--------------------------|
| Hull Capacity | +20 max hull |
| Shield Capacity | +15 max shield |
| Weapon Damage | +5 damage |
| Weapon Fire Rate | -0.035s cooldown |
| Engine Speed | +30 max speed, +40 acceleration |
| Fuel Efficiency | +10 max fuel |
| Credit Multiplier | +20% credits earned |
| Scanner Range | +100px detection radius |

## License

MIT
