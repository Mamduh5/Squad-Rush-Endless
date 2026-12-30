# Squad Rush Endless: design

A 3D auto-shooter for Roblox, played with a **toy army** in the rooms of a house. Your avatar leads a squad of plastic soldiers down a road of toys; everyone shoots by themselves and you only steer. Grow the squad through gates and crates, beat the boss, spend the coins, go further. There is no last stage. The world, models, interface and code are original; only the genre idea (the army-growing shooter seen in mobile ads) is borrowed.

## Loop

Play, earn coins, meet resistance, upgrade, become stronger, pass the stage that stopped you. Everyone meets in a small shared lobby; every stage (about 35 to 75 seconds) is fought alone. After a stage: buy the next upgrade on the result sheet, continue at once, or go back to the lobby.

## Lobby

The Toy Army headquarters: a ring of oversized toys around the arrival point. Players walk around as their own avatars, followed by as many soldiers as they own (up to nine are drawn), with their best stage over their heads. Every place opens by walking onto its pad or with a button: armory (weapons), tank bay (opens the armory at the tank), army camp (squad and damage, for coins), Boost Lab (permanent boosts, for gems), Robux shop (coin and gem packs), Top 100 board, battle fort. What is bought with Robux and what is bought with gems are separate places. All five weapons and the tank stand there full size with a price tag that turns to "Owned", so goals are visible before they can be bought. A board beside the fort shows who is fighting and where. A battlefield exists only on its own player's device, so nobody can see, enter or affect another player's fight.

## Permanent and temporary

| Permanent (saved) | Only for the stage |
|---|---|
| Coins, gems, highest stage | Soldiers from gates and crates |
| Weapons owned, weapon equipped | Extra power from crates (+25% to +50%) |
| The support tank, once bought | Its place in the stage: it joins anew every time |
| Starting squad, weapon damage | Casualties |
| Gem boosts | Progress along the road |

## Rules

- **Steering** is the only control in a stage: mouse, touch drag, A/D or arrows, gamepad stick.
- **Army** is a number. At most 60 soldiers are drawn, in a marching block that grows wider and longer (soldiers get slightly smaller above 30 and 45) and carries more flags; the badge shows the true count.
- **Gates** span the road. The one your avatar runs through counts, at that moment; the road in front of it lights up. Each row resolves once. Division rounds down. A gate never leaves fewer than 1 soldier. The best number is not always the best route: packs wait behind some, barricades stand in front of others. A **SHOOT ME!** gate counts up while it is shot, one step per projectile, and shows how far it can go. A red gate that leads to a power crate says so.
- **Crates** show their reward and durability. Shoot one open for soldiers, coins or power. Walking into an unopened crate costs soldiers; if it was more than half broken it still pays half.
- **The road itself** changes: a **divider** makes the squad choose a side (arrows announce it), a **bridge** is narrow, a **block wall** must be shot through at its weak place, a **train** (railway only) crosses after a red warning on its rails.
- **Packs** show their strength by their size, and a skull marks one stronger than its reward suggests.
- **Barricades** cannot be shot. Go around.
- **Enemies** are wind-up toys. Each costs soldiers when it reaches the squad and drops coins when shot. **Grunt**: the ordinary robot. **Runner** (from stage 4): a mouse, twice as fast, falls easily. **Heavy** (from stage 7): a walking safe, slow, takes five times the fire, bites three times as hard, often stands guard.
- **A boss** ends every stage: the Brute alone up to stage 8, the Destroyer at 9, 12 and 15, the Automaton at 14 and 17, and from 18 all three in turn. Every fifth stage is an elite with a tougher boss.
- **The Brute** stops at a distance, marks part of the road red, and slams it (warning 1.25 s, later at least 0.8 s). His routine depends on the stage: one lane; two lanes (from 6); the squad's whole side (from 8); a double slam that follows the squad (from 11); all of them (from 16). Elites start mixing earlier. Being hit costs a large share of the squad, and every further hit costs more (x1, x2.2, x3.5). Dodging stuns him for 1.8 s, during which he takes 60% more damage. At half health, in stages where his routine changes, he stops, roars, turns red and gets harder. After seven attacks every slam covers two lanes, so a fight always ends. Once a boss falls, nothing attacks any more.
- **The Destroyer**, an artillery tank, fires shells at red circles: one aimed shell, a hunt of three or four, two places at once, or a creeping row whose craters show where it is safe. After each attack his engine lies open and takes 60% more damage; then he drives to another place. He is a wide target and never stands behind walls.
- **The Automaton**, a wind-up robot, plays two attacks in a row (hammer blows on the outer lanes and the middle in turn, or a cogwheel rolling over most of the road, later also back) and then stands wound down, taking 80% more damage. While one lane is still to be hit, the next ones only show yellow edges; a red place stays red until it is over.
- **Warnings** are the same rule for every boss: what is painted is exactly what is hit, and MOVE! is only shouted for the place that is hit next.
- **Weapons**, bought once with coins and kept: Rifle (free; accurate, good range), Shotgun (300; short wide blasts that pierce and push back), Machine Gun (1,000; never stops, +40% against crates, Heavies and bosses), Sniper (2,200; longest range, each shot goes through five enemies in a row, slow), Rocket Launcher (3,600; hits everything around the impact, very slow, weak against one target: 35% less against crates, Heavies and bosses).
- **The support tank** (900 coins, kept) rolls in during the first seconds of every stage, drives at the front of the squad with soldiers on both sides and shells the thickest pack every 1.7 s. Its strength follows the stage and the player's weapon damage, never the army, so gates cannot multiply it. There is only ever one.
- Defeat never removes progress. Retreating or leaving mid-stage pays nothing.

