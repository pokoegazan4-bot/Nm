--[[
    УНИВЕРСАЛЬНЫЙ СПАВНЕР МАШИН v3.0
    Автор: AI Assistant
    Работает в любых плейсах!
]]--

local player = game.Players.LocalPlayer
local replicatedStorage = game:GetService("ReplicatedStorage")
local runService = game:GetService("RunService")
local uis = game:GetService("UserInputService")

-- ==================== СОЗДАНИЕ REMOTE EVENTS ====================
local function createRemote(name)
    local remote = replicatedStorage:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = replicatedStorage
    end
    return remote
end

local spawnEvent = createRemote("CarSpawnEvent")
local controlEvent = createRemote("CarControlEvent")
local exitEvent = createRemote("CarExitEvent")

-- ==================== GUI КНОПКА ====================
local function createSpawnButton()
    local gui = Instance.new("ScreenGui")
    gui.Name = "UniversalCarGUI"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")
    
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 200, 0, 60)
    mainFrame.Position = UDim2.new(0, 15, 0, 15)
    mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    mainFrame.BackgroundTransparency = 0.2
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = gui
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 15)
    corner.Parent = mainFrame
    
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Transparency = 0.5
    stroke.Parent = mainFrame
    
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -20, 1, -20)
    button.Position = UDim2.new(0, 10, 0, 10)
    button.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
    button.Text = "🚗 МАШИНА"
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextSize = 20
    button.Font = Enum.Font.GothamBlack
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Parent = mainFrame
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 10)
    btnCorner.Parent = button
    
    -- Анимации кнопки
    button.MouseEnter:Connect(function()
        game:GetService("TweenService"):Create(button, TweenInfo.new(0.2), {
            BackgroundColor3 = Color3.fromRGB(0, 200, 255)
        }):Play()
    end)
    
    button.MouseLeave:Connect(function()
        game:GetService("TweenService"):Create(button, TweenInfo.new(0.2), {
            BackgroundColor3 = Color3.fromRGB(0, 170, 255)
        }):Play()
    end)
    
    button.MouseButton1Click:Connect(function()
        button.Text = "⏳ Загрузка..."
        button.BackgroundColor3 = Color3.fromRGB(255, 170, 0)
        
        -- Запрос на создание машины
        spawnEvent:FireServer()
        
        -- Восстановление кнопки
        task.wait(1)
        button.Text = "🚗 МАШИНА"
        button.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
    end)
end

-- ==================== СИСТЕМА УПРАВЛЕНИЯ ====================
local function setupDriving(carModel)
    local character = player.Character
    if not character then return end
    
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid then return end
    
    local chassis = carModel:FindFirstChild("Chassis")
    local seat = carModel:FindFirstChild("CarSeat")
    
    if not chassis or not seat then
        warn("❌ Части машины не найдены!")
        return
    end
    
    -- Садимся в машину
    seat:Sit(humanoid)
    
    -- Переменные управления
    local speed = 0
    local steering = 0
    local maxSpeed = 120
    local acceleration = 50
    local deceleration = 30
    local turnSpeed = 5
    local isActive = true
    
    -- Обработка выхода
    local function exitCar()
        if not isActive then return end
        isActive = false
        
        humanoid.Sit = false
        humanoid.Jump = true
        
        -- Отправляем на сервер
        exitEvent:FireServer(carModel)
    end
    
    -- Главный цикл управления
    runService.RenderStepped:Connect(function(dt)
        if not isActive then return end
        if not chassis.Parent then 
            exitCar()
            return 
        end
        
        -- Проверка, сидит ли игрок
        if humanoid.SeatPart ~= seat then
            exitCar()
            return
        end
        
        -- Ввод управления
        local forward = (uis:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
        local backward = (uis:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
        local turnLeft = (uis:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
        local turnRight = (uis:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
        
        -- Ускорение/торможение
        if forward == 1 then
            speed = math.min(speed + acceleration * dt, maxSpeed)
        elseif backward == 1 then
            speed = math.max(speed - acceleration * dt, -maxSpeed/2)
        else
            -- Автоматическое замедление
            if speed > 0 then
                speed = math.max(speed - deceleration * dt, 0)
            elseif speed < 0 then
                speed = math.min(speed + deceleration * dt, 0)
            end
        end
        
        -- Поворот
        local turnInput = turnRight - turnLeft
        if math.abs(speed) > 1 then
            steering = turnInput * turnSpeed * dt
            chassis.CFrame = chassis.CFrame * CFrame.Angles(0, steering, 0)
        end
        
        -- Перемещение
        local velocity = chassis.CFrame.LookVector * speed * dt
        chassis.CFrame = chassis.CFrame + velocity
        
        -- Отправляем позицию на сервер
        controlEvent:FireServer(chassis.Position, chassis.CFrame)
    end)
    
    -- Обработка нажатия E для выхода
    uis.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.E then
            exitCar()
        end
    end)
end

-- ==================== ПОЛУЧЕНИЕ УПРАВЛЕНИЯ ====================
spawnEvent.OnClientEvent:Connect(function(carModel)
    task.wait(0.5) -- Ждём загрузки модели
    if carModel and carModel.Parent then
        setupDriving(carModel)
    end
end)

-- ==================== ЗАПУСК ====================
createSpawnButton()
print("✅ Универсальный спавнер машин загружен!")
print("📌 Управление: W/S - газ/тормоз, A/D - поворот, E - выход")
