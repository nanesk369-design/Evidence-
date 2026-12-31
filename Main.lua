--// Clean up previous instance on re-run
if _G.EvidenceHelperCleanup then
    pcall(_G.EvidenceHelperCleanup)
end

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Connections = {}
local function trackConn(conn)
    table.insert(Connections, conn)
    return conn
end

--// ==========================================
--// STATE & CONFIGURATION
--// ==========================================
local State = {
    -- Main
    Fullbright = false,
    NoVHS = false,
    AntiJumpscare = false,
    Noclip = false,
    SpeedEnabled = false,
    WalkSpeed = 28,
    JumpEnabled = false,
    JumpPower = 55,

    -- ESP
    EspMonster = false,
    EspEvidence = false,
    EspNotes = false,
    EspBody = false,
    EspHiding = false,
    EspSwitches = false,

    -- Auto
    AutoFarm = false,
    AutoPhoto = false,
    AutoRadioMonster = false,
    AutoLightsOff = false,
    DodgeMonster = false,
    InstantInteract = false,
    AutoInteract = false,
    DodgeMode = "Hiding", -- "Hiding" or "Inicio"
    DodgeReturn = true,
    DodgeRange = 32,

    -- Music
    MuteGameAudio = false,
    PlayMusic = false,
    MusicVolume = 0.5,
}

local OriginalLighting = {
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    ExposureCompensation = Lighting.ExposureCompensation,
}

local LightingEffectsState = {}
local PromptOriginalHold = {}
local SavedVolumes = {}
local FiredHistory = {}
local FiredNoteObjects = {}
local PromptCooldown = {}

-- Dodge & Auto state
local IsDodging = false
local DodgeStartTime = 0
local LastDodgeTime = 0
local PreDodgeCFrame = nil
local FarmRunning = false
local LightsTaskRunning = false
local LastPhotoClick = 0
local LastRadioClick = 0

local MusicTracks = {
    { Name = "1. Chill & Relaxed", Id = "1848354536" },
    { Name = "2. Upbeat Pop", Id = "1837879082" },
    { Name = "3. Happy Acoustic", Id = "1841647093" },
    { Name = "4. Smooth Jazz", Id = "1839246711" },
    { Name = "5. Upbeat Synth", Id = "1845756489" },
    { Name = "6. Disco Groove", Id = "9046862941" },
}
local CurrentTrackIndex = 1

--// ==========================================
--// GUI CREATION (455 x 365, 6 HORIZONTAL TABS)
--// ==========================================
local guiParent = (gethui and gethui()) or CoreGui
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EvidenceProV5"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = guiParent end)
if not ScreenGui.Parent then ScreenGui.Parent = playerGui end

local CustomMusic = Instance.new("Sound")
CustomMusic.Name = "EvidenceHelperMusic"
CustomMusic.SoundId = "rbxassetid://" .. MusicTracks[CurrentTrackIndex].Id
CustomMusic.Volume = State.MusicVolume
CustomMusic.Looped = true
CustomMusic.Parent = SoundService

--// Floating Logo Button
local LogoBtn = Instance.new("TextButton")
LogoBtn.Name = "LogoButton"
LogoBtn.Size = UDim2.fromOffset(50, 50)
LogoBtn.Position = UDim2.new(0, 14, 0.5, -25)
LogoBtn.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
LogoBtn.Text = "EV"
LogoBtn.TextColor3 = Color3.fromRGB(0, 215, 255)
LogoBtn.Font = Enum.Font.GothamBold
LogoBtn.TextSize = 18
LogoBtn.Parent = ScreenGui
Instance.new("UICorner", LogoBtn).CornerRadius = UDim.new(1, 0)
local logoStroke = Instance.new("UIStroke", LogoBtn)
logoStroke.Color = Color3.fromRGB(0, 215, 255)
logoStroke.Thickness = 2

--// Main Menu Frame
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainMenu"
MainFrame.Size = UDim2.fromOffset(455, 365)
MainFrame.Position = UDim2.new(0.5, -227, 0.5, -182)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 19, 27)
MainFrame.BackgroundTransparency = 0.05
MainFrame.Visible = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)
local mainStroke = Instance.new("UIStroke", MainFrame)
mainStroke.Color = Color3.fromRGB(55, 68, 95)
mainStroke.Thickness = 1.5

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Color3.fromRGB(24, 29, 42)
Header.Parent = MainFrame
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -55, 1, 0)
Title.Position = UDim2.fromOffset(14, 0)
Title.BackgroundTransparency = 1
Title.Text = "EVIDENCE PRO V5  •  CASE HELPER"
Title.TextColor3 = Color3.fromRGB(240, 246, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(28, 26)
CloseBtn.Position = UDim2.new(1, -34, 0, 5)
CloseBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 70)
CloseBtn.Text = "—"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 13
CloseBtn.Parent = Header
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

--// Horizontal Tab Bar (Main, ESP, Auto, Music, Setting, Info)
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 32)
TabBar.Position = UDim2.fromOffset(8, 40)
TabBar.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
TabBar.Parent = MainFrame
Instance.new("UICorner", TabBar).CornerRadius = UDim.new(0, 8)

local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TabLayout.Padding = UDim.new(0, 4)

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -16, 0, 22)
StatusLabel.Position = UDim2.new(0, 8, 1, -26)
StatusLabel.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
StatusLabel.Text = "Ready!"
StatusLabel.TextColor3 = Color3.fromRGB(150, 220, 255)
StatusLabel.Font = Enum.Font.GothamMedium
StatusLabel.TextSize = 11
StatusLabel.Parent = MainFrame
Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 6)

local function setStatus(msg)
    StatusLabel.Text = msg
end

local ContentContainer = Instance.new("Frame")
ContentContainer.Size = UDim2.new(1, -16, 1, -106)
ContentContainer.Position = UDim2.fromOffset(8, 76)
ContentContainer.BackgroundTransparency = 1
ContentContainer.Parent = MainFrame

local TabNames = { "Main", "ESP", "Auto", "Music", "Setting", "Info" }
local TabPages = {}
local TabButtons = {}

local function selectTab(name)
    for _, tName in ipairs(TabNames) do
        local isSelected = (tName == name)
        TabPages[tName].Visible = isSelected
        TabButtons[tName].BackgroundColor3 = isSelected and Color3.fromRGB(0, 155, 215) or Color3.fromRGB(30, 35, 48)
        TabButtons[tName].TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 195, 215)
    end
end

for _, tName in ipairs(TabNames) do
    local tBtn = Instance.new("TextButton")
    tBtn.Size = UDim2.new(1 / #TabNames, -5, 0, 25)
    tBtn.BackgroundColor3 = Color3.fromRGB(30, 35, 48)
    tBtn.Text = tName
    tBtn.TextColor3 = Color3.fromRGB(185, 195, 215)
    tBtn.Font = Enum.Font.GothamBold
    tBtn.TextSize = 12
    tBtn.Parent = TabBar
    Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 6)
    TabButtons[tName] = tBtn

    local page = Instance.new("ScrollingFrame")
    page.Name = "Page_" .. tName
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 4
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = ContentContainer

    local pLayout = Instance.new("UIListLayout", page)
    pLayout.Padding = UDim.new(0, 6)
    pLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TabPages[tName] = page

    trackConn(tBtn.MouseButton1Click:Connect(function() selectTab(tName) end))
end
selectTab("Main")

