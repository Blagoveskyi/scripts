-- Arseny V2.9 | Zero-Footprint Idle (Exact V2.4 Anti-Kick Core + Working CFrame Speed & Base Run)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- 1. Отключение локальных скриптов BAC (точно как в V2.4)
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
end
pcall(disableClientAC)

local State = {
    SpeedEnabled = false,
    SpeedStep = 0.55, -- Реально ощутимый шаг за кадр (0.35 / 0.55 / 0.85 / 1.25)
    FastSteal = true,
    InfJump = false,
    Noclip = false,
    RunningToBase = false,
    Unloaded = false
}

local SavedBasePos = nil
local Connections = {}

-- 2. UI Arseny V2.9
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local old = pgui:FindFirstChild("TouchControlPanel_Ext")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "TouchControlPanel_Ext"
sg.ResetOnSpawn = false
sg.Parent = pgui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 195, 0, 254)
frame.Position = UDim2.new(0.02, 0, 0.18, 0)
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
title.Text = "Arseny V2.9"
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

-- Цикл движения подключается ТОЛЬКО когда включена скорость или бег на базу
local moveConn = nil
local function updateMoveLoop()
    local needLoop = (State.SpeedEnabled or State.RunningToBase) and not State.Unloaded
    if needLoop and not moveConn then
        moveConn = RunService.Heartbeat:Connect(function()
            if State.Unloaded then return end
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not hum or not root or hum.Health <= 0 or hum.Sit or root.Anchored then return end

            if State.RunningToBase and SavedBasePos then
                local diff = Vector3.new(SavedBasePos.X - root.Position.X, 0, SavedBasePos.Z - root.Position.Z)
                if diff.Magnitude <= 4 then
                    State.RunningToBase = false
                    updateMoveLoop()
                else
                    root.CFrame = root.CFrame + (diff.Unit * State.SpeedStep)
                end
                return
            end

            if State.SpeedEnabled and hum.MoveDirection.Magnitude > 0.1 then
                root.CFrame = root.CFrame + (hum.MoveDirection * State.SpeedStep)
            end
        end)
    elseif not needLoop and moveConn then
        moveConn:Disconnect()
        moveConn = nil
    end
end

-- Цикл Noclip подключается ТОЛЬКО когда включён Noclip или бег на базу
local noclipConn = nil
local function updateNoclipLoop()
    local needNoclip = (State.Noclip or State.RunningToBase) and not State.Unloaded
    if needNoclip and not noclipConn then
        noclipConn = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end)
    elseif not needNoclip and noclipConn then
        noclipConn:Disconnect()
        noclipConn = nil
    end
end

makeBtn(28, "Speed: OFF", function(b)
    State.SpeedEnabled = not State.SpeedEnabled
    b.Text = State.SpeedEnabled and ("Speed: ON (" .. State.SpeedStep .. ")") or "Speed: OFF"
    updateMoveLoop()
end)

makeBtn(56, "Power: 0.55", function(b)
    local list = {0.35, 0.55, 0.85, 1.25}
    local idx = 1
    for i, v in ipairs(list) do
        if v == State.SpeedStep then idx = (i % #list) + 1 break end
    end
    State.SpeedStep = list[idx]
    b.Text = "Power: " .. State.SpeedStep
end)

makeBtn(84, "Save My Base", function(b)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        SavedBasePos = root.Position
        b.Text = "Base Saved!"
        task.delay(1.2, function() if b then b.Text = "Save My Base" end end)
    end
end)

makeBtn(112, "Run To Base", function(b)
    if not SavedBasePos then
        b.Text = "Save Base First!"
        task.delay(1, function() if b then b.Text = "Run To Base" end end)
        return
    end
    State.RunningToBase = not State.RunningToBase
    b.Text = State.RunningToBase and "Stop Base Run" or "Run To Base"
    updateMoveLoop()
    updateNoclipLoop()
end)

makeBtn(140, "Fast Steal: ON", function(b)
    State.FastSteal = not State.FastSteal
    b.Text = State.FastSteal and "Fast Steal: ON" or "Fast Steal: OFF"
end)

makeBtn(168, "Inf Jump: OFF", function(b)
    State.InfJump = not State.InfJump
    b.Text = State.InfJump and "Inf Jump: ON" or "Inf Jump: OFF"
end)

makeBtn(196, "Noclip: OFF", function(b)
    State.Noclip = not State.Noclip
    b.Text = State.Noclip and "Noclip: ON" or "Noclip: OFF"
    updateNoclipLoop()
end)

makeBtn(224, "UNHOOK", function()
    State.Unloaded = true
    State.SpeedEnabled = false
    State.RunningToBase = false
    State.Noclip = false
    updateMoveLoop()
    updateNoclipLoop()
    for _, c in pairs(Connections) do if c then c:Disconnect() end end
    sg:Destroy()
end)

-- 3. События (без вмешательства в AssemblyLinearVelocity)
Connections.CharAdded = LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.2)
    pcall(disableClientAC)
end)

Connections.PromptShown = ProximityPromptService.PromptShown:Connect(function(prompt)
    if State.Unloaded or not State.FastSteal then return end
    pcall(function()
        if prompt.HoldDuration > 0.08 then
            prompt.HoldDuration = 0.08
        end
    end)
end)

Connections.Jump = UserInputService.JumpRequest:Connect(function()
    if State.Unloaded or not State.InfJump then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

