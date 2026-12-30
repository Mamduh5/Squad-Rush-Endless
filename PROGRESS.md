# Progress

## Status

**V0.5 is public since 2026-12-30.** The owner released it; the public page (checked signed out) shows it with a Play button, rated Mild, "Ages 16+" (Roblox's trial phase), Shooter / PvE Shooter, 12 players per server. Place version 96 was the published one at the last check, just before the release. Tag `v0.5-release` (same as `v0.5-rc2`), branch `v0.5`, models in `models/v0.5-models.rbxm`. The owner played it on a phone the same day: passed.

- Place `112856657506415`, universe `10796733910`. Restoring: `AGENTS.md`, "Recovery".
- The owner played V0.4 on a phone on 2026-12-30, wanted to continue, and decided to finish the game with V0.5: two bosses, a Robux shop, separate upgrade places, release preparation. No further version is planned.
- **Audience (owner, 2026-12-30): younger players are welcome as soon as Roblox allows it.** The game is not limited to 16+; Roblox's trial phase is. Requirements: `store/RELEASE.md`, step 7.

## What V0.5 added

- **Bosses:** the Destroyer (artillery tank, from stage 9) and the Automaton (wind-up robot, from stage 14) beside the Brute; own models, attacks, warnings, sounds, weak moments and deaths.
- **Headquarters:** armory, army camp, Boost Lab and Robux shop are four places with their own look, pads and buttons.
- **Robux shop:** six products, balances, each player's own price from Roblox. The owner created the products on 2026-12-30; their ids are in the game.
- **Purchases:** coins and gems from receipts only, stored with the receipt id, confirmed to Roblox after the save, repeated receipts recognised. A receipt that comes while the player is still joining waits for the profile.
- **Saving:** army and damage upgrades are saved within seconds, a quick rejoin waits for the old save, closing the server waits for running saves.
- **Store page:** icon, three thumbnails, six product pictures, text, questionnaire answers, release steps.

An independent review (visual, gameplay, purchases, then a second reviewer trying to refute the findings) confirmed 15 of 17 findings. All are corrected; the last one, the missing product ids, on 2026-12-30. The corrections were checked by the developer, not by the reviewers.

## Verified (Studio, bots)

| Area | Result |
|---|---|
| Server checks | 92 of 92: purchases, repeated and failed receipts, saves of V0.1, V0.2 and V0.4, ranking, cheating clients, all boss attacks |
| The six real products (no Robux spent) | Name, price and universe as planned; each id adds its own amount; repeated receipts add nothing; still there after rejoining on another server; a save outage neither loses nor doubles. Simulated receipts, in-memory store |
| Purchase window | Pressing Coin Stack opens Roblox's window with the right name and price. Buy and Cancel were not pressed: Roblox blocks scripted clicks there |
| Two real clients on one server | Separate fights, results and records correct. One run on a busy computer showed an avatar 13 studs short on the other screen; two repeats of the lobby part passed |
| Layouts | Stages 1 to 1,500: 0 problems |
| Bosses | A player who never moves always loses; perfect dodging won 6 of 6 against each new boss |
| Thinking beats habit | Average bot wins 90% weighing threats, 80% taking the biggest number, 65 to 73% always on one side |
| Career to stage 50, average skill | 55 min, 12 defeats, all weapons by about stage 41 |
| Real input, upright phone | Stages 14 to 17 won (14 at the second try) against the Destroyer, the Automaton and the Brute, no script errors |
| Frame rate | Intel UHD 620, simulated upright phone: 51 to 56 fps, and 42 to 47 (worst frame 193 ms) while other programs kept the computer busy |
| Release content | No test helpers, no foreign models, no development server, HTTP off |
| Snapshot | Same number of objects as in the place |

## Known limitations

- **Real-money purchases are UNTESTED.** The owner has no Robux and decided on 2026-12-30 that this does not block publication. The first real purchase will be a player's.
- Two real players in the published game are not confirmed yet.
- A squad with a tank that stops steering still wins 44 to 68% of its stages (V0.4: 8 to 50%); a Shotgun squad without the tank always loses.
- In a simulated Full HD window Studio managed only about 13 fps on the busy test computer. Not measured in the real Roblox client.
- Never tested with more than two players on one server. The server size is 12 (set on 2026-12-30, owner's choice; Roblox's default was 50).
- Sound was never heard by the developer.
- After stage 18 the three bosses and battlefields repeat in turn; after about stage 41 every weapon is owned. Without buying weapons the game becomes a wall from about stage 25.
- The generator is version 5, so known stages have new bosses and layouts. Saves keep their format (schema 3).
- When a device draws only a few frames a second, others may see that avatar some studs short until it moves again.

## Checkpoints

`v0.1`; `v0.2` published as version 44; `v0.3-rc` as 65; `v0.4-rc` as 80; `v0.5-rc` saved as version 94, `v0.5-rc2` (products on sale) published as 96. Models of every version are in `models/`.

## Decisions

- The server replays steering instead of trusting results. It costs a little server time and removes most cheating.
- Difficulty never reacts to what the player owns.
- The avatar leads the squad in battle as a local copy while the real one waits out of sight.
- Models are written as code and stored as our own meshes. No third-party models or scripts; sounds are from Roblox's licensed library (ProSoundEffects only).
- The tank's strength follows the stage, never the army.
- No power cards (owner, 2026-12-30).
- The store page shows one thumbnail, the Automaton; the other two stay in `store/` (owner, 2026-12-30).
- Pack prices: 49, 129 and 299 Robux, for coins and for gems (owner, 2026-12-30). Roblox's Managed Pricing is on: it lowers them by region, down to 30%, and may test other prices once there are enough sales.

## Next

No development is assigned. For the owner: play once with a second person, watch the first real sale, and follow `store/RELEASE.md`, step 7, for younger players.