local function makeDraggable(dragHandle, target)
    local dragging, dragInput, dragStart, startPos
    trackConn(dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end))
    trackConn(dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

makeDraggable(LogoBtn, LogoBtn)
makeDraggable(Header, MainFrame)
trackConn(LogoBtn.MouseButton1Click:Connect(function() MainFrame.Visible = not MainFrame.Visible end))
trackConn(CloseBtn.MouseButton1Click:Connect(function() MainFrame.Visible = false end))

--// ==========================================
--// UI BUILDERS
--// ==========================================
local function addSection(page, text)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -6, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = "  " .. text
    lbl.TextColor3 = Color3.fromRGB(0, 205, 255)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = page
    return lbl
end

local function addToggle(page, text, stateKey, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -6, 0, 32)
    btn.BackgroundColor3 = Color3.fromRGB(28, 33, 45)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = page
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -68, 1, 0)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(235, 240, 250)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = btn

    local status = Instance.new("TextLabel")
    status.Size = UDim2.fromOffset(50, 22)
    status.Position = UDim2.new(1, -58, 0.5, -11)
    status.BackgroundColor3 = State[stateKey] and Color3.fromRGB(35, 165, 95) or Color3.fromRGB(160, 50, 55)
    status.Text = State[stateKey] and "ON" or "OFF"
    status.TextColor3 = Color3.fromRGB(255, 255, 255)
    status.Font = Enum.Font.GothamBold
    status.TextSize = 11
    status.Parent = btn
    Instance.new("UICorner", status).CornerRadius = UDim.new(0, 6)

    trackConn(btn.MouseButton1Click:Connect(function()
        State[stateKey] = not State[stateKey]
        local on = State[stateKey]
        status.Text = on and "ON" or "OFF"
        status.BackgroundColor3 = on and Color3.fromRGB(35, 165, 95) or Color3.fromRGB(160, 50, 55)
        if callback then callback(on) end
    end))
    return btn
end

local function addButton(page, text, callback, bgColor)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -6, 0, 30)
    btn.BackgroundColor3 = bgColor or Color3.fromRGB(36, 44, 62)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(235, 245, 255)
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 12
    btn.Parent = page
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    trackConn(btn.MouseButton1Click:Connect(callback))
    return btn
end

local function addStepper(page, labelPrefix, stateKey, step, minVal, maxVal, onChange)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -6, 0, 32)
    row.BackgroundColor3 = Color3.fromRGB(25, 29, 40)
    row.Parent = page
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -90, 1, 0)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelPrefix .. ": " .. tostring(State[stateKey])
    lbl.TextColor3 = Color3.fromRGB(220, 230, 245)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local minus = Instance.new("TextButton")
    minus.Size = UDim2.fromOffset(34, 22)
    minus.Position = UDim2.new(1, -78, 0.5, -11)
    minus.BackgroundColor3 = Color3.fromRGB(55, 62, 82)
    minus.Text = "-"
    minus.TextColor3 = Color3.new(1, 1, 1)
    minus.Font = Enum.Font.GothamBold
    minus.TextSize = 14
    minus.Parent = row
    Instance.new("UICorner", minus).CornerRadius = UDim.new(0, 6)

    local plus = Instance.new("TextButton")
    plus.Size = UDim2.fromOffset(34, 22)
    plus.Position = UDim2.new(1, -40, 0.5, -11)
    plus.BackgroundColor3 = Color3.fromRGB(0, 145, 200)
    plus.Text = "+"
    plus.TextColor3 = Color3.new(1, 1, 1)
    plus.Font = Enum.Font.GothamBold
    plus.TextSize = 14
    plus.Parent = row
    Instance.new("UICorner", plus).CornerRadius = UDim.new(0, 6)

    local function update(delta)
        local nv = math.clamp(State[stateKey] + delta, minVal, maxVal)
        State[stateKey] = math.floor(nv * 100 + 0.5) / 100
        lbl.Text = labelPrefix .. ": " .. tostring(State[stateKey])
        if onChange then onChange(State[stateKey]) end
    end

    trackConn(minus.MouseButton1Click:Connect(function() update(-step) end))
    trackConn(plus.MouseButton1Click:Connect(function() update(step) end))
end

--// ==========================================
--// CORE HELPERS
--// ==========================================
local function getTargetPos(obj)
    if not obj then return nil end
    if obj:IsA("Model") then return obj:GetPivot().Position
    elseif obj:IsA("BasePart") then return obj.Position
    elseif obj:IsA("Attachment") then return obj.WorldPosition
    end
    return nil
end

local function teleportToPos(pos, label)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root and pos then
        root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
        if label then setStatus("TP -> " .. label) end
    end
end

-- Safe UI click via firesignal only (preserves mobile touch controls!)
local function clickGuiButtonSafe(btn)
    if not btn or not btn:IsA("GuiButton") then return end
    if firesignal then
        pcall(firesignal, btn.MouseButton1Click)
        pcall(firesignal, btn.Activated)
        pcall(firesignal, btn.TouchTap)
    end
end

local function isNotePrompt(prompt)
    local cur = prompt.Parent
    while cur and cur ~= workspace do
        local n = string.lower(cur.Name)
        if n == "papel" or string.find(n, "nota") or string.find(n, "carta") then return true end
        cur = cur.Parent
    end
    local act = string.lower(prompt.ActionText or "")
    return string.find(act, "read") ~= nil or string.find(act, "leer") ~= nil
end

local function hasFiredAction(prompt)
    local key = tostring(prompt.ActionText) .. "|" .. tostring(prompt.ObjectText)
    return FiredHistory[prompt] and FiredHistory[prompt][key] == true
end

local function markFiredAction(prompt)
    local key = tostring(prompt.ActionText) .. "|" .. tostring(prompt.ObjectText)
    FiredHistory[prompt] = FiredHistory[prompt] or {}
    FiredHistory[prompt][key] = true
    PromptCooldown[prompt] = tick()
end

local function triggerPromptSafe(prompt, allowRepeat)
    if not prompt or not prompt.Enabled then return false end
    if PromptCooldown[prompt] and (tick() - PromptCooldown[prompt] < 1.8) then return false end

    if isNotePrompt(prompt) then
        if FiredNoteObjects[prompt] or FiredNoteObjects[prompt.Parent] then return false end
        FiredNoteObjects[prompt] = true
        if prompt.Parent then FiredNoteObjects[prompt.Parent] = true end
    elseif not allowRepeat then
        if hasFiredAction(prompt) then return false end
    end

    markFiredAction(prompt)
    if fireproximityprompt then
        pcall(fireproximityprompt, prompt)
    else
        pcall(function()
            prompt.HoldDuration = 0
            prompt:InputHoldBegin()
            task.defer(function() pcall(function() prompt:InputHoldEnd() end) end)
        end)
    end
    return true
end

--// Monster Scanner
local IgnoredModels = {
    Cuerpo = true, Cuerpo2 = true, Casa = true, Tareas = true,
    CercoCasa = true, Sangre = true, SiluetasGis = true,
    TapasOscuras = true, LucesPuestas = true, CuerposAutores = true,
    EscenaAutores = true, IntroModelos = true,
}

local function isMonsterObject(obj)
    if not obj or not obj.Parent then return false end
    if IgnoredModels[obj.Name] then return false end
    if obj:IsDescendantOf(workspace:FindFirstChild("CuerposAutores") or ScreenGui) then return false end
    if obj:IsDescendantOf(workspace:FindFirstChild("EscenaAutores") or ScreenGui) then return false end
    if obj:IsDescendantOf(workspace:FindFirstChild("Tareas") or ScreenGui) then return false end
    if obj:IsDescendantOf(workspace:FindFirstChild("Casa") or ScreenGui) then return false end

    if obj:IsA("Model") then
        if Players:GetPlayerFromCharacter(obj) ~= nil then return false end
        local lower = string.lower(obj.Name)
        if string.find(lower, "entidad") or string.find(lower, "criatura") or string.find(lower, "acecho")
            or string.find(lower, "monster") or string.find(lower, "monstruo") or string.find(lower, "impostor")
            or string.find(lower, "fantasma") or string.find(lower, "susto") then
            return true
        end
        if obj:FindFirstChild("Craneo") or obj:FindFirstChild("Mandibula") then return true end
        local hum = obj:FindFirstChildOfClass("Humanoid")
        if hum and obj.Name ~= "Cuerpo" and obj.Name ~= "Cuerpo2" then return true end
    end
    return false
