# Progress

## Status

**V0.3, "Toy Army", is at its art checkpoint (branch `v0.3`): waiting for the owner's decision on the style.** A playable art sample exists: soldier, five weapons, support tank, Grunt, Brute with elite crown, bedroom battlefield, gates, crates, HUD, and one section of the headquarters (`Workspace.ToyHQ`, not connected to the working lobby).
- Only for show so far: the tank (deals no damage; appears in a playtest only with `workspace:SetAttribute("ToyTank", true)`), Sniper and Rocket Launcher (models only), the prices and labels in the headquarters.
- The 65 models are mesh assets in the owner's account, built by `tools/toy/` (`bake`, then `publish`) and listed in `tools/toy/assets.luau`. `tools/toy/restore.luau` rebuilds `ReplicatedStorage.Toy` from that list. The place itself has **not** been saved with this work; its newest saved version is still V0.2.
- Seen in fixture playtests, one run each: stages 9 and 12 won, elite 10 (rifle) and elite 15 (machine gun) lost, no script errors, 41 to 52 fps.

**V0.2, "The Roblox Experience Update", is published for private testing.** The owner published it on 2026-12-29 as place version 41, and the same day version 44, which fixes the second Brute (below). Roblox's record shows the experience as **private**.

- The owner played V0.1 on a physical phone on 2026-12-29: technically accepted, but it felt like a browser game inside Roblox. V0.2 answers that. **The owner then played the published V0.2 on a physical phone the same day and reports that it worked.** Phone model, frame rate and session length were not recorded.
- Place `112856657506415`, universe `10796733910`. Restoring: `AGENTS.md`, "Recovery".

## Checkpoints

1. Tag `v0.1`: accepted prototype; models in `models/v0.1-assets.rbxm`
2. `2d7ee04` combat rules, `50eefa1` saves, gems, receipts, ranking, `e8fc18b` models, lobby, shops, interface
3. Release candidate V0.2 (place version 40, published as 41); models in `models/v0.2-models.rbxm`

## Verified in V0.2 (all in Studio)

| Area | Result |
|---|---|
| Two real clients on one server | 16 of 16: see each other's avatar and squad, walk to the shops, fight different stages at once, one wins while the other loses, own rewards and records, both back in the lobby, ranked on the wall |
| Server checks | 54 of 54: purchases, equipping, boosts, steering, sped-up client, rewards paid once, V0.1 saves upgraded, failed or corrupt loads, stale server, receipts (repeated, unknown, failed save), ranking |
| Layouts | Stages 1 to 1,200 and 8 stages up to 10^12: 0 problems |
| Played with real input, earned coins | Stages 1 to 4 won (3 at the third try), elite 5 lost twice |
| Played with real input, **fixture** start at stage 5 | Buying and equipping the Shotgun, upgrades, two boosts, stages 5 to 10: 6 wins, 6 defeats, five of them at elite 10. Mouse, touch, keyboard |
| Playing badly | No steering skill, no upgrades: loses stage 1 to the Brute three times out of three. Standing still at stage 6: loses |
| Repeats | 11 stages and retries with trips to the lobby: object count and script memory did not grow |
| Frame rate | Intel UHD 620, Studio: 40 to 57 fps (V0.1: 33 to 45), 57 to 60 in a phone-sized view. Game scripts take under 1 ms of a frame of about 20 ms |

Simulated careers on earned coins up to stage 40 (bots, not people):

| Player | Defeats | Time |
|---|---|---|
| Never upgrades | stuck at stage 5 | |
| Upgrades only the squad | stuck at stage 7 | |
| Weak, normal upgrades | 29 | 55 min |
| Average | 16, the first at stage 7, at most 5 tries on one stage | 43 min |
| Good | 7 | 37 min |
| Excellent | 3 | 35 min |
| Good with every boost at level 1 / 3 | 3 / 2 | |

## Known limitations

- Confirmed by the owner in the published game (2026-12-29): progress survives leaving and rejoining, and the Top 100 shows the right name, picture and best stage (with the owner's own entry; a long list has not been seen live). Not confirmed yet: two real players in the published game, and real purchase receipts, which ran only against in-memory stores.
- Gem packs are not on sale; the products do not exist yet (`AGENTS.md`, "Monetization"). No real purchase has been made.
- The lobby music was chosen by its description and has not been heard by anyone here.
- All balance numbers come from bots. Elite 10 is a steep wall for a rifle without extra upgrades.
- Single slow frames of 0.1 to 0.4 s still occur now and then. The worst coincided with Studio's memory being swapped out on this 16 GB laptop, and scripts were not the cost, so memory pressure is the likely cause, not proven.
- One battlefield look for every stage. With one player the lobby is quiet: nothing to do there except shop and compare.

## Defects found and fixed in V0.2

- Roblox's player list lay over the shop's close button, so a shop opened from its pad could not be closed on narrower windows. The list now hides while a shop is open.
- The V0.1 Brute almost never hit anyone (2 of 51 fights) and was only a health bar. Rebuilt around dodging.
- Found by the owner in the published V0.2, present since V0.1: after the Brute died, a second one rose from the ground. The simulation stops in the step that kills him, so he stayed on the list of living enemies and was drawn afresh. Dead enemies are no longer drawn, and the QA player now reports more than one Brute.
- Phone layouts: buttons overlapped the thumbstick and jump button.

## Decisions

- The server replays steering instead of trusting results. It costs a little server time and removes most cheating.
- Difficulty never reacts to what the player owns.
- The avatar leads the squad in battle as a local copy while the real one waits out of sight, so nothing of a fight is shared.
- Bodies and weapons are built from parts in `tools/models.luau`; crates, barricades and scenery were generated for this project with Roblox's mesh generator. Sounds are from Roblox's licensed library. No third-party models or scripts.

## Next

Owner: play the published build with a second person, say whether elite 10 motivates or frustrates, and decide on gem products and prices.
