-- Studio setup: DodgeballMatchNpc.md
-- Server registry for Studio single-player test NPCs (see DodgeballSinglePlayerTest + DodgeballDebugConfig).

--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")
local Workspace = game:GetService("Workspace")

local Config = require(ServerScriptService:WaitForChild("DodgeballConfig"))

type OutCharacterModule = {
	applyToNpc: (Model) -> (),
	clearNpc: (Model) -> (),
	restoreNpc: (Model) -> (),
}

local NOOP_OUT_CHARACTER: OutCharacterModule = {
	applyToNpc = function() end,
	clearNpc = function() end,
	restoreNpc = function() end,
}

local outCharacterModule: OutCharacterModule? = nil
local outCharacterLoadWarned = false

local function getOutCharacter(): OutCharacterModule
	if outCharacterModule then
		return outCharacterModule
	end
	local child = ServerScriptService:FindFirstChild("DodgeballOutCharacter")
	if not child or not child:IsA("ModuleScript") then
		if not outCharacterLoadWarned then
			outCharacterLoadWarned = true
			warn(
				"[DodgeballMatchNpc] DodgeballOutCharacter missing — add to default.project.json and reconnect Rojo. NPC OUT ragdoll disabled until synced."
			)
		end
		outCharacterModule = NOOP_OUT_CHARACTER
		return outCharacterModule
	end
	local ok, loaded = pcall(require, child)
	if not ok or type(loaded) ~= "table" then
		if not outCharacterLoadWarned then
			outCharacterLoadWarned = true
			warn(`[DodgeballMatchNpc] DodgeballOutCharacter failed to load ({loaded}).`)
		end
		outCharacterModule = NOOP_OUT_CHARACTER
		return outCharacterModule
	end
	outCharacterModule = loaded :: OutCharacterModule
	return outCharacterModule
end

export type NpcRecord = {
	sortId: number,
	teamName: string?,
	isOut: boolean,
	matchParticipant: boolean,
	model: Model?,
	walkToken: number,
	walkAnimUnavailable: boolean,
}

local ATTR_IS_NPC = "DodgeballTestNpc"
local NPC_TAG = "DodgeballTestNpc"
local ATTR_TEAM_NAME = "MatchTeamName"
local ATTR_IS_OUT = "IsOut"
local ATTR_MATCH_PARTICIPANT = "MatchParticipant"
local ATTR_SORT_ID = "NpcSortId"
local FOLDER_NAME = "DodgeballTestNpcs"

local SPAWN_Y_OFFSET = 4
local WALK_RADIUS = 36
local MOVE_TO_TIMEOUT_SECONDS = 10

local PLACE_WALK_ANIMATION_NAME = "DodgeballTestNpcWalk"
local FALLBACK_WALK_ANIMATION_R15 = "rbxassetid://507777826"

local walkAnimHelpWarned = false

local npcRecords: { NpcRecord } = {}
local npcFolder: Folder? = nil
local randomWalkRunning = false
local walkTracks: { [Model]: AnimationTrack } = {}

local DodgeballMatchNpc = {}

local function ensureFolder(): Folder
	if npcFolder and npcFolder.Parent then
		return npcFolder
	end
	local existing = Workspace:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		npcFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = Workspace
	npcFolder = folder
	return folder
end

local function isLobbySpawn(spawn: SpawnLocation): boolean
	local name = Config.LOBBY_SPAWN_NAME
	if typeof(name) == "string" and name ~= "" and spawn.Name == name then
		return true
	end
	local tag = Config.LOBBY_SPAWN_TAG
	if typeof(tag) == "string" and tag ~= "" and CollectionService:HasTag(spawn, tag) then
		return true
	end
	return false
end

local function findTeamSpawnLocation(teamName: string): SpawnLocation?
	local team = Teams:FindFirstChild(teamName)
	if not team or not team:IsA("Team") then
		return nil
	end
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("SpawnLocation") and not isLobbySpawn(descendant) then
			if descendant.Neutral == false and descendant.TeamColor == team.TeamColor then
				return descendant
			end
		end
	end
	return nil
end

local function findOpposingTeamSpawnLocation(teamName: string): SpawnLocation?
	for _, otherName in Config.TEAM_NAMES do
		if typeof(otherName) == "string" and otherName ~= teamName then
			return findTeamSpawnLocation(otherName)
		end
	end
	return nil
end

