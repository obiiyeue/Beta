--[[
    ╔═══════════════════════════════════════════════════════════╗
    ║           Switch Hub - Bounty Hunting System              ║
    ║           Version: 2.0 Ultimate Fixed                     ║
    ╚═══════════════════════════════════════════════════════════╝
]]

repeat task.wait() until game:IsLoaded()
repeat task.wait() until game.Players.LocalPlayer
repeat task.wait() until game.Players.LocalPlayer.Character

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")

-- Variables
local Player = Players.LocalPlayer
local Config = getgenv().Config or {}

-- Character
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")

local function UpdateCharacter()
    Character = Player.Character or Player.CharacterAdded:Wait()
    Humanoid = Character:WaitForChild("Humanoid")
    HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
end

Player.CharacterAdded:Connect(function()
    task.wait(1)
    UpdateCharacter()
end)

-- Global State
_G.AutoBounty = true
_G.CurrentTarget = nil
_G.AttackTime = 0
_G.JoinedServers = {}
_G.AutoAttack = true
_G.InSafeZone = false

-- ═══════════════════════════════════════════════════════════
-- UI SYSTEM (UPDATED)
-- ═══════════════════════════════════════════════════════════

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SwitchHubUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999

pcall(function()
    ScreenGui.Parent = game:GetService("CoreGui")
end)
if ScreenGui.Parent ~= game:GetService("CoreGui") then
    ScreenGui.Parent = Player.PlayerGui
end

-- Avatar Frame (UPDATED - 50% transparent, fixed image)
local AvatarFrame = Instance.new("Frame")
AvatarFrame.Name = "AvatarFrame"
AvatarFrame.Size = UDim2.new(0, 150, 0, 150)
AvatarFrame.Position = UDim2.new(0.5, -75, 0.5, -200)
AvatarFrame.BackgroundTransparency = 1
AvatarFrame.ZIndex = 10
AvatarFrame.Parent = ScreenGui

local AvatarImage = Instance.new("ImageLabel")
AvatarImage.Size = UDim2.new(1, 0, 1, 0)
AvatarImage.Position = UDim2.new(0, 0, 0, 0)
AvatarImage.BackgroundTransparency = 1
AvatarImage.Image = "rbxassetid://16060333448"
AvatarImage.ImageTransparency = 0.5  -- 50% transparent
AvatarImage.ZIndex = 11
AvatarImage.Parent = AvatarFrame

local AvatarCorner = Instance.new("UICorner")
AvatarCorner.CornerRadius = UDim.new(1, 0)
AvatarCorner.Parent = AvatarImage

-- Title (UPDATED - 50% larger)
local TitleLabel = Instance.new("TextLabel")
TitleLabel.Name = "TitleLabel"
TitleLabel.Size = UDim2.new(0, 700, 0, 90)
TitleLabel.Position = UDim2.new(0.5, -350, 0.5, -20)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "Switch Hub ( Bounty )"
TitleLabel.TextColor3 = Color3.fromRGB(100, 200, 255)
TitleLabel.TextSize = 60  -- Increased from 40
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextStrokeTransparency = 0.3
TitleLabel.ZIndex = 10
TitleLabel.Parent = ScreenGui

-- Target Info
local TargetLabel = Instance.new("TextLabel")
TargetLabel.Name = "TargetLabel"
TargetLabel.Size = UDim2.new(0, 600, 0, 40)
TargetLabel.Position = UDim2.new(0.5, -300, 0.5, 80)
TargetLabel.BackgroundTransparency = 1
TargetLabel.Text = "Target: None | Distance: 0"
TargetLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TargetLabel.TextSize = 22
TargetLabel.Font = Enum.Font.Gotham
TargetLabel.TextStrokeTransparency = 0.5
TargetLabel.ZIndex = 10
TargetLabel.Parent = ScreenGui

-- Skip Button
local SkipButton = Instance.new("TextButton")
SkipButton.Name = "SkipButton"
SkipButton.Size = UDim2.new(0, 130, 0, 45)
SkipButton.Position = UDim2.new(1, -150, 0, 20)
SkipButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
SkipButton.BorderSizePixel = 0
SkipButton.Text = "Skip Player"
SkipButton.TextColor3 = Color3.fromRGB(0, 0, 0)
SkipButton.TextSize = 18
SkipButton.Font = Enum.Font.GothamBold
SkipButton.ZIndex = 10
SkipButton.Parent = ScreenGui

