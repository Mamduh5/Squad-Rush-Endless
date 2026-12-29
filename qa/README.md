# QA

Everything here is development only. `tools/sync.luau` run with `false` strips it from the place.

- `stages.luau` (Edit): headless win rates, survivors, validation cost. Run with `loadstring(HttpService:GetAsync("http://localhost/file/qa/stages.luau"))({from=1,to=40})`.
- `layouts.luau` (Edit): geometry, determinism and gate audit over many stages. Same call, `({from=1,to=1500,budget=45})` or `({stages={...}})`.
- `place/ServerScriptService/QA/ServerTest.luau` (Play, Server): `.checks()` for security and saving on an in-memory store; `.career({to=,skill=,budget=})` for a simulated career on earned coins (`.fast(true)` first).
- `place/ServerScriptService/QA/Fixture*.luau` (Play, Server): `workspace:SetAttribute("QAFixture", stage)` gives the playtest session that stage with matching upgrades. The next request applies it. Anything seen this way is a fixture, not earned progress.
- `place/ReplicatedStorage/QA/Player.luau` (Play, Client): a black-box player. It reads only what is drawn on screen and acts only through the engine's `VirtualInput` (mouse, touch or keys). Start: `require(game.ReplicatedStorage.QA.Player)({ stages = 4, skill = 0.9, device = "mouse" })`. Results: `workspace:GetAttribute("QAPlayer")` on the client. It reports every script error and any stage that never ends. Also run it badly (`skill = 0, buy = false`): losing takes different code paths from winning.
