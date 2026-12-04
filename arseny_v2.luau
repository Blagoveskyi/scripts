-- Arseny V2.4 (BAC Local Disabler + No getgenv/Drawing footprint) | Украсть яйцо
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- 1. Поиск и отключение клиентских скриптов античита BAC до старта функций
local function disableClientAC()
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    if ps then
        for _, scr in ipairs(ps:GetDescendants()) do
            if scr:IsA("LocalScript") then
                local low = string.lower(scr.Name)
                if string.find(low, "bac") or string.find(low, "anti") or string.find(low, "cheat") or string.find(low, "sec") or string.find(low, "detect") then
                    pcall(function()
                        if getconnections then
                            for _, conn in ipairs(getconnections(scr.Changed)) do
                                conn:Disable()
                            end
                        end
                        scr.Disabled = true
                    end)
                end
            end
        end
    end
    -- Разрываем подозрительные проверки на HumanoidRootPart и Humanoid
    local char = LocalPlayer.Character
    if char and getconnections then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") or part:IsA("Humanoid") then
                pcall(function()
                    for _, conn in ipairs(getconnections(part.Changed)) do
                        local fn = conn.Function
                        local src = fn and debug.info(fn, "s") or ""
                        if string.find(string.lower(src), "bac") or string.find(string.lower(src), "anti") then
                            conn:Disable()
                        end
                    end
                end)
            end
        end
    end
end

pcall(disableClientAC)

-- 2. Состояние без записи в глобальный getgenv()
local State = {
    SpeedEnabled = false,
    SpeedBoost = 0.25,
    FastSteal = true,
    InfJump = true,
    Unloaded = false
}

local Connections = {}

-- 3. Минималистичный UI внутри встроенного PlayerGui без посторонних имен
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local old = pgui:FindFirstChild("TouchControlPanel_Ext")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "TouchControlPanel_Ext"
sg.ResetOnSpawn = false
sg.Parent = pgui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 185, 0, 138)
frame.Position = UDim2.new(0.02, 0, 0.22, 0)
frame.BackgroundColor3 = Color3.fromRGB(22, 8, 14)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = sg

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 24)
title.BackgroundTransparency = 1
title.Text = "Arseny V2.4"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 13
title.Parent = frame

local function makeBtn(y, text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.92, 0, 0, 24)
    b.Position = UDim2.new(0.04, 0, 0, y)
    b.BackgroundColor3 = Color3.fromRGB(220, 25, 60)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Parent = frame
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = b
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

makeBtn(28, "Speed: OFF", function(b)
    State.SpeedEnabled = not State.SpeedEnabled
    b.Text = State.SpeedEnabled and ("Speed: ON (" .. State.SpeedBoost .. ")") or "Speed: OFF"
end)

makeBtn(56, "Boost: 0.25", function(b)
    local list = {0.18, 0.25, 0.35, 0.50}
    local idx = 1
    for i, v in ipairs(list) do
        if v == State.SpeedBoost then idx = (i % #list) + 1 break end
    end
    State.SpeedBoost = list[idx]
    b.Text = "Boost: " .. State.SpeedBoost
end)

makeBtn(84, "Fast Steal: ON", function(b)
    State.FastSteal = not State.FastSteal
    b.Text = State.FastSteal and "Fast Steal: ON" or "Fast Steal: OFF"
end)

makeBtn(112, "UNHOOK", function()
    State.Unloaded = true
    for _, c in pairs(Connections) do if c then c:Disconnect() end end
    sg:Destroy()
end)

-- 4. Функции
Connections.CharAdded = LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.2)
    pcall(disableClientAC)
end)

Connections.Prompt = ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, plr)
    if State.Unloaded or not State.FastSteal or plr ~= LocalPlayer then return end
    if fireproximityprompt then
        task.defer(function() pcall(function() fireproximityprompt(prompt) end) end)
    end
end)

Connections.Jump = UserInputService.JumpRequest:Connect(function()
    if State.Unloaded or not State.InfJump then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

Connections.Step = RunService.Heartbeat:Connect(function()
    if State.Unloaded or not State.SpeedEnabled then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 or hum.Sit or root.Anchored then return end
    if hum.MoveDirection.Magnitude > 0.1 then
        root.CFrame = root.CFrame + (hum.MoveDirection * State.SpeedBoost)
    end
end)

