# Squad Rush Endless: working rules

Read `GAME.md` for the design and `PROGRESS.md` for the current state. Those three files are the whole documentation system; keep them short and true. `store/` holds the store pictures and `RELEASE.md`, the owner's steps for products, store page, age rating and release.

## Authority

- The real place is `placeId 112856657506415`, `universeId 10796733910`. Check both before editing. Never modify other Studio places.
- **The game is public since 2026-12-30: every publication reaches real players and needs the owner's OK.**
- Allowed without asking: routine decisions, edits, tests, local commits, saving this place.
- Ask the owner first: public release, pushing Git anywhere, spending money or Robux, new permissions or credentials, untrusted installs, material product changes.
- Leave the owner's mouse, keyboard and desktop alone. Simulate play with the engine's `VirtualInput`. Computer Use is only for authorized saving or publishing when no tool can do it.
- `.mcp.json` belongs to the owner. Do not edit or commit it.
- One writer at a time. If a significant defect survives two real attempts, get an independent diagnosis. Cut or defer optional work that becomes expensive.
- Nothing under "Conditional future updates" in `GAME.md` is assigned work.

## Source of truth

`src/` holds every script and mirrors the Roblox tree. Edit files, then sync; never edit scripts in Studio. Models live in the place: `ReplicatedStorage.Toy` (every soldier, enemy, weapon and toy; see Toys) and `Workspace.Lobby` (the headquarters, rebuilt by running `tools/lobby.luau`). After changing them, save the place and make a new snapshot (see Recovery).

| Path | Role |
|---|---|
| `src/ReplicatedStorage/Shared` | Rules (all numbers), Rng, Sim, Stage generator, Bot, Places, Products |
| `src/ServerScriptService/Server` | Profiles, Session, Purchases, Board (Top 100), remotes |
| `src/StarterPlayer/StarterPlayerScripts/Client` | Loop, Lobby, Menus (lobby and shops), Hud (battle and result), Leader (avatar in battle), units, effects, props, world, audio, Ui toolkit |
| `src/place.json` | Place settings applied by the sync |
| `tools/` | Sync server and script, local build, lobby, model snapshots; `tools/toy/` makes the toys |
| `models/` | Recovery snapshots of the models |
| `qa/` | Development-only checks; see `qa/README.md` |

## Sync server

The owner authorized a read-only file server for this project. It binds to 127.0.0.1 only, always answers at `http://localhost` (port 80, because Studio's Assistant allowlist takes host names without ports), and serves only `src/`, `tools/*.luau` and `qa/**/*.luau`.

Start or restart (it exits at once if one is already running):

```
python tools/sync.py
```

Then in Studio Edit mode, through `execute_luau`:

```lua
return loadstring(game:GetService("HttpService"):GetAsync("http://localhost/file/tools/sync.luau"))(false)
```

Pass `true` to add the QA helpers for a playtest. **Always sync with `false` before saving or publishing**; that removes them. The published game never refers to this server and `HttpEnabled` stays false.

## Toys

All models are our own, written as code and stored as mesh assets in the owner's account. Run the files of `tools/toy/` in Edit the way the sync script is run:

1. `kit` is the builder; `guns`, `units`, `things` and `places` (desk, railway, road pieces), `bosses` and `shops` hold the models. After an edit run `bake` with a list of names (`({"GunRifle"})`), then `show`, and look at `Workspace.ToyShow` near z = -600.
2. `publish` uploads what was baked. Every upload is a new permanent asset, so publish only finished models. Put the new ids into `assets.luau`, set the folder's `Count` attribute to the number of toys (the client waits for that many), delete `Workspace.ToyShow`.
3. `restore` rebuilds the whole folder from `assets.luau`.

A baked model that was not published looks right in Edit but is missing in a playtest and broken after reopening. If Studio's 3D view turns white after much baking, close Studio completely and open the place again; reopening the place alone does not help.

## Verifying

1. After generator or balance changes run `qa/layouts.luau`, `qa/stages.luau`, `qa/choices.luau` and `qa/danger.luau` in Edit.
2. After server changes run `ServerTest.checks()` in a playtest on the Server.
3. After changes to the lobby, session or remotes run the two-player test (`qa/README.md`).
4. After anything visible, watch `QA.Player` play and look at captures. A passing check is not evidence that the game feels good.
5. Changing the generator's output for an existing stage requires a new `Stage.VERSION` once the game is public.

Studio sessions use an in-memory profile store, so tests can never touch live data.

## Recovery

A playable game is the scripts of a commit plus a model snapshot of the same version.

1. `git checkout <commit or tag>` (`v0.1` prototype, `v0.2` Roblox Experience, `v0.3-rc` Toy Army, `v0.4-rc` Battlefield Evolution, `v0.5-rc2` Public Release Update, the published one), then sync with `false`.
2. `python tools/snapshot.py restore v0.5-models` (`v0.4-models`, `v0.3-models`, `v0.2-models`, `v0.1-assets`), then in Edit run `tools/restore.luau` the way the sync script is run, with `true` to replace or `false` to only compare. Delete `tools/restore.luau` afterwards. Without the server: in Studio, insert the `.rbxm` from a file, then move `Toy` (before V0.3: `Assets`) to ReplicatedStorage and `Lobby` to Workspace. Going back to V0.2, also delete `ReplicatedStorage.Toy`.
3. Save. Roblox also keeps the place's own version history; version 96 is the published V0.5, 80 V0.4, 65 V0.3, 44 V0.2, 25 the V0.1 the owner tested on a phone.

New snapshot, in Edit: `SerializationService:SerializeInstancesAsync({ReplicatedStorage.Toy, workspace.Lobby})`, `EncodingService:CompressBuffer(…, Zstd, 19)`, `Base64Encode`, keep the text in `_G.snap`, return it in pieces of 95,000 characters as `S<n>|…|E`, then run `python tools/snapshot.py <name> <folder with the saved pieces> <pieces>`.

## Monetization

The Robux shop sells six developer products: three coin packs and three gem packs. Their ids are in `src/ReplicatedStorage/Shared/Products.luau`, and a second time in `ServerTest` so that a mix-up is noticed. An id of 0 switches a pack off ("Not on sale yet", never granted). The shop reads prices from Roblox; never write a price into the game, because Roblox changes it by region. Real-money purchases are untested (owner's decision, `PROGRESS.md`).

`QA` preview of the shop with example prices: `qa/README.md`. Never grant coins or gems for Robux anywhere except in `Purchases.handler`. Never reuse an id for a different amount.

Store pictures: `tools/poster.luau` poses the models for the icon and the product pictures; run it without a name afterwards to remove the scene.

Commit locally at each playable checkpoint. Keep captures, recordings, `build/`, credentials and generated data out of Git.