end

local function findMonsters()
    local monsters, seen = {}, {}
    local containers = { workspace }
    local para = workspace:FindFirstChild("Paranormal")
    if para then table.insert(containers, para) end
    for _, container in ipairs(containers) do
        for _, child in ipairs(container:GetChildren()) do
            if not seen[child] and isMonsterObject(child) then
                seen[child] = true
                table.insert(monsters, child)
            end
        end
    end
    return monsters
end

--// Hiding check & exit
local function isCurrentlyHiding()
    local escGui = playerGui:FindFirstChild("Escondite")
    if not escGui then return false end
    if escGui:IsA("ScreenGui") and not escGui.Enabled then return false end
    local btn = escGui:FindFirstChildWhichIsA("TextButton", true)
    return btn and btn.Visible
end

local function exitHidingAndReturn()
    local escGui = playerGui:FindFirstChild("Escondite")
    if escGui then
        local btn = escGui:FindFirstChildWhichIsA("TextButton", true)
        if btn and btn.Visible then clickGuiButtonSafe(btn) end
    end
    task.spawn(function()
        local waited = 0
        while isCurrentlyHiding() and waited < 1.5 do
            task.wait(0.1)
            waited = waited + 0.1
            if waited >= 0.4 and isCurrentlyHiding() then
                local eg = playerGui:FindFirstChild("Escondite")
                local b = eg and eg:FindFirstChildWhichIsA("TextButton", true)
                if b and b.Visible then clickGuiButtonSafe(b) end
            end
        end
        task.wait(0.35)
        if State.DodgeReturn and PreDodgeCFrame then
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame = PreDodgeCFrame end
        end
        PreDodgeCFrame = nil
    end)
end

--// ==========================================
--// NOTE & CASE FILE READER + ROOM RESOLVER
--// ==========================================
local function getActiveNoteSummary()
    local combined = {}
    local notaGui = playerGui:FindFirstChild("Nota")
    if notaGui then
        for _, desc in ipairs(notaGui:GetDescendants()) do
            if desc:IsA("TextLabel") and desc.Visible and desc.Text ~= "" then
                table.insert(combined, string.lower(desc.Text))
            end
        end
    end
    local expGui = playerGui:FindFirstChild("Expediente")
    if expGui and expGui.Enabled then
        for _, desc in ipairs(expGui:GetDescendants()) do
            if desc:IsA("TextLabel") and desc.Visible and desc.Text ~= "" then
                table.insert(combined, string.lower(desc.Text))
            end
        end
    end
    return table.concat(combined, " | ")
end

local RoomAliases = {
    { Name = "Entrance (Entrada)", Keys = { "entrada", "entrance" } },
    { Name = "Main Hall (Hall)", Keys = { "hall", "vestibulo" } },
    { Name = "Living Room (Sala)", Keys = { "sala", "living" } },
    { Name = "Dining Room (Comedor)", Keys = { "comedor", "dining" } },
    { Name = "Kitchen (Cocina)", Keys = { "cocina", "kitchen" } },
    { Name = "Laundry (Lavadero)", Keys = { "lavadero", "laundry" } },
    { Name = "Office (Oficina)", Keys = { "oficina", "office" } },
    { Name = "Bedroom (Dormitorio)", Keys = { "dormitorio", "bedroom" } },
    { Name = "Child's Room (CuartoNino)", Keys = { "cuartonino", "child" } },
    { Name = "Bathroom (Bano)", Keys = { "interruptor_bano", "puerta_bano", "bano" } },
    { Name = "Pantry (Despensa)", Keys = { "despensa", "pantry" } },
    { Name = "Basement (Sotano)", Keys = { "puntosotano", "sotano", "basement" } },
    { Name = "Darkroom / Board (Tablero)", Keys = { "puntotablero", "p2_oscuro", "oscuro", "darkroom" } },
    { Name = "Upstairs Hallway (P2_Pasillo)", Keys = { "p2_pasillo", "pasillonorte" } },
    { Name = "Upstairs Bedroom (P2_Recamara)", Keys = { "p2_recamara", "recamara" } },
    { Name = "Sewing Room (P2_Costura)", Keys = { "p2_costura", "costura", "sewing" } },
    { Name = "Upstairs Bathroom (P2_Bano)", Keys = { "p2_bano" } },
    { Name = "Attic (P2_Atico)", Keys = { "p2_atico", "atico", "attic" } },
    { Name = "Forensic Kit (Kit/Equipo)", Keys = { "kit", "equipo" } },
    { Name = "Outside / Spawn (Inicio)", Keys = { "inicio" } },
}

local function findRoomPosition(keys)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local containers = {
        workspace:FindFirstChild("Tareas"),
        workspace:FindFirstChild("TapasOscuras"),
        workspace:FindFirstChild("Casa") and workspace.Casa:FindFirstChild("Interruptores"),
        workspace,
    }
    for _, key in ipairs(keys) do
        for _, folder in ipairs(containers) do
            if folder then
                for _, item in ipairs(folder:GetChildren()) do
                    if string.find(string.lower(item.Name), key, 1, true) then
                        local pos = getTargetPos(item)
                        if pos and (not root or (pos - root.Position).Magnitude < 1400 or key == "inicio") then
                            return pos
                        end
                    end
                end
            end
        end
    end
    return nil
end

--// ==========================================
--// AUTO PHOTO, AUTO RADIO, AUTO LIGHTS OFF
--// ==========================================
local function handleAutoPhoto()
    if tick() - LastPhotoClick < 0.65 then return end
    local controles = playerGui:FindFirstChild("Controles")
    if not controles then return end

    -- 1. If Save button is visible after taking a photo, click Save immediately
    local botonGuardar = controles:FindFirstChild("BotonGuardar")
    if botonGuardar and botonGuardar.Visible then
        local tocar = botonGuardar:FindFirstChild("Tocar")
        if tocar then
            LastPhotoClick = tick()
            clickGuiButtonSafe(tocar)
            setStatus("Auto Photo: Saved photo!")
            return
        end
    end

    -- 2. If Photo shutter button is visible, take photo
    local botonFoto = controles:FindFirstChild("BotonFoto")
    if botonFoto and botonFoto.Visible then
        local tocar = botonFoto:FindFirstChild("Tocar")
        if tocar then
            LastPhotoClick = tick()
            clickGuiButtonSafe(tocar)
            setStatus("Auto Photo: Snapped photo!")
            return
        end
    end

    -- 3. If note says "Photo:" or "photo of" and Camera button is available, open Camera
    local noteText = getActiveNoteSummary()
    if string.find(noteText, "photo") then
        local botonCam = controles:FindFirstChild("BotonCamara")
        if botonCam and botonCam.Visible then
            local tocar = botonCam:FindFirstChild("Tocar")
            if tocar then
                LastPhotoClick = tick()
                clickGuiButtonSafe(tocar)
            end
        end
    end
end

