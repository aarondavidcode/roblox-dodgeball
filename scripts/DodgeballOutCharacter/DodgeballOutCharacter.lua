-- Studio setup: DodgeballOutCharacter.md
-- Ragdoll + collision rules for players and test NPCs who are OUT mid-round.

--!strict

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ServerScriptService:WaitForChild("DodgeballConfig"))
local ThrowerCollision = require(ServerScriptService:WaitForChild("DodgeballThrowerCollision"))

local GROUP_OUT = "DodgeballOut"
local GROUP_BALL = "DodgeballBall"
local GROUP_THROWER = "DodgeballThrower"
local GROUP_DEFAULT = "Default"

local function arenaGroupName(): string
	local name = Config.ARENA_COLLISION_GROUP
	if typeof(name) == "string" and name ~= "" then
		return name
	end
	return "DodgeballArena"
end

local GROUP_ARENA = arenaGroupName()
local arenaTagWarned = false

local ATTR_IS_OUT = "IsOut"

local graceToken: { [Instance]: number } = {}
local savedGhostGroups: { [Instance]: { [BasePart]: string } } = {}
local descendantConns: { [Instance]: RBXScriptConnection } = {}
local healthConns: { [Instance]: RBXScriptConnection } = {}
local ragdollEnforcerConns: { [Model]: { RBXScriptConnection } } = {}

local RAGDOLL_LIKE_STATES: { [Enum.HumanoidStateType]: boolean } = {
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.Freefall] = true,
}

-- Locomotion only — do not disable Freefall/Landed/Ragdoll or the rig may freeze upright.
local BLOCKED_WHILE_OUT: { Enum.HumanoidStateType } = {
	Enum.HumanoidStateType.Running,
	Enum.HumanoidStateType.RunningNoPhysics,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.StrafingNoPhysics,
	Enum.HumanoidStateType.Jumping,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.Swimming,
}

local disabledMotorsByCharacter: { [Model]: { Motor6D } } = {}

local function registerCollisionGroups()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP_OUT)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(GROUP_OUT, GROUP_BALL, false)
	end)
	-- Default = living players + untagged props; OUT must not collide with them, but also must not
	-- use Default for the floor (tag walkable geometry with ARENA_COLLISION_TAG instead).
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(GROUP_OUT, GROUP_DEFAULT, false)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(GROUP_OUT, GROUP_THROWER, false)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(GROUP_OUT, GROUP_OUT, false)
	end)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP_ARENA)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(GROUP_OUT, GROUP_ARENA, true)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(GROUP_BALL, GROUP_ARENA, true)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(GROUP_DEFAULT, GROUP_ARENA, true)
	end)
end

local function arenaCollisionTag(): string?
	local tag = Config.ARENA_COLLISION_TAG
	if typeof(tag) ~= "string" or tag == "" then
		return nil
	end
	return tag
end

local function applyArenaCollisionGroupTo(root: Instance)
	if root:IsA("BasePart") then
		root.CollisionGroup = GROUP_ARENA
	end
	for _, desc in root:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.CollisionGroup = GROUP_ARENA
		end
	end
end

local function countArenaTaggedParts(): number
	local tag = arenaCollisionTag()
	if not tag then
		return 0
	end
	local n = 0
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsA("BasePart") then
			n += 1
		else
			for _, desc in inst:GetDescendants() do
				if desc:IsA("BasePart") then
					n += 1
				end
			end
		end
	end
	return n
end