## Formulas

All numbers are in `Rules.luau` and `Stage.luau`. `s` is the stage, `L` an upgrade level.

| Quantity | Formula |
|---|---|
| Firepower | army^0.75, so growth always helps without running away |
| Starting army | 5, then x1.1 rounded and at least +1 per level |
| Army price | 45 x 1.19^L |
| Weapon damage | +10% per level; relative strength = 1.1^(L - (s - 1)) |
| Damage price | max(26, 88 x 1.18^(L - (s - 1))) x scale |
| scale | (9 + s) / 10 |
| Coins from enemies | 60 x scale x share of enemies destroyed; kept after a defeat |
| Victory bonus | 75 x scale x (1.6 if elite) x (0.8 + 0.4 x surviving share of the expected army) |
| Difficulty | (0.59 + 0.6 x (1 - 1 / (1 + (s - 1) / 11))) x {0.94, 1, 1.05, 1, 1.14} by position in each five stages |
| Expected weapon | 1, +0.4 from stage 4 to 16, +0.4 to stage 40, +0.25 to stage 60 (better weapons and the tank) |

**How they relate.** The generator walks through a stage tracking an *expected army*: it starts at the army a player reaches by spending 35% of ordinary income on it, and moves with each gate, crate and fight. Enemy health is written in seconds of fire from that expected army, times difficulty. Gate and crate rewards are fractions of it. So numbers grow forever while the length and shape of a fight stay human.

Damage is priced by how far ahead of the stage you are: keeping pace costs roughly the same share of income at any stage, getting far ahead becomes expensive, catching up is cheap. Difficulty never looks at what the player has bought, so an upgrade always makes the same stage easier.

## Battlefields

Five stages each, in turn: **Bedroom Floor** (1 to 5), **Study Desk** (6 to 10), **Toy Railway** (11 to 15), then again in another light. Every stage crosses three stretches with their own road and a gateway with a name (such as Notebook, Cardboard Pass, Blueprint). The result sheet names the next elite and the next battlefield. Scenery stays beside the road; only dividers, bridges, walls, barricades and trains affect play. Signs over the road fade before they could cover it.