local function handleAutoRadioMonster()
    if tick() - LastRadioClick < 1.2 then return end
    local controles = playerGui:FindFirstChild("Controles")
    if controles then
        local botonRadio = controles:FindFirstChild("BotonRadioMano")
        if botonRadio and botonRadio.Visible then
            local tocar = botonRadio:FindFirstChild("Tocar")
            if tocar then
                LastRadioClick = tick()
                clickGuiButtonSafe(tocar)
                setStatus("Auto Radio: Activated Handheld Radio!")
                return
            end
        end
    end

    -- Also check PoderesEntidad.Radio buttons if visible
    local poderes = playerGui:FindFirstChild("PoderesEntidad")
    if poderes and poderes.Enabled then
        local radioFrame = poderes:FindFirstChild("Radio")
        if radioFrame and radioFrame.Visible then
            local btn = radioFrame:FindFirstChildWhichIsA("TextButton")
            if btn and btn.Visible then
                LastRadioClick = tick()
                clickGuiButtonSafe(btn)
                setStatus("Auto Radio: Interacted with Radio UI!")
            end
        end
    end
end

local function runTurnOffAllLights()
    if LightsTaskRunning then return end
    LightsTaskRunning = true
    task.spawn(function()
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local casa = workspace:FindFirstChild("Casa")
        local switches = casa and casa:FindFirstChild("Interruptores")
        if not root or not switches then
            LightsTaskRunning = false
            return
        end

        local turnedOff = 0
        local savedCF = root.CFrame
        for _, sw in ipairs(switches:GetChildren()) do
            if not State.AutoLightsOff then break end
            local prompt = sw:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt and prompt.Enabled then
                local act = string.lower(prompt.ActionText or "")
                -- Only trigger if it turns the light OFF
                if string.find(act, "off") or string.find(act, "apagar") then
                    local pos = getTargetPos(sw)
                    if pos and (pos - root.Position).Magnitude < 1200 then
                        teleportToPos(pos, "Light Off: " .. sw.Name)
                        task.wait(0.22)
                        triggerPromptSafe(prompt, true)
                        turnedOff = turnedOff + 1
                        task.wait(0.22)
                    end
                end
            end
        end

        if turnedOff > 0 then
            root.CFrame = savedCF
            setStatus("Turned off " .. turnedOff .. " house light(s)!")
        else
            setStatus("All house lights are already OFF!")
        end
        LightsTaskRunning = false
    end)
end

--// ==========================================
--// GUIDED AUTO FARM (NOTE + CASE FILE + PISTA)
--// ==========================================
local function isValidFarmPrompt(prompt)
    if not prompt or not prompt.Enabled or not prompt.Parent then return false end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local pos = getTargetPos(prompt.Parent)
    if not root or not pos then return false end
    if (pos - root.Position).Magnitude > 1200 then return false end

    local full = string.lower(prompt:GetFullName())
    local act = string.lower(prompt.ActionText or "")
    local objName = string.lower(prompt.Parent.Name)

    if string.find(full, "escondite_") then return false end
    if string.find(full, "interruptor") then return false end
    if isNotePrompt(prompt) then return false end
    if string.find(act, "turn off") or string.find(act, "apagar") or string.find(act, "close") or string.find(act, "cerrar") then
        return false
    end
    if string.find(full, "puertas") and not string.find(act, "unlock") and not string.find(act, "desbloquear") then
        return false
    end
    if string.find(objName, "radiopolicia") and FiredHistory[prompt] then
        return false
    end
    if hasFiredAction(prompt) then return false end
    if PromptCooldown[prompt] and (tick() - PromptCooldown[prompt] < 2.2) then return false end

    return true
end

local function isSetupToolPrompt(prompt)
    local full = string.lower(prompt:GetFullName())
    local act = string.lower(prompt.ActionText or "")
    if string.find(full, "equipo") or string.find(full, "kit") or string.find(full, "cajaguantes")
        or string.find(full, "lucespuestas") or string.find(full, "lugarluz") or string.find(full, "poste") then
        if string.find(act, "save") or string.find(act, "store") or string.find(act, "guardar")
            or string.find(act, "deposit") or string.find(act, "solve") then
            return false
        end
        return true
    end
    if string.find(act, "glove") or string.find(act, "tape") or string.find(act, "put on") then
        return true
    end
    return false
end

local function isForensicStationPrompt(prompt)
    local full = string.lower(prompt:GetFullName())
    local act = string.lower(prompt.ActionText or "")
    if string.find(full, "kit") or string.find(full, "equipo") or string.find(full, "puntotablero") then
        if string.find(act, "save") or string.find(act, "store") or string.find(act, "guardar")
            or string.find(act, "deposit") or string.find(act, "evidence") or string.find(act, "solve") then
            return true
        end
    end
    return false
end

local function findForensicStationObj()
    local tareas = workspace:FindFirstChild("Tareas")
    if tareas then
        return tareas:FindFirstChild("Kit") or tareas:FindFirstChild("Equipo") or tareas:FindFirstChild("PuntoTablero")
    end
    return nil
end

-- Score prompt priority using live Note text & yellow Pista marker
local function scorePromptByNote(prompt, noteText, pistaPos, rootPos)
    local full = string.lower(prompt:GetFullName())
    local act = string.lower(prompt.ActionText or "")
    local pos = getTargetPos(prompt.Parent)
    local score = 0

    if pistaPos and pos and (pos - pistaPos).Magnitude < 12 then
        score = score + 100
    end
    if string.find(noteText, "body") and string.find(full, "cuerpo") then score = score + 80 end
    if string.find(noteText, "tape") and string.find(full, "poste") then score = score + 80 end
    if string.find(noteText, "number") and string.find(full, "prueba") then score = score + 80 end
    if string.find(noteText, "key") and (string.find(full, "key") or string.find(full, "llave")) then score = score + 90 end
    if string.find(noteText, "unlock") and string.find(act, "unlock") then score = score + 90 end
    if string.find(noteText, "blood") and string.find(full, "sangre") then score = score + 75 end
    if string.find(noteText, "telephone") and string.find(full, "telefono") then score = score + 85 end
    if string.find(noteText, "board") and string.find(full, "tablero") then score = score + 85 end
    if string.find(noteText, "glove") and string.find(full, "guante") then score = score + 95 end
    if string.find(noteText, "radio") and string.find(full, "radio") then score = score + 75 end

    local dist = pos and rootPos and (pos - rootPos).Magnitude or 999
    return score - (dist * 0.1)
end