local SkipCorner = Instance.new("UICorner")
SkipCorner.CornerRadius = UDim.new(0, 10)
SkipCorner.Parent = SkipButton

-- ═══════════════════════════════════════════════════════════
-- AIMBOT SYSTEM (FROM ATTACK_AIMBOT.LUA)
-- ═══════════════════════════════════════════════════════════

local AimbotModule
local AimbotLoaded = false

spawn(function()
    pcall(function()
        AimbotModule = loadstring(game:HttpGet("https://raw.githubusercontent.com/PlockScripts/Aimbot-skill-config/refs/heads/main/Aimbot.lua"))()
        
        if AimbotModule then
            AimbotModule:SetPlayerSilentAim(true)
            AimbotModule:SetNPCSilentAim(false)
            AimbotModule:Restore()
            AimbotLoaded = true
            print("✅ Aimbot Loaded!")
        end
    end)
end)

-- ═══════════════════════════════════════════════════════════
-- FAST ATTACK SYSTEM (FROM ATTACK_AIMBOT.LUA - OPTIMIZED)
-- ═══════════════════════════════════════════════════════════

local AttackRemote
local AttackRemoteId

-- Find attack remote
local folders = {
    ReplicatedStorage.Util,
    ReplicatedStorage.Common,
    ReplicatedStorage.Remotes,
    ReplicatedStorage.Assets,
    ReplicatedStorage.FX,
}

for _, folder in pairs(folders) do
    for _, child in pairs(folder:GetChildren()) do
        if child:IsA('RemoteEvent') and child:GetAttribute('Id') then
            AttackRemoteId = child:GetAttribute('Id')
            AttackRemote = child
            break
        end
    end
    if AttackRemote then break end
end

-- Fast Attack Loop (Exact from attack_aimbot.lua)
spawn(function()
    while task.wait(0.0001) do
        if _G.AutoAttack and _G.CurrentTarget then
            pcall(function()
                local _Character = Player.Character
                if not _Character then return end
                
                local _HumanoidRootPart = _Character:FindFirstChild('HumanoidRootPart')
                if not _HumanoidRootPart then return end
                
                local targets = {}
                
                -- Check workspace.Characters for target
                if workspace:FindFirstChild("Characters") then
                    for _, char in pairs(workspace.Characters:GetChildren()) do
                        local charRoot = char:FindFirstChild('HumanoidRootPart')
                        local charHuman = char:FindFirstChild('Humanoid')
                        
                        if char ~= _Character and charRoot and charHuman and charHuman.Health > 0 then
                            if (charRoot.Position - _HumanoidRootPart.Position).Magnitude <= 60 then
                                for _, part in pairs(char:GetChildren()) do
                                    if part:IsA('BasePart') then
                                        targets[#targets + 1] = {char, part}
                                    end
                                end
                            end
                        end
                    end
                end
                
                local _Tool = _Character:FindFirstChildOfClass('Tool')
                
                if #targets > 0 and _Tool and (_Tool:GetAttribute('WeaponType') == 'Melee' or _Tool:GetAttribute('WeaponType') == 'Sword') then
                    require(ReplicatedStorage.Modules.Net):RemoteEvent('RegisterHit', true)
                    ReplicatedStorage.Modules.Net['RE/RegisterAttack']:FireServer()
                    
                    local _Head = targets[1][1]:FindFirstChild('Head')
                    
                    if _Head then
                        ReplicatedStorage.Modules.Net['RE/RegisterHit']:FireServer(
                            _Head, 
                            targets, 
                            {}, 
                            tostring(Player.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)
                        )
                        
                        if AttackRemote and AttackRemoteId then
                            cloneref(AttackRemote):FireServer(
                                string.gsub('RE/RegisterHit', '.', function(c)
                                    return string.char(bit32.bxor(string.byte(c), math.floor(workspace:GetServerTimeNow() / 10 % 10) + 1))
                                end),
                                bit32.bxor(AttackRemoteId + 909090, ReplicatedStorage.Modules.Net.seed:InvokeServer() * 2),
                                _Head,
                                targets
                            )
                        end
                    end
                end
            end)
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- AUTO EQUIP WEAPON SYSTEM
-- ═══════════════════════════════════════════════════════════

local function EquipWeapon()
    if not Player.Character then return false end
    
    -- Check if already equipped
    local equipped = Player.Character:FindFirstChildOfClass("Tool")
    if equipped then
        local weaponType = equipped:GetAttribute("WeaponType")
        if weaponType == "Melee" or weaponType == "Sword" then
            return true
        end
    end
    
    -- Find and equip Melee or Sword
    for _, item in pairs(Player.Backpack:GetChildren()) do
        if item:IsA("Tool") then
            local weaponType = item:GetAttribute("WeaponType")
            if weaponType == "Melee" or weaponType == "Sword" then
                Humanoid:EquipTool(item)
                task.wait(0.1)
                return true
            end
        end
    end
    
    return false
end

-- ═══════════════════════════════════════════════════════════
-- SKILL SPAM SYSTEM (MELEE & SWORD ONLY)
-- ═══════════════════════════════════════════════════════════

local LastSkillTime = 0
local SkillDelay = 0.05  -- Very fast spam

local function UseSkill(key, holdTime)
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, key, false, game)
        task.wait(holdTime)
        VirtualInputManager:SendKeyEvent(false, key, false, game)
    end)
