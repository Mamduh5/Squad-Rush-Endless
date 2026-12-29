# Squad Rush Endless: design

A 3D auto-shooter for Roblox. Your squad runs down a road and shoots by itself; you only steer. Grow the squad through gates and crates, beat the Brute, upgrade, continue. There is no last stage. The world, models, interface and code are original; only the genre idea (the army-growing shooter seen in mobile ads) is borrowed.

## Loop

Prepare, run a stage (about 35 to 70 seconds), fight the Brute, collect coins, upgrade, next stage. One sheet shows the result, the upgrades, the weapons and a single large button for the next stage.

## Rules

- **Steering** is the only control: mouse position, touch drag, A/D or arrows, gamepad stick. Space, Enter or gamepad A starts a stage.
- **Army** is a number. At most 45 soldiers are drawn; the badge shows the true count.
- **Gates** span the road, and the squad's centre decides which one counts. Each row resolves once. Division rounds down. A gate never leaves fewer than 1 soldier. Two gates of the same kind in a row always differ by at least half. The best number is not always the best route: packs wait behind some, barricades stand in front of others.
- **Crates** show their reward and durability. Shoot one open for soldiers or +25% power for the rest of the stage. Walking into an unopened crate costs soldiers.
- **Barricades** cannot be shot. Go around.
- **Enemies** are one type. Each costs soldiers when it reaches the squad. Weak stragglers fill the road between fights. The **Brute** is the larger version and ends every stage; every fifth stage is an elite with a tougher one.
- **Weapons**: Rifle (long range, accurate), Shotgun (250 coins, short wide blasts that go through one target), Machine Gun (900 coins, medium range, fast and inaccurate). Bought once, kept forever.
- **Coins** are the only currency. Defeat never removes progress. Retreating or leaving mid-stage pays nothing.

## Formulas

All numbers are in `Rules.luau` and `Stage.luau`. `s` is the stage, `L` an upgrade level.

| Quantity | Formula |
|---|---|
| Firepower | army^0.75, so growth always helps without running away |
| Starting army | 5, then ×1.1 rounded and at least +1 per level |
| Army price | 40 × 1.19^L |
| Weapon damage | +8% per level; relative strength = 1.08^(L − (s − 1)) |
| Damage price | max(20, 95 × 1.16^(L − (s − 1))) × scale |
| scale | (9 + s) / 10 |
| Victory | 100 × scale × (1.5 if elite) × (1 + 0.5 × surviving share of the expected army) |
| Defeat | 50 × scale × progress, nothing below 20% progress |
| Difficulty | 0.55 + 0.45 × (1 − 1 / (1 + (s − 1) / 8)) + {0, 0.03, 0.08, 0, 0.3} by position in each five stages |

**How they relate.** The generator walks through a stage tracking an *expected army*: it starts at the army a player reaches by spending 40% of ordinary income on army size, and moves with each gate, crate and fight. Enemy health is written in seconds of fire from that expected army, times difficulty. Gate and crate rewards are fractions of it. So numbers grow forever while the length and shape of a fight stay human.

Damage is priced by how far ahead of the stage you are. Keeping pace costs roughly the same share of income at any stage, and getting far ahead becomes expensive. Falling behind makes catching up cheap.

Difficulty never looks at what the player has bought. Buying upgrades always makes the same stage easier.

## Endless generation

`Stage.generate(stage, relief)` is a pure function of stage number, generator version and relief. It draws 7 to 13 *beats* from ten kinds (horde, gates, guarded gates, crate pair, bait, barricades, squeeze, toll, rush, recovery), with rules about order: a rush or toll is followed by recovery, rows of gates never touch, no more than two beats pass without a gate. Each beat then rolls positions, formation, gate types and values. The same stage always gives the same layout, so a retry is the same problem.

**Fairness.** Before a stage is offered, geometry is checked (rows cover the road, the widest squad fits past every obstacle, obstacles are apart, all numbers valid), then an imperfect reference player with *expected* upgrades and a rifle plays it. It must win three times before losing twice; an elite twice before losing three times. A stage that fails is regenerated 15% easier per attempt, at most five times, then a much easier fallback is used. The process always ends. The accepted relief is sent to the client so both build the same stage.

`Stage.VERSION` is stored with each profile. Changing the output for existing stages needs a new version.

## Numerical range

Stages 1 to 1,000,000,000,000 are supported and that is the cap. The army is capped at 10^15 and coins at 2^53 (about 9 × 10^15), because larger whole numbers are not exact in Luau. Army upgrades stop at level 400, where the 10^15 cap is reached first. At one stage a minute nobody reaches these limits.

## Authority and saving

The stage is one deterministic simulation at 60 steps per second. The client runs it at once and sends only its steering, one byte per step. The server replays those bytes and decides the result, survivors and coins; it refuses input that arrives faster than real time. Prices, ownership and rewards exist only on the server.

A save is one small versioned record: stage, best stage, coins, army level, damage level, weapons, selected weapon, generator version, revision. A load that fails or cannot be understood is never written back, and a stale server cannot overwrite newer progress.

## Acceptance

Playable with mouse, keys and touch; gates and rewards correct; no final stage; stages differ; high-stage checks pass; bounded object counts; upgrades effective; three usable weapons; defeat and retry work; progress survives; no known blocking defects. Whether it is fun is the owner's call.

## CONDITIONAL FUTURE UPDATES — NOT ASSIGNED WORK

Ideas only. None is to be started without the owner's decision.

- **V1.0 Environment Variety**: more battlefields.
- **V2.0 Soldier Variety**: more soldier types.
- **V2.5 Enemy Variety**: more enemy types.
- Others: roguelite upgrades during a stage, co-op, special abilities.
