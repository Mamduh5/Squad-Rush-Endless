# Squad Rush Endless: working rules

Read `GAME.md` for the design and `PROGRESS.md` for the current state. Those three files are the whole documentation system; keep them short and true.

## Authority

- The real place is `placeId 112856657506415`, `universeId 10796733910`. Check both before editing. Never modify other Studio places.
- Allowed without asking: routine decisions, edits, tests, local commits, saving this place, private or restricted publication for testing.
- Ask the owner first: public release, pushing Git anywhere, spending money or Robux, new permissions or credentials, untrusted installs, material product changes.
- Leave the owner's mouse, keyboard and desktop alone. Simulate play with the engine's `VirtualInput`. Computer Use is only for authorized saving or publishing when no tool can do it.
- `.mcp.json` belongs to the owner. Do not edit or commit it.
- One writer at a time. If a significant defect survives two real attempts, get an independent diagnosis. Cut or defer optional work that becomes expensive.
- Nothing under "Conditional future updates" in `GAME.md` is assigned work.

## Source of truth

`src/` holds every script and mirrors the Roblox tree. Edit files, then sync; never edit scripts in Studio. Models live in the place: `ReplicatedStorage.Assets` (soldiers, enemies and weapons baked by `tools/models.luau`; scenery generated once) and `Workspace.Lobby` (rebuilt by running `tools/lobby.luau`). After changing them, save the place and make a new snapshot (see Recovery).

| Path | Role |
|---|---|
| `src/ReplicatedStorage/Shared` | Rules (all numbers), Rng, Sim, Stage generator, Bot, Places, Products |
| `src/ServerScriptService/Server` | Profiles, Session, Purchases, Board (Top 100), remotes |
| `src/StarterPlayer/StarterPlayerScripts/Client` | Loop, Lobby, Menus (lobby and shops), Hud (battle and result), Leader (avatar in battle), units, effects, props, world, audio, Ui toolkit |
| `src/place.json` | Place settings applied by the sync |
| `tools/` | Sync server and script, local build, model baking, lobby, model snapshots |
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

## Verifying

1. After generator or balance changes run `qa/layouts.luau` and `qa/stages.luau` in Edit.
2. After server changes run `ServerTest.checks()` in a playtest on the Server.
3. After changes to the lobby, session or remotes run the two-player test (`qa/README.md`).
4. After anything visible, watch `QA.Player` play and look at captures. A passing check is not evidence that the game feels good.
5. Changing the generator's output for an existing stage requires a new `Stage.VERSION` once the game is public.

Studio sessions use an in-memory profile store, so tests can never touch live data.

## Recovery

A playable game is the scripts of a commit plus a model snapshot of the same version.

1. `git checkout <commit or tag>` (`v0.1` is the accepted prototype), then sync with `false`.
2. `python tools/snapshot.py restore v0.2-models` (or `v0.1-assets`), then in Edit run `tools/restore.luau` the way the sync script is run, with `true` to replace or `false` to only compare. Delete `tools/restore.luau` afterwards. Without the server: in Studio, insert the `.rbxm` from a file, then move `Assets` to ReplicatedStorage and `Lobby` to Workspace.
3. Save. Roblox also keeps the place's own version history; version 41 is the published V0.2, 25 is the V0.1 the owner tested on a phone.

New snapshot, in Edit: `SerializationService:SerializeInstancesAsync({ReplicatedStorage.Assets, workspace.Lobby})`, `EncodingService:CompressBuffer(…, Zstd, 19)`, `Base64Encode`, keep the text in `_G.snap`, return it in pieces of 95,000 characters as `S<n>|…|E`, then run `python tools/snapshot.py <name> <folder with the saved pieces> <pieces>`.

## Monetization

Gem packs are off while their ids in `src/ReplicatedStorage/Shared/Products.luau` are 0: the shop says "Not on sale yet" and the server cannot grant them. To switch them on (owner's decision and prices):

1. Creator Hub, the experience, Monetization, Developer Products: create one product each for 80, 240 and 600 gems and choose its price.
2. Put the three product ids into `Products.luau`, sync with `false`, save, publish. The shop reads the price from Roblox.
3. Buy the smallest pack once in the published game and rejoin to confirm that the gems stayed. This costs real Robux, so the owner does it.

Never grant gems anywhere except in `Purchases.handler`. Never reuse an id for a different amount.

Commit locally at each playable checkpoint. Keep captures, recordings, `build/`, credentials and generated data out of Git.
