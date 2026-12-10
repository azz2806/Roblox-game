--!strict
const ModuleLoader = require("@game/ReplicatedStorage/packages/ModuleLoader")

ModuleLoader.ChangeSettings({
	USE_COLLECTION_SERVICE = true,
})
ModuleLoader.Start()