local function arenaCFrameForTeam(teamName: string): CFrame?
	local spawn = findTeamSpawnLocation(teamName)
	if not spawn then
		return nil
	end
	local pos = spawn.CFrame.Position + Vector3.new(0, SPAWN_Y_OFFSET, 0)
	local opposing = findOpposingTeamSpawnLocation(teamName)
	if opposing then
		local target = opposing.CFrame.Position
		local lookAt = Vector3.new(target.X, pos.Y, target.Z)
		if (lookAt - pos).Magnitude > 0.5 then
			return CFrame.lookAt(pos, lookAt)
		end
	end
	return spawn.CFrame + Vector3.new(0, SPAWN_Y_OFFSET, 0)
end

local function applyRecordAttributes(model: Model, record: NpcRecord)
	model:SetAttribute(ATTR_IS_NPC, true)
	model:SetAttribute(ATTR_SORT_ID, record.sortId)
	model:SetAttribute(ATTR_IS_OUT, record.isOut)
	model:SetAttribute(ATTR_MATCH_PARTICIPANT, record.matchParticipant)
	if record.teamName then
		model:SetAttribute(ATTR_TEAM_NAME, record.teamName)
	else
		model:SetAttribute(ATTR_TEAM_NAME, nil)
	end
	CollectionService:AddTag(model, NPC_TAG)
end

local function stopWalkAnimation(model: Model)
	local track = walkTracks[model]
	if track then
		track:Stop(0.15)
		walkTracks[model] = nil
	end
end

local function findRecordForModel(model: Model): NpcRecord?
	for _, record in npcRecords do
		if record.model == model then
			return record
		end
	end
	return nil
end

local function findWalkAnimationInModel(model: Model): Animation?
	for _, child in model:GetDescendants() do
		if child:IsA("Animation") then
			local nameLower = string.lower(child.Name)
			if string.find(nameLower, "walk", 1, true) and not string.find(nameLower, "run", 1, true) then
				return child
			end
		end
	end
	return nil
end

local function findPlaceWalkAnimation(): Animation?
	for _, parent in { ServerStorage, ReplicatedStorage } do
		local inst = parent:FindFirstChild(PLACE_WALK_ANIMATION_NAME)
		if inst and inst:IsA("Animation") then
			return inst
		end
	end
	return nil
end

local function resolveWalkAnimationSource(model: Model): Animation?
	local embedded = findWalkAnimationInModel(model)
	if embedded then
		return embedded
	end
	local placeAnim = findPlaceWalkAnimation()
	if placeAnim then
		return placeAnim
	end
	local fallback = Instance.new("Animation")
	fallback.AnimationId = FALLBACK_WALK_ANIMATION_R15
	return fallback
end

local function ensureAnimator(humanoid: Humanoid): Animator
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		return animator
	end
	animator = Instance.new("Animator")
	animator.Parent = humanoid
	return animator
end

local function playWalkAnimation(model: Model, humanoid: Humanoid)
	local record = findRecordForModel(model)
	if record and record.walkAnimUnavailable then
		return
	end
	local existing = walkTracks[model]
	if existing and existing.IsPlaying then
		return
	end
	local animator = ensureAnimator(humanoid)
	local animSource = resolveWalkAnimationSource(model)
	local ownsFallbackInstance = animSource.Parent == nil
	local ok, track = pcall(function()
		return animator:LoadAnimation(animSource)
	end)
	if ownsFallbackInstance then
		animSource:Destroy()
	end
	if not ok or not track then
		if record then
			record.walkAnimUnavailable = true
		end
		if not walkAnimHelpWarned then
			walkAnimHelpWarned = true
			warn(
				`[DodgeballMatchNpc] Walk animation failed to load. Add an Animation named {PLACE_WALK_ANIMATION_NAME} under ServerStorage (use a walk clip owned by this experience), or paste an R15 walk from the Animation Editor. NPCs will still MoveTo without walk cycles.`
			)
		end
		return
	end
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Movement
	track:Play(0.1)
	walkTracks[model] = track
end