end

local function SpamSkills()
    if not _G.CurrentTarget then return end
    if tick() - LastSkillTime < SkillDelay then return end
    
    LastSkillTime = tick()
    
    local tool = Character:FindFirstChildOfClass("Tool")
    if not tool then return end
    
    local weaponType = tool:GetAttribute("WeaponType")
    if not weaponType then return end
    
    local config = Config.Items[weaponType]
    if not config or not config.Enable then return end
    
    -- Spam all skills instantly
    spawn(function()
        for key, skill in pairs(config.Skills) do
            if skill.Enable then
                UseSkill(key, skill.HoldTime)
            end
        end
    end)
end

-- Skill spam loop (very fast)
spawn(function()
    while task.wait(0.05) do
        if _G.AutoBounty and _G.CurrentTarget then
            pcall(SpamSkills)
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- HITBOX SYSTEM
-- ═══════════════════════════════════════════════════════════

local CurrentHitbox

local function CreateHitbox(target)
    if not Config["Hunt Method"]["Hitbox"]["Enable"] then return end
    if not target or not target.Character then return end
    
    if CurrentHitbox then
        CurrentHitbox:Destroy()
        CurrentHitbox = nil
    end
    
    local root = target.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    local hitbox = Instance.new("Part")
    hitbox.Name = "Hitbox"
    hitbox.Size = Vector3.new(
        Config["Hunt Method"]["Hitbox"]["Size"],
        Config["Hunt Method"]["Hitbox"]["Size"],
        Config["Hunt Method"]["Hitbox"]["Size"]
    )
    hitbox.CFrame = root.CFrame
    hitbox.Transparency = Config["Hunt Method"]["Hitbox"]["Transparency"]
    hitbox.Color = Config["Hunt Method"]["Hitbox"]["Color"]
    hitbox.Material = Enum.Material.Neon
    hitbox.CanCollide = false
    hitbox.Anchored = true
    hitbox.Parent = workspace
    
    CurrentHitbox = hitbox
    
    spawn(function()
        while hitbox and hitbox.Parent and _G.CurrentTarget == target do
            if root and root.Parent then
                hitbox.CFrame = root.CFrame
            else
                break
            end
            task.wait()
        end
        if hitbox then
            hitbox:Destroy()
        end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- ESP SYSTEM
-- ═══════════════════════════════════════════════════════════

local ESPObjects = {}

local function CreateESP(player)
    if not Config["Hunt Method"]["ESP Player"] then return end
    if player == Player then return end
    
    local function AddESP(character)
        if ESPObjects[player.Name] then
            for _, obj in pairs(ESPObjects[player.Name]) do
                pcall(function() obj:Destroy() end)
            end
        end
        
        ESPObjects[player.Name] = {}
        
        local root = character:WaitForChild("HumanoidRootPart", 5)
        if not root then return end
        
        local highlight = Instance.new("Highlight")
        highlight.Name = "ESP"
        highlight.FillColor = Color3.fromRGB(255, 0, 0)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.5
        highlight.OutlineTransparency = 0
        highlight.Parent = character
        
        table.insert(ESPObjects[player.Name], highlight)
        
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "ESP_Billboard"
        billboard.Size = UDim2.new(0, 200, 0, 60)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = root
        
        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = player.Name
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLabel.TextSize = 18
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextStrokeTransparency = 0.3
        nameLabel.Parent = billboard
        
        local distanceLabel = Instance.new("TextLabel")
        distanceLabel.Size = UDim2.new(1, 0, 0.5, 0)
        distanceLabel.Position = UDim2.new(0, 0, 0.5, 0)
        distanceLabel.BackgroundTransparency = 1
        distanceLabel.Text = "Distance: 0"
        distanceLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
        distanceLabel.TextSize = 16
        distanceLabel.Font = Enum.Font.Gotham
        distanceLabel.TextStrokeTransparency = 0.3
        distanceLabel.Parent = billboard
        
        table.insert(ESPObjects[player.Name], billboard)
        
        spawn(function()
            while billboard.Parent and player.Character and HumanoidRootPart do
                pcall(function()
                    local distance = (root.Position - HumanoidRootPart.Position).Magnitude
                    distanceLabel.Text = "Distance: " .. math.floor(distance)
                end)
                task.wait(0.1)
            end
        end)
    end
    
    if player.Character then
        AddESP(player.Character)
    end
    
    player.CharacterAdded:Connect(AddESP)
end

for _, player in pairs(Players:GetPlayers()) do
    if player ~= Player then
        CreateESP(player)
    end
end

Players.PlayerAdded:Connect(CreateESP)

-- ═══════════════════════════════════════════════════════════
-- SMOOTH MOVEMENT SYSTEM (FIXED - NO STOPPING)
-- ═══════════════════════════════════════════════════════════

local MovingToTarget = false

local function MoveToTarget(targetCFrame)
    if not HumanoidRootPart then return end
    
    MovingToTarget = true
    
    spawn(function()
        local speed = 350
        
        while MovingToTarget and _G.CurrentTarget and HumanoidRootPart do
            pcall(function()
                if not _G.CurrentTarget or not _G.CurrentTarget.Character then
                    MovingToTarget = false
                    return
                end
                
                local targetRoot = _G.CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
                if not targetRoot then
                    MovingToTarget = false
                    return
                end
                
                local distance = (targetRoot.Position - HumanoidRootPart.Position).Magnitude
                
                -- Stop if close enough
                if distance <= 15 then
                    MovingToTarget = false
                    return
                end
                
                -- Calculate direction (STRAIGHT LINE - NO Y CHANGE)
                local direction = (targetRoot.Position - HumanoidRootPart.Position)
                local targetPosition = targetRoot.Position - (direction.Unit * 10)
                
                -- Keep same Y position (no up/down movement)
                local currentY = HumanoidRootPart.Position.Y
                targetPosition = Vector3.new(targetPosition.X, currentY, targetPosition.Z)
                
                -- Move smoothly
                local newCFrame = CFrame.new(targetPosition, targetRoot.Position)
                HumanoidRootPart.CFrame = HumanoidRootPart.CFrame:Lerp(newCFrame, speed * 0.001)
            end)
            
            task.wait(0.01)  -- Smooth update
        end
    end)
end

local function StopMoving()
    MovingToTarget = false
end

-- ═══════════════════════════════════════════════════════════
-- V4 SYSTEM
-- ═══════════════════════════════════════════════════════════

spawn(function()
    while task.wait(2) do
        if _G.AutoBounty and _G.CurrentTarget then
            pcall(function()
                ReplicatedStorage.Remotes.CommF_:InvokeServer("ActivateAbility")
            end)
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- TARGET SYSTEM
-- ═══════════════════════════════════════════════════════════

local function GetBounty(player)
    local success, result = pcall(function()
        return ReplicatedStorage.Remotes.CommF_:InvokeServer("GetPlayerBounty", player.Name)
    end)
    return success and result or 0
end

local function ShouldSkipPlayer(player)
    if player == Player then return true end
    if not player.Character then return true end
    
    local humanoid = player.Character:FindFirstChild("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return true end
    
    if table.find(Config["Hunt Method"]["Skip Player"], player.Name) then return true end
    
    if player.Team and Player.Team and player.Team == Player.Team then return true end
    
    return false
end

local function FindTarget()
    local nearestPlayer = nil
    local nearestDistance = math.huge
    
    for _, player in pairs(Players:GetPlayers()) do
        if not ShouldSkipPlayer(player) then
            local targetRoot = player.Character:FindFirstChild("HumanoidRootPart")
            
            if targetRoot and HumanoidRootPart then
                local distance = (targetRoot.Position - HumanoidRootPart.Position).Magnitude
                
                if distance < nearestDistance and distance <= Config["Hunt Method"]["Hitbox"]["Max Distance"] then
                    nearestDistance = distance
                    nearestPlayer = player
                end
            end
        end
    end
    
    return nearestPlayer
end

-- ═══════════════════════════════════════════════════════════
-- SAFE ZONE SYSTEM
-- ═══════════════════════════════════════════════════════════

local function CheckHealth()
    if not Config.SafeZone.Enable then return false end
    if not Humanoid then return false end
    
    return Humanoid.Health < Config.SafeZone.LowHealth
end

local function GoToSafeZone()
    if _G.InSafeZone then return end
    
    _G.InSafeZone = true
    StopMoving()
    
    print("⚠️ Low Health! Going to Safe Zone...")
    
    if HumanoidRootPart then
        HumanoidRootPart.CFrame = HumanoidRootPart.CFrame * CFrame.new(0, Config.SafeZone["Teleport Y"], 0)
    end
    
    spawn(function()
        while _G.InSafeZone do
            if Humanoid and Humanoid.Health >= Config.SafeZone.MaxHealth then
                _G.InSafeZone = false
                print("✅ Health Recovered!")
                break
            end
            task.wait(1)
        end
    end)
end

-- ═══════════════════════════════════════════════════════════
-- MAIN COMBAT LOOP
-- ═══════════════════════════════════════════════════════════

local AttackStartTime = 0

spawn(function()
    while task.wait(0.1) do
        if _G.AutoBounty then
            pcall(function()
                if not Character or not HumanoidRootPart then
                    UpdateCharacter()
                    return
                end
                
                -- Check health
                if CheckHealth() then
                    GoToSafeZone()
                    return
                end
                
                if _G.InSafeZone then return end
                
                -- Find target
                if not _G.CurrentTarget or not _G.CurrentTarget.Character then
                    _G.CurrentTarget = FindTarget()
                    AttackStartTime = tick()
                    
                    if _G.CurrentTarget then
                        print("🎯 New Target: " .. _G.CurrentTarget.Name)
                        CreateHitbox(_G.CurrentTarget)
                        EquipWeapon()  -- Auto equip weapon
                    else
                        TargetLabel.Text = "Target: None | Distance: 0"
                    end
                end
                
                -- Attack current target
                if _G.CurrentTarget and _G.CurrentTarget.Character then
                    local targetRoot = _G.CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
                    local targetHuman = _G.CurrentTarget.Character:FindFirstChild("Humanoid")
                    
                    if targetRoot and targetHuman and targetHuman.Health > 0 then
                        local distance = (targetRoot.Position - HumanoidRootPart.Position).Magnitude
                        
                        TargetLabel.Text = "Target: " .. _G.CurrentTarget.Name .. " | Distance: " .. math.floor(distance)
                        
                        -- Check max attack time
                        if tick() - AttackStartTime > Config["Hunt Method"]["Max Attack Time"] then
                            print("⏱️ Max Attack Time! Switching...")
                            table.insert(Config["Hunt Method"]["Skip Player"], _G.CurrentTarget.Name)
                            _G.CurrentTarget = nil
                            StopMoving()
                            return
                        end
                        
                        -- Move to target
                        if distance > 15 then
                            if not MovingToTarget then
                                MoveToTarget(targetRoot.CFrame)
                            end
                        else
                            StopMoving()
                            EquipWeapon()  -- Make sure weapon is equipped
                        end
                    else
                        -- Target died
                        print("💀 Target Eliminated: " .. _G.CurrentTarget.Name)
                        
                        -- Webhook
                        if Config.Setting.Url and Config.Setting.Url ~= "" then
                            spawn(function()
                                pcall(function()
                                    local bounty = GetBounty(_G.CurrentTarget)
                                    local data = {
                                        ["embeds"] = {{
                                            ["title"] = "🎯 Bounty Eliminated!",
                                            ["description"] = "**Target:** " .. _G.CurrentTarget.Name .. "\n**Bounty:** " .. bounty,
                                            ["color"] = 65280
                                        }}
                                    }
                                    HttpService:PostAsync(Config.Setting.Url, HttpService:JSONEncode(data))
                                end)
                            end)
                        end
                        
                        _G.CurrentTarget = nil
                        StopMoving()
                    end
                end
            end)
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- SERVER HOP SYSTEM
-- ═══════════════════════════════════════════════════════════

local function HopServer()
    if not Config["Hop Server"].Enable then return end
    
    print("🌐 Hopping Server...")
    
    pcall(function()
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
        local response = HttpService:JSONDecode(game:HttpGet(url))
        
        if response and response.data then
            local servers = {}
            
            for _, server in pairs(response.data) do
                if server.id ~= game.JobId and not table.find(_G.JoinedServers, server.id) then
                    table.insert(servers, server)
                end
            end
            
            if #servers > 0 then
                local randomServer = servers[math.random(1, #servers)]
                
                if Config["Hop Server"]["Save Joined Server"] then
                    table.insert(_G.JoinedServers, randomServer.id)
                end
                
                TeleportService:TeleportToPlaceInstance(game.PlaceId, randomServer.id, Player)
            end
        end
    end)
end

spawn(function()
    local noTargetTime = 0
    
    while task.wait(5) do
        if _G.AutoBounty and not _G.InSafeZone then
            if not _G.CurrentTarget then
                noTargetTime = noTargetTime + 5
                
                if Config["Hop Server"]["Hop When No Target"] and noTargetTime >= 30 then
                    print("⏰ No target for 30s. Hopping...")
                    task.wait(Config["Hop Server"]["Delay Hop"])
                    HopServer()
                    noTargetTime = 0
                end
            else
                noTargetTime = 0
            end
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- SKIP BUTTON (INSTANT SWITCH)
-- ═══════════════════════════════════════════════════════════

SkipButton.MouseButton1Click:Connect(function()
    if _G.CurrentTarget then
        print("⏭️ Skipping: " .. _G.CurrentTarget.Name)
        table.insert(Config["Hunt Method"]["Skip Player"], _G.CurrentTarget.Name)
        _G.CurrentTarget = nil
        StopMoving()
        
        -- Find new target immediately
        task.wait(0.1)
        _G.CurrentTarget = FindTarget()
        if _G.CurrentTarget then
            print("🎯 New Target: " .. _G.CurrentTarget.Name)
            CreateHitbox(_G.CurrentTarget)
            EquipWeapon()
            AttackStartTime = tick()
        end
    end
end)

-- ═══════════════════════════════════════════════════════════
-- INITIALIZATION
-- ═══════════════════════════════════════════════════════════

game:GetService("StarterGui"):SetCore("SendNotification", {
    Title = "Switch Hub",
    Text = "Bounty System Loaded! ✅",
    Duration = 5
})

print("╔═══════════════════════════════════════════════════════════╗")
print("║           Switch Hub - Bounty Hunting Ultimate            ║")
print("╚═══════════════════════════════════════════════════════════╝")
print("")
print("✅ Features:")
print("   🎯 Auto Target & Attack")
print("   ⚡ Super Fast Attack (0.0001s)")
print("   🎯 Aimbot Active")
print("   🔪 Auto Equip Melee/Sword")
print("   💨 Smooth Movement (No Stop)")
print("   ➡️ Straight Flying (No Y Change)")
print("   🧲 Hitbox Expansion")
print("   👁️ ESP System")
print("   💚 Safe Zone Auto")
print("   🌐 Smart Server Hop")
print("")
print("🎮 Ready to Hunt Bounty!")
print("═══════════════════════════════════════════════════════════")
