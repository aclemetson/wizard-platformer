# Wizard Platformer

3D collectathon platformer. Godot 4.8 standard build (not .NET), GDScript, Forward+.

If `docs/sundered-spire-handoff.md` exists, read it for the design. Everything in `docs/` is private and gitignored: this repo is public, so never commit it or copy story details from it into tracked files, commits or PRs.

## Layout

- `characters/base/`: `mage.tscn` (shared movement) and `camera_rig.tscn`. One folder per mage beside it.
- `characters/base/materials/`: shared look (skin, cloth, wood). A mage's `.glb` is dressed with these by `import_mage_model.gd`, matching Blender materials named `ES_<name>`.
- `characters/base/animations/`: `mage_moves.res`, the moves every rigged mage starts from. It is generated: edit the poses in `build_moves.gd` and run that script, never the `.res`. A mage with another build has their own script that extends it, like `characters/thicket/build_thicket_moves.gd`.
- `characters/<mage>/showcase.tscn`: run with F6 to see and play a finished mage in a forest clearing. All inherit `characters/base/showcase.tscn`.
- `combat/nature/`: Thicket's roots, vine and leaf bursts. `combat/burst.gd` runs every one-off burst.
- `characters/base/hanging_cloth.gd`: springs for cloaks, sleeves and anything else that hangs. A bone a script turns itself goes in the moves script's `free_bones`.
- `combat/illusion/`: Wraith's moths, smoke and see-through decoy look. `combat/bones/`: Mortis's skeleton helper, moved in code by `helper_look.gd`. `combat/light/`: Aria's light.
- `combat/fire/`: Ember's fire. Everything that burns uses `world/flame.gdshader`, so change the look there.
- `characters/<mage>/face_lab.tscn`: run with F6 to work on a mage's face. All inherit `characters/base/face_lab.tscn`. `characters/ember/campfire_talk.tscn` shows Ember's in a real shot.
- `characters/base/body_language.gd`: breathing, a posture for each mood and hands that move with the words. `BodyLanguage.give_to(model, busy_hands)` adds it in scenes; it isn't used while playing.
- `characters/<mage>/model/<mage>_empty_handed.tscn`: the mage for scenes, without staff or palm magic (`empty_handed.gd`). Their right hand is another mesh: `GripMesh` holds the staff, `FreeHandMesh` is open. Only these hands have finger joints that move.
- `characters/base/hand_language.gd`: hands that talk. `BodyLanguage.give_to()` adds it to an empty-handed mage. `POSES` say where a hand goes and the arm follows, so a new gesture works on every build: add its poses and steps there, and to `MOODS` if it should come by itself. Fingers open where they meet the table and hands go round mugs and over each other; `sleeve_depth` and `finger_depth` on the empty-handed mage say how thick they are. `cloth_on_table.gd` lays wide sleeves down. A modifier's pose can only be read on `skeleton_updated`.
- `characters/base/hair_follow.gd`: keeps hair and beards out of the clothes in every scene. Roots go with the head, ends lie on the chest and move around the arms; `materials/hair.gdshader` does the bending and `HairFollow.bend()` repeats it for the tests, so change them together. Each mage has a `<name>_hair_rest.res` beside their model: run `build_hair_rests.gd` after changing a model's clothes or hair. A cloak over the arms (`mantle_<material>.tres`, Thicket's) is laid on the sleeves by `materials/mantle.gdshader`.
- `characters/base/leaning_staff.gd`: a mage's staff put down in a scene, lantern and all.
- `characters/base/materials/human_skin.gdshader` and `eye.gdshader`: painted skin and a one-ball eye. Every mage and the mentor has their own `<name>_face.tres` and `<name>_eye.tres`, and skin textures beside their model. Their heads are shaped from MakeHuman's CC0 base mesh, so they all have the finer face shapes.
- `world/`: levels. `arena.tscn` is the test arena.
- `world/jungle/jungle.tscn`: the first real level, run with F6. Ten crystals, seven open the temple.
- `world/kit/`: reusable jungle pieces, puzzle scenes and `materials/`. Plants bend away from the mage (`foliage.gdshaderinc`, told where they are by `Party`). Models are dressed by `import_kit.gd`; Blender objects named `*-convcolonly` become their collision.
- `world/kit/ground.gd`: a `Ground` is shaped by its `GroundArea` and `GroundPath` children. After moving one, press Rebuild (or run `bake_ground.gd`), which saves the `GroundData`. `Scatter` strews one kit piece over a Ground, for looks only.
- `world/village/village.tscn`: a village at dusk with a pub to walk into, run with F6. Its kit is in `world/kit/village/`. `pub.tscn` is the furnished pub, shared with `pub_talk.tscn`.
- `world/kit/materials/wall.gdshader` ages outside walls (damp, cracks, bare brick); inside walls use plain `plaster`. Any two of the `cobbles_*` squares fit together, but only unturned.
- `characters/mentor/`: a mage who only appears in scenes, so there is a model, moves and a face lab but nothing to play.
- `world/talk/`: `Talk` acts out a conversation from a plain text file (`Ember (cocky, Wide): words, [shrug] words`), with models named like the speakers under `cast`. With `plays_itself` it is a cutscene: the script also holds the pauses, who cuts in, silent reactions and the shots, all described in `talk.gd`. `TalkCamera` finds a clear spot for each shot on the master camera's side (the first one under `cameras`), `Subtitles` lays words, bars and fades over it. `world/village/pub_talk.tscn` is an example, with practice lines only: real story lines stay out of this repo until they may be public.
- Pacing a cutscene: start wide and save close shots for a turn, show who hears a line as well as who says it, and leave a silence where a reaction belongs.
- `world/level.gd`: counts crystals, opens the gate, and puts a fallen mage back in the last `LevelArea` they entered. Each `LevelArea` has its own title, fog and light.
- `combat/`: abilities, projectiles, targets.
- `enemies/`: one folder per enemy, on a shared `enemy.gd` (behaviour) and `enemy_look.gd` (animation in code, no rig). `enemies/showcase.tscn` is a clearing to fight them in: run with F6. Enemy models are dressed like the mages', from `characters/base/materials/`.
- `enemies/boss.gd`: an enemy fought in phases, only hurt while `open`. `BossFight` places one, starts it over after a defeat (`keeps_phase` goes on with the phase reached, for testing) and clears away what it left; `ui/boss_bar.tscn` shows its health. `enemies/guardian/guardian_arena.tscn` (F6, Z/X/C pick the phase) is the first: Ember's fire, Thicket's roots, then Aria's light open it. `guardian_look.gd` shows what can be done about it in the colour of the mage who can do it, and `guardian_hints.gd` holds what the mages call out through `ui/callout.tscn` (practice lines). Anything heavy calls `shake` on the `camera_rigs` group.
- `game/`: what belongs to the whole game. `Settings` (sound, graphics, keys) and `Progress` (the saved game) are static, so any script can use them. `places.gd` lists what the title screen can open: add new levels there.
- `ui/title_screen.tscn` is the main scene. `pause_menu.tscn` is part of `hud.tscn`; put it in any other scene that is watched or played. `Curtain.go(path)` changes scene behind a fade. All menus use `menu_theme.tres`.
- `audio/sound.gd`: `Sound.at(node, &"name")` plays an effect at a place, `Sound.ui()` a flat one, `Sound.music()` fades the music over. A name stands for `assets/sounds/<name>_1.ogg`, `_2` and so on, with its loudness in `BANK`. A `Burst` names its `sound`, an `AttackCaster` too, and an enemy its `voice`. Loops that belong to a place (birds, water, fire) are `AudioStreamPlayer`s in the scene on the Surroundings bus; `SceneMusic` gives a scene its music. `Surface` says what is underfoot: put a new wooden kit piece in its list, and shallow water in the `water` group.
- Sounds must be CC0, with their source in `assets/sounds/CREDITS.md`. `assets/music/build_music.py` and `build_guardian_music.py` compose the music: edit and run them, never the `.ogg`.
- `ui/`, `assets/` (fonts with their licences), `tests/`

