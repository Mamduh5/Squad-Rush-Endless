# Progress

## Status

Release candidate for private testing. The full loop works: prepare, play, win or lose, earn, upgrade, continue, without a last stage. The experience is **private**. It has been saved to Roblox but **not published**.

- Place `112856657506415`, universe `10796733910`. Scripts: this repository. Baked models: only in the place (`ReplicatedStorage.Assets`).
- Recovery: `git log` for scripts, the place's version history on Roblox for models.

## Checkpoints

1. `a234563` core combat, generator, progression, interface (place version 9)
2. `aec5304` bigger crowds, elites, portrait layout, save fix
3. Release candidate: closer fights, clearer gates, defeat freeze fixed, unit pools built ahead (`e56b83e`, place version 24)

## Verified (final rules unless noted)

| Area | Result |
|---|---|
| Server checks | 25 of 25: purchases, steering, sped-up client, rewards paid once, save and restore, failed or corrupt load, stale server. Runs on an in-memory store |
| Hostile client | Garbage on every live remote changed no coins, stage or upgrade; unknown actions are refused; spam is limited |
| Layouts | Stages 1 to 1,195 and 14 stages from 10,000 to 10^12: 0 problems |
| Played with real input, earned coins | Stages 1 to 10 in a row, mouse: Rifle, Shotgun from stage 6, Machine Gun from stage 8, one defeat at stage 8 and a retry. Earlier builds: keyboard, touch portrait and touch landscape, stage 1 each |
| Played with real input, **fixture** upgrades | Stage 1,000,000 and the stage after it, won. 12 defeats and 2 wins at stages 10 to 12, no script errors |
| Simulated only | 1, 5, 10, 25, 50, 100, 1,000, 10,000, 100,000, 1,000,000, 10^9, 10^12. A best-choice bot wins all; an average one wins 16 to 100% of tries |
| Simulated career, earned coins | Average bot: stage 28 in 28 minutes. Good bot: stage 41 in 41 minutes, no defeats. Weak bot: stage 26 in 30 minutes |
| Performance | Intel UHD 620, Studio: 29 to 50 fps at 1368x748. Stage 1,000,000: 39 to 40 fps, the same as an early stage. 1,208 workspace instances, up to 1,672 after both weapon unlocks. Memory did not grow over 10 stages |

## Known limitations

- Never run on a physical phone. Phone layouts were checked only in Studio's device simulator.
- Never saved to a live data store. Studio uses an in-memory one, so the first published session is the first real save.
- Nobody has judged the sound by ear. All clips load, and the recorded mix measures -21 LUFS without clipping.
- Nobody but bots has played it. Balance numbers come from bots.
- Occasional single slow frames of 0.1 to 0.3 s remain on this laptop; one of 1.4 s was seen while a video was being recorded. Cause not found.
- One battlefield look for every stage. Late stage 1 has some empty road.
- A skilled player who upgrades every time rarely loses before stage 40.
- Exact numbers end at stage 10^12, army 10^15.

## Defects found and fixed

- About a quarter of defeats froze the stage: two hits in the step that killed the last soldier. Reproduced headlessly (27 of 116 defeats). Fixed at the cause, and a failing effect can no longer stop a stage. Good bots had hidden it, so QA now also plays badly and reports script errors.
- Every live save would have failed (number out of range). Found by the server checks.
- Gates sometimes offered the same or nearly the same choice.

## Decisions

- The server replays steering instead of trusting results. It costs a little server time and removes most cheating.
- Bad stages are made easier, never harder, and player upgrades never influence difficulty.
- Bodies and weapons are built from parts in `tools/models.luau`; crates, barricades and scenery were generated for this project with Roblox's mesh generator. Sounds are from Roblox's licensed library: Pro Sound Effects, music "Battle Action" by Kosinus. No third-party models or scripts.

## Next

Owner: publish from Studio (File > Publish to Roblox; the experience is private), play it, ideally once on a phone, and decide whether it is fun. Confirm that progress survives leaving and rejoining.
