# LOST SIGNAL — 3D plan

Third-person 3D action game. Combat first (fast, readable, Dead Cells energy in 3D),
a light layer of survival. Same story and cast as the 2D build: Elijah Hayes and his
dog Bella, the crew (Ray, Mina, Jordan, Anna), a small town swallowed overnight by an
alien forest, and a signal nobody can explain.

## 1. Pillars
1. **Every fight is readable.** Enemies telegraph. Yellow glow = block or parry it.
   Red glow + "!" = unblockable, dodge it. You always lost because of something you saw.
2. **Aggression pays.** Rally HP (win back damage by hitting back fast), combo finisher
   crits, plunge attacks, parries that stagger. Turtling is safe but slow.
3. **Short loop, real stakes.** Head out from camp → push through a zone → clear its
   infested arenas → bring loot back → upgrade → push further.
4. **Survival is seasoning, not homework.** Gather a little, craft upgrades, build a
   camp. No hunger/thirst meters.

## 2. Camera and controls
Third-person, over-the-shoulder, orbit camera with soft lock and a hard lock-on.

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD | Left stick |
| Camera | Mouse | Right stick |
| Jump | Space | A |
| Dodge (i-frames) | Shift | B |
| Light attack (3-hit combo) | Left click / J | X |
| Heavy / charge attack | Hold left click | Hold X |
| Block / parry | Right click / K | LB |
| Lock-on | Tab / middle click | R3 |
| Plunge attack | Attack while airborne | X in the air |
| Bella: sic 'em | C | RB |
| Interact | E | Y |

## 3. Combat
- **Light combo:** jab, cross, hook. The hook is a crit (×1.5, breaks poise).
  Each hit steps you in and snaps you toward the nearest enemy in a cone.
- **Dodge:** short dash, 0.3 s i-frames, costs stamina. Cancels attack recovery.
- **Block:** cuts damage by 80 % for stamina. **Parry** (block within 0.18 s of a hit):
  no damage, attacker staggered ~1 s and takes damage.
- **Rally:** damage you take stays as an orange chunk on the HP bar for a moment;
  every hit you land wins some of it back.
- **Plunge:** attack in the air to crash down; area damage, always crits.
- **Poise:** small enemies stagger on every hit, big ones only after enough damage or a crit.
- **Hit-stop + camera shake** on every hit; bigger for crits and parries.
- Later: weapon slots (pipe, machete, Mina-built gauntlets), the alien guns from the
  2D build as secondary weapons, skills on cooldown (grenade, turret, Bella's tackle).

## 4. Enemies (from the 2D build)
| Enemy | Role | Signature |
|---|---|---|
| Skitter-Mite | swarm | small leap bite; plunge or low kick |
| Husk | basic melee | wind-up club swing (yellow) |
| Spitter | ranged / area | lobbed acid, burning puddle |
| Brute | heavy | unblockable charge (red), dazed after a miss |
| Elites (later) | | glowing versions with an extra move and better loot |
| Bosses (later) | | one per zone, e.g. the Crash Site Warden |

## 5. World
Hand-built zones joined by paths, not one huge open map (tighter, cheaper, better fights):
1. **The Woods** (where you wake up) — tutorial, mites, Ray's camp.
2. **Highway 9** — wrecked cars, Husks, Anna. First arena: The Overpass.
3. **Spore Field** — alien growth, Spitters. Second arena.
4. **Crash Site** — the ship, Brutes, Jordan, the first boss.
Each zone has 2–3 infested arenas (walls go up, waves, loot cache) that re-infest later.

## 6. Survival (built in the prototype)
- **Gather by hitting things:** trees → wood (they fall over), rocks → stone,
  bushes → fiber (purple berry bushes also give Glowfruit), cyan crystals → xenite.
  Everything grows back after a few minutes once you've walked away.
- **Hunger:** drains over ~9 minutes. Empty = you slowly lose HP (it never kills you).
  Q eats: cooked meat (+60 hunger) or Glowfruit (+30 HP). Mites and Brutes drop raw meat.
- **Campfires:** craft, cook, and set your respawn point. Ray's camp has one; build more.
- **Recipes:** bandage (3 fiber, F to use), cook meat (2 raw), nail bat (6 wood + 4 scrap,
  +40 % damage), xenite bat (5 xenite + 4 stone + 6 scrap, +80 %), campfire kit
  (5 wood + 4 stone, H to place), spike barricade (4 wood + 2 fiber, V to place).
- Later: thirst-free, but weather / night waves, camp walls and turrets, gear slots.

## 7. Crew (built in the prototype)
- **Bella:** follows, barks at threats, bites small enemies, "sic 'em" on C.
- **Ray** (Ray's camp): tank, heavy hooks. **Mina** (north of Highway 9): zapper, ranged
  bolts. **Jordan** (past the Overpass): brawler. **Anna** (east woods): fast striker.
- Talk to them (E) and they join, follow you in formation and pick their own targets
  (spreading out over different enemies). G = hold this spot / follow me.
- Enemies go after whoever is closest, so the crew draws heat off you.
- Downed crew get back up after 15 s, or right away if you help them (E).

## 8. Art pipeline (the big change from 2D)
The 2D art (SpriteCook) does not carry over: 3D needs models, rigs and animations.
- **Now (prototype):** greybox. Characters and enemies built from simple shapes in
  code and animated procedurally, so the combat can be tuned before any money is spent.
- **Style target:** stylised low-poly, purple/teal dusk, strong rim light and fog,
  readable silhouettes (think Hades / Sifu colouring, not realism).
- **Real models, options:**
  1. Commission a 3D artist for Elijah, Bella, the crew and 4 enemies
     (roughly the biggest cost of the project).
  2. Model in Blender yourself (free), animate with Mixamo (free, needs your account,
     humanoids only — Bella and the enemies need hand animation).
  3. Asset packs (CC0 / paid) for trees, rocks, cars and buildings; this session's
     network blocks the usual CC0 sites, so they'd be downloaded on your side.

## 9. Milestones to Steam
1. **Prototype (this):** movement, camera, combat, 3 enemies, an arena, Bella. Tune feel.
2. **Vertical slice:** one finished zone (The Woods → Highway 9) with real art, story
   beats, crafting, camp, first boss.
3. **Content:** all 4 zones, weapons, elites, bosses, upgrades.
4. **Polish + Steam:** controller support, settings, accessibility, achievements,
   store page, trailer, demo for Steam Next Fest.

## 10. What stays from the 2D build
Story, characters, dialogue, the enemy designs and their move sets, the arena idea,
rally / parry / crit / plunge rules, Bella's behaviour. The 2D project stays in
`lost-signal/` untouched.

## Look: 2D characters in a 3D world (2.5D)
Characters, Bella and enemies are the hand-drawn sprites from the 2D game, standing in the 3D world
as billboards (`scripts/SpriteRig.gd`). They face the camera, flip left/right with their facing, and
cast shadows. Characters without a full sprite set get procedural bob / wind-up / lunge until their
animations are drawn. Cast: Elijah (player, afro + purple puffer), Jordan (locs, black puffer),
Ray (construction worker), Mina (blue bob, overalls), Anna (orange coat, backpack).

## Combat feel (Dead Cells-style)
4-hit chain (jab, cross, hook, uppercut finisher), every press buffered, recovery cut at 60%,
dodge-cancel at any time, jump-cancel the recovery, attack queued out of a dodge, glide-in
magnetism to the nearest target, low kick on small enemies, bigger hitbox and knockback.