local function installArenaCollisionFromTags()
	local tag = arenaCollisionTag()
	if not tag then
		return
	end
	for _, inst in CollectionService:GetTagged(tag) do
		applyArenaCollisionGroupTo(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(applyArenaCollisionGroupTo)
	task.defer(function()
		if arenaTagWarned then
			return
		end
		if countArenaTaggedParts() > 0 then
			return
		end
		arenaTagWarned = true
		warn(
			`[DodgeballOutCharacter] No BaseParts under CollectionService tag "{tag}". OUT ragdolls may fall through the floor. Tag arena/lobby floor and walls (see DodgeballOutCharacter.md).`
		)
	end)
end

registerCollisionGroups()
installArenaCollisionFromTags()

local function graceSeconds(): number
	local seconds = Config.OUT_BALL_COLLIDE_GRACE_SECONDS
	if typeof(seconds) ~= "number" or seconds < 0 then
		return 1
	end
	return seconds
end

local function disconnectHealthConn(key: Instance)
	local conn = healthConns[key]
	if conn then
		conn:Disconnect()
		healthConns[key] = nil
	end
end

local function disconnectDescendantConn(key: Instance)
	local conn = descendantConns[key]
	if conn then
		conn:Disconnect()
		descendantConns[key] = nil
	end
end

local function revertGhostCollision(key: Instance)
	local saved = savedGhostGroups[key]
	if saved then
		for part, group in saved do
			if part.Parent then
				part.CollisionGroup = group
			end
		end
		savedGhostGroups[key] = nil
	end
	disconnectDescendantConn(key)
end

local function characterFromOutKey(key: Instance): Model?
	if key:IsA("Player") then
		return key.Character
	end
	if key:IsA("Model") then
		return key
	end
	return nil
end

local function setAnimateEnabled(character: Model, enabled: boolean)
	local animate = character:FindFirstChild("Animate")
	if animate and (animate:IsA("Script") or animate:IsA("LocalScript")) then
		animate.Disabled = not enabled
	end
end

local function stopRagdollEnforcer(character: Model)
	local conns = ragdollEnforcerConns[character]
	if not conns then
		return
	end
	for _, conn in conns do
		conn:Disconnect()
	end
	ragdollEnforcerConns[character] = nil
end

local function clearOutStateKey(key: Instance)
	graceToken[key] = (graceToken[key] or 0) + 1
	revertGhostCollision(key)
	disconnectHealthConn(key)
	local character = characterFromOutKey(key)
	if character then
		stopRagdollEnforcer(character)
		setAnimateEnabled(character, true)
	end
end

local function tipImpulse(): number
	local impulse = Config.OUT_RAGDOLL_TIP_IMPULSE
	if typeof(impulse) ~= "number" or impulse <= 0 then
		return 0
	end
	return impulse
end

local function stopHumanoidAnimations(humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	for _, track in animator:GetPlayingAnimationTracks() do
		track:Stop(0)
	end
end

local function applyMotorRagdoll(character: Model)
	local motors = disabledMotorsByCharacter[character]
	if not motors then
		motors = {}
		disabledMotorsByCharacter[character] = motors
	end
	local known: { [Motor6D]: boolean } = {}
	for _, motor in motors do
		known[motor] = true
	end
	for _, desc in character:GetDescendants() do
		if desc:IsA("Motor6D") then
			if desc.Enabled then
				desc.Enabled = false
			end
			if not known[desc] then
				table.insert(motors, desc)
				known[desc] = true
			end
		end
	end
end

local function restoreMotors(character: Model)
	local motors = disabledMotorsByCharacter[character]
	if not motors then
		return
	end
	for _, motor in motors do
		if motor.Parent then
			motor.Enabled = true
		end
	end
	disabledMotorsByCharacter[character] = nil
end

local function applyTipImpulse(character: Model)
	local amount = tipImpulse()
	if amount <= 0 then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local dir = -hrp.CFrame.LookVector + Vector3.new(0, 0.4, 0)
	if dir.Magnitude < 0.05 then
		dir = Vector3.new(0, 0.4, -1)
	end
	hrp:ApplyImpulse(dir.Unit * amount)
end

local function maintainOutRagdoll(character: Model, humanoid: Humanoid)
	stopHumanoidAnimations(humanoid)
	humanoid.BreakJointsOnDeath = false
	humanoid.AutoRotate = false
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	for _, state in BLOCKED_WHILE_OUT do
		humanoid:SetStateEnabled(state, false)
	end
	applyMotorRagdoll(character)
	local state = humanoid:GetState()
	if not RAGDOLL_LIKE_STATES[state] then
		pcall(function()
			humanoid:ChangeState(Enum.HumanoidStateType.Ragdoll)
		end)
	end
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		humanoid.PlatformStand = true
	else
		humanoid.PlatformStand = false
	end
end

local function startRagdollEnforcer(character: Model, humanoid: Humanoid, stillOut: () -> boolean)
	stopRagdollEnforcer(character)
	local lastMaintain = 0
	local conns: { RBXScriptConnection } = {}
	table.insert(
		conns,
		humanoid.StateChanged:Connect(function(_, new)
			if not stillOut() then
				return
			end
			if RAGDOLL_LIKE_STATES[new] then
				return
			end
			maintainOutRagdoll(character, humanoid)
		end)
	)
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			if not stillOut() or not character.Parent then
				stopRagdollEnforcer(character)
				return
			end
			local now = os.clock()
			if now - lastMaintain < 0.12 then
				return
			end
			lastMaintain = now
			maintainOutRagdoll(character, humanoid)
		end)
	)
	ragdollEnforcerConns[character] = conns
