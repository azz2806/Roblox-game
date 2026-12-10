--!strict
const GroupService = game:GetService("GroupService")
const Players = game:GetService("Players")

const Charm = require("@game/ReplicatedStorage/packages/Charm")

local groupId = 0
const getIsMember, setIsMember = Charm.signal(false)
local isPrompting = false

local Module = {}

-- Whether the local player is in the registered group. Always true while no
-- group is registered.
Module.getIsMember = getIsMember

local function checkAsync()
	if groupId == 0 then
		setIsMember(true)
		return
	end
	-- Fails when the group web service is down; the player stays a non-member
	-- until the next check
	const isSuccess, isMember = pcall(function()
		return Players.LocalPlayer:IsInGroupAsync(groupId)
	end)
	setIsMember(isSuccess and isMember == true)
end

--[[
	Sets the group whose members count. 0 means none, so everyone counts.
]]
function Module:SetGroup(id: number)
	groupId = id
	task.spawn(checkAsync)
end

--[[
	Asks the local player to join the group, then checks membership again.
	Does nothing while a prompt is already open.
]]
function Module:PromptJoin()
	if isPrompting or groupId == 0 then
		return
	end
	isPrompting = true
	task.spawn(function()
		-- Errors when the prompt can't open, such as a bad group id
		const isSuccess, status = pcall(function()
			return GroupService:PromptJoinAsync(groupId)
		end)
		isPrompting = false
		if
			isSuccess
			and (status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember)
		then
			setIsMember(true)
		else
			checkAsync()
		end
	end)
end

return Module
