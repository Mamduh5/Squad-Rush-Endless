# QA

Everything here is development only. `tools/sync.luau` run with `false` strips it from the place.

- `stages.luau` (Edit): headless win rates, survivors, validation cost. Run with `loadstring(HttpService:GetAsync("http://localhost/file/qa/stages.luau"))({from=1,to=40})`.
  `weapons = true` compares all weapons and the tank.
- `layouts.luau` (Edit): geometry, determinism and gate audit over many stages. Same call, `({from=1,to=1500,budget=45})` or `({stages={...}})`.
- `choices.luau` (Edit): does thinking beat greed, fear or always one side; how long is the road empty. `danger.luau` (Edit): do owners of good equipment still lose soldiers, and does a squad that stops steering lose. Call both with `({})`.
- `career.luau` (Edit): whole careers on earned coins for different skills and ways to upgrade. `boss.luau` (Edit): whether the bosses threaten and dodging pays; `({ kind = "destroyer" })` tries one boss at every stage.
- `place/StarterPlayer/.../QA/Shop.client.luau` (Play, Client): `workspace:SetAttribute("QAShop", true)` puts example prices on the Robux shop. Without it the shop shows the real ones; Studio's purchases are free tests.
- `place/ServerScriptService/QA/DuoHost.server.luau` with `Duo.client.luau`: two real clients in one lobby. In Edit, after a sync with `true`: `return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "duo")` (about 3 minutes; `"walk"` stops after the lobby part). It returns the report.
- `place/ServerScriptService/QA/ServerTest.luau` (Play, Server): `.checks()` for security and saving on an in-memory store.
- `place/ServerScriptService/QA/Fixture*.luau` (Play, Server): `workspace:SetAttribute("QAFixture", stage)` gives the playtest session that stage with matching upgrades. Set `QAWeapon` (such as `"rocket"`) and `QATank` (true or false) first to choose the equipment. The next request applies it. Anything seen this way is a fixture, not earned progress.
- `place/ReplicatedStorage/QA/Player.luau` (Play, Client): a black-box player. It reads only what is drawn on screen and acts only through the engine's `VirtualInput` (mouse, touch or keys). In the phone simulator use `device = "touch"`; a simulated phone has no mouse. Wait for `done` before starting another. Start: `require(game.ReplicatedStorage.QA.Player)({ stages = 4, skill = 0.9, device = "mouse" })`. Results: `workspace:GetAttribute("QAPlayer")` on the client. Other arguments (`press`, `walk`, `still`, `lobby`) are listed at the top of the file. It reports every script error and any stage that never ends. Also run it badly (`skill = 0, buy = false`): losing takes different code paths from winning.
