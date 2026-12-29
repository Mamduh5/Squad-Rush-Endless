# QA

Everything here is development only. `tools/sync.luau` run with `false` strips it from the place.

- `stages.luau` (Edit): headless win rates, survivors, validation cost. Run with `loadstring(HttpService:GetAsync("http://localhost/file/qa/stages.luau"))({from=1,to=40})`.
- `place/ReplicatedStorage/QA/Player.luau` (Play, Client): a black-box player. It reads only what is drawn on screen and acts only through the engine's `VirtualInput` (mouse, touch or keys). Start: `require(game.ReplicatedStorage.QA.Player)({ stages = 4, skill = 0.9, device = "mouse" })`. Results: `workspace:GetAttribute("QAPlayer")` on the client.
