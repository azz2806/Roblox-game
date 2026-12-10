--!strict
const HttpService = game:GetService("HttpService")
const MarketplaceService = game:GetService("MarketplaceService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const MultiplierServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/MultiplierSystem/SystemPackage/MultiplierServerService")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")
const StoreCatalog = require("@game/ServerScriptService/Modules/Catalogs/StoreCatalog")

const StoreNetwork = require("./StoreNetwork")

type ProductGrant = StoreCatalog.ProductGrant
type GrantHandler = (player: Player, grant: ProductGrant) -> boolean

const grantHandlers: { GrantHandler } = {}

local Module = {}

local function findPassByGamePassId(gamePassId: number): StoreCatalog.Pass?
	for _, pass in StoreCatalog.Passes do
		if pass.GamePassId == gamePassId and gamePassId ~= 0 then
			return pass
		end
	end
	return nil
end

local function findProductByProductId(productId: number): StoreCatalog.Product?
	for _, product in StoreCatalog.Products do
		if product.ProductId == productId and productId ~= 0 then
			return product
		end
	end
	return nil
end

local function refreshVipAttribute(player: Player)
	player:SetAttribute(StoreNetwork.VIP_ATTRIBUTE, Module:OwnsPass(player, "VIP"))
end

local function grantPass(player: Player, passId: string)
	const pass = StoreCatalog.getPass(passId)
	if not pass then
		return
	end
	DataServerService:UpdateData(player, function(data)
		if data.Passes[passId] then
			return data
		end
		const nextData = table.clone(data)
		nextData.Passes = table.clone(data.Passes)
		nextData.Passes[passId] = true
		nextData.RobuxSpent += pass.Price
		return nextData
	end)
	refreshVipAttribute(player)
	NotificationServerService:Notify(player, `You now own {pass.Name}!`, "Success")
end

--[[
	Runs the grant handlers for a product and records the purchase, so the
	same purchase id never grants twice. Returns whether the grant happened or
	had already happened.
]]
local function grantProduct(player: Player, product: StoreCatalog.Product, purchaseId: string): boolean
	const data = DataServerService:GetData(player)
	if not data then
		return false
	end
	if data.Receipts[purchaseId] then
		return true
	end

	for _, handler in grantHandlers do
		if not handler(player, product.Grant) then
			return false
		end
	end

	DataServerService:UpdateData(player, function(current)
		const nextData = table.clone(current)
		nextData.Receipts = table.clone(current.Receipts)
		nextData.Receipts[purchaseId] = true
		nextData.RobuxSpent += product.Price
		return nextData
	end)
	NotificationServerService:Notify(player, `Thanks for buying {product.Name}!`, "Success")
	return true
end

local function checkOwnedPassesAsync(player: Player)
	for _, pass in StoreCatalog.Passes do
		if pass.GamePassId == 0 then
			continue
		end
		-- UserOwnsGamePassAsync can fail on Roblox outages; the next join retries
		const isSuccess, isOwned = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.GamePassId)
		end)
		if isSuccess and isOwned then
			grantPass(player, pass.Id)
		end
	end
	refreshVipAttribute(player)
end

local function onRequestPass(player: Player, passId: unknown)
	if typeof(passId) ~= "string" then
		return
	end
	const pass = StoreCatalog.getPass(passId)
	if not pass then
		return
	end
	if Module:OwnsPass(player, passId) then
		NotificationServerService:Notify(player, `You already own {pass.Name}`, "Info")
		return
	end

	if pass.GamePassId ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, pass.GamePassId)
	elseif RunService:IsStudio() then
		grantPass(player, passId)
	else
		NotificationServerService:Notify(player, `{pass.Name} is not on sale yet`, "Error")
	end
end

local function onRequestProduct(player: Player, productId: unknown)
	if typeof(productId) ~= "string" then
		return
	end
	const product = StoreCatalog.getProduct(productId)
	if not product then
		return
	end

	if product.ProductId ~= 0 then
		MarketplaceService:PromptProductPurchase(player, product.ProductId)
	elseif RunService:IsStudio() then
		grantProduct(player, product, `StudioTest_{HttpService:GenerateGUID(false)}`)
	else
		NotificationServerService:Notify(player, `{product.Name} is not on sale yet`, "Error")
	end
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	const player = Players:GetPlayerByUserId(receipt.PlayerId)
	const product = findProductByProductId(receipt.ProductId)
	if not player or not product then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if grantProduct(player, product, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

--[[
	Adds a handler that gives players what a product grants. Every handler
	runs for every product and returns false only when it failed to grant its
	part, which leaves the purchase to be retried.
]]
function Module:RegisterGrantHandler(handler: GrantHandler)
	table.insert(grantHandlers, handler)
end

function Module:OwnsPass(player: Player, passId: string): boolean
	const data = DataServerService:GetData(player)
	if not data then
		return false
	end
	return data.Passes[passId] == true or data.Passes.AllPasses == true
end

function Module:Init()
	MultiplierServerService:RegisterSource("Passes", function(player, stat)
		local total = 1
		for _, pass in StoreCatalog.Passes do
			const multiplier = pass.Multipliers[stat]
			if multiplier and Module:OwnsPass(player, pass.Id) then
				total *= multiplier
			end
		end
		return total
	end)

	StoreNetwork.RequestPass.OnServerEvent:Connect(onRequestPass)
	StoreNetwork.RequestProduct.OnServerEvent:Connect(onRequestProduct)
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
		const pass = findPassByGamePassId(gamePassId)
		if pass and wasPurchased then
			grantPass(player, pass.Id)
		end
	end)
	DataServerService.PlayerLoaded:Connect(checkOwnedPassesAsync)
end

return Module
