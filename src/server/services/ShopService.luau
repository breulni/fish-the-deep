-- Robux purchases, game passes, skins and the coin prices of premium items.
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Server.Bus)
local Net = require(Server.Net)
local Products = require(Shared.config.Products)
local Profiles = require(Server.Profiles)
local Purchases = require(Server.logic.Purchases)
local Router = require(Server.Router)
local Skins = require(Shared.config.Skins)

local ShopService = {}

local RECHECK_SECONDS = 60 -- notices passes bought on the website and passes that ended
local RETRY_SECONDS = 10
local LOADING = "Still loading, one moment."

local testPasses = {} -- [player] = { [key] = true }, passes "bought" in Studio while they have no id yet

local function toast(player: Player, text: string)
	Net.push(player, "toast", { text = text, kind = "good" })
end

local function applyPasses(player: Player, owned)
	local data, flags = Profiles.get(player)
	if not data then
		return
	end
	if Purchases.applyPasses(data, flags, owned) then
		Profiles.changed(player)
	end
	player:SetAttribute("Vip", flags.vip)
	player:SetAttribute("Title", data.title)
end

-- Asks Roblox which passes this player owns. Returns true when every question was answered.
local function refreshPasses(player: Player): boolean
	local owned, complete = {}, true
	for key, def in Products.defs do
		if def.kind == "pass" then
			if def.id == 0 then
				owned[key] = testPasses[player] ~= nil and testPasses[player][key] == true
			else
				local ok, result = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.id)
				end)
				if ok then
					owned[key] = result == true
				else
					complete = false
				end
			end
		end
	end
	applyPasses(player, owned)
	return complete
end

-- flags.randomItemsRestricted starts as true and only a clear answer from Roblox turns it off.
local function refreshPolicy(player: Player): boolean
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local data, flags = Profiles.get(player)
	if ok and data then
		flags.randomItemsRestricted = info.ArePaidRandomItemsRestricted ~= false
		Profiles.changed(player)
	end
	return ok
end

local function watch(player: Player)
	local policyKnown = false
	while player.Parent and Profiles.get(player) do
		policyKnown = policyKnown or refreshPolicy(player)
		local complete = refreshPasses(player)
		task.wait(if policyKnown and complete then RECHECK_SECONDS else RETRY_SECONDS)
	end
end

-- An exploiter can fire this event with purchased = true, so ownership is always asked again.
local function passPromptClosed(player: Player, passId: number, purchased: boolean)
	if not purchased then
		return
	end
	for _, def in Products.defs do
		if def.kind == "pass" and def.id ~= 0 and def.id == passId then
			for _ = 1, 4 do
				local _, before = Profiles.get(player)
				local had = before and before[def.flag]
				refreshPasses(player)
				local _, flags = Profiles.get(player)
				if not flags or flags[def.flag] then
					if flags and not had then
						toast(player, "You got " .. def.name .. "!")
					end
					return
				end
				task.wait(3)
			end
		end
	end
end

-- Returns true once the purchase is in the stored save, also when it was already paid out before.
local function grantProduct(player: Player, key: string, receiptId: string, robux: number): boolean
	return Profiles.saveReceipt(player, receiptId, function(data)
		local _, flags = Profiles.get(player)
		-- Lucky Bait is granted even to a restricted player: the shop hides it and refuses to sell it to them,
		-- but Robux that were spent anyway must always give the item.
		local text = Purchases.grant(data, key, flags.randomItemsRestricted)
		data.stats.robux += robux
		toast(player, text)
		local skin = Products.defs[key].grant.skin
		if skin then
			Bus.fire("skin", player, { kind = Skins.defs[skin].kind, id = skin })
		end
	end)
end

local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local ok, granted = pcall(function()
		local key = Purchases.byId(receipt.ProductId)
		if not key then
			warn("[Shop] receipt for unknown product", receipt.ProductId)
			return false
		end
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		-- Receipts of purchases made outside the game arrive while the save is still loading. Roblox would not
		-- ask again before the next purchase or join, so wait here instead of refusing.
		while player and player.Parent and not Profiles.get(player) do
			task.wait(0.5)
		end
		if not player or not player.Parent then
			return false
		end
		return grantProduct(player, key, tostring(receipt.PurchaseId), receipt.CurrencySpent or 0)
	end)
	if not ok then
		warn("[Shop] receipt failed:", granted)
	end
	return if ok and granted
		then Enum.ProductPurchaseDecision.PurchaseGranted
		else Enum.ProductPurchaseDecision.NotProcessedYet
end

local function buyWithCoins(player: Player, payload): (boolean, any)
	local data, flags = Profiles.get(player)
	if not data then
		return false, LOADING
	end
	local ok, result = Purchases.buyWithCoins(data, flags, payload.key)
	if ok then
		applyPasses(player, {})
		Profiles.changed(player)
		local skin = Skins.defs[payload.key]
		Bus.fire("buy", player, { kind = if skin then "skin" else "premium", id = payload.key })
		if skin then
			Bus.fire("skin", player, { kind = skin.kind, id = payload.key })
		end
	end
	return ok, result
end

local function equipSkin(player: Player, payload): (boolean, any)
	local data = Profiles.get(player)
	if not data then
		return false, LOADING
	end
	local ok, message = Purchases.equipSkin(data, payload.kind, payload.id)
	if ok then
		Profiles.changed(player)
		Bus.fire("skin", player, { kind = payload.kind, id = payload.id })
	end
	return ok, message
end

-- Lets the shop be tested before the owner has created the products. Never works in a published server.
local function devPurchase(player: Player, payload): (boolean, any)
	local key = payload.key
	local def = if type(key) == "string" then Products.defs[key] else nil
	if not RunService:IsStudio() or not def or def.id ~= 0 then
		return false, "This is not for sale yet."
	end
	local data, flags = Profiles.get(player)
	if not data then
		return false, LOADING
	elseif def.random and flags.randomItemsRestricted then
		return false, "This is not available in your region."
	end
	if def.kind == "pass" then
		testPasses[player] = testPasses[player] or {}
		testPasses[player][key] = true
		refreshPasses(player)
		toast(player, "You got " .. def.name .. "!")
		return true
	end
	if not grantProduct(player, key, "test-" .. HttpService:GenerateGUID(false), def.robux) then
		return false, "Could not save, try again."
	end
	return true
end

function ShopService.start()
	-- Set first: without a callback Roblox closes receipts by itself and the purchase would be lost.
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(passPromptClosed)
	Router.on("buyWithCoins", buyWithCoins)
	Router.on("equipSkin", equipSkin)
	Router.on("devPurchase", devPurchase)
	Bus.on("loaded", function(player)
		task.spawn(watch, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		testPasses[player] = nil
	end)
end

return ShopService
