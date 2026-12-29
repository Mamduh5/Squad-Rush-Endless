--!strict
-- Gem packs sold for Robux. An id of 0 means the developer product does not exist yet:
-- the shop shows the pack as unavailable and the server can never grant it.
-- Setup: AGENTS.md, "Monetization". Prices are set on Roblox and read from there.
return {
	{ key = "pouch", name = "Gem Pouch", gems = 80, id = 0 },
	{ key = "case", name = "Gem Case", gems = 240, id = 0 },
	{ key = "vault", name = "Gem Vault", gems = 600, id = 0 },
}
