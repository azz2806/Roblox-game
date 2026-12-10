--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")

const GiftsScreen = require("./_GiftsScreen")
const IndexScreen = require("./_IndexScreen")
const PetsScreen = require("./_PetsScreen")
const RunesScreen = require("./_RunesScreen")
const ShopScreen = require("./_ShopScreen")
const TradeScreen = require("./_TradeScreen")
const VipPetsScreen = require("./_VipPetsScreen")

const create = Vide.create
const switch = Vide.switch

-- Seconds a closing panel stays to slide away
const EXIT_SECONDS = 0.3

local function panels()
	const openPanel = VideCharm.useSignalState(InterfaceClientService.getOpenPanel)

	return create("Frame")({
		Name = "Panels",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),

		switch(openPanel)({
			Pets = function(present)
				return PetsScreen(present), EXIT_SECONDS
			end,
			Gifts = function(present)
				return GiftsScreen(present), EXIT_SECONDS
			end,
			Index = function(present)
				return IndexScreen(present), EXIT_SECONDS
			end,
			Runes = function(present)
				return RunesScreen(present), EXIT_SECONDS
			end,
			Shop = function(present)
				return ShopScreen(present), EXIT_SECONDS
			end,
			Trade = function(present)
				return TradeScreen(present), EXIT_SECONDS
			end,
			VipPets = function(present)
				return VipPetsScreen(present), EXIT_SECONDS
			end,
		}),
	})
end

return panels
