-- Studio setup: DodgeballDashClient.md
-- LocalScript: DodgeballDashClient under StarterPlayer → StarterPlayerScripts
-- Left Shift (desktop), Left Bumper (gamepad), on-screen Dash button (touch).

--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SCRIPT_TAG = "[DodgeballDashClient]"
local ACTION_DASH = "DodgeballDash"
local ROUND_STATUS_FOLDER = "RoundStatus"
local ATTR_DASH_COOLDOWN_UNTIL = "DashCooldownUntil"

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local dashCooldownSeconds = 4
local remotes: Folder? = nil
local dashRemote: RemoteEvent? = nil
local warnedMissingDashRemote = false

local function readTunable(name: string, fallback: number): number
	if remotes then
		local value = remotes:GetAttribute(name)
		if typeof(value) == "number" and value > 0 then
			return value
		end
	end
	return fallback
end

local function hookTunableSignals()
	if not remotes then
		return
	end
	remotes:GetAttributeChangedSignal("DASH_COOLDOWN_SECONDS"):Connect(function()
		dashCooldownSeconds = readTunable("DASH_COOLDOWN_SECONDS", 4)
	end)
	dashCooldownSeconds = readTunable("DASH_COOLDOWN_SECONDS", 4)
end

local function attachRemotes(folder: Folder)
	remotes = folder
	local remoteName = "RequestDash"
	local remote = folder:FindFirstChild(remoteName)
	if not remote then
		remote = folder:WaitForChild(remoteName, 30)
	end
	if remote and remote:IsA("RemoteEvent") then
		dashRemote = remote
	elseif not warnedMissingDashRemote then
		warnedMissingDashRemote = true
		warn(`{SCRIPT_TAG} {remoteName} missing — is DodgeballDashService running via Rojo?`)
	end
	hookTunableSignals()
end

task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("DodgeballRemotes", 60)
	if folder and folder:IsA("Folder") then
		attachRemotes(folder)
		return
	end
	ReplicatedStorage.ChildAdded:Connect(function(child)
		if child.Name == "DodgeballRemotes" and child:IsA("Folder") then
			attachRemotes(child)
		end
	end)
end)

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

local function canDashNow(): boolean
	if player:GetAttribute("IsOut") == true then
		return false
	end
	local phase = getMatchPhase()
	if phase == "InMatch" and player:GetAttribute("MatchParticipant") ~= true then
		return false
	end
	local now = workspace:GetServerTimeNow()
	local untilTime = player:GetAttribute(ATTR_DASH_COOLDOWN_UNTIL)
	if typeof(untilTime) == "number" and now < untilTime then
		return false
	end
	local character = player.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	return true
end

local function requestDash()
	if not canDashNow() then
		return
	end
	local remote = dashRemote
	if not remote then
		return
	end
	remote:FireServer()
end

local staleGui = playerGui:FindFirstChild("DodgeballDashGui")
if staleGui then
	staleGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DodgeballDashGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 45
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local function strokeFrame(frame: Frame, thickness: number, color: Color3)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Color = color
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	return stroke
end

local hudRoot = Instance.new("Frame")
hudRoot.Name = "DashHud"
hudRoot.AnchorPoint = Vector2.new(1, 1)
hudRoot.Position = UDim2.new(1, -16, 1, -108)
hudRoot.Size = UDim2.fromOffset(76, 76)
hudRoot.BackgroundTransparency = 1
hudRoot.Parent = screenGui

local cooldownBack = Instance.new("Frame")
cooldownBack.Name = "CooldownBackground"
cooldownBack.Size = UDim2.fromOffset(64, 12)
cooldownBack.Position = UDim2.new(0.5, 0, 1, -4)
cooldownBack.AnchorPoint = Vector2.new(0.5, 1)
cooldownBack.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
cooldownBack.BorderSizePixel = 0
cooldownBack.Parent = hudRoot
strokeFrame(cooldownBack, 1, Color3.fromRGB(70, 70, 70))

local cooldownFill = Instance.new("Frame")
cooldownFill.Name = "CooldownFill"
cooldownFill.Size = UDim2.fromScale(1, 1)
cooldownFill.BackgroundColor3 = Color3.fromRGB(120, 220, 255)
cooldownFill.BorderSizePixel = 0
cooldownFill.Parent = cooldownBack

