--!strict
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")

const ToastsView = require("../Views/ToastsView")

local function toasts()
	return ToastsView({
		Toasts = VideCharm.useSignalState(NotificationClientService.getNotifications),
	})
end

return toasts
