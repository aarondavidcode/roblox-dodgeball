-- Studio setup: DodgeballDashService.md
-- Server-authoritative velocity burst dash (move direction or facing when idle).

--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ServerScriptService:WaitForChild("DodgeballConfig"))

local SCRIPT_TAG = "[DodgeballDashService]"

local ROUND_STATUS_FOLDER = "RoundStatus"
local ATTR_DASH_COOLDOWN_UNTIL = "DashCooldownUntil"
local MOVE_DIR_MIN = 0.1

type DashState = {
	token: number,
	startXZ: Vector3,
	direction: Vector3,
	speed: number,
	maxDistance: number,
	endsAt: number,
}

local lastDashToken: { [Player]: number } = {}
local activeDashes: { [Player]: DashState } = {}
local dashHeartbeatConn: RBXScriptConnection? = nil

local function getRemotesFolder(): Folder
	local name = Config.REMOTES_FOLDER_NAME
	local existing = ReplicatedStorage:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = ReplicatedStorage
	return folder
end

local function getDashRemote(): RemoteEvent
	local folder = getRemotesFolder()
	local remoteName = Config.DASH_REMOTE_NAME
	if typeof(remoteName) ~= "string" or remoteName == "" then
		remoteName = "RequestDash"
	end
	local remote = folder:FindFirstChild(remoteName)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	local newRemote = Instance.new("RemoteEvent")
	newRemote.Name = remoteName
	newRemote.Parent = folder
	return newRemote
end

local function publishDashTunables()
	local folder = getRemotesFolder()
	folder:SetAttribute("DASH_SPEED", Config.DASH_SPEED)
	folder:SetAttribute("DASH_DISTANCE", Config.DASH_DISTANCE)
	folder:SetAttribute("DASH_COOLDOWN_SECONDS", Config.DASH_COOLDOWN_SECONDS)
end

local function getMatchPhase(): string?
	local folder = ReplicatedStorage:FindFirstChild(ROUND_STATUS_FOLDER)
	if folder and folder:IsA("Folder") then
		local phase = folder:GetAttribute("MatchPhase")
		if typeof(phase) == "string" then
			return phase
		end
	end
	return nil
end

local function playerMayDash(player: Player): boolean
	if player:GetAttribute("IsOut") == true then
		return false
	end
	local phase = getMatchPhase()
	if phase == "InMatch" and player:GetAttribute("MatchParticipant") ~= true then
		return false
	end
	return true
end

local function flatHorizontal(unit: Vector3): Vector3
	local flat = Vector3.new(unit.X, 0, unit.Z)
	if flat.Magnitude < 0.05 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

local function getDashDirection(humanoid: Humanoid, hrp: BasePart): Vector3
	local move = humanoid.MoveDirection
	local flatMove = Vector3.new(move.X, 0, move.Z)
	if flatMove.Magnitude >= MOVE_DIR_MIN then
		return flatMove.Unit
	end
	return flatHorizontal(hrp.CFrame.LookVector)
end

local function dashCooldownSeconds(): number
	local cd = Config.DASH_COOLDOWN_SECONDS
	if typeof(cd) ~= "number" or cd < 0 then
		return 4
	end
	return cd
end

local function dashSpeed(): number
	local speed = Config.DASH_SPEED
	if typeof(speed) ~= "number" or speed <= 0 then
		return 100
	end
	return speed
end

local function dashDistance(): number
	local dist = Config.DASH_DISTANCE
	if typeof(dist) ~= "number" or dist <= 0 then
		return 16
	end
	return dist
end

local function horizontalDistance(fromXZ: Vector3, worldPos: Vector3): number
	local delta = Vector3.new(worldPos.X - fromXZ.X, 0, worldPos.Z - fromXZ.Z)
	return delta.Magnitude
end

local function stopDash(player: Player)
	activeDashes[player] = nil
	lastDashToken[player] = (lastDashToken[player] or 0) + 1
end

local function stopAllDashesForPlayer(player: Player)
	stopDash(player)