## Conventions

- Every mage scene inherits `mage.tscn`. Shared movement stays in `mage.gd`.
- Abilities are small separate scenes or scripts, not logic inside the character.
- Abilities find what they affect through groups (`damageable`, `burnable`, `growable`), so any mage's ability can work on any object.
- The camera rig lives in the level, not in a mage. `party.gd` holds the mages; `Party.active` is the only one in the world, the rest are hidden and disabled.
- `damageable` objects have `take_damage(amount, knockback)`, `burnable` ones have `burn()`, `growable` ones have `grow()`, `purifiable` ones have `purify()`, `snareable` ones have `snare(duration)`, `charmable` ones have `charm(duration)`. `living` marks what skeletons fight. Enemies chase the `lures` group before mages. An optional `AimPoint` child tells aim assist where to shoot.
- Buttons: `attack` is the staff swing every mage shares (free), `special` is the mage's own attack, `ability` is their learned ability.
- The staff swing is a combo: a list of `SwingStep`s on `StaffSwing`, one per press, each naming its own animation. Every mage has their own list and their own `swing_*` moves: Ember 1-2-3, Thicket two heavy blows, Wraith four quick ones with a whirl, Aria jabs and a turn that pushes back, Mortis reaps that pull in (`push` below 0). `whirl` spins the model, not the mage. `test_combo.gd` checks that they are about equally strong. Early steps push lightly so the next one still reaches.
- `dodge` is a free move all mages share (`characters/base/dodge.gd`): same reach and timing, but each mage's own animation. Ground only, and it can't lengthen a jump. `Mage.is_untouchable()` says when nothing can hurt.
- An enemy overrides `_act()` and names what it is doing in `state`; its look reads that and never decides anything. Every attack has a windup that can be seen and dodged, and touching an enemy that isn't attacking is harmless. Stray magic glows hot pink in all of them.
- An enemy too wide for its middle to be reached sets `girth`; whatever measures reach takes off `Enemy.girth_of(target)`.
- `breakable` objects have `smash(heading)` (a charging Rootback does it), `lightable` ones have `light_up()` (Aria's light burst). Doors extend `SinkingDoor`.
- An `EnemySpawn` with `respawn_delay` 0 stays beaten, and `sleeps_beyond` rests its enemy while the mage is far away. Use both in levels.
- Ledges only a vine should reach need steep sides: check that nobody can jump up the bank beside them.
- Mortis's special raises his skeleton and sends it (free while it is out). His ability is `combat/bone_shield.gd`: set `mage.guard` to anything with `absorb()` and it takes hits before the party's health does.
- `combat/vanish.gd`: a dodge makes Wraith `is_unseen`, so enemies can't target her. Whatever looks for mages must skip an unseen one.
- Things Aria's light knocks out of the air are in `swattable` and have `swat()`.
- Swings and specials extend `AttackCaster` (cooldown, mana, buffering, aim assist). Thrown ones use `ProjectileCaster` with a `Projectile` subclass.
- Abilities that work on a nearby patch use `PatchCaster` with a group and a method name.
- `Progress` is only on when the game starts from the title screen: a level run with F6 is always fresh and saves nothing. `world/level_memory.gd` lists what a level remembers. Anything new that stays solved needs a signal there and a `restore()` that shows it as already done.
- Read the player's choices with `Settings.read(&"name")`. Small plants follow the graphics setting through `Scatter.thin_out()`; trees never do.
- Only `GameSpeed` sets `Engine.time_scale`. Code that must run at normal speed divides `delta` by it.
- `MageWheel` takes input in `_input`, so spells and the camera must keep using `_unhandled_input`.
- Health belongs to the `Party`, not to one mage.
- Spells pay through `mage.mana.spend(cost)`. Each mage has their own mana.
- Skeletons share the mages' physics layer, so plates feel them. Decoys don't: illusions weigh nothing. Anything only a real mage may trigger checks `body is Mage`.
- Mage meshes are on render layer 2, so the landing shadow decal skips them.
- Physics layers: 1 world, 2 mages, 3 props (mages and fireballs hit them, the camera passes through), 4 ghost walls (block everyone but Mortis and skeletons), 5 illusions (decoys).
- Wraith's `DecoyCaster` pauses the tree while the player walks the decoy: only it, the camera and `ProjectionView` go on (`PROCESS_MODE_ALWAYS`), and they stop while `PauseMenu.is_any_open`. A decoy can only be left where there is ground within `footing_depth`; over a gap it goes back to the last ground it crossed. `Mage.wait_for_release()` keeps a held stick from walking the mage off afterwards.
- Reach limits puzzles depend on: jump about 5 m, Ember's jump and dash under 10 m, decoy swap 13 steps (metres walked, corners too) from the ground. Check bypasses when moving blocks.
- Target look: soft, film-like stylized characters. The arena stays primitives. It must run on integrated graphics.
- Faces go through `MageFace` (`express`, `say`, `look_target`). Every mage model needs `HeadPivot`, `FaceMesh`, `EyeballL` and `EyeballR`, and the same face shape names. `resting` on the face is what a mage looks like when neutral. A face with more shapes also gets `FINER` on top of `EXPRESSIONS`. `liveliness` 0 holds a face still, for tests.
- Bodies move through `MageAnimator`, which reads the mage's state and its `acted` signal. An `AttackCaster` names its animation in `move`. Rigged models share one set of bone names, so they can share the moves. Animation never decides gameplay: hits and movement stay in code.
- Model imports keep `generate_lods` and `ensure_tangents` off: LODs break up the eyes, and the models have no UVs.
- Commit the `.uid` files Godot generates.

## Checks

Run this before committing (`godot` is the Godot console executable; GitHub runs the same for every PR):

    godot --headless --path . --import
    GODOT=/path/to/godot tests/run_all.sh

One suite alone:

    godot --headless --fixed-fps 60 --path . --script res://tests/test_movement.gd

`tests/run_all.sh` picks up every `tests/test_*.gd`. A suite prints `ALL PASSED` at the end; a script error counts as a failure. Tests must not touch the player's own files: point `Progress.file` and `Settings.file` elsewhere.

## Git

Branch from `develop` and open PRs into it. `main` is for releases.
