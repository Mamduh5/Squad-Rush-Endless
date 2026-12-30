# Progress

## Status

**V0.4, "Battlefield Evolution", is published privately as place version 80.** Checked on 2026-12-30: Roblox marks version 80 as published, the experience is still PRIVATE, and the scripts in the open place are identical to tag `v0.4-rc`. Branch `v0.4`, models in `models/v0.4-models.rbxm`. **The owner played it on a phone on 2026-12-30 and wanted to continue**, the first version of which they said so. They gave no details (stage reached, sound, smoothness, difficulty).

- Place `112856657506415`, universe `10796733910`. Restoring: `AGENTS.md`, "Recovery".
- Why V0.4: the owner played V0.3 on a phone on 2026-12-30. It worked, but **they still did not feel motivated to continue**. They rejected power cards and asked for better battlefields, encounters, army and combat.
- V0.4 changed that for the owner. Whether it does for new players is unknown: nobody else has played it.

## What V0.4 changed

- **Battlefields:** Study Desk and Toy Railway beside a refreshed bedroom, five stages each. Every stage crosses three stretches with their own road. 31 new models of our own.
- **Decisions:** dividers, bridges, block walls, trains, gates that count up while shot, red gates that buy power, skulls on strong packs, 22 encounter kinds.
- **Army:** a marching block that grows up to 60 drawn soldiers, tank at the front with soldiers beside it, avatar ahead, recruits run in, casualties tumble aside.
- **Combat:** visible volleys that grow with the army and turn orange after a power crate, layered sounds per weapon, bigger bursts, a fixed combo counter.
- **Brute:** larger and closer, every further hit costs more, he visibly gets angry at half health and comes apart in a rain of coins.
- **Result:** the cheering army first, then the sheet; it names the next elite and the next battlefield.

## Quality targets and results

| Target | Result (Studio, bots) |
|---|---|
| Thinking beats greed and habit | Average bot wins 83% weighing threats, 75% taking the biggest number, 53 to 61% always on one side |
| Steering matters, also for owners of good equipment | A squad that stops steering wins 0% (Shotgun), 50% (Shotgun + tank), 31% (Machine Gun + tank), 8% (Rocket + tank); steering well 93 to 100% |
| Few empty stretches | Nothing within reach for 8 of 52 s per stage; longest gap 3.6 s |
| Stage length | 45 to 60 s |
| Buying stays worthwhile | Average career to stage 50: 57 min, 13 defeats, all weapons by stage 39. Without ever buying a weapon: 113 min, 76 defeats |

Two rounds of independent review of recorded play (three reviewers) led to most of the changes above. The last one expected a phone player to want another stage "at least for the first cycle of battlefields" and was less sure after 15 to 20 stages. Its six defects were corrected afterwards; nobody independent has judged those corrections.

## Verified

| Area | Result |
|---|---|
| Server checks | 71 of 71 (saves of V0.1 and V0.2, receipts, failed loads, ranking, sped-up client, replay agreement) |
| Two real clients on one server | 0 failed |
| Layouts | Stages 1 to 1,500: 0 problems. Stages up to 10^8 can be won |
| New player on earned coins, keyboard, skill 0.6 | Stages 1 to 4 won, one defeat at 96% of stage 3 (before the last balance changes) |
| **Fixture** stages with real input | Won: 6 Rifle, 14 Shotgun + tank, 22 and 27 Machine Gun + tank, 25 Sniper + tank (phone, touch), 33 Rocket + tank, 1,000 Machine Gun + tank (second try) |
| Frame rate | Intel UHD 620, Studio: 42 to 54 fps in a full window, 52 to 54 in the upright phone view while recording. Worst frame 97 ms, usually about 50 |
| Snapshot | Same number of objects as in the place |

Footage: `build/footage/` (not in Git), four stages with sound.

## Known limitations

- Sound was only measured (no clipping) by the developer; the owner played with it but did not comment.
- Owners of Shotgun and tank are still safe between stages 9 and 24: about 7% of the army lost on the road, and standing still wins every second stage.
- Without buying weapons the game becomes a wall from about stage 25 (up to 14 tries).
- After stage 15 the three battlefields repeat in other light; after stage 41 every weapon is owned.
- Sideways, fights are smaller on the screen than upright.
- Frame rate in a full window is about the same as V0.3, not better. On the owner's phone V0.4 ran; its frame rate was not measured.
- Saves keep their format (schema 3). The generator is version 4, so known stages have new layouts.
- Going back to V0.2 is no longer possible without locking out saves of V0.3 and later.
- When a player's device draws only a few frames a second, others may see that avatar some studs short of where it stopped, until it moves again.
- Gem packs are not on sale (`AGENTS.md`, "Monetization"). Two real players in the published game are not confirmed yet.

## Checkpoints

`v0.1` prototype; `v0.2` published as version 44; `v0.3-rc` published as version 65; `9d1faae` desk slice, `817d18e` first review and railway, `9e52d41` second review; `v0.4-rc` saved as version 79, published as version 80. Models of every version are in `models/`.

## Decisions

- The server replays steering instead of trusting results. It costs a little server time and removes most cheating.
- Difficulty never reacts to what the player owns.
- The avatar leads the squad in battle as a local copy while the real one waits out of sight.
- Models are written as code and stored as our own meshes. No third-party models or scripts; sounds are from Roblox's licensed library (ProSoundEffects only).
- The tank's strength follows the stage, never the army.
- No power cards (owner, 2026-12-30).

## Next

Owner: choose the next improvement; nothing is assigned yet. Suggested: make stages 9 to 24 less safe for owners of Shotgun and tank, then let a few new players try it. Later: gem products and prices, a session with a second person.
