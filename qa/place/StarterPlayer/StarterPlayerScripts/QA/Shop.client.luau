-- Shows the Robux shop with example prices, to judge its look before the products exist.
-- workspace:SetAttribute("QAShop", true) on the Client, again after each opening of the shop.
-- Nothing can be bought this way.
workspace:GetAttributeChangedSignal("QAShop"):Connect(function()
	if not workspace:GetAttribute("QAShop") then return end
	workspace:SetAttribute("QAShop", nil)
	local Menus = require(game.Players.LocalPlayer.PlayerScripts.Client.Menus)
	Menus.onSale = true
	for _, product in require(game.ReplicatedStorage.Shared.Products) do
		Menus.setPrice(product.key, ({ 49, 129, 299 })[tonumber(product.key:match("%d"))])
	end
	Menus.shopSays()
end)