local function createNpcModel(record: NpcRecord): Model?
	local ok, model = pcall(function()
		local description = Players:GetHumanoidDescriptionFromUserId(156)
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model or not model:IsA("Model") then
		ok, model = pcall(function()
			return Players:CreateHumanoidModelFromUserId(156)
		end)
	end
	if not ok or not model or not model:IsA("Model") then
		warn("[DodgeballMatchNpc] Failed to create humanoid model for test NPC.")
		return nil
	end
	model.Name = `TestNpc_{-record.sortId}`
	applyRecordAttributes(model, record)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		ensureAnimator(humanoid)
	end
	model.Parent = ensureFolder()
	return model
end

local function destroyModel(model: Model?)
	if model then
		stopWalkAnimation(model)
	end
	if model and model.Parent then
		model:Destroy()
	end
end

function DodgeballMatchNpc.getActiveCount(): number
	return #npcRecords
end

function DodgeballMatchNpc.getRecords(): { NpcRecord }
	return npcRecords
end

function DodgeballMatchNpc.destroyAll()
	for _, record in npcRecords do
		if record.model then
			getOutCharacter().clearNpc(record.model)
		end
		destroyModel(record.model)
	end
	table.clear(npcRecords)
end

function DodgeballMatchNpc.spawnMany(count: number): boolean
	DodgeballMatchNpc.destroyAll()
	if count < 1 then
		return false
	end
	local folder = ensureFolder()
	for i = 1, count do
		local record: NpcRecord = {
			sortId = -i,
			teamName = nil,
			isOut = false,
			matchParticipant = false,
			model = nil,
			walkToken = 0,
			walkAnimUnavailable = false,
		}
		local model = createNpcModel(record)
		if not model then
			DodgeballMatchNpc.destroyAll()
			return false
		end
		record.model = model
		table.insert(npcRecords, record)
	end
	folder:SetAttribute("NpcCount", #npcRecords)
	warn(`[DodgeballMatchNpc] Spawned {#npcRecords} test NPC(s).`)
	return true
end

function DodgeballMatchNpc.npcFromPart(part: BasePart): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end
	if model:GetAttribute(ATTR_IS_NPC) == true then
		return model
	end
	return nil
end

function DodgeballMatchNpc.getTeamName(npc: Model): string?
	local onModel = npc:GetAttribute(ATTR_TEAM_NAME)
	if typeof(onModel) == "string" and onModel ~= "" then
		return onModel
	end
	for _, record in npcRecords do
		if record.model == npc then
			return record.teamName
		end
	end
	return nil
end

function DodgeballMatchNpc.isMatchParticipant(npc: Model): boolean
	if npc:GetAttribute(ATTR_MATCH_PARTICIPANT) == true then
		return true
	end
	for _, record in npcRecords do
		if record.model == npc then
			return record.matchParticipant
		end
	end
	return false
end

function DodgeballMatchNpc.isOut(npc: Model): boolean
	if npc:GetAttribute(ATTR_IS_OUT) == true then
		return true
	end
	for _, record in npcRecords do
		if record.model == npc and record.isOut then
			return true
		end
	end
	return false
end

function DodgeballMatchNpc.setTeamName(npc: Model, teamName: string)
	for _, record in npcRecords do
		if record.model == npc then
			record.teamName = teamName
			npc:SetAttribute(ATTR_TEAM_NAME, teamName)
			return
		end
	end
end

local function fireEliminatedBridge()
	local bridge = ServerScriptService:FindFirstChild("DodgeballRoundBridge")
	if not bridge then
		return
	end
	local ev = bridge:FindFirstChild("PlayerEliminated")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire()
	end
	local evalFn = bridge:FindFirstChild("EvaluateWinCondition")
	if evalFn and evalFn:IsA("BindableFunction") then
		pcall(function()
			(evalFn :: BindableFunction):Invoke()
		end)
	end
end

function DodgeballMatchNpc.eliminateAllActiveOnTeam(teamName: string): number
	local eliminated = 0
	for _, record in npcRecords do
		if not record.matchParticipant or record.isOut or record.teamName ~= teamName then
			continue
		end
		local model = record.model
		if not model or not model.Parent then
			continue
		end
		DodgeballMatchNpc.eliminate(model)
		eliminated += 1
	end
	return eliminated
end

function DodgeballMatchNpc.eliminate(npc: Model)
	if DodgeballMatchNpc.isOut(npc) then
		return
	end
	for _, record in npcRecords do
		if record.model == npc then
			record.isOut = true
			record.walkToken += 1
			stopWalkAnimation(npc)
			local humanoid = npc:FindFirstChildOfClass("Humanoid")
			local hrp = npc:FindFirstChild("HumanoidRootPart") :: BasePart?
			if humanoid then
				humanoid.WalkSpeed = 0
				pcall(function()
					humanoid:Move(Vector3.zero)
				end)
				if hrp then
					pcall(function()
						humanoid:MoveTo(hrp.Position)
					end)
				end
			end
			npc:SetAttribute(ATTR_IS_OUT, true)
			getOutCharacter().applyToNpc(npc)
			warn(`[DodgeballMatchNpc] {npc.Name} is OUT.`)
			fireEliminatedBridge()
			return
		end
	end
end

function DodgeballMatchNpc.clearAllOuts()
	for _, record in npcRecords do
		record.isOut = false
		record.walkToken += 1
		if record.model and record.model.Parent then
			getOutCharacter().restoreNpc(record.model)
			record.model:SetAttribute(ATTR_IS_OUT, false)
		else
			record.model = createNpcModel(record)
			if record.model then
				record.model:SetAttribute(ATTR_IS_OUT, false)
			end
		end
	end
end

function DodgeballMatchNpc.setAllMatchParticipants(participating: boolean)
	for _, record in npcRecords do
		record.matchParticipant = participating
		record.isOut = false
		if record.model then
			record.model:SetAttribute(ATTR_MATCH_PARTICIPANT, participating)
			record.model:SetAttribute(ATTR_IS_OUT, false)
		end
	end
end

local function teleportRecordToArena(record: NpcRecord)
	if record.isOut or not record.matchParticipant or not record.teamName then
		return
	end
	if not record.model or not record.model.Parent then
		record.model = createNpcModel(record)
	end
	local model = record.model
	if not model then
		return
	end
	local cf = arenaCFrameForTeam(record.teamName)
	if not cf then
		warn(`[DodgeballMatchNpc] No arena spawn for team {record.teamName}.`)
		return
	end
	local hrp = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		model:PivotTo(cf)
	end
end

function DodgeballMatchNpc.spawnAllAtTeamArenas()
	for _, record in npcRecords do
		teleportRecordToArena(record)
	end
end

function DodgeballMatchNpc.respawnActiveAtTeamArenas()
	for _, record in npcRecords do
		if record.isOut then
			continue
		end
		if not record.model or not record.model.Parent then
			record.model = createNpcModel(record)
			applyRecordAttributes(record.model, record)
		end
		teleportRecordToArena(record)
	end
end

local function randomWalkPoint(origin: Vector3): Vector3
	local angle = math.random() * math.pi * 2
	local dist = WALK_RADIUS * (0.25 + math.random() * 0.75)
	return origin + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
end

local function runRandomWalkLoop()
	if randomWalkRunning then
		return
	end
	randomWalkRunning = true
	task.spawn(function()
		while #npcRecords > 0 do
			for _, record in npcRecords do
				if record.isOut or not record.matchParticipant then
					continue
				end
				local model = record.model
				if not model or not model.Parent then
					continue
				end
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				local hrp = model:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not humanoid or not hrp or humanoid.Health <= 0 then
					continue
				end
				record.walkToken += 1
				local token = record.walkToken
				local target = randomWalkPoint(hrp.Position)
				playWalkAnimation(model, humanoid)
				humanoid:MoveTo(target)
				local moveDone = false
				local moveConn = humanoid.MoveToFinished:Connect(function()
					moveDone = true
				end)
				local deadline = os.clock() + MOVE_TO_TIMEOUT_SECONDS
				while not moveDone and record.walkToken == token and os.clock() < deadline do
					if humanoid.Health <= 0 or not model.Parent then
						break
					end
					task.wait(0.1)
				end
				moveConn:Disconnect()
				stopWalkAnimation(model)
				if record.walkToken ~= token then
					continue
				end
				task.wait(0.35 + math.random() * 1.25)
			end
			task.wait(0.35)
		end
		randomWalkRunning = false
	end)
end

function DodgeballMatchNpc.beginRandomWalk()
	runRandomWalkLoop()
end

function DodgeballMatchNpc.isNpcModel(model: Model): boolean
	return model:GetAttribute(ATTR_IS_NPC) == true
end

function DodgeballMatchNpc.forEachActiveNpc(callback: (Model, NpcRecord) -> ())
	for _, record in npcRecords do
		if record.matchParticipant and not record.isOut and record.model and record.model.Parent then
			callback(record.model, record)
		end
	end
end

function DodgeballMatchNpc.teamHasParticipant(teamName: string): boolean
	for _, record in npcRecords do
		if record.matchParticipant and record.teamName == teamName then
			return true
		end
	end
	return false
end

function DodgeballMatchNpc.teamHasActiveMember(teamName: string): boolean
	for _, record in npcRecords do
		if record.matchParticipant and not record.isOut and record.teamName == teamName then
			return true
		end
	end
	return false
end

function DodgeballMatchNpc.isTeamFullyOut(teamName: string): boolean
	local hasMember = false
	for _, record in npcRecords do
		if record.matchParticipant and record.teamName == teamName then
			hasMember = true
			if not record.isOut then
				return false
			end
		end
	end
	return hasMember
end

function DodgeballMatchNpc.allParticipantsOut(): boolean
	local any = false
	for _, record in npcRecords do
		if not record.matchParticipant then
			continue
		end
		any = true
		if not record.isOut then
			return false
		end
	end
	return any
end

return DodgeballMatchNpc