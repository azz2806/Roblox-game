--!strict
local Module = {}

-- One model per pet, named after the pet's id. Each faces -Z with its pivot at
-- the bottom center, and every part is anchored and non-colliding. The main
-- part is named Body; some pets also have a part named Glow.
Module.PetModels = script:FindFirstChild("PetModels") :: Folder?

return Module
