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

`src/` holds every script and mirrors the Roblox tree. Edit files, then sync; never edit scripts in Studio. Baked models live only in the place (`ReplicatedStorage.Assets`), so save the place after changing them.

| Path | Role |
|---|---|
| `src/ReplicatedStorage/Shared` | Rules (all numbers), Rng, Sim, Stage generator, Bot |
| `src/ServerScriptService/Server` | Profiles, Session, remotes |
| `src/StarterPlayer/StarterPlayerScripts/Client` | Loop, units, effects, props, world, audio, HUD |
| `src/place.json` | Place settings applied by the sync |
| `tools/` | Sync server and script, local build, model baking |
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
3. After anything visible, watch `QA.Player` play and look at captures. A passing check is not evidence that the game feels good.
4. Changing the generator's output for an existing stage requires a new `Stage.VERSION` once the game is public.

Studio sessions use an in-memory profile store, so tests can never touch live data.

Commit locally at each playable checkpoint. Keep captures, recordings, `build/`, credentials and generated data out of Git.
