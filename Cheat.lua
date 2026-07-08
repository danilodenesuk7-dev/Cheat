-- [[ MULTI-FUNCTION SCRIPT HUB v3 FINAL BY GEMINI ]] --
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local UserInputService = game:GetService("UserInputService")

-- ==========================================
-- НАЛАШТУВАННЯ (Можна змінювати значення)
-- ==========================================
local Config = {
    WalkSpeed = 50,           -- Швидкість бігу (дефолтна 16)
    JumpPower = 100,          -- Висота стрибка (дефолтна 50)
    FlySpeed = 50,            -- Швидкість польоту
    AimbotEnabled = true,     -- Автонаведення (true - увімкнено, false - вимкнено)
    AimbotFOV = 150,          -- Радіус захоплення аіму в пікселях
    AimbotSmoothness = 0.3,   -- Плавність аіму (чим менше, тим швидше наводить)
    ESPEnabled = true,        -- Валхак / Підсвічування гравців крізь стіни
    SpinBotEnabled = false,   -- Крутилка (за замовчуванням вимкнено, постав true щоб увімкнути)
    SpinSpeed = 30            -- Швидкість обертання крутилки
}

-- Внутрішні змінні стану
local FlyEnabled = false
local NoclipEnabled = false
local FlyConnection, NoclipConnection, SpinConnection

-- ==========================================
-- 1. МОДДИФІКАЦІЯ ПЕРСОНАЖА (Speed, Jump, InfJump)
-- ==========================================
local function ApplySelfUpgrades(char)
    local hum = char:WaitForChild("Humanoid")
    hum.WalkSpeed = Config.WalkSpeed
    hum.JumpPower = Config.JumpPower
    
    -- Нескінченний стрибок (дозволяє стрибати в повітрі)
    UserInputService.JumpRequest:Connect(function()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)
end

if LocalPlayer.Character then ApplySelfUpgrades(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(ApplySelfUpgrades)

-- ==========================================
-- 2. ФЛАЙ / ПОЛІТ (Fly)
-- ==========================================
local function ToggleFly()
    FlyEnabled = not FlyEnabled
    if FlyEnabled then
        local char = LocalPlayer.Character
        if not char or not char:FindFirstChild("HumanoidRootPart") then return end
        local hrp = char.HumanoidRootPart
        
        -- Створюємо фізичні сили для утримання в повітрі
        local bv = Instance.new("BodyVelocity", hrp)
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.new(0, 0, 0)
        bv.Name = "FlyBV"
        
        local bg = Instance.new("BodyGyro", hrp)
        bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
        bg.CFrame = hrp.CFrame
        bg.Name = "FlyBG"
        
        FlyConnection = RunService.RenderStepped:Connect(function()
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not hum or not hrp then return end
            
            bg.CFrame = Camera.CFrame
            local direction = hum.MoveDirection
            bv.Velocity = direction * Config.FlySpeed
            
            -- Керування висотою польоту (для ПК)
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                bv.Velocity = bv.Velocity + Vector3.new(0, Config.FlySpeed, 0)
            elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                bv.Velocity = bv.Velocity + Vector3.new(0, -Config.FlySpeed, 0)
            end
        end)
    else
        if FlyConnection then FlyConnection:Disconnect() end
        local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            if hrp:FindFirstChild("FlyBV") then hrp.FlyBV:Destroy() end
            if hrp:FindFirstChild("FlyBG") then hrp.FlyBG:Destroy() end
        end
    end
end

-- ==========================================
-- 3. НОКЛІП / ПРОХОДЖЕННЯ КРІЗЬ СТІНИ (Noclip)
-- ==========================================
local function ToggleNoclip()
    NoclipEnabled = not NoclipEnabled
    if NoclipEnabled then
        NoclipConnection = RunService.Stepped:Connect(function()
            if LocalPlayer.Character then
                for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end)
    else
        if NoclipConnection then NoclipConnection:Disconnect() end
    end
end

-- ==========================================
-- 4. АІМБОТ / НАВЕДЕННЯ КАМЕРИ (Aimbot)
-- ==========================================
local function GetClosestPlayer()
    local closestTarget = nil
    local maxDistance = Config.AimbotFOV
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Head") then
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local head = player.Character.Head
                local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
                
                if onScreen then
                    local mousePos = Vector2.new(Mouse.X, Mouse.Y)
                    local targetPos = Vector2.new(screenPos.X, screenPos.Y)
                    local distance = (mousePos - targetPos).Magnitude
                    
                    if distance < maxDistance then
                        closestTarget = head
                        maxDistance = distance
                    end
                end
            end
        end
    end
    return closestTarget
end

RunService.RenderStepped:Connect(function()
    if Config.AimbotEnabled then
        local target = GetClosestPlayer()
        if target then
            Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, target.Position), Config.AimbotSmoothness)
        end
    end
