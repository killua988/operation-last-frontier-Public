# OPERATION: LAST FRONTIER

Playable Godot 4.x third-person Battle Royale prototype.

## Included in this build
- Procedurally generated 240m x 240m combat zone with buildings, roads, tree cover, rocks, water channel and bridge.
- Third-person player with movement, camera look, jump, crouch, hitscan rifle, magazine, reserve ammo and reload.
- 19 AI opponents that wander, pursue, strafe and fire at the player.
- Loot pickups replenish ammunition.
- Shrinking safe zone and damage outside it.
- Win/loss condition and mobile HUD with touch movement/look plus on-screen action buttons.
- Desktop keyboard/mouse support for testing.

## Run
1. Install Godot 4.3 or newer.
2. Open `project.godot` in Godot.
3. Press F6/F5 (Run Project).

## Android export
Install Android export templates matching your Godot version, Android SDK, JDK 17+ and configure Editor Settings > Export > Android. Add an Android export preset and export APK. The project is configured for landscape orientation and the GL Compatibility renderer.

## Controls
Desktop: WASD move, mouse look, left mouse fire, R reload, Space jump, C crouch, Escape release mouse.
Touch: left lower area drag to move; right side drag to look; FIRE, JUMP, CROUCH, AIM and RELOAD buttons.

## Known prototype limits
This is an early playable vertical slice, not an AAA production or online multiplayer release. Models are procedural original placeholder-quality assets; AI uses lightweight steering and probabilistic hits rather than navmesh tactics. There is no aircraft/parachute sequence, vehicle system, network multiplayer, audio suite, skeletal animation, or Android APK in this source package yet. The safe zone currently shrinks around the map centre. Next milestones are proper art assets/animation, navmesh AI, parachute deployment, loot/inventory UI, vehicles, audio, performance profiling and server-authoritative multiplayer.


## v0.2 update
- Bots now select nearby opponents, including other bots, instead of focusing only on the player.
- Bots use line-of-sight ray checks before firing, so solid walls and buildings can block shots.
- Combat movement includes approach, retreat and strafing behavior.
- Kill count only increases when the player gets the elimination.
- Added a brief damage flash to bot/player models.
- Bot navigation is still lightweight steering, not full cover-aware tactical AI.


## v0.3 — Loot, weapons and survival inventory
- Added three weapon classes: rifle, shotgun (8-pellet spread), and DMR (high damage, slower fire).
- Weapon ownership, separate magazines and reserve ammo, per-weapon reload times.
- World pickups now include rifle ammo, medkits, armor, shotgun and DMR crates.
- Medkits restore up to 55 health; armor absorbs part of incoming damage.
- HUD shows active weapon, ammo, armor and medkit count; touch buttons and keyboard 1/2/3/H support weapon switching and healing.
- Pickups are collected by walking into them.
- Still a prototype: no full backpack UI, attachments, weapon animations, sounds, or runtime-tested Android APK.
