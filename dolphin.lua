local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local isMobile = UIS.TouchEnabled -- автоматически определяет мобильное устройство

-- Эффект красного экрана (только для других игроков)
function showRedScreen()
    local scrGui = Instance.new("ScreenGui")
    scrGui.Name = "LaserRedEffect"
    scrGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local redFrame = Instance.new("Frame")
    redFrame.BackgroundColor3 = Color3.fromRGB(255,0,0)
    redFrame.BackgroundTransparency = 0.6
    redFrame.Size = UDim2.new(1,0,1,0)
    redFrame.Parent = scrGui

    -- Эффект длится 0.7 секунды (можно изменить)
    delay(0.7, function()
        scrGui:Destroy()
    end)
end

-- Очень громкий звук для попадания
local function playLoudEffect()
    local loudSound = Instance.new("Sound", workspace)
    loudSound.SoundId = "rbxassetid://153274470" -- замените ID если нужно
    loudSound.Volume = 10
    loudSound:Play()
    delay(2, function()
        loudSound:Destroy()
    end)
end

-- Лазерная визуализация
local laserPart = Instance.new("Part")
laserPart.Name = "LaserBeam"
laserPart.Size = Vector3.new(0.4, 0.4, 10)
laserPart.Anchored = true
laserPart.CanCollide = false
laserPart.Material = Enum.Material.Neon
laserPart.BrickColor = BrickColor.new("Bright red")
laserPart.Transparency = 1
laserPart.Parent = workspace

local laserActive = true

-- Авто появляющееся меню для мобильных (или всегда, если хотите)
if isMobile then
    local gui = Instance.new("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"))
    gui.Name = "LaserMenuMobile"

    local label = Instance.new("TextLabel", gui)
    label.Text = "Авто-лазер активен"
    label.Size = UDim2.new(0, 240, 0, 60)
    label.Position = UDim2.new(0.5,-120,0,40)
    label.BackgroundColor3 = Color3.fromRGB(255,30,30)
    label.TextColor3 = Color3.new(1,1,1)
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
end

-- Поиск ближайшего игрока
function getClosestPlayer()
    local minDist = math.huge
    local closest = nil
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return nil end
    local myPos = LocalPlayer.Character.HumanoidRootPart.Position
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local dist = (p.Character.HumanoidRootPart.Position - myPos).Magnitude
            if dist < minDist then
                minDist = dist
                closest = p
            end
        end
    end
    return closest
end

-- Передача RemoteEvent для эффектов другим игрокам
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local eventName = "LaserHitEffectEvent"
local remoteEvent = ReplicatedStorage:FindFirstChild(eventName)
if not remoteEvent then
    remoteEvent = Instance.new("RemoteEvent")
    remoteEvent.Name = eventName
    remoteEvent.Parent = ReplicatedStorage
end

-- Лазер стреляет по ближнему, триггерит эффект на жертве
function shootLaser()
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return end
    local target = getClosestPlayer()
    if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
        local p1 = LocalPlayer.Character.HumanoidRootPart.Position
        local p2 = target.Character.HumanoidRootPart.Position
        laserPart.Position = p1 + (p2 - p1).Unit * 5
        laserPart.Size = Vector3.new(0.5,0.5,(p2 - p1).Magnitude)
        laserPart.CFrame = CFrame.new(p1, p2) * CFrame.new(0,0,-laserPart.Size.Z/2)
        laserPart.Transparency = 0.2

        -- Оповестить жертву о попадании для эффектов
        remoteEvent:FireServer(target)
    else
        laserPart.Transparency = 1
    end
end

-- Цикл стрельбы
RunService.RenderStepped:Connect(function()
    if laserActive then
        shootLaser()
    end
end)

-- Серверная часть: обработка RemoteEvent, чтобы на других включать эффекты
-- ЭТО ДОЛЖНО БЫТЬ В SCRIPT в ServerScriptService
--[[ 
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remoteEvent = ReplicatedStorage.LaserHitEffectEvent

remoteEvent.OnServerEvent:Connect(function(player, target)
    if target and target:IsA("Player") then
        remoteEvent:FireClient(target) -- триггер для LocalScript жертвы
    end
end)
]]

-- Клиентская часть: слушаем RemoteEvent, эффект для других игроков
remoteEvent.OnClientEvent:Connect(function()
    -- Красный экран и громкий звук только у получателя
    showRedScreen()
    playLoudEffect()
end)