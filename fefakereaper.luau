-- Roblox Reaper Script (Fixed Accessories + Phase 1 & 2 Dark Red Highlights)

if _G.ReaperCleanup then
    _G.ReaperCleanup()
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local hrp = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")

local kills = 0
local currentPhase = 0
local tpWalkEnabled = false
local tpWalkConnection = nil

-- Appearance Backups
local originalClothing = {}
local originalParts = {}

local function backupAppearance()
    originalClothing = {}
    originalParts = {}

    for _, c in ipairs(character:GetChildren()) do
        if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") or c:IsA("BodyColors") then
            table.insert(originalClothing, c:Clone())
        end
    end

    for _, obj in ipairs(character:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("MeshPart") then
            originalParts[obj] = {
                Color = obj.Color,
                Material = obj.Material,
                TextureID = obj:IsA("MeshPart") and obj.TextureID or nil
            }
        end
    end
end

backupAppearance()

-- Sounds
local music = Instance.new("Sound")
music.Name = "ReaperMusic"
music.Looped = true
music.Volume = 0.75
music.Parent = workspace

local killSound = Instance.new("Sound")
killSound.SoundId = "rbxassetid://132970652194118"
killSound.Volume = 1.2
killSound.Parent = workspace

-- Music Configuration
local REAPER_MUSIC = {
    [1] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/Da-fuq/main/reaperphase1.mp3",
        file = "Reaper_Phase_1.mp3"
    },
    [2] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/Da-fuq/main/reaperohase4.mp3",
        file = "Reaper_Phase_2.mp3"
    },
    [3] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/Da-fuq/main/reaperphase10.mp3",
        file = "Reaper_Phase_3.mp3"
    },
    [4] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/Da-fuq/main/RAGE%20NO.%202%20%20Reaper%2020%20(Extended).mp3",
        file = "Reaper_Phase_4.mp3"
    }
}

local function getMusicAsset(phase)
    local data = REAPER_MUSIC[phase]
    if not data or not data.url then return nil end

    local file = data.file
    local url = data.url

    if isfile(file) then
        local content = readfile(file)
        if not content or #content < 1000 or content:find("<!DOCTYPE html>") then
            delfile(file)
        end
    end

    if not isfile(file) then
        print("[Reaper] Downloading music for phase", phase, "...")
        local success, result = pcall(function()
            return game:HttpGet(url)
        end)

        if success and result and #result > 1000 and not result:find("<!DOCTYPE html>") then
            writefile(file, result)
        else
            warn("[Reaper] Failed to download audio for phase", phase)
            return nil
        end
    end

    return getcustomasset(file)
end

-- GUI Setup
local gui = Instance.new("ScreenGui")
gui.Name = "ReaperGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel", gui)
label.Size = UDim2.new(0, 220, 0, 50)
label.Position = UDim2.new(0.5, -110, 0, 5)
label.BackgroundTransparency = 1
label.Text = "Kills: 0"
label.TextColor3 = Color3.fromRGB(255, 30, 30)
label.TextStrokeTransparency = 0
label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
label.Font = Enum.Font.GothamBold
label.TextSize = 28

local btn = Instance.new("TextButton", gui)
btn.Size = UDim2.new(0, 220, 0, 50)
btn.Position = UDim2.new(0.5, -110, 0.8, 0)
btn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
btn.Text = "Reaper Kill Test"
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 18
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

local walkToggleBtn = Instance.new("TextButton", gui)
walkToggleBtn.Size = UDim2.new(0, 160, 0, 45)
walkToggleBtn.Position = UDim2.new(1, -170, 0.5, -22)
walkToggleBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
walkToggleBtn.Text = "Walk Mode: Normal"
walkToggleBtn.TextColor3 = Color3.fromRGB(100, 255, 100)
walkToggleBtn.Font = Enum.Font.GothamBold
walkToggleBtn.TextSize = 14
Instance.new("UICorner", walkToggleBtn).CornerRadius = UDim.new(0, 8)

-- Track Active Phase Objects
local activeEffects = {}

local function restoreCharacterAppearance()
    for _, obj in pairs(character:GetChildren()) do
        if obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") or obj:IsA("BodyColors") then
            obj:Destroy()
        end
    end

    for _, c in pairs(originalClothing) do
        c:Clone().Parent = character
    end

    for obj, data in pairs(originalParts) do
        if obj and obj.Parent then
            obj.Color = data.Color
            obj.Material = data.Material
            if obj:IsA("MeshPart") and data.TextureID then
                obj.TextureID = data.TextureID
            end
        end
    end
end

local function clearEffects()
    restoreCharacterAppearance()
    for _, item in ipairs(activeEffects) do
        if item and item.Parent then
            item:Destroy()
        end
    end
    activeEffects = {}
end

-- Accessory Attachment Logic
local function findFirstMatchingAttachment(char, name)
    for _, descendant in pairs(char:GetDescendants()) do
        if descendant:IsA("Attachment") and descendant.Name == name then
            return descendant
        end
    end
    return nil
end

