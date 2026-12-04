-- Arseny V3.1 | Strict V2.9 Zero-Startup-Footprint Core (No Background Loops, No Workspace Parts)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- 1. Отключение локального скрипта BAC (идентично V2.4 и V2.9)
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
    SpeedStep = 0.72, -- Оптимальный порог без кика (0.45 / 0.72 / 0.90)
    FastSteal = true,
    DoubleJump = true, -- Строго 2 прыжка до земли (не кикает на 3-м)
    Noclip = false,
    RunningToBase = false,
    AutoBaseOnSteal = false,
    Unloaded = false
}

local SavedBasePos = nil
local JumpCount = 0
local Connections = {}

-- 2. Компактный UI внутри PlayerGui (без посторонних циклов)
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local old = pgui:FindFirstChild("TouchControlPanel_Ext")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "TouchControlPanel_Ext"
sg.ResetOnSpawn = false
sg.Parent = pgui

-- Быстрая кнопка бега на базу в углу
local QuickBaseBtn = Instance.new("TextButton")
QuickBaseBtn.Size = UDim2.new(0, 102, 0, 32)
QuickBaseBtn.Position = UDim2.new(0.81, 0, 0.24, 0)
QuickBaseBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
QuickBaseBtn.Text = "НА БАЗУ [RUN]"
QuickBaseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
QuickBaseBtn.Font = Enum.Font.GothamBlack
QuickBaseBtn.TextSize = 11
QuickBaseBtn.Active = true
QuickBaseBtn.Draggable = true
QuickBaseBtn.Parent = sg
local qc = Instance.new("UICorner")
qc.CornerRadius = UDim.new(0, 8)
qc.Parent = QuickBaseBtn

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 200, 0, 282)
frame.Position = UDim2.new(0.02, 0, 0.16, 0)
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
title.Text = "Arseny V3.1"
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

-- 3. Динамические подключения (включаются ТОЛЬКО по нажатию кнопки)
local moveConn = nil
local noclipConn = nil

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
                if diff.Magnitude <= 4.5 then
                    State.RunningToBase = false
                    QuickBaseBtn.Text = "НА БАЗУ [RUN]"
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

local function toggleBaseRun()
    if not SavedBasePos then
        QuickBaseBtn.Text = "СНАЧАЛА SAVE!"
        task.delay(1, function() QuickBaseBtn.Text = "НА БАЗУ [RUN]" end)
        return
    end
    State.RunningToBase = not State.RunningToBase
    QuickBaseBtn.Text = State.RunningToBase and "СТОП БЕГ" or "НА БАЗУ [RUN]"
    updateMoveLoop()
    updateNoclipLoop()
end

QuickBaseBtn.MouseButton1Click:Connect(toggleBaseRun)

makeBtn(28, "Speed: OFF", function(b)
    State.SpeedEnabled = not State.SpeedEnabled
    b.Text = State.SpeedEnabled and ("Speed: ON (" .. State.SpeedStep .. ")") or "Speed: OFF"
    updateMoveLoop()
end)

makeBtn(56, "Power: 0.72", function(b)
    local list = {0.45, 0.72, 0.90}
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

makeBtn(112, "Run To Base", toggleBaseRun)

makeBtn(140, "Auto Base Steal: OFF", function(b)
    State.AutoBaseOnSteal = not State.AutoBaseOnSteal
    b.Text = State.AutoBaseOnSteal and "Auto Base Steal: ON" or "Auto Base Steal: OFF"
end)

makeBtn(168, "Fast Steal: ON", function(b)
    State.FastSteal = not State.FastSteal
    b.Text = State.FastSteal and "Fast Steal: ON" or "Fast Steal: OFF"
end)

makeBtn(196, "Double Jump: ON", function(b)
    State.DoubleJump = not State.DoubleJump
    b.Text = State.DoubleJump and "Double Jump: ON" or "Double Jump: OFF"
end)

makeBtn(224, "Noclip: OFF", function(b)
    State.Noclip = not State.Noclip
    b.Text = State.Noclip and "Noclip: ON" or "Noclip: OFF"
    updateNoclipLoop()
end)

makeBtn(252, "UNHOOK", function()
    State.Unloaded = true
    State.SpeedEnabled = false
    State.RunningToBase = false
    State.Noclip = false
    updateMoveLoop()
    updateNoclipLoop()
    for _, c in pairs(Connections) do if c then c:Disconnect() end end
    sg:Destroy()
end)

-- 4. События (строго 2 прыжка до касания земли, чтобы исключить кик на 3-м прыжке)
local function bindHumanoid(char)
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum then return end
    hum.StateChanged:Connect(function(_, newState)
        if newState == Enum.HumanoidStateType.Landed or newState == Enum.HumanoidStateType.Running then
            JumpCount = 0
        end
    end)
end

if LocalPlayer.Character then task.spawn(bindHumanoid, LocalPlayer.Character) end

Connections.CharAdded = LocalPlayer.CharacterAdded:Connect(function(char)
    JumpCount = 0
    task.wait(0.2)
    pcall(disableClientAC)
    bindHumanoid(char)
end)

Connections.PromptShown = ProximityPromptService.PromptShown:Connect(function(prompt)
    if State.Unloaded or not State.FastSteal then return end
    pcall(function()
        if prompt.HoldDuration > 0.08 then
            prompt.HoldDuration = 0.08
        end
    end)
end)

Connections.PromptTriggered = ProximityPromptService.PromptTriggered:Connect(function(_, plr)
    if State.Unloaded or plr ~= LocalPlayer or not State.AutoBaseOnSteal or not SavedBasePos then return end
    task.wait(0.2)
    State.RunningToBase = true
    QuickBaseBtn.Text = "СТОП БЕГ"
    updateMoveLoop()
    updateNoclipLoop()
end)

Connections.Jump = UserInputService.JumpRequest:Connect(function()
    if State.Unloaded or not State.DoubleJump then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum and JumpCount < 2 then
        JumpCount = JumpCount + 1
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

