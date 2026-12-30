--!strict
-- Turns developer product receipts into coins or gems exactly once. The receipt id and the
-- amount are saved in the same record, and Roblox is told "granted" only after that save.
local Products = require(game.ReplicatedStorage.Shared.Products)

local Purchases = {}
local KEEP = 100 -- receipt ids remembered per player
local CURRENCY = { coins = true, gems = true }
local GRANTED, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet

function Purchases.find(productId: any, products: any?): any
	if type(productId) == "number" and productId > 0 then
		for _, product in products or Products do
			if product.id == productId and CURRENCY[product.currency] and product.amount > 0 then
				return product
			end
		end
	end
	return nil
end

-- entryOf(userId) returns a loaded profile entry or nil, and may wait for it. onGrant is told once
-- per receipt, after the save. products is replaced by tests.
function Purchases.handler(profiles: any, entryOf: (number) -> any, onGrant: ((any, any) -> ())?, products: any?)
	return function(receipt: any): Enum.ProductPurchaseDecision
		local product = Purchases.find(receipt.ProductId, products)
		local entry = entryOf(receipt.PlayerId)
		-- Unknown product, player gone, or a profile that must not be written: Roblox asks again.
		if not product or not entry or not entry.savable then
			return LATER
		end
		local p, id = entry.profile, tostring(receipt.PurchaseId)
		if not table.find(p.receipts, id) then
			table.insert(p.receipts, id)
			if #p.receipts > KEEP then
				table.remove(p.receipts, 1)
			end
			p[product.currency] = math.min(2 ^ 53, p[product.currency] + product.amount)
			entry.dirty = true
			entry.untold = entry.untold or {}
			entry.untold[id] = true
		end
		-- If this save fails the purchase stays usable here, and the repeated receipt is
		-- recognised by its id. If the server dies instead, neither was saved.
		if profiles:save(entry) and not entry.dirty then
			if entry.untold and entry.untold[id] then
				entry.untold[id] = nil
				if onGrant then
					onGrant(entry, product)
				end
			end
			return GRANTED
		end
		return LATER
	end
end

return Purchases