local function addAccoutrement(char, accoutrement)
    accoutrement.Parent = char
    table.insert(activeEffects, accoutrement)

    local handle = accoutrement:FindFirstChild("Handle")
    if not handle then return end

    for _, v in pairs(handle:GetChildren()) do
        if v:IsA("Weld") or v:IsA("WeldConstraint") or v:IsA("Motor6D") then
            v:Destroy()
        end
    end

    local accAttachment = handle:FindFirstChildOfClass("Attachment")
    if accAttachment then
        local charAttachment = findFirstMatchingAttachment(char, accAttachment.Name)
        if charAttachment then
            local weld = Instance.new("Weld")
            weld.Name = "AccessoryWeld"
            weld.Part0 = handle
            weld.Part1 = charAttachment.Parent
            weld.C0 = accAttachment.CFrame
            weld.C1 = charAttachment.CFrame
            weld.Parent = handle
            return
        end
    end

    local target = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    if target then
        local weld = Instance.new("Weld")
        weld.Name = "AccessoryWeld"
        weld.Part0 = handle
        weld.Part1 = target
        weld.C0 = CFrame.new(0, 0, 0.6)
        weld.Parent = handle
    end
end

local function modifyAccessoryColor(model, forceColor)
    for _, obj in pairs(model:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("MeshPart") then
            obj.Color = forceColor
            obj.Material = Enum.Material.SmoothPlastic
            obj.Reflectance = 0
            if obj:IsA("MeshPart") then
                obj.TextureID = ""
            end
        end
        if obj:IsA("SpecialMesh") then
            obj.TextureId = ""
        end
        if obj:IsA("ParticleEmitter") or obj:IsA("Sparkles") or obj:IsA("Fire") then
            obj:Destroy()
        end
    end
end

local function loadAccessory(assetId, forceColor, scaleFactor)
    task.spawn(function()
        local success, objects = pcall(function()
            return game:GetObjects("rbxassetid://" .. tostring(assetId))
        end)

        if not success or not objects or not objects[1] then
            warn("[Reaper] Failed to load catalog asset: " .. tostring(assetId))
            return
        end

        local item = objects[1]
        local accessory = item:IsA("Accessory") and item or item:FindFirstChildOfClass("Accessory")

        if not accessory then
            warn("[Reaper] No accessory instance found inside asset " .. tostring(assetId))
            return
        end

        accessory = accessory:Clone()

        local handle = accessory:FindFirstChild("Handle")
        if handle and scaleFactor then
            handle.Size = handle.Size * scaleFactor
            for _, mesh in ipairs(handle:GetChildren()) do
                if mesh:IsA("SpecialMesh") then
                    mesh.Scale = mesh.Scale * scaleFactor
                end
            end
        end

        addAccoutrement(character, accessory)

        if forceColor then
            modifyAccessoryColor(accessory, forceColor)
        end
    end)
end

-- Full Pitch Black Character
local function makeCharacterBlack()
    for _, obj in pairs(character:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("MeshPart") then
            obj.Color = Color3.new(0, 0, 0)
            obj.Material = Enum.Material.SmoothPlastic
            if obj:IsA("MeshPart") then
                obj.TextureID = ""
            end
        end
        if obj:IsA("SpecialMesh") then
            obj.TextureId = ""
        end
        if obj:IsA("Decal") or obj:IsA("Texture") then
            obj:Destroy()
        end
    end

    local bc = character:FindFirstChild("Body Colors") or character:FindFirstChild("BodyColors")
    if bc then
        bc.HeadColor3 = Color3.new(0, 0, 0)
        bc.LeftArmColor3 = Color3.new(0, 0, 0)
        bc.RightArmColor3 = Color3.new(0, 0, 0)
        bc.LeftLegColor3 = Color3.new(0, 0, 0)
        bc.RightLegColor3 = Color3.new(0, 0, 0)
        bc.TorsoColor3 = Color3.new(0, 0, 0)
    end

    for _, c in pairs(character:GetChildren()) do
        if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
            c:Destroy()
        end
    end
end

-- Particle Emitters
local function addBlackParticles(rateMultiplier)
    local a = Instance.new("Attachment", hrp)
    local p = Instance.new("ParticleEmitter", a)
    p.Color = ColorSequence.new(Color3.fromRGB(10, 10, 10))
    p.Size = NumberSequence.new(2.5, 0.5)
    p.Transparency = NumberSequence.new(0.2, 1)
    p.Lifetime = NumberRange.new(1.0, 1.5)
    p.Rate = 50 * rateMultiplier
    p.Speed = NumberRange.new(2, 5)
    p.SpreadAngle = Vector2.new(180, 180)
    table.insert(activeEffects, a)
end

local function addDarkRedLightning()
    local a = Instance.new("Attachment", hrp)
    local p = Instance.new("ParticleEmitter", a)
    p.Color = ColorSequence.new(Color3.fromRGB(150, 0, 0))
    p.Size = NumberSequence.new(0.8, 1.6)
    p.Transparency = NumberSequence.new(0.1, 1)
    p.Lifetime = NumberRange.new(0.3, 0.5)
    p.Rate = 40
    p.Speed = NumberRange.new(6, 12)
    p.SpreadAngle = Vector2.new(360, 360)
    p.LightEmission = 0.8
    table.insert(activeEffects, a)
end

local function addHighlight(outlineColor, fillColor)
    local h = Instance.new("Highlight")
    h.Adornee = character
    h.FillTransparency = fillColor and 0.35 or 1
    if fillColor then h.FillColor = fillColor end
    h.OutlineColor = outlineColor
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = character
    table.insert(activeEffects, h)
end

-- Movement & Music Handlers
local function getPhase(k)
    if k >= 20 then return 4
    elseif k >= 10 then return 3
    elseif k >= 4 then return 2
    elseif k >= 1 then return 1
    else return 0 end
end

local function getTargetSpeed(phase)
    if phase == 4 then return 40
    elseif phase == 3 then return 30
    elseif phase == 2 then return 25
    else return 16 end
end

local function updateSpeed()
    local targetSpeed = getTargetSpeed(currentPhase)
    if not tpWalkEnabled then
        humanoid.WalkSpeed = targetSpeed
    else
        humanoid.WalkSpeed = 16
    end
end

if tpWalkConnection then tpWalkConnection:Disconnect() end
tpWalkConnection = RunService.Heartbeat:Connect(function(dt)
    if tpWalkEnabled and humanoid and humanoid.Parent and hrp and hrp.Parent then
        local moveDir = humanoid.MoveDirection
        if moveDir.Magnitude > 0 then
            local targetSpeed = getTargetSpeed(currentPhase)
            local tpSpeed = targetSpeed - humanoid.WalkSpeed
            if tpSpeed > 0 then
                hrp.CFrame = hrp.CFrame + (moveDir * tpSpeed * dt)
            end
        end
    end
end)

walkToggleBtn.MouseButton1Click:Connect(function()
    tpWalkEnabled = not tpWalkEnabled
    if tpWalkEnabled then
        walkToggleBtn.Text = "Walk Mode: TP Walk"
        walkToggleBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
    else
        walkToggleBtn.Text = "Walk Mode: Normal"
        walkToggleBtn.TextColor3 = Color3.fromRGB(100, 255, 100)
    end
    updateSpeed()
end)

local function playMusic(phase)
    music:Stop()
    task.spawn(function()
        local asset = getMusicAsset(phase)
        if asset then
            music.SoundId = asset
            music:Play()
        end
    end)
end

local function applyPhase(phase)
    clearEffects()
    updateSpeed()

    if phase == 1 then
        addBlackParticles(1)
        addDarkRedLightning()
        -- Dark Red Highlight for Phase 1
        addHighlight(Color3.fromRGB(120, 0, 0), nil)
        playMusic(1)

    elseif phase == 2 then
        addBlackParticles(2.5)
        addDarkRedLightning()
        -- Dark Red Highlight for Phase 2
        addHighlight(Color3.fromRGB(120, 0, 0), nil)
        -- Star Accessory ID (Recolored Red)
        loadAccessory(95645219146803, Color3.fromRGB(255, 0, 0), 1)
        playMusic(2)

    elseif phase == 3 then
        addBlackParticles(3)
        addDarkRedLightning()
        makeCharacterBlack()
        -- Bright Red Highlight for Phase 3
        addHighlight(Color3.fromRGB(255, 0, 0), nil)
        -- Sparkling Angel Wings ID (Recolored Black, Particles removed, Scaled 1.3x)
        loadAccessory(192557913, Color3.fromRGB(0, 0, 0), 1.3)
        playMusic(3)

    elseif phase == 4 then
        addBlackParticles(4)
        addDarkRedLightning()
        makeCharacterBlack()
        -- Bright Red + Inner Darkness Highlight for Phase 4
        addHighlight(Color3.fromRGB(255, 0, 0), Color3.fromRGB(0, 0, 0))
        -- Sparkling Angel Wings (Black) + Red Time Aura
        loadAccessory(192557913, Color3.fromRGB(0, 0, 0), 1.3)
        loadAccessory(17599351147, nil, 1)
        playMusic(4)

    else
        music:Stop()
    end
end

btn.MouseButton1Click:Connect(function()
    kills += 1
    label.Text = "Kills: " .. kills
    killSound:Play()

    local newPhase = getPhase(kills)
    if newPhase ~= currentPhase then
        currentPhase = newPhase
        applyPhase(currentPhase)
    end
end)

player.CharacterAdded:Connect(function(c)
    character = c
    hrp = c:WaitForChild("HumanoidRootPart")
    humanoid = c:WaitForChild("Humanoid")

    backupAppearance()
    clearEffects()
    music:Stop()
    gui:Destroy()
    if tpWalkConnection then tpWalkConnection:Disconnect() end
end)

_G.ReaperCleanup = function()
    clearEffects()
    if music then music:Destroy() end
    if killSound then killSound:Destroy() end
    if gui then gui:Destroy() end
    if tpWalkConnection then tpWalkConnection:Disconnect() end
end

print("Reaper script active: Dark Red Highlights enabled on Phases 1 and 2!")

