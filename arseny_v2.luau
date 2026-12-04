-- Arseny V3.2 | BAC-8516 Recon Scanner + Server-Limit Safe Speed & Legit Steal
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- 1. Мягкое отключение клиентских скриптов BAC без поломок
local foundAC = {}
local function scanAndDisableAC()
    table.clear(foundAC)
    local containers = {LocalPlayer:FindFirstChild("PlayerScripts"), game:GetService("ReplicatedFirst")}
    for _, root in ipairs(containers) do
        if root then
            for _, scr in ipairs(root:GetDescendants()) do
                if scr:IsA("LocalScript") then
                    local low = string.lower(scr.Name)
                    if string.find(low, "bac") or string.find(low, "anti") or string.find(low, "cheat") or string.find(low, "sec") or string.find(low, "detect") then
                        table.insert(foundAC, scr.Name)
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
end
pcall(scanAndDisableAC)

local State = {
    SpeedEnabled = false,
    BoostPercent = 0.16, -- +16% к текущей скорости (ниже порога серверного кика BAC)
    FastSteal = true,
    DoubleJump = true,
    Unloaded = false
}

local JumpCount = 0
local Connections = {}

-- 2. UI Arseny V3.2 + окно диагностики BAC
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local old = pgui:FindFirstChild("TouchControlPanel_Ext")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "TouchControlPanel_Ext"
sg.ResetOnSpawn = false
sg.Parent = pgui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 215, 0, 235)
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
title.Text = "Arseny V3.2 | BAC Safe"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 13
title.Parent = frame

local infoLbl = Instance.new("TextLabel")
infoLbl.Size = UDim2.new(0.92, 0, 0, 42)
infoLbl.Position = UDim2.new(0.04, 0, 0, 26)
infoLbl.BackgroundColor3 = Color3.fromRGB(35, 12, 22)
infoLbl.Text = "AC Scripts: " .. (#foundAC > 0 and table.concat(foundAC, ", ") or "hidden/server")
infoLbl.TextColor3 = Color3.fromRGB(255, 200, 90)
infoLbl.Font = Enum.Font.GothamBold
infoLbl.TextSize = 10
infoLbl.TextWrapped = true
infoLbl.Parent = frame
local ic = Instance.new("UICorner")
ic.CornerRadius = UDim.new(0, 5)
ic.Parent = infoLbl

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

-- 3. Адаптивный спидхак (% от твоего реального WalkSpeed, чтобы не пробить порог сервера)
local moveConn = nil
local function updateMoveLoop()
    if State.SpeedEnabled and not State.Unloaded and not moveConn then
        moveConn = RunService.Heartbeat:Connect(function(dt)
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not hum or not root or hum.Health <= 0 or hum.Sit or root.Anchored then return end

            if hum.MoveDirection.Magnitude > 0.1 then
                local baseSpd = math.max(16, hum.WalkSpeed)
                local extra = baseSpd * State.BoostPercent * dt
                root.CFrame = root.CFrame + (hum.MoveDirection * extra)
            end
        end)
    elseif (not State.SpeedEnabled or State.Unloaded) and moveConn then
        moveConn:Disconnect()
        moveConn = nil
    end
end

makeBtn(74, "Safe Speed: OFF", function(b)
    State.SpeedEnabled = not State.SpeedEnabled
    b.Text = State.SpeedEnabled and ("Safe Speed: +" .. math.floor(State.BoostPercent * 100) .. "%") or "Safe Speed: OFF"
    updateMoveLoop()
end)

makeBtn(102, "Boost %: +16%", function(b)
    local list = {0.12, 0.16, 0.22, 0.28}
    local idx = 1
    for i, v in ipairs(list) do
        if v == State.BoostPercent then idx = (i % #list) + 1 break end
    end
    State.BoostPercent = list[idx]
    b.Text = "Boost %: +" .. math.floor(State.BoostPercent * 100) .. "%"
end)

makeBtn(130, "Fast Steal: ON", function(b)
    State.FastSteal = not State.FastSteal
    b.Text = State.FastSteal and "Fast Steal: ON" or "Fast Steal: OFF"
end)

makeBtn(158, "Double Jump: ON", function(b)
    State.DoubleJump = not State.DoubleJump
    b.Text = State.DoubleJump and "Double Jump: ON" or "Double Jump: OFF"
end)

makeBtn(186, "Scan Remotes (Console)", function(b)
    local count = 0
    for _, r in ipairs(ReplicatedStorage:GetDescendants()) do
        if r:IsA("RemoteEvent") or r:IsA("RemoteFunction") then
            count = count + 1
            print("[BAC-RECON]", r.ClassName, r:GetFullName())
        end
    end
    infoLbl.Text = "Found " .. count .. " Remotes (check F9 / Delta Console)"
    b.Text = "Scanned (" .. count .. ")"
end)

makeBtn(214, "UNHOOK", function()
    State.Unloaded = true
    State.SpeedEnabled = false
    updateMoveLoop()
    for _, c in pairs(Connections) do if c then c:Disconnect() end end
    sg:Destroy()
end)

-- 4. События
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
    pcall(scanAndDisableAC)
    bindHumanoid(char)
end)

Connections.PromptShown = ProximityPromptService.PromptShown:Connect(function(prompt)
    if State.Unloaded or not State.FastSteal then return end
    pcall(function()
        if prompt.HoldDuration > 0.12 then
            prompt.HoldDuration = 0.12
        end
    end)
end)

Connections.Jump = UserInputService.JumpRequest:Connect(function()
    if State.Unloaded or not State.DoubleJump then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum and JumpCount < 2 then
        JumpCount = JumpCount + 1
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