end

local function ensureDashHeartbeat()
	if dashHeartbeatConn then
		return
	end
	dashHeartbeatConn = RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		for dashPlayer, state in activeDashes do
			if dashPlayer.Parent == nil then
				activeDashes[dashPlayer] = nil
				continue
			end
			local character = dashPlayer.Character
			if not character then
				activeDashes[dashPlayer] = nil
				continue
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not humanoid or not hrp or humanoid.Health <= 0 then
				activeDashes[dashPlayer] = nil
				continue
			end
			if dashPlayer:GetAttribute("IsOut") == true or not playerMayDash(dashPlayer) then
				activeDashes[dashPlayer] = nil
				continue
			end

			local traveled = horizontalDistance(state.startXZ, hrp.Position)
			if traveled >= state.maxDistance or now >= state.endsAt then
				stopDash(dashPlayer)
				continue
			end

			local currentY = hrp.AssemblyLinearVelocity.Y
			local dashVel = state.direction * state.speed
			hrp.AssemblyLinearVelocity = Vector3.new(dashVel.X, currentY, dashVel.Z)
		end
		if next(activeDashes) == nil and dashHeartbeatConn then
			dashHeartbeatConn:Disconnect()
			dashHeartbeatConn = nil
		end
	end)
end

local function tryStartDash(player: Player): boolean
	if activeDashes[player] then
		return false
	end
	if not playerMayDash(player) then
		return false
	end

	local now = workspace:GetServerTimeNow()
	local cooldownUntil = player:GetAttribute(ATTR_DASH_COOLDOWN_UNTIL)
	if typeof(cooldownUntil) == "number" and now < cooldownUntil then
		return false
	end

	local character = player.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not hrp or humanoid.Health <= 0 then
		return false
	end
	if humanoid.SeatPart ~= nil then
		return false
	end
	local state = humanoid:GetState()
	if state == Enum.HumanoidStateType.Dead or state == Enum.HumanoidStateType.Ragdoll then
		return false
	end

	local speed = dashSpeed()
	local distance = dashDistance()
	local direction = getDashDirection(humanoid, hrp)
	local duration = distance / speed

	lastDashToken[player] = (lastDashToken[player] or 0) + 1
	local token = lastDashToken[player]

	local startPos = hrp.Position
	activeDashes[player] = {
		token = token,
		startXZ = Vector3.new(startPos.X, 0, startPos.Z),
		direction = direction,
		speed = speed,
		maxDistance = distance,
		endsAt = now + duration,
	}

	player:SetAttribute(ATTR_DASH_COOLDOWN_UNTIL, now + dashCooldownSeconds())

	local currentY = hrp.AssemblyLinearVelocity.Y
	local dashVel = direction * speed
	hrp.AssemblyLinearVelocity = Vector3.new(dashVel.X, currentY, dashVel.Z)

	ensureDashHeartbeat()
	return true
end

local dashRemote = getDashRemote()
publishDashTunables()
dashRemote.OnServerEvent:Connect(function(player: Player)
	tryStartDash(player)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	stopAllDashesForPlayer(player)
	lastDashToken[player] = nil
end)

Players.PlayerAdded:Connect(function(player: Player)
	player.CharacterRemoving:Connect(function()
		stopAllDashesForPlayer(player)
	end)
	player:GetAttributeChangedSignal("IsOut"):Connect(function()
		if player:GetAttribute("IsOut") == true then
			stopAllDashesForPlayer(player)
		end
	end)
end)

for _, player in Players:GetPlayers() do
	task.spawn(function()
		player.CharacterRemoving:Connect(function()
			stopAllDashesForPlayer(player)
		end)
		player:GetAttributeChangedSignal("IsOut"):Connect(function()
			if player:GetAttribute("IsOut") == true then
				stopAllDashesForPlayer(player)
			end
		end)
	end)
end

print(`{SCRIPT_TAG} ready — dash remote {Config.DASH_REMOTE_NAME}`)