local function startAutoFarmLoop()
    if FarmRunning then return end
    FarmRunning = true

    task.spawn(function()
        local collectedBatch = 0
        while State.AutoFarm and ScreenGui.Parent do
            if IsDodging or isCurrentlyHiding() or LightsTaskRunning then
                setStatus("Auto Farm: Waiting (Dodge/Lights)...")
                task.wait(0.4)
                continue
            end

            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if not root then task.wait(0.5); continue end

            for _, d in ipairs(workspace:GetDescendants()) do
                if d:IsA("ProximityPrompt") and d.HoldDuration > 0 then
                    if PromptOriginalHold[d] == nil then PromptOriginalHold[d] = d.HoldDuration end
                    d.HoldDuration = 0
                end
            end

            local noteText = getActiveNoteSummary()
            local pistaObj = workspace:FindFirstChild("Pista")
            local pistaPos = getTargetPos(pistaObj)

            -- If Note requires dark/lights off ("when the lights"), help turn off lights
            if string.find(noteText, "lights") and State.AutoLightsOff then
                runTurnOffAllLights()
            end

            local setupList, clueList, stationList = {}, {}, {}
            for _, desc in ipairs(workspace:GetDescendants()) do
                if desc:IsA("ProximityPrompt") and isValidFarmPrompt(desc) then
                    if isForensicStationPrompt(desc) then
                        table.insert(stationList, desc)
                    elseif isSetupToolPrompt(desc) then
                        table.insert(setupList, desc)
                    else
                        table.insert(clueList, desc)
                    end
                end
            end

            -- Phase 1: Equipment & Scene Tape
            if #setupList > 0 then
                local p = setupList[1]
                local pos = getTargetPos(p.Parent)
                if pos then
                    setStatus("Farm [1/3 Setup]: " .. p.Parent.Name)
                    teleportToPos(pos)
                    task.wait(0.25)
                    if not IsDodging and p.Enabled then triggerPromptSafe(p, false) end
                    task.wait(0.35)
                end
            -- Phase 3: Store at Forensic Station
            elseif #stationList > 0 or (collectedBatch >= 3 and #clueList == 0) then
                if #stationList > 0 then
                    local st = stationList[1]
                    local pos = getTargetPos(st.Parent)
                    if pos then
                        setStatus("Farm [3/3 Station]: Saving clues")
                        teleportToPos(pos)
                        task.wait(0.25)
                        if not IsDodging then triggerPromptSafe(st, false) end
                        collectedBatch = 0
                        task.wait(0.45)
                    end
                else
                    local stObj = findForensicStationObj()
                    local sPos = getTargetPos(stObj)
                    if sPos then
                        setStatus("Farm [3/3 Station]: Returning to Kit")
                        teleportToPos(sPos)
                        task.wait(0.35)
                        local sp = stObj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if sp and isValidFarmPrompt(sp) then triggerPromptSafe(sp, false) end
                        collectedBatch = 0
                        task.wait(0.4)
                    end
                end
            -- Phase 2: Guided Clue / Evidence Solving
            elseif #clueList > 0 then
                table.sort(clueList, function(a, b)
                    return scorePromptByNote(a, noteText, pistaPos, root.Position) > scorePromptByNote(b, noteText, pistaPos, root.Position)
                end)
                local targetPrompt = clueList[1]
                local pos = getTargetPos(targetPrompt.Parent)
                if pos then
                    setStatus("Farm [2/3 Clue]: " .. targetPrompt.Parent.Name)
                    teleportToPos(pos)
                    task.wait(0.25)
                    if not IsDodging and targetPrompt.Enabled then
                        if triggerPromptSafe(targetPrompt, false) then
                            collectedBatch = collectedBatch + 1
                        end
                        handleAutoPhoto()
                    end
                    task.wait(0.4)
                end

                if collectedBatch >= 4 then
                    local stObj = findForensicStationObj()
                    if stObj and getTargetPos(stObj) then
                        setStatus("Farm [3/3 Station]: Storing batch...")
                        teleportToPos(getTargetPos(stObj))
                        task.wait(0.35)
                        local sp = stObj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if sp and isValidFarmPrompt(sp) then triggerPromptSafe(sp, false) end
                        collectedBatch = 0
                        task.wait(0.4)
                    end
                end
            else
                setStatus("Farm: Guided by Note — waiting for next step...")
                handleAutoPhoto()
                task.wait(0.7)
            end
        end
        FarmRunning = false
    end)
end

--// ==========================================
--// ESP SYSTEM
--// ==========================================
local EspTags = {}

local function clearEspGroup(groupName)
    for obj, data in pairs(EspTags) do
        if data.Group == groupName then
            if data.Highlight then data.Highlight:Destroy() end
            if data.Billboard then data.Billboard:Destroy() end
            EspTags[obj] = nil
        end
    end
end

local function addEsp(obj, labelText, color, groupName)
    if not obj or EspTags[obj] then return end
    local adorneePart = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
    if not adorneePart then return end

    local hl = Instance.new("Highlight")
    hl.FillColor = color
    hl.OutlineColor = Color3.new(1, 1, 1)
    hl.FillTransparency = 0.5
    hl.OutlineTransparency = 0.1
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = obj
    hl.Parent = ScreenGui

    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(150, 26)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = adorneePart
    bb.Parent = ScreenGui

    local txt = Instance.new("TextLabel", bb)
    txt.Size = UDim2.fromScale(1, 1)
    txt.BackgroundTransparency = 1
    txt.Text = labelText
    txt.TextColor3 = color
    txt.TextStrokeTransparency = 0.15
    txt.Font = Enum.Font.GothamBold
    txt.TextSize = 11

    EspTags[obj] = {
        Highlight = hl, Billboard = bb, Label = txt,
        BaseText = labelText, Group = groupName,
    }
end

local IgnoreMainEvidence = {
    PuntoArriba = true, PuntoCuerpo = true, PuntoCuerpo2 = true,
    Papel = true, Rastro = true,
}

local function refreshESP()
    clearEspGroup("Monster")
    clearEspGroup("Evidence")
    clearEspGroup("Notes")
    clearEspGroup("Body")
    clearEspGroup("Hiding")
    clearEspGroup("Switches")

    local tareas = workspace:FindFirstChild("Tareas")

    if State.EspMonster then
        for _, m in ipairs(findMonsters()) do
            addEsp(m, "MONSTER (" .. m.Name .. ")", Color3.fromRGB(255, 40, 210), "Monster")
        end
    end

    if State.EspEvidence then
        if tareas then
            for _, item in ipairs(tareas:GetChildren()) do
                if not string.find(item.Name, "^Escondite_") and not IgnoreMainEvidence[item.Name] then
                    addEsp(item, item.Name, Color3.fromRGB(255, 220, 60), "Evidence")
                end
            end
        end
        local pista = workspace:FindFirstChild("Pista")
        if pista then addEsp(pista, "Clue (Pista)", Color3.fromRGB(255, 165, 40), "Evidence") end
        for _, child in ipairs(workspace:GetChildren()) do
            if child.Name == "MarcaUV" then addEsp(child, "UV Mark", Color3.fromRGB(180, 120, 255), "Evidence") end
        end
        local sangre = workspace:FindFirstChild("Sangre")
        if sangre then
            for i, s in ipairs(sangre:GetChildren()) do addEsp(s, "Blood #" .. i, Color3.fromRGB(255, 90, 90), "Evidence") end
        end
    end

    if State.EspNotes and tareas then
        for _, item in ipairs(tareas:GetChildren()) do
            if item.Name == "Papel" or item.Name == "Rastro" then
                addEsp(item, item.Name, Color3.fromRGB(200, 200, 200), "Notes")
            end
        end
    end

    if State.EspBody then
        for _, name in ipairs({"Cuerpo", "Cuerpo2"}) do
            local b = workspace:FindFirstChild(name)
            if b then addEsp(b, "Body (" .. name .. ")", Color3.fromRGB(255, 65, 65), "Body") end
        end
    end

    if State.EspHiding and tareas then
        for _, item in ipairs(tareas:GetChildren()) do
            if string.find(item.Name, "^Escondite_") then
                addEsp(item, "Hide: " .. item.Name:gsub("^Escondite_", ""), Color3.fromRGB(70, 240, 120), "Hiding")
            end
        end
    end

    if State.EspSwitches then
        local casa = workspace:FindFirstChild("Casa")
        local switches = casa and casa:FindFirstChild("Interruptores")
        if switches then
            for _, sw in ipairs(switches:GetChildren()) do addEsp(sw, "Light Switch", Color3.fromRGB(80, 190, 255), "Switches") end
        end
    end
end

--// ==========================================
--// VISUALS, ANTI-JUMPSCARE (NO BLACKOUT), NOCLIP, AUDIO
--// ==========================================
local function applyNoVHS(enabled)
    for _, guiName in ipairs({"VHSFondo", "VHS"}) do
        local g = playerGui:FindFirstChild(guiName)
        if g and g:IsA("ScreenGui") then g.Enabled = not enabled end
    end
    for _, eff in ipairs(Lighting:GetChildren()) do
        if eff:IsA("BlurEffect") or eff:IsA("ColorCorrectionEffect") or eff:IsA("DepthOfFieldEffect") or eff:IsA("BloomEffect") then
            if enabled then
                if LightingEffectsState[eff] == nil then LightingEffectsState[eff] = eff.Enabled end
                eff.Enabled = false
            elseif LightingEffectsState[eff] ~= nil then
                eff.Enabled = LightingEffectsState[eff]
            end
        end
    end
end

local function applyFullbright(enabled)
    if enabled then
        Lighting.Brightness = 2.5
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(205, 205, 205)
        Lighting.OutdoorAmbient = Color3.fromRGB(205, 205, 205)
        Lighting.ExposureCompensation = 0
    else
        Lighting.Brightness = OriginalLighting.Brightness
        Lighting.ClockTime = OriginalLighting.ClockTime
        Lighting.FogEnd = OriginalLighting.FogEnd
        Lighting.GlobalShadows = OriginalLighting.GlobalShadows
        Lighting.Ambient = OriginalLighting.Ambient
        Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
        Lighting.ExposureCompensation = OriginalLighting.ExposureCompensation
    end
    local tapas = workspace:FindFirstChild("TapasOscuras")
    if tapas then
        for _, part in ipairs(tapas:GetDescendants()) do
            if part:IsA("BasePart") then part.LocalTransparencyModifier = enabled and 1 or 0 end
        end
    end
end

-- Safe Anti-Jumpscare: hides Ahogo/Entidad scare overlays WITHOUT breaking screen rendering
local function enforceAntiJumpscare()
    local ahogo = playerGui:FindFirstChild("Ahogo")
    if ahogo and ahogo:IsA("ScreenGui") then ahogo.Enabled = false end

    local entidadGui = playerGui:FindFirstChild("Entidad")
    if entidadGui and entidadGui:IsA("ScreenGui") then
        for _, child in ipairs(entidadGui:GetChildren()) do
            if child:IsA("Frame") or child:IsA("TextLabel") then
                child.Visible = false
            end
        end
    end

    -- Prevent jumpscare blackout from Lighting/ColorCorrection
    if Lighting.ExposureCompensation < 0 then Lighting.ExposureCompensation = 0 end
    if Lighting.FogEnd < 200 then Lighting.FogEnd = 100000 end
    if Lighting.Brightness < 1.2 then Lighting.Brightness = 1.8 end
    for _, eff in ipairs(Lighting:GetChildren()) do
        if eff:IsA("ColorCorrectionEffect") and eff.Brightness < -0.1 then
            eff.Brightness = 0
            eff.TintColor = Color3.new(1, 1, 1)
        end
    end
end

local function applyNoclip(enabled)
    if not enabled and player.Character then
        for _, name in ipairs({"HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso", "Head"}) do
            local p = player.Character:FindFirstChild(name)
            if p and p:IsA("BasePart") then p.CanCollide = true end
        end
    end
end

local function muteObjectIfSound(obj, mute)
    if obj == CustomMusic then return end
    if obj:IsA("Sound") or obj:IsA("AudioPlayer") then
        if mute then
            if SavedVolumes[obj] == nil then SavedVolumes[obj] = obj.Volume end
            obj.Volume = 0
        elseif SavedVolumes[obj] ~= nil then
            obj.Volume = SavedVolumes[obj]
        end
    end
end

local function applyMuteGameAudio(enabled)
    for _, root in ipairs({SoundService, workspace, playerGui}) do
        for _, desc in ipairs(root:GetDescendants()) do
            muteObjectIfSound(desc, enabled)
        end
    end
end

local function applyInstantInteract(enabled)
    for _, desc in ipairs(workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") then
            if enabled then
                if PromptOriginalHold[desc] == nil then PromptOriginalHold[desc] = desc.HoldDuration end
                desc.HoldDuration = 0
            elseif PromptOriginalHold[desc] ~= nil then
                desc.HoldDuration = PromptOriginalHold[desc]
            end
        end
    end
end

trackConn(workspace.DescendantAdded:Connect(function(desc)
    if State.MuteGameAudio then muteObjectIfSound(desc, true) end
    if (State.InstantInteract or State.AutoFarm) and desc:IsA("ProximityPrompt") then
        PromptOriginalHold[desc] = desc.HoldDuration
        desc.HoldDuration = 0
    end
end))
trackConn(SoundService.DescendantAdded:Connect(function(desc)
    if State.MuteGameAudio then muteObjectIfSound(desc, true) end
end))

--// ==========================================
--// BUILD 6 TABS (ALL ENGLISH)
--// ==========================================
-- 1. MAIN
local pMain = TabPages["Main"]
addSection(pMain, "VISUALS & ANTI-SCARE")
addToggle(pMain, "Fullbright (Bright Map)", "Fullbright", applyFullbright)
addToggle(pMain, "Remove VHS Grain", "NoVHS", applyNoVHS)
addToggle(pMain, "Anti-Jumpscare (No Blackout)", "AntiJumpscare", function(on)
    if on then enforceAntiJumpscare() end
    setStatus(on and "Anti-Jumpscare Enabled" or "Anti-Jumpscare Disabled")
end)

addSection(pMain, "MOVEMENT")
addToggle(pMain, "Noclip (Walk Through Walls)", "Noclip", applyNoclip)
addToggle(pMain, "Enable WalkSpeed", "SpeedEnabled", function(on)
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = on and State.WalkSpeed or 16 end
end)
addStepper(pMain, "Walk Speed", "WalkSpeed", 4, 16, 80, function(v)
    if State.SpeedEnabled then
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = v end
    end
end)
addToggle(pMain, "Enable High Jump", "JumpEnabled", function(on)
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.UseJumpPower = true; hum.JumpPower = on and State.JumpPower or 50 end
end)
addStepper(pMain, "Jump Power", "JumpPower", 10, 30, 150, function(v)
    if State.JumpEnabled then
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.UseJumpPower = true; hum.JumpPower = v end
    end
end)

-- 2. ESP
local pEsp = TabPages["ESP"]
addSection(pEsp, "TARGET LOCATOR")
addToggle(pEsp, "ESP Monster (Auto Detect)", "EspMonster", refreshESP)
addToggle(pEsp, "ESP Main Evidence (Clean)", "EspEvidence", refreshESP)
addToggle(pEsp, "ESP Body (Corpse)", "EspBody", refreshESP)
addToggle(pEsp, "ESP Hiding Spots", "EspHiding", refreshESP)
addToggle(pEsp, "ESP Notes & Footprints", "EspNotes", refreshESP)
addToggle(pEsp, "ESP Light Switches", "EspSwitches", refreshESP)
addButton(pEsp, "Refresh ESP Now", refreshESP)

-- 3. AUTO & TELEPORT
local pAuto = TabPages["Auto"]
addSection(pAuto, "AUTO INVESTIGATION & SURVIVAL")
addToggle(pAuto, "Auto Farm (Guided by Note & Case File)", "AutoFarm", function(on)
    if on then
        if not State.InstantInteract then applyInstantInteract(true) end
        startAutoFarmLoop()
        setStatus("Auto Farm: Running...")
    else
        setStatus("Auto Farm: Stopped")
    end
end)
addToggle(pAuto, "Auto Take Photos (Snap & Save)", "AutoPhoto", function(on)
    setStatus(on and "Auto Photo: Active" or "Auto Photo: Off")
end)
addToggle(pAuto, "Auto Talk Monster (Radio)", "AutoRadioMonster", function(on)
    setStatus(on and "Auto Radio: Active" or "Auto Radio: Off")
end)
addToggle(pAuto, "Auto Turn Off House Lights", "AutoLightsOff", function(on)
    if on then runTurnOffAllLights() end
end)
addToggle(pAuto, "Dodge Monster (Auto Hide & Exit)", "DodgeMonster", function(on)
    if not on then IsDodging = false end
    setStatus(on and ("Dodge ON (< " .. State.DodgeRange .. "m)") or "Dodge OFF")
end)
addToggle(pAuto, "Instant Interact (No Hold)", "InstantInteract", applyInstantInteract)
addToggle(pAuto, "Auto Interact Nearby (1x Notes)", "AutoInteract", function(on)
    if on and not State.InstantInteract then applyInstantInteract(true) end
end)

addSection(pAuto, "QUICK TELEPORT")
addButton(pAuto, "TP -> Forensic Station (Kit / Equipo)", function()
    local st = findForensicStationObj()
    if st and getTargetPos(st) then teleportToPos(getTargetPos(st), st.Name) end
end)
addButton(pAuto, "TP -> Nearest Active Prompt", function()
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local bestP, bestPos, bestD = nil, nil, math.huge
    for _, desc in ipairs(workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and isValidFarmPrompt(desc) then
            local pos = getTargetPos(desc.Parent)
            if pos and (pos - root.Position).Magnitude < bestD then
                bestD = (pos - root.Position).Magnitude
                bestP, bestPos = desc, pos
            end
        end
    end
    if bestP and bestPos then teleportToPos(bestPos, bestP.Parent.Name) end
end)

addSection(pAuto, "ROOM TELEPORT (HOUSE MAP)")
for _, rm in ipairs(RoomAliases) do
    addButton(pAuto, "Room: " .. rm.Name, function()
        local pos = findRoomPosition(rm.Keys)
        if pos then
            teleportToPos(pos, rm.Name)
        else
            setStatus("Room not loaded / too far: " .. rm.Name)
        end
    end, Color3.fromRGB(32, 46, 60))
end

addSection(pAuto, "CLUE & SCENE TELEPORT")
local ClueListFrame = Instance.new("Frame")
ClueListFrame.Size = UDim2.new(1, -6, 0, 0)
ClueListFrame.AutomaticSize = Enum.AutomaticSize.Y
ClueListFrame.BackgroundTransparency = 1
ClueListFrame.Parent = pAuto
Instance.new("UIListLayout", ClueListFrame).Padding = UDim.new(0, 4)

local function buildClueTeleportList()
    for _, child in ipairs(ClueListFrame:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end

    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local targets = {}

    local function addTarget(obj, label)
        local p = getTargetPos(obj)
        if not p then return end
        local dist = root and (p - root.Position).Magnitude or 0
        if dist > 1200 then return end
        local hasPrompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
        local activeMark = (hasPrompt and hasPrompt.Enabled) and "[*] " or ""
        table.insert(targets, { Obj = obj, Label = activeMark .. label, Dist = dist })
    end

    for _, name in ipairs({"Cuerpo", "Cuerpo2"}) do
        local b = workspace:FindFirstChild(name)
        if b then addTarget(b, "Body (" .. name .. ")") end
    end
    local tareas = workspace:FindFirstChild("Tareas")
    if tareas then
        for _, item in ipairs(tareas:GetChildren()) do
            if not string.find(item.Name, "^Escondite_") and item.Name ~= "PuntoArriba" and item.Name ~= "Rastro" then
                addTarget(item, item.Name)
            end
        end
    end
    local pista = workspace:FindFirstChild("Pista")
    if pista then addTarget(pista, "Yellow Clue (Pista)") end
    for i, c in ipairs(workspace:GetChildren()) do
        if c.Name == "MarcaUV" then addTarget(c, "UV Mark #" .. i) end
    end
    local sangre = workspace:FindFirstChild("Sangre")
    if sangre then
        for i, s in ipairs(sangre:GetChildren()) do addTarget(s, "Blood #" .. i) end
    end

    table.sort(targets, function(a, b) return a.Dist < b.Dist end)

    for _, t in ipairs(targets) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 26)
        btn.BackgroundColor3 = Color3.fromRGB(32, 39, 54)
        btn.Text = string.format("TP: %s [%dm]", t.Label, math.floor(t.Dist))
        btn.TextColor3 = string.find(t.Label, "%[%*%]") and Color3.fromRGB(120, 255, 160) or Color3.fromRGB(255, 230, 140)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 11
        btn.Parent = ClueListFrame
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        trackConn(btn.MouseButton1Click:Connect(function()
            local p = getTargetPos(t.Obj)
            if p then teleportToPos(p, t.Label) end
        end))
    end
end

addButton(pAuto, "Refresh Clue List", buildClueTeleportList, Color3.fromRGB(0, 120, 175))
buildClueTeleportList()

-- 4. MUSIC
local pMusic = TabPages["Music"]
addSection(pMusic, "AUDIO CONTROL")
addToggle(pMusic, "Mute All Game Audio", "MuteGameAudio", applyMuteGameAudio)
addToggle(pMusic, "Play Upbeat Music", "PlayMusic", function(on)
    if on then
        CustomMusic.Volume = State.MusicVolume
        CustomMusic:Play()
        setStatus("Playing music...")
    else
        CustomMusic:Stop()
        setStatus("Music stopped")
    end
end)
addStepper(pMusic, "Music Volume", "MusicVolume", 0.1, 0.1, 1.0, function(v) CustomMusic.Volume = v end)

addSection(pMusic, "CUSTOM MUSIC ID")
local IdRow = Instance.new("Frame")
IdRow.Size = UDim2.new(1, -6, 0, 32)
IdRow.BackgroundTransparency = 1
IdRow.Parent = pMusic

local MusicBox = Instance.new("TextBox")
MusicBox.Size = UDim2.new(1, -92, 1, 0)
MusicBox.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
MusicBox.PlaceholderText = "Enter ID (e.g. 1848354536)"
MusicBox.Text = ""
MusicBox.TextColor3 = Color3.new(1, 1, 1)
MusicBox.PlaceholderColor3 = Color3.fromRGB(130, 140, 160)
MusicBox.Font = Enum.Font.Gotham
MusicBox.TextSize = 11
MusicBox.ClearTextOnFocus = false
MusicBox.Parent = IdRow
Instance.new("UICorner", MusicBox).CornerRadius = UDim.new(0, 8)

local PlayIdBtn = Instance.new("TextButton")
PlayIdBtn.Size = UDim2.new(0, 86, 1, 0)
PlayIdBtn.Position = UDim2.new(1, -86, 0, 0)
PlayIdBtn.BackgroundColor3 = Color3.fromRGB(35, 165, 95)
PlayIdBtn.Text = "Play ID"
PlayIdBtn.TextColor3 = Color3.new(1, 1, 1)
PlayIdBtn.Font = Enum.Font.GothamBold
PlayIdBtn.TextSize = 12
PlayIdBtn.Parent = IdRow
Instance.new("UICorner", PlayIdBtn).CornerRadius = UDim.new(0, 8)

local function playCustomId()
    local cleanId = MusicBox.Text:gsub("%D", "")
    if cleanId == "" then setStatus("Enter a valid numeric ID!"); return end
    CustomMusic:Stop()
    CustomMusic.SoundId = "rbxassetid://" .. cleanId
    CustomMusic.Volume = State.MusicVolume
    CustomMusic:Play()
    State.PlayMusic = true
    setStatus("Playing ID: " .. cleanId)
end
trackConn(PlayIdBtn.MouseButton1Click:Connect(playCustomId))
trackConn(MusicBox.FocusLost:Connect(function(ep) if ep then playCustomId() end end))

addSection(pMusic, "PRESET TRACKS")
for _, tr in ipairs(MusicTracks) do
    addButton(pMusic, tr.Name, function()
        CustomMusic:Stop()
        CustomMusic.SoundId = "rbxassetid://" .. tr.Id
        CustomMusic.Volume = State.MusicVolume
        CustomMusic:Play()
        State.PlayMusic = true
        setStatus("Playing: " .. tr.Name)
    end)
end

-- 5. SETTING
local pSetting = TabPages["Setting"]
addSection(pSetting, "DODGE & AUTO SETTINGS")
addStepper(pSetting, "Dodge Range (m)", "DodgeRange", 5, 15, 65)
addToggle(pSetting, "Return After Hiding", "DodgeReturn")

local modeBtn
modeBtn = addButton(pSetting, "Dodge Mode: Closet + Auto Exit", function()
    if State.DodgeMode == "Hiding" then
        State.DodgeMode = "Inicio"
        modeBtn.Text = "Dodge Mode: Teleport Outside"
    else
        State.DodgeMode = "Hiding"
        modeBtn.Text = "Dodge Mode: Closet + Auto Exit"
    end
end)

addButton(pSetting, "Reset Auto Memory", function()
    FiredHistory = {}
    FiredNoteObjects = {}
    PromptCooldown = {}
    setStatus("Auto memory reset!")
end)

addSection(pSetting, "SYSTEM")
addButton(pSetting, "Unload Script & Clean UI", function()
    if _G.EvidenceHelperCleanup then _G.EvidenceHelperCleanup() end
end, Color3.fromRGB(165, 50, 55))

-- 6. INFO
local pInfo = TabPages["Info"]
addSection(pInfo, "EVIDENCE PRO V5 GUIDE")
local infoBox = Instance.new("TextLabel")
infoBox.Size = UDim2.new(1, -6, 0, 220)
infoBox.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
infoBox.TextColor3 = Color3.fromRGB(215, 225, 240)
infoBox.Font = Enum.Font.Gotham
infoBox.TextSize = 11
infoBox.TextWrapped = true
infoBox.TextXAlignment = Enum.TextXAlignment.Left
infoBox.TextYAlignment = Enum.TextYAlignment.Top
infoBox.Text = [[
  EVIDENCE PRO V5 (ENGLISH EDITION)

  • Auto Farm: Reads your Note & Case File + yellow mark
    to place gear, solve clues, and store evidence at Kit.
  • Auto Photo: Automatically snaps & saves evidence photos.
  • Auto Radio & Lights Off: Turns off all house lights and
    triggers the Handheld Radio when found.
  • Dodge Monster: Hides safely until the entity leaves,
    then exits without hiding mobile touch controls.
  • Anti-Jumpscare: Prevents scare overlays & blackouts.
]]
infoBox.Parent = pInfo
Instance.new("UICorner", infoBox).CornerRadius = UDim.new(0, 8)

--// ==========================================
--// MAIN LOOPS
--// ==========================================
trackConn(RunService.Stepped:Connect(function()
    if State.Noclip and player.Character then
        for _, part in ipairs(player.Character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
        end
    end
end))

local lastScan, lastAuto, lastDodgeCheck = 0, 0, 0

trackConn(RunService.RenderStepped:Connect(function()
    local now = tick()
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")

    if State.Fullbright then
        Lighting.Brightness = 2.5
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.ExposureCompensation = 0
    end

    if State.NoVHS then
        for _, gName in ipairs({"VHSFondo", "VHS"}) do
            local g = playerGui:FindFirstChild(gName)
            if g and g:IsA("ScreenGui") and g.Enabled then g.Enabled = false end
        end
    end

    if State.AntiJumpscare then
        enforceAntiJumpscare()
    end

    if State.AutoPhoto then
        handleAutoPhoto()
    end

    if State.AutoRadioMonster then
        handleAutoRadioMonster()
    end

    if hum then
        if State.SpeedEnabled and hum.WalkSpeed ~= State.WalkSpeed then hum.WalkSpeed = State.WalkSpeed end
        if State.JumpEnabled then
            hum.UseJumpPower = true
            if hum.JumpPower ~= State.JumpPower then hum.JumpPower = State.JumpPower end
        end
    end

    if State.EspMonster and (now - lastScan >= 0.5) then
        lastScan = now
        for _, m in ipairs(findMonsters()) do
            if not EspTags[m] then
                addEsp(m, "MONSTER (" .. m.Name .. ")", Color3.fromRGB(255, 40, 210), "Monster")
            end
        end
    end

    if root then
        for obj, data in pairs(EspTags) do
            if not obj.Parent then
                if data.Highlight then data.Highlight:Destroy() end
                if data.Billboard then data.Billboard:Destroy() end
                EspTags[obj] = nil
            else
                local pos = getTargetPos(obj)
                if pos then
                    data.Label.Text = string.format("%s [%dm]", data.BaseText, math.floor((pos - root.Position).Magnitude))
                end
            end
        end
    end

    if State.AutoInteract and not State.AutoFarm and root and (now - lastAuto >= 0.2) then
        lastAuto = now
        for _, desc in ipairs(workspace:GetDescendants()) do
            if desc:IsA("ProximityPrompt") and isValidFarmPrompt(desc) then
                local pos = getTargetPos(desc.Parent)
                if pos and (pos - root.Position).Magnitude <= (desc.MaxActivationDistance + 2) then
                    triggerPromptSafe(desc, false)
                end
            end
        end
    end

    if State.DodgeMonster and root and (now - lastDodgeCheck >= 0.2) then
        lastDodgeCheck = now
        local monsters = findMonsters()
        local closestMonsterPos = nil
        local minMonsterDist = math.huge
        local minPreDist = math.huge

        for _, m in ipairs(monsters) do
            local mPos = getTargetPos(m)
            if mPos then
                local d = (mPos - root.Position).Magnitude
                if d < minMonsterDist then
                    minMonsterDist = d
                    closestMonsterPos = mPos
                end
                if PreDodgeCFrame then
                    local dp = (mPos - PreDodgeCFrame.Position).Magnitude
                    if dp < minPreDist then minPreDist = dp end
                end
            end
        end

        if not IsDodging then
            if closestMonsterPos and minMonsterDist <= State.DodgeRange and (now - LastDodgeTime >= 3.0) then
                IsDodging = true
                DodgeStartTime = now
                LastDodgeTime = now
                PreDodgeCFrame = root.CFrame

                if State.DodgeMode == "Inicio" then
                    local inicio = workspace:FindFirstChild("Inicio")
                    if inicio then teleportToPos(inicio.Position, "Dodged -> Outside!") end
                else
                    local tareas = workspace:FindFirstChild("Tareas")
                    local bestHide, bestDist = nil, -1
                    if tareas then
                        for _, item in ipairs(tareas:GetChildren()) do
                            if string.find(item.Name, "^Escondite_") then
                                local hPos = getTargetPos(item)
                                if hPos and (hPos - root.Position).Magnitude < 1200 then
                                    local dFromMonster = (hPos - closestMonsterPos).Magnitude
                                    if dFromMonster > bestDist then
                                        bestDist = dFromMonster
                                        bestHide = item
                                    end
                                end
                            end
                        end
                    end
                    if bestHide then
                        teleportToPos(getTargetPos(bestHide), "Hiding: " .. bestHide.Name:gsub("^Escondite_", ""))
                        local hp = bestHide:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if hp then task.delay(0.18, function() triggerPromptSafe(hp, true) end) end
                    end
                end
            end
        else
            local monsterGone = (#monsters == 0)
            local farFromBoth = (minMonsterDist > State.DodgeRange + 18) and (minPreDist > State.DodgeRange + 18)
            if (now - DodgeStartTime >= 3.5) and (monsterGone or farFromBoth) then
                IsDodging = false
                LastDodgeTime = now
                setStatus("Monster left! Exiting hiding spot...")
                exitHidingAndReturn()
            end
        end
    end
end))

_G.EvidenceHelperCleanup = function()
    State.AutoFarm = false
    State.AutoLightsOff = false
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    pcall(function() applyMuteGameAudio(false) end)
    pcall(function() applyNoclip(false) end)
    pcall(function() CustomMusic:Destroy() end)
    pcall(function() ScreenGui:Destroy() end)
end
