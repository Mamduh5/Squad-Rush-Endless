# Progress

## Status

**V0.3, "Toy Army", is published privately as place version 65.** Checked in Roblox's record on 2026-12-30: version 65 is the published one and the experience is still PRIVATE. Branch `v0.3`, tag `v0.3-rc`, models in `models/v0.3-models.rbxm`. The owner approved the art style on 2026-12-29 and asked for the rest to be built without further art questions.

- Place `112856657506415`, universe `10796733910`. Restoring: `AGENTS.md`, "Recovery".
- **The owner played the published V0.3 on a phone on 2026-12-30: it worked, and they want more.** They gave no details per item (sounds, difficulty, smoothness). V0.1 and V0.2 were played on a phone on 2026-12-29; V0.2 worked but did not motivate them to continue.

## What V0.3 changed

Everything visible is new: toy soldiers, five toy weapons, tank, wind-up enemies, Brute, bedroom battlefield, headquarters, interface. New in play: Sniper, Rocket Launcher, support tank, Runner, Heavy, Brute routines, five new encounter kinds, armory with comparable stats, next unlock always in view.

## Checkpoints

1. Tag `v0.1`: accepted prototype; `models/v0.1-assets.rbxm`
2. Tag `v0.2`: published as place version 44; `models/v0.2-models.rbxm`
3. `35165b8` art sample, `eeadb80` rules, `90830ba` headquarters and all visuals, `e7f9f29` gate and tank fixes
4. Tag `v0.3-rc`: published as place version 65

## Verified in V0.3 (all in Studio)

| Area | Result |
|---|---|
| Server checks | 71 of 71: V0.2 saves keep everything, tank bought once and saved, arrives at its place and resets, new weapons, client and server agree, Brute ends cleanly, plus all V0.2 checks (receipts, failed loads, ranking, sped-up client) |
| Two real clients on one server | 17 of 17: see each other, different stages at once, own results and records, ranked on the wall |
| Layouts | Stages 1 to 1,200 and 5 up to 10^12: 0 problems. Every Brute routine punishes standing still and can be dodged |
| New player, real touch input, earned coins | Stages 1 to 8 won in a row |
| Same, never steering well, never upgrading | Wins stage 1, stuck at stage 2 |
| **Fixture** stages with real input | 9 Shotgun + tank, 16 Rocket Launcher, 18 Machine Gun + tank won; 13 Sniper + tank lost |
| Frame rate | Intel UHD 620, Studio: 40 to 46 fps in a full window, 58 to 60 in a phone-sized view. Worst single frame 102 ms |
| Snapshot | Restored over the place: identical |

Simulated careers on earned coins to stage 45 (bots, not people; one run each):

| Player | Defeats | Time |
|---|---|---|
| Never upgrades | stuck at stage 5 | |
| Weak | 21 | 60 min |
| Average | 14 | 52 min |
| Good / excellent | 8 / 9 | 48 min |

These four were run before the tank's final numbers. With them, over 8 runs each, an average player has about 6 defeats when buying the tank second and about 8 without it. Typical unlocks: Shotgun at stage 6, tank 13, Machine Gun 15 to 21, Sniper about 30, Rocket Launcher about 41.

Stage wins with everything at the expected level (stages 1 to 43, good and average bots): Sniper and Rocket Launcher 93%, Shotgun 84%, Machine Gun 71%, Rifle with tank 71%, Rifle 25%.

## Known limitations

- The owner has not commented on the new sounds; they were chosen by description and length from Roblox's licensed library.
- From about stage 13 the Rifle alone falls behind. That is meant as the push towards the armory, but it may feel hard to someone who saves for something expensive.
- After stage 41 every weapon is owned; what remains is damage, army, gems and rank.
- One battlefield look with changing colours. The lobby is quiet with one player.
- When a player's device draws only a few frames a second, others may see that avatar some studs short of where it stopped, until it moves again. The server has the right place. Our code does not move other avatars; probably Roblox's replication.
- Frame rate in a full window is about the same as V0.2, not better.
- **Going back to V0.2 now that V0.3 is published:** saves written by V0.3 (schema 3) are not understood by V0.2. It leaves them untouched, but those players could not save until V0.3 returns.
- Gem packs are not on sale; the products do not exist (`AGENTS.md`, "Monetization"). No real purchase was ever made. Two real players in the published game are not confirmed yet.
- Four or five superseded "Toy ..." meshes remain unused in the owner's account.

## Defects found and fixed in V0.3

- Since V0.1: a gate counted when the squad's centre reached it, while the avatar runs up to 7 studs ahead. Running through +6 and then steering away could give the other gate. A new player lost stage 1 six times this way in a test. Gates now count for the avatar.
- The tank at its first price and strength made careers slightly worse. It is now cheaper (900), fires faster and hits wider.
- Pictures and models appeared late after joining; the toys are now fetched first.

## Decisions

- The server replays steering instead of trusting results. It costs a little server time and removes most cheating.
- Difficulty never reacts to what the player owns.
- The avatar leads the squad in battle as a local copy while the real one waits out of sight, so nothing of a fight is shared.
- Models are written as code and stored as our own meshes. No third-party models or scripts; sounds are from Roblox's licensed library.
- The tank's strength follows the stage, never the army.

## Next

Owner: choose the next improvement; nothing is assigned yet. Later: gem products and prices, a session with a second person.
