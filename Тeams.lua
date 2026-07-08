--[[
  ВНИМАНИЕ: Этот скрипт работает только в клиентской среде (LocalScript).
  Для корректной работы требуется доступ к игрокам через Teams или другие фильтры.
  Здесь упрощённо берутся все игроки, кроме локального.
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera

local localPlayer = Players.LocalPlayer
local character = localPlayer.Character
local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")

-- Настройки
local AIMBOT_ENABLED = true          -- включить/выключить аимбот
local AIMBOT_KEY = Enum.KeyCode.R    -- клавиша активации (зажать)
local ESP_ENABLED = true             -- включить ESP

-- Список объектов для отрисовки ESP
local espObjects = {}

-- Функция создания объекта Drawing (квадрат, текст)
local function createEspObject(player)
    local box = Drawing.new("Square")
    box.Thickness = 1
    box.Color = Color3.fromRGB(255, 0, 0)
    box.Filled = false
    box.Visible = true
    
    local nameText = Drawing.new("Text")
    nameText.Size = 14
    nameText.Color = Color3.fromRGB(255, 255, 255)
    nameText.Center = true
    nameText.Visible = true
    
    local healthText = Drawing.new("Text")
    healthText.Size = 12
    healthText.Color = Color3.fromRGB(0, 255, 0)
    healthText.Center = true
    healthText.Visible = true
    
    return {
        Box = box,
        Name = nameText,
        Health = healthText,
        Player = player
    }
end

-- Обновление позиций ESP
local function updateEsp()
    if not ESP_ENABLED then
        for _, obj in pairs(espObjects) do
            obj.Box.Visible = false
            obj.Name.Visible = false
            obj.Health.Visible = false
        end
        return
    end
    
    for _, obj in pairs(espObjects) do
        local player = obj.Player
        if not player or not player.Character then
            obj.Box.Visible = false
            obj.Name.Visible = false
            obj.Health.Visible = false
            continue
        end
        
        local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            obj.Box.Visible = false
            continue
        end
        
        -- Получаем позицию на экране
        local pos, onScreen = Camera:WorldToScreenPoint(rootPart.Position)
        if not onScreen then
            obj.Box.Visible = false
            obj.Name.Visible = false
            obj.Health.Visible = false
            continue
        end
        
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        local health = humanoid and humanoid.Health or 0
        local maxHealth = humanoid and humanoid.MaxHealth or 100
        
        -- Размер прямоугольника (приблизительно)
        local size = 80 / (pos.Z + 1) * 5  -- масштабирование
        size = math.clamp(size, 20, 150)
        
        -- Обновляем квадрат
        obj.Box.Size = Vector2.new(size, size * 1.5)
        obj.Box.Position = Vector2.new(pos.X - size/2, pos.Y - size*0.75)
        obj.Box.Visible = true
        
        -- Имя
        obj.Name.Text = player.Name
        obj.Name.Position = Vector2.new(pos.X, pos.Y - size*0.9)
        obj.Name.Visible = true
        
        -- Здоровье
        obj.Health.Text = string.format("%.0f%%", health / maxHealth * 100)
        obj.Health.Position = Vector2.new(pos.X, pos.Y + size*0.2)
        obj.Health.Visible = true
        
        -- Цвет здоровья в зависимости от % 
        local ratio = health / maxHealth
        obj.Health.Color = Color3.fromRGB(255 * (1 - ratio), 255 * ratio, 0)
    end
end

-- Поиск ближайшего врага для аимбота
local function getClosestEnemy()
    local closest = nil
    local closestDist = math.huge
    
    if not humanoidRootPart then return nil end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player == localPlayer then continue end
        if not player.Character then continue end
        local root = player.Character:FindFirstChild("HumanoidRootPart")
        if not root then continue end
        
        local dist = (root.Position - humanoidRootPart.Position).Magnitude
        if dist < closestDist then
            closestDist = dist
            closest = player
        end
    end
    return closest, closestDist
end

-- Функция наведения на цель
local function aimAt(target)
    if not target or not target.Character then return end
    local targetRoot = target.Character:FindFirstChild("HumanoidRootPart")
    if not targetRoot then return end
    if not humanoidRootPart then return end
    
    local targetPos = targetRoot.Position
    local lookAt = targetPos - humanoidRootPart.Position
    local lookVector = lookAt.Unit
    
    -- Устанавливаем ориентацию камеры (CFrame)
    Camera.CFrame = CFrame.new(Camera.CFrame.Position, humanoidRootPart.Position + lookVector * 100)
end

-- Обработка ввода (зажатие клавиши)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == AIMBOT_KEY and AIMBOT_ENABLED then
        local target, dist = getClosestEnemy()
        if target and dist < 100 then  -- дальность действия
            aimAt(target)
        end
    end
end)

-- Обновление при каждом кадре (для ESP и постоянного аимбота, если нужно)
RunService.Heartbeat:Connect(function()
    -- Обновляем ESP
    updateEsp()
    
    -- Если хотим постоянный аимбот (без клавиши) - раскомментировать
    -- if AIMBOT_ENABLED then
    --     local target, dist = getClosestEnemy()
    --     if target and dist < 100 then
    --         aimAt(target)
    --     end
    -- end
end)

-- Создание объектов ESP для всех игроков (при подключении новых)
local function addPlayer(player)
    if player == localPlayer then return end
    if espObjects[player] then return end
    espObjects[player] = createEspObject(player)
end

for _, player in pairs(Players:GetPlayers()) do
    addPlayer(player)
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
    if espObjects[player] then
        -- Удаляем объекты рисования (очистка)
        local obj = espObjects[player]
        obj.Box:Remove()
        obj.Name:Remove()
        obj.Health:Remove()
        espObjects[player] = nil
    end
end)

-- Очистка при выгрузке скрипта
game:GetService("RunService").RenderStepped:Connect(function()
    if not localPlayer.Character then
        -- Если персонаж умер, обнуляем ссылку
        humanoidRootPart = nil
    else
        humanoidRootPart = localPlayer.Character:FindFirstChild("HumanoidRootPart")
    end
end)
