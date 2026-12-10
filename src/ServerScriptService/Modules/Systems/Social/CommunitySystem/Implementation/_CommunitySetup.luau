--!strict
const CommunityCatalog = require("@game/ServerScriptService/Modules/Catalogs/CommunityCatalog")
const CommunityClientService =
	require("@game/ServerScriptService/Modules/Systems/Social/CommunitySystem/SystemPackage/CommunityClientService")

local Module = {}

function Module:Start()
	CommunityClientService:SetGroup(CommunityCatalog.GROUP_ID)
end

return Module
