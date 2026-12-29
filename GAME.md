# Squad Rush Endless: design

A 3D auto-shooter for Roblox. Your avatar leads a squad down a road; everyone shoots by themselves and you only steer. Grow the squad through gates and crates, beat the Brute, spend the coins, go further. There is no last stage. The world, models, interface and code are original; only the genre idea (the army-growing shooter seen in mobile ads) is borrowed.

## Loop

Play, earn coins, meet resistance, upgrade, become stronger, pass the stage that stopped you. Everyone meets in a small shared lobby; every stage (about 35 to 75 seconds) is fought alone. After a stage: buy the next upgrade on the result sheet, continue at once, or go back to the lobby.

## Lobby

Players walk around as their own avatars, followed by as many soldiers as they own (up to nine are drawn), with their best stage over their heads. Five places, each opened by walking onto its pad or with a button: weapon shop, army camp (permanent upgrades), gem shop, Top 100 wall, battle gate. The gate shows who is fighting and where. A battlefield exists only on its own player's device, so nobody can see, enter or affect another player's fight.

## Permanent and temporary

| Permanent (saved) | Only for the stage |
|---|---|
| Coins, gems, highest stage | Soldiers from gates and crates |
| Weapons owned, weapon equipped | +25% power from crates |
| Starting squad, weapon damage | Casualties |
| Gem boosts | Progress along the road |

## Rules

- **Steering** is the only control in a stage: mouse, touch drag, A/D or arrows, gamepad stick.
- **Army** is a number. At most 45 soldiers are drawn; the badge shows the true count.
- **Gates** span the road, and the squad's centre decides which one counts. Each row resolves once. Division rounds down. A gate never leaves fewer than 1 soldier. The best number is not always the best route: packs wait behind some, barricades stand in front of others.
- **Crates** show their reward and durability. Shoot one open for soldiers or +25% power. Walking into an unopened crate costs soldiers.
- **Barricades** cannot be shot. Go around.
- **Enemies** are one type. Each costs soldiers when it reaches the squad and drops coins when shot.
- **The Brute** ends every stage. He stops at a distance, marks one or two of the road's lanes red, and slams them (warning 1.25 s, later at least 0.8 s). Being hit costs a large share of the squad. Dodging stuns him for 1.8 s, during which he takes double damage. After seven attacks every slam covers two lanes, so a fight always ends. Every fifth stage is an elite with a tougher Brute.
- **Weapons**, bought once with coins: Rifle (free; longest range, accurate), Shotgun (300; short wide blasts that pierce and push back), Machine Gun (1,200; fast, medium range, +40% against crates and the Brute).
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
| Victory bonus | 50 x scale x (1.6 if elite) x (0.8 + 0.4 x surviving share of the expected army) |
| Difficulty | (0.47 + 1 - 1 / (1 + (s - 1) / 11)) x {0.94, 1, 1.05, 1, 1.14} by position in each five stages |
| Expected weapon | 1, rising to 1.35 between stages 4 and 18 |

**How they relate.** The generator walks through a stage tracking an *expected army*: it starts at the army a player reaches by spending 35% of ordinary income on it, and moves with each gate, crate and fight. Enemy health is written in seconds of fire from that expected army, times difficulty. Gate and crate rewards are fractions of it. So numbers grow forever while the length and shape of a fight stay human.

Damage is priced by how far ahead of the stage you are: keeping pace costs roughly the same share of income at any stage, getting far ahead becomes expensive, catching up is cheap. Difficulty never looks at what the player has bought, so an upgrade always makes the same stage easier.

## Gems

Optional. Free source: 10 gems for the first victory over each elite stage. Paid source: three packs of 80, 240 and 600 gems (not on sale until the owner creates them). Gems buy only permanent boosts, three levels each at 60, 120 and 240 gems:

| Boost | Per level | Full |
|---|---|---|
| Reinforcements, starting soldiers | +8% (at least +1 soldier) | +24% |
| Sharpshooters, weapon damage | +6% | +18% |
| Coin Magnet, coins from every stage | +20% | +60% |

Everything costs 1,260 gems together. No random rewards, energy, timers, discounts or automatic prompts. The game is balanced without gems.

## Top 100

One global ranking by highest completed stage. A score comes only from a saved profile on the server and can only rise. Each server reads the list every 90 seconds. Players outside the list see their own best and that they are not in it, never an invented rank. The panel says that purchased boosts count too: it measures progress, not pure skill.

## Endless generation

`Stage.generate(stage, relief)` is a pure function of stage number, generator version and relief. It draws 7 to 13 *beats* from ten kinds (horde, gates, guarded gates, crate pair, bait, barricades, squeeze, toll, rush, recovery), with rules about order. Each beat then rolls positions, formation, gate types and values. The same stage always gives the same layout, so a retry is the same problem.

**Fairness.** Before a stage is offered, geometry is checked (rows cover the road, the widest squad fits past every obstacle, obstacles are apart, all numbers valid), then an imperfect reference player with *expected* upgrades and a rifle plays it. It must win three times before losing twice; an elite twice before losing three times. A stage that fails is regenerated 15% easier per attempt, at most five times, then a much easier fallback is used. The process always ends. The accepted relief is sent to the client so both build the same stage.

`Stage.VERSION` is stored with each profile. Changing the output for existing stages needs a new version.

## Numerical range

Stages 1 to 1,000,000,000,000 are supported and that is the cap. The army is capped at 10^15 and coins at 2^53 (about 9 × 10^15), because larger whole numbers are not exact in Luau. Army upgrades stop at level 400, where the 10^15 cap is reached first. At one stage a minute nobody reaches these limits.

## Authority and saving

A stage is one deterministic simulation at 60 steps per second. The client runs it at once and sends only its steering, one byte per step. The server replays those bytes and decides the result, survivors, coins and gems; it refuses input that arrives faster than real time. Prices, ownership, boosts and rewards exist only on the server.

A save is one small versioned record (schema 2; schema 1 is upgraded on load and keeps everything). A load that fails or cannot be understood is never written back, and a stale server cannot overwrite newer progress. A gem purchase is granted only from a Roblox receipt, stored with the receipt's id in the same save, and confirmed to Roblox only after that save.

## Acceptance

Two players share the lobby and fight separately; purchases, weapons and upgrades persist and are felt; temporary rewards reset; the Brute can be dodged and punishes standing still; stages differ and never end; high-stage checks pass; bounded object counts; defeat and retry work; no known blocking defects. Whether players want to return is the owner's call.

## CONDITIONAL FUTURE UPDATES — NOT ASSIGNED WORK

Ideas only. None is to be started without the owner's decision.

- **V1.0 Environment Variety**: more battlefields.
- **V2.0 Soldier Variety**: more soldier types.
- **V2.5 Enemy Variety**: more enemy types.
- Others: roguelite upgrades during a stage, co-op, special abilities.
