--!strict
-- What the Robux shop sells. An id of 0 means the developer product does not exist yet: the
-- shop shows that pack as not on sale and the server can never grant it.
-- Setup: AGENTS.md, "Monetization". Prices are set on Roblox and read from there.
export type Product = {
	key: string, name: string, currency: string, -- "coins" or "gems", as in the profile
	amount: number, note: string, picture: string, id: number,
}
return {
	{ key = "coins1", name = "Coin Stack", currency = "coins", amount = 1000, note = "Enough for the Machine Gun", picture = "PackCoin1", id = 3755932253 },
	{ key = "coins2", name = "Coin Sack", currency = "coins", amount = 3500, note = "Enough for the Sniper and the tank", picture = "PackCoin2", id = 3755932997 },
	{ key = "coins3", name = "Coin Chest", currency = "coins", amount = 9000, note = "Enough for the whole Armory", picture = "PackCoin3", id = 3755933266 },
	{ key = "gems1", name = "Gem Pouch", currency = "gems", amount = 80, note = "Enough for one first boost", picture = "PackGem1", id = 3755933721 },
	{ key = "gems2", name = "Gem Case", currency = "gems", amount = 240, note = "Enough for two levels of one boost", picture = "PackGem2", id = 3755933972 },
	{ key = "gems3", name = "Gem Vault", currency = "gems", amount = 600, note = "Enough for all levels of one boost", picture = "PackGem3", id = 3755934306 },
} :: { Product }