## Gems and the Robux shop

Optional. The Robux shop sells three coin packs (1,000, 3,500 and 9,000) and three gem packs (80, 240 and 600), nothing else, at 49, 129 and 299 Robux or less, depending on the player's region. For comparison, a won stage pays about 135 coins at stage 1 and 391 at stage 20.

Free gems: 10 for the first victory over each elite stage. Gems buy only permanent boosts, in the Boost Lab, three levels each at 60, 120 and 240 gems:

| Boost | Per level | Full |
|---|---|---|
| Reinforcements, starting soldiers | +8% (at least +1 soldier) | +24% |
| Sharpshooters, weapon damage | +6% | +18% |
| Coin Magnet, coins from every stage | +20% | +60% |

Everything costs 1,260 gems together. No random rewards, energy, timers, discounts or automatic prompts. The game is balanced without gems.

## Top 100

One global ranking by highest completed stage. A score comes only from a saved profile on the server and can only rise. Each server reads the list every 90 seconds. Players outside the list see their own best and that they are not in it, never an invented rank. The panel says that purchased boosts count too: it measures progress, not pure skill.

## Endless generation

`Stage.generate(stage, relief)` is a pure function of stage number, generator version and relief. It draws its *beats* from 22 kinds, in alternating roles: tests (horde, rush, stampede, siege, phalanx), decisions (charge, toll, gates, guard, guarded, greedy, detour, divided, duel, crossing) and changes of pace (walls, bridge, slalom, zipper, mice, coins, recovery). The road is empty for a moment before each big pack. The last gate before the Brute is small, so he meets the army that was earned. Each beat then rolls positions, formation, gate types and values. The same stage always gives the same layout, so a retry is the same problem.

**Fairness.** Before a stage is offered, geometry is checked (rows cover the road, the widest squad fits past every obstacle, obstacles are apart, all numbers valid), then an imperfect reference player with *expected* upgrades and a rifle plays it. An ordinary stage must fall to good play in two of three tries and to average play in one of two; an elite to good play twice in a row. A stage that fails is rebuilt and eased step by step, at most five times, then a much easier fallback is used. The process always ends. The accepted relief is sent to the client so both build the same stage.

`Stage.VERSION` is stored with each profile. Changing the output for existing stages needs a new version.

## Numerical range

Stages 1 to 1,000,000,000,000 are supported and that is the cap. The army is capped at 10^15 and coins at 2^53 (about 9 × 10^15), because larger whole numbers are not exact in Luau. Army upgrades stop at level 400, where the 10^15 cap is reached first. At one stage a minute nobody reaches these limits.

## Authority and saving

A stage is one deterministic simulation at 60 steps per second. The client runs it at once and sends only its steering, one byte per step. The server replays those bytes and decides the result, survivors, coins and gems; it refuses input that arrives faster than real time. Prices, ownership, boosts and rewards exist only on the server.

A save is one small versioned record (schema 3; older ones are upgraded on load and keep everything). A load that fails or cannot be understood is never written back, and a stale server cannot overwrite newer progress. A purchase is granted only from a Roblox receipt, stored with the receipt's id in the same save, and confirmed to Roblox only after that save.

## Acceptance

Two players share the lobby and fight separately; purchases, weapons and upgrades persist and are felt; temporary rewards reset; every boss can be dodged and punishes standing still; stages differ and never end; high-stage checks pass; bounded object counts; defeat and retry work; no known blocking defects. Whether players want to return is the owner's call.

## CONDITIONAL FUTURE UPDATES — NOT ASSIGNED WORK

Ideas only. None is to be started without the owner's decision.

- **V2.0 Soldier Variety**: more soldier types.
- **V2.5 Enemy Variety**: beyond Grunt, Runner and Heavy.
- Power cards during a stage were offered and rejected by the owner. Others: co-op, special abilities.
