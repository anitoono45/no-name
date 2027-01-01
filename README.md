# PURPLE GALAXY

An anime-styled, futuristic **3D open-world** game built with **Godot 4.4.1** (GDScript, mobile renderer).
Everything in the world — city, sky, characters, UI, music — is generated procedurally in code, so the
project has **no binary assets** and builds a standalone Android APK from a fresh clone.

> Download the APK from the [latest release](../../releases/latest) (`PurpleGalaxy.apk`, arm64-v8a).

---

## The world

| District | What is there |
| --- | --- |
| **Central Megacity** | 100–330 m towers with podiums, neon crowns, rooftop pads, sky park, plazas |
| **Mountain Region** | Hoshizora Peaks heightfields (up to 430 m), onsen resort, observatory, pine forests |
| **Residential City** | Sakura-lined streets, houses, apartment blocks, your **estate** |
| **Industrial City** | Factories, warehouses, chimneys, container yards, cargo lanes |
| **Waterfront District** | Marina promenade, beach, sea, **Abyss City** transit to the underwater dome |
| **Spaceport** | Terminal, gates, launch pads, the Ascension Spire space elevator |
| **Orbit** | Orbital Station Hikari at 4 200 m with its own deck, station interior and return lift |
| **Underwater** | Abyss City dome interior beneath the sea floor |

A **128 m chunk streaming system** builds only what is around the player, merges all geometry per
material into a handful of meshes per chunk (batched draw calls), and unloads anything far away.

## Gameplay systems (all functional, not decorative)

* **Player** — third-person CharacterBody controller, capsule collision, walk/sprint/jump, animated
  procedural anime character (hair style, outfit, colors, visor, cape), footstep audio.
* **Flying vehicles** — summon with `F`, cockpit/third-person camera, throttle/boost, vertical
  thrust, landing, speed & altitude instruments. The vehicle is saved with its model and paint color
  and can be bought/recolored in the garage.
* **Aerial traffic** — 34 AI flyers on 250+ lanes across 7 altitude bands (from street level to
  170 m), lane following with gap braking, lane switching, docking at pads, recycling around the player.
* **Citizens** — 22 LOD citizens outdoors with schedules (work / lunch / home hours), sidewalk
  navigation, plus interior staff and customers generated from `npc_station` markers.
* **Interiors** — 17 enterable interior kinds (mall, office, hotel, restaurant, hospital, university,
  school, lab, spaceport, station, submarine dome, apartment, house, factory, onsen, observatory,
  elevator terminal). Enter through the glowing door prompt; interiors have their own NPCs,
  furniture, automatic doors, elevators/escalators and exits.
* **Luxury mansions** — 6 styles, four floors + basement, buy/own, interior customisation, smart-home
  panel with an AI assistant, security system, garage (buy & paint vehicles), staff you hire.
* **Space elevator** — ride from the Ascension Spire to Orbital Station Hikari (4 200 m) and back.
* **Shopping** — mall boutiques, ramen shop and street vendors open a purchase UI with inventory.
* **Day/night + weather** — 25-minute day cycle driving sky, sun, fog and emissive window intensity;
  clear / cloudy / rain / storm / snow / fog with GPU rain particles and wet-road shading.
* **Living night city** — neon signs, holo billboards, window glow, traffic lights and street lamps
  that follow the time of day.
* **Map & navigation** — interactive world map (drag/zoom, districts, POIs, fast travel) and a
  rotating minimap with roads, POIs, traffic pads and the player arrow.
* **Audio** — fully procedural: per-district synth OST, ambience beds, footsteps, doors, lifts,
  vehicle engines, UI blips, thunder.

## Controls

| Action | Keyboard / Mouse | Touch |
| --- | --- | --- |
| Move | `W A S D` | left stick |
| Look | mouse / `Q` `E` | right side drag |
| Jump | `Space` | `J` |
| Sprint | `Shift` | `S` |
| Interact | `E` | `E` pad |
| Vehicle | `F` | `V` pad |
| Boost / ascend / descend | `Shift` / `Space` / `Ctrl` | `↑` / `↓` pads |
| World map | `M` | `MAP` button |
| Pause menu | `Esc` | `MENU` button |

## Project layout

```
project.godot            Godot 4.4 config (mobile renderer, landscape, autoloads)
src/core/                engine plumbing: geometry batching, materials, saves, audio, hub, boot
src/world/               procedural city: terrain, buildings, landmarks, chunks, interiors, props
src/systems/             environment (sky/weather/time), mansion system
src/actors/              player, vehicles, traffic, NPCs, character mesh
src/ui/                  UI kit, title screen, HUD, minimap, touch controls, panels
src/game/                game_world.gd — assembles the live game and owns interactions
shaders/                 sky, facade, glass, holo, water, road, screen shaders
tools/smoke_test.gd      headless integration test (plays the game in CI)
.github/workflows/       Android build: parse → imports → smoke tests → APK → release
```

## Building

The APK is built by GitHub Actions on every push (`.github/workflows/android.yml`):

1. `gdparse` syntax gate on every script.
2. `godot --headless --import` (catches type/compile errors).
3. Headless title-screen run and a **gameplay smoke test** that actually plays the game:
   spawns, walks, enters interiors, flies, rides the space elevator, exercises interaction handlers
   and saves — asserting chunk streaming, NPC/traffic population, POIs and landing pads.
4. `--export-debug Android` → `build/purple-galaxy.apk` → artifact + GitHub Release asset.

To build locally: open the folder in Godot 4.4.1 and use *Project → Export → Android*
(Android SDK + JDK 17 required), or run:

```bash
godot --headless --path . --export-debug "Android" build/purple-galaxy.apk
```

## Testing phases

| Phase | Scope | Verification |
| --- | --- | --- |
| 1 | Core engine, procedural geometry, materials, saves, audio | script parse gate, import |
| 2 | World streaming, districts, terrain, roads, landmarks | headless import + chunk counts in smoke test |
| 3 | Player, vehicles, traffic, NPCs, interiors, mansions | gameplay smoke test (movement, interiors, flight) |
| 4 | UI, HUD, map, minimap, touch controls, panels | smoke test interaction handlers + manual review |
| 5 | Environment, weather, audio polish, Android export | export job producing the release APK |