end)

-- ==========================================
-- 5. ЕСП / ВАЛХАК (ESP Highlights)
-- ==========================================
local function CreateESP(player)
    local box = Instance.new("Highlight")
    box.Name = "ESP_" .. player.Name
    box.FillColor = Color3.fromRGB(255, 0, 50) -- Червоний колір заливки
    box.FillTransparency = 0.5
    box.OutlineColor = Color3.fromRGB(255, 255, 255) -- Біла лінія контуру
    box.OutlineTransparency = 0
    
    local function ApplyESP(char)
        if Config.ESPEnabled then
            box.Adornee = char
            box.Parent = char
        end
    end
    
    if player.Character then ApplyESP(player.Character) end
    player.CharacterAdded:Connect(ApplyESP)
end

-- Вмикаємо ЕСП для тих, хто вже на сервері, та нових гравців
for _, p in pairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then CreateESP(p) end
end
Players.PlayerAdded:Connect(CreateESP)

-- ==========================================
-- 6. КЛИК-ТЕЛЕПОРТ (Ctrl + Клик мишкою)
-- ==========================================
Mouse.Button1Down:Connect(function()
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then
        if Mouse.Target and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            -- Телепортує на позицію курсора + 3 блоки вгору, щоб не провалитися
            LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(Mouse.Hit.Position + Vector3.new(0, 3, 0))
        end
    end
end)

-- ==========================================
-- 7. КРУТИЛКА (SpinBot)
-- ==========================================
local function ToggleSpinBot()
    if Config.SpinBotEnabled then
        SpinConnection = RunService.RenderStepped:Connect(function()
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                local hrp = LocalPlayer.Character.HumanoidRootPart
                hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(Config.SpinSpeed), 0)
            end
        end)
    else
        if SpinConnection then SpinConnection:Disconnect() end
    end
end

-- ==========================================
-- 8. ТЕЛЕПОРТ ДО ГРАВЦІВ ЗА НІКНЕЙМОМ
-- ==========================================
-- Цю функцію можна викликати через консоль або інші скрипти, передавши частину ніку
local function TeleportToPlayer(targetName)
    for _, player in pairs(Players:GetPlayers()) do
        if player.Name:lower():match(targetName:lower()) or (player.DisplayName and player.DisplayName:lower():match(targetName:lower())) then
            if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                LocalPlayer.Character.HumanoidRootPart.CFrame = player.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -3)
                return true
            end
        end
    end
end

-- ==========================================
-- АВТОМАТИЧНИЙ ЗАПУСК ФУНКЦІЙ ПРИ ІНЖЕКТІ
-- ==========================================
ToggleNoclip()   -- Активація проходження крізь стіни
ToggleFly()      -- Активація польоту
ToggleSpinBot()  -- Активація крутилки (якщо в Config змінено на true)

print("[Gemini Hub v3]: ВСІ С К Р І П Т И У С П І Ш Н О  ЗА В А Н Т А Ж Е Н О!")
print("-> Швидкість, Стрибок, Нокліп, Флай, ЕСП та Аімбот — АКТИВНІ.")
