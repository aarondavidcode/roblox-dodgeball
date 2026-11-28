-- Studio setup: DodgeballOutClient.md — synced via Rojo (default.project.json).
-- Disables default Animate while IsOut so the client does not stand the rig back up.

--!strict

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local ATTR_IS_OUT = "IsOut"

local function applyAnimateForCharacter(character: Model?)
	if not character then
		return
	end
	local out = player:GetAttribute(ATTR_IS_OUT) == true
	local animate = character:FindFirstChild("Animate")
	if animate and (animate:IsA("LocalScript") or animate:IsA("Script")) then
		animate.Disabled = out
	end
	if out then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local animator = humanoid:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in animator:GetPlayingAnimationTracks() do
					track:Stop(0)
				end
			end
		end
	end
end

local function refresh()
	applyAnimateForCharacter(player.Character)
end

player.CharacterAdded:Connect(refresh)
player:GetAttributeChangedSignal(ATTR_IS_OUT):Connect(refresh)
refresh()