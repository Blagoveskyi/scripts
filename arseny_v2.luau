-- Arseny V2.8 | Clean BAC-Safe Base (No firetouchinterest, No Workspace Scan, Safe Speed & Base Run)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- 1. Отключение локального скрипта BAC (идентично рабочей V2.4)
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
    ExtraSpeed = 22, -- Добавка к скорости (14 / 22 / 30 — ниже порога кика)
    FastSteal = true,
    InfJump = true,
    Noclip = false,
    RunningToBase = false,
    Unloaded = false
}

local SavedBasePos = nil
local Connections = {}

-- 2. Компактный UI внутри PlayerGui
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local old = pgui:FindFirstChild("TouchControlPanel_Ext")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "TouchControlPanel_Ext"
sg.ResetOnSpawn = false
sg.Parent = pgui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 195, 0, 226)
frame.Position = UDim2.new(0.02, 0, 0.20, 0)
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
title.Text = "Arseny V2.8 (BAC Safe)"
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
    b.Text = State.SpeedEnabled and ("Speed: ON (+" .. State.ExtraSpeed .. ")") or "Speed: OFF"
end)

makeBtn(56, "Boost: +22", function(b)
    local list = {14, 22, 30, 38}
    local idx = 1
    for i, v in ipairs(list) do
        if v == State.ExtraSpeed then idx = (i % #list) + 1 break end
    end
    State.ExtraSpeed = list[idx]
    b.Text = "Boost: +" .. State.ExtraSpeed
end)

makeBtn(84, "Save My Base", function(b)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        SavedBasePos = root.Position
        b.Text = "Base Saved!"
        task.delay(1.2, function() if b then b.Text = "Save My Base" end end)
    end
end)

local runBaseBtn
runBaseBtn = makeBtn(112, "Run To Base: OFF", function(b)
    if not SavedBasePos then
        b.Text = "Save Base First!"
        task.delay(1, function() if b then b.Text = "Run To Base: OFF" end end)
        return
    end
    State.RunningToBase = not State.RunningToBase
    b.Text = State.RunningToBase and "Running To Base..." or "Run To Base: OFF"
end)

makeBtn(140, "Fast Steal: ON", function(b)
    State.FastSteal = not State.FastSteal
    b.Text = State.FastSteal and "Fast Steal: ON" or "Fast Steal: OFF"
end)

makeBtn(168, "Noclip: OFF", function(b)
    State.Noclip = not State.Noclip
    b.Text = State.Noclip and "Noclip: ON" or "Noclip: OFF"
end)

makeBtn(196, "UNHOOK", function()
    State.Unloaded = true
    State.RunningToBase = false
    for _, c in pairs(Connections) do if c then c:Disconnect() end end
    sg:Destroy()
end)

-- 3. События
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
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(v.X, 46, v.Z)
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

Connections.AntiAfk = LocalPlayer.Idled:Connect(function()
    if State.Unloaded then return end
    pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end)
end)

Connections.NoclipLoop = RunService.Stepped:Connect(function()
    if State.Unloaded or not (State.Noclip or State.RunningToBase) then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            part.CanCollide = false
        end
    end
end)

-- 4. Главный цикл движения (безопасный сдвиг + гашение падения)
Connections.Step = RunService.Heartbeat:Connect(function(dt)
    if State.Unloaded then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end

    -- Гасим скорость падения после InfJump
    local vel = root.AssemblyLinearVelocity
    if vel.Y < -36 then
        root.AssemblyLinearVelocity = Vector3.new(vel.X, -36, vel.Z)
    end

    if hum.Sit or root.Anchored then return end

    -- Авто-бег к сохранённой базе
    if State.RunningToBase and SavedBasePos then
        local diff = Vector3.new(SavedBasePos.X - root.Position.X, 0, SavedBasePos.Z - root.Position.Z)
        if diff.Magnitude <= 4 then
            State.RunningToBase = false
            if runBaseBtn then runBaseBtn.Text = "Run To Base: OFF" end
        else
            root.CFrame = root.CFrame + (diff.Unit * (16 + State.ExtraSpeed) * dt)
        end
        return
    end

    -- Обычный спидхак по джойстику
    if State.SpeedEnabled and hum.MoveDirection.Magnitude > 0.1 then
        root.CFrame = root.CFrame + (hum.MoveDirection * State.ExtraSpeed * dt)
    end
end)