end

local function ragdollCharacter(character: Model, humanoid: Humanoid, stillOut: () -> boolean)
	setAnimateEnabled(character, false)
	maintainOutRagdoll(character, humanoid)
	applyTipImpulse(character)
	startRagdollEnforcer(character, humanoid, stillOut)
end

local function restoreHumanoidFromOut(character: Model, humanoid: Humanoid)
	stopRagdollEnforcer(character)
	setAnimateEnabled(character, true)
	restoreMotors(character)
	humanoid.PlatformStand = false
	humanoid.AutoRotate = true
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
	for _, state in BLOCKED_WHILE_OUT do
		humanoid:SetStateEnabled(state, true)
	end
	humanoid.WalkSpeed = Config.DEFAULT_WALK_SPEED
	humanoid.JumpPower = Config.DEFAULT_JUMP_POWER
	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)
end

local function hookOutHumanoidHealth(key: Instance, humanoid: Humanoid, stillOut: () -> boolean)
	disconnectHealthConn(key)
	local max = humanoid.MaxHealth
	healthConns[key] = humanoid.HealthChanged:Connect(function(health)
		if not stillOut() then
			return
		end
		if health < max then
			humanoid.Health = max
		end
	end)
end

local function applyGhostCollision(key: Instance, character: Model, stillOut: () -> boolean)
	revertGhostCollision(key)

	local saved: { [BasePart]: string } = {}
	for _, desc in character:GetDescendants() do
		if desc:IsA("BasePart") then
			saved[desc] = desc.CollisionGroup
			desc.CollisionGroup = GROUP_OUT
		end
	end
	savedGhostGroups[key] = saved

	disconnectDescendantConn(key)
	descendantConns[key] = character.DescendantAdded:Connect(function(desc)
		if not stillOut() then
			return
		end
		if desc:IsA("BasePart") then
			desc.CollisionGroup = GROUP_OUT
			local buckets = savedGhostGroups[key]
			if buckets then
				buckets[desc] = GROUP_OUT
			end
		end
	end)
end

local function applyOutToCharacterModel(
	key: Instance,
	character: Model,
	stillOut: () -> boolean,
	beforeApply: (() -> ())?
)
	if not stillOut() then
		return
	end

	if beforeApply then
		beforeApply()
	end

	revertGhostCollision(key)
	graceToken[key] = (graceToken[key] or 0) + 1
	local token = graceToken[key]

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		ragdollCharacter(character, humanoid, stillOut)
		hookOutHumanoidHealth(key, humanoid, stillOut)
	end

	local delaySeconds = graceSeconds()
	if delaySeconds <= 0 then
		applyGhostCollision(key, character, stillOut)
		return
	end

	task.delay(delaySeconds, function()
		if graceToken[key] ~= token then
			return
		end
		if not stillOut() then
			return
		end
		if not character.Parent then
			return
		end
		applyGhostCollision(key, character, stillOut)
	end)
end

local DodgeballOutCharacter = {}

function DodgeballOutCharacter.clearPlayer(player: Player)
	clearOutStateKey(player)
end

function DodgeballOutCharacter.clearNpc(npc: Model)
	clearOutStateKey(npc)
end

function DodgeballOutCharacter.restoreNpc(npc: Model)
	DodgeballOutCharacter.clearNpc(npc)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid then
		restoreHumanoidFromOut(npc, humanoid)
	end
end

function DodgeballOutCharacter.applyToCharacter(player: Player, character: Model)
	local function stillOut(): boolean
		return player:GetAttribute(ATTR_IS_OUT) == true
	end
	local function beforeApply()
		local revertGrace = (ThrowerCollision :: any).revertThrowerGrace
		if type(revertGrace) == "function" then
			revertGrace(player)
		end
	end
	applyOutToCharacterModel(player, character, stillOut, beforeApply)
end

function DodgeballOutCharacter.applyToNpc(npc: Model)
	local function stillOut(): boolean
		return npc:GetAttribute(ATTR_IS_OUT) == true
	end
	applyOutToCharacterModel(npc, npc, stillOut, nil)
end

Players.PlayerRemoving:Connect(function(player)
	DodgeballOutCharacter.clearPlayer(player)
	graceToken[player] = nil
end)

return DodgeballOutCharacter