local cooldownLabel = Instance.new("TextLabel")
cooldownLabel.Name = "CooldownLabel"
cooldownLabel.Size = UDim2.new(1, 0, 0, 18)
cooldownLabel.Position = UDim2.new(0, 0, 0, -20)
cooldownLabel.BackgroundTransparency = 1
cooldownLabel.Font = Enum.Font.GothamBold
cooldownLabel.TextSize = 13
cooldownLabel.TextColor3 = Color3.new(1, 1, 1)
cooldownLabel.TextStrokeTransparency = 0.4
cooldownLabel.Text = "Dash"
cooldownLabel.Parent = hudRoot

local dashButton = Instance.new("TextButton")
dashButton.Name = "DashButton"
dashButton.Size = UDim2.fromOffset(56, 56)
dashButton.Position = UDim2.new(0.5, 0, 0, 0)
dashButton.AnchorPoint = Vector2.new(0.5, 0)
dashButton.BackgroundColor3 = Color3.fromRGB(45, 55, 75)
dashButton.BorderSizePixel = 0
dashButton.Text = "DASH"
dashButton.Font = Enum.Font.GothamBold
dashButton.TextSize = 14
dashButton.TextColor3 = Color3.fromRGB(200, 240, 255)
dashButton.AutoButtonColor = true
dashButton.Parent = hudRoot
strokeFrame(dashButton, 1.5, Color3.fromRGB(100, 160, 220))

local buttonCooldownOverlay = Instance.new("Frame")
buttonCooldownOverlay.Name = "ButtonCooldownOverlay"
buttonCooldownOverlay.Size = UDim2.fromScale(1, 0)
buttonCooldownOverlay.Position = UDim2.fromScale(0, 1)
buttonCooldownOverlay.AnchorPoint = Vector2.new(0, 1)
buttonCooldownOverlay.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
buttonCooldownOverlay.BackgroundTransparency = 0.35
buttonCooldownOverlay.BorderSizePixel = 0
buttonCooldownOverlay.ZIndex = 2
buttonCooldownOverlay.Parent = dashButton

local touchPrimary = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
dashButton.Visible = touchPrimary or UserInputService.TouchEnabled

dashButton.Activated:Connect(function()
	requestDash()
end)

local function onDashAction(_name: string, inputState: Enum.UserInputState, _inputObject: InputObject)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	requestDash()
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindActionAtPriority(
	ACTION_DASH,
	onDashAction,
	false,
	Enum.ContextActionPriority.High.Value,
	Enum.KeyCode.LeftShift,
	Enum.KeyCode.ButtonL1
)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if input.KeyCode ~= Enum.KeyCode.LeftShift then
		return
	end
	if gameProcessed then
		return
	end
	requestDash()
end)

local function cooldownFraction(): number
	local now = workspace:GetServerTimeNow()
	local untilTime = player:GetAttribute(ATTR_DASH_COOLDOWN_UNTIL)
	if typeof(untilTime) ~= "number" or now >= untilTime then
		return 0
	end
	local total = dashCooldownSeconds
	if total <= 0 then
		total = 4
	end
	local remaining = untilTime - now
	return math.clamp(remaining / total, 0, 1)
end

local function updateCooldownUi()
	local frac = cooldownFraction()
	local ready = frac <= 0.001
	cooldownFill.Size = UDim2.fromScale(ready and 1 or frac, 1)
	cooldownFill.BackgroundColor3 = if ready
		then Color3.fromRGB(120, 220, 255)
		else Color3.fromRGB(80, 90, 100)
	buttonCooldownOverlay.Size = UDim2.fromScale(1, frac)
	if ready then
		cooldownLabel.Text = "Dash"
		dashButton.Text = "DASH"
	else
		local untilTime = player:GetAttribute(ATTR_DASH_COOLDOWN_UNTIL)
		local remaining = if typeof(untilTime) == "number" then math.max(0, untilTime - workspace:GetServerTimeNow()) else 0
		local text = string.format("%.1fs", remaining)
		cooldownLabel.Text = `Dash {text}`
		dashButton.Text = text
	end
	dashButton.Active = ready and canDashNow()
end

RunService.RenderStepped:Connect(updateCooldownUi)
player:GetAttributeChangedSignal(ATTR_DASH_COOLDOWN_UNTIL):Connect(updateCooldownUi)
player:GetAttributeChangedSignal("IsOut"):Connect(updateCooldownUi)
player:GetAttributeChangedSignal("MatchParticipant"):Connect(updateCooldownUi)