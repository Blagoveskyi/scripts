-- Arseny DEGRADE v1 | Ухудшение [боевое обновление] (Knights Interactive) - Mobile Delta Executor
-- Features: Mobile Smooth Aimbot + WallCheck + FOV Circle, No Recoil, Safe Hitbox Expander,
-- Pure Drawing ESP (Players + HP + Dist, Loot/Crates/Bags, Sulfur/Metal/Stone Ores), Fast Loot, Fullbright, Safe Sprint, Unhook

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "function")

local Config = {
    -- COMBAT
    Aimbot = false,
    WallCheck = true,
    ShowFOV = true,
    FOVRadius = 110,
    AimSmooth = 0.25, -- 0.15 (мягко) .. 0.45 (быстро)
    NoRecoil = true,
    HitboxExpand = false,
    HitboxSize = 4.0,

    -- ESP
    PlayerESP = true,
    LootESP = true,
    OreESP = false,
    MaxESPDist = 650,

    -- WORLD & MOVE
    FastLoot = true,
    Fullbright = true,
    SafeSprint = false,
    SprintBoost = 0.20,
    DoubleJump = true
}

local Connections = {}
local DrawCache = {}
local WorldItems = {}
local JumpCount = 0
local IsUnloaded = false

-- 1. Безопасный родитель UI (PlayerGui, без CoreGui)
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local GUI_NAME = "TouchControlPanel_Degrade"
local old = pgui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = GUI_NAME
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = pgui

local function makeDraggable(handle, target)
    local dragging, dragInput, dragStart, startPos
    local c1 = handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    local c2 = handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)
    local c3 = UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    table.insert(Connections, c1)
    table.insert(Connections, c2)
    table.insert(Connections, c3)
end

-- 2. Круг FOV для аимбота (Drawing)
local FOVCircle = nil
if hasDrawing then
    FOVCircle = Drawing.new("Circle")
    FOVCircle.Thickness = 1.4
    FOVCircle.NumSides = 48
    FOVCircle.Radius = Config.FOVRadius
    FOVCircle.Filled = false
    FOVCircle.Color = Color3.fromRGB(240, 35, 75)
    FOVCircle.Transparency = 0.75
    FOVCircle.Visible = Config.ShowFOV and Config.Aimbot
end

-- 3. Меню Arseny DEGRADE v1
local MiniIcon = Instance.new("TextButton")
MiniIcon.Size = UDim2.new(0, 46, 0, 46)
MiniIcon.Position = UDim2.new(0.02, 0, 0.20, 0)
MiniIcon.BackgroundColor3 = Color3.fromRGB(24, 10, 15)
MiniIcon.Text = "DEG"
MiniIcon.TextColor3 = Color3.fromRGB(240, 35, 75)
MiniIcon.Font = Enum.Font.GothamBlack
MiniIcon.TextSize = 13
MiniIcon.Visible = false
MiniIcon.Parent = sg
local mc = Instance.new("UICorner")
mc.CornerRadius = UDim.new(1, 0)
mc.Parent = MiniIcon
local ms = Instance.new("UIStroke")
ms.Color = Color3.fromRGB(240, 35, 75)
ms.Thickness = 2
ms.Parent = MiniIcon
makeDraggable(MiniIcon, MiniIcon)

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 405, 0, 240)
MainFrame.Position = UDim2.new(0.5, -202, 0.12, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 8, 13)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = sg
local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = MainFrame
local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(185, 25, 60)
mainStroke.Thickness = 1.4
mainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 28)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = MainFrame
makeDraggable(Header, MainFrame)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 240, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Arseny | DEGRADE v1"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 20)
MinBtn.Position = UDim2.new(1, -34, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.Parent = Header
local minC = Instance.new("UICorner")
minC.CornerRadius = UDim.new(0, 5)
minC.Parent = MinBtn

MinBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    MiniIcon.Visible = true
end)
MiniIcon.MouseButton1Click:Connect(function()
    MiniIcon.Visible = false
    MainFrame.Visible = true
end)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 88, 1, -34)
Sidebar.Position = UDim2.new(0, 8, 0, 30)
Sidebar.BackgroundTransparency = 1
Sidebar.Parent = MainFrame
local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 5)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -104, 1, -36)
ContentArea.Position = UDim2.new(0, 100, 0, 30)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local Pages = {}
local SideButtons = {}

local function selectTab(name)
    for k, p in pairs(Pages) do p.Visible = (k == name) end
    for k, b in pairs(SideButtons) do b.BackgroundTransparency = (k == name) and 0 or 1 end
end

local function createTab(name, order)
    local btn = Instance.new("TextButton")
    btn.LayoutOrder = order
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
    btn.BackgroundTransparency = 1
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = Sidebar
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn

    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = ContentArea

    Pages[name] = page
    SideButtons[name] = btn
    btn.MouseButton1Click:Connect(function() selectTab(name) end)
    return page
end

local function addToggle(parent, col, row, text, init, cb)
    local holder = Instance.new("TextButton")
    holder.Size = UDim2.new(0.49, 0, 0, 24)
    holder.Position = UDim2.new(col == 1 and 0 or 0.50, 0, 0, (row - 1) * 27)
    holder.BackgroundTransparency = 1
    holder.Text = ""
    holder.Parent = parent

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 16, 0, 16)
    box.Position = UDim2.new(0, 0, 0.5, -8)
    box.BackgroundColor3 = Color3.fromRGB(45, 15, 25)
    box.BorderSizePixel = 0
    box.Parent = holder
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 4)
    bc.Parent = box

    local check = Instance.new("TextLabel")
    check.Size = UDim2.new(1, 0, 1, 0)
    check.BackgroundTransparency = 1
    check.Text = init and "✓" or ""
    check.TextColor3 = Color3.fromRGB(245, 30, 75)
    check.Font = Enum.Font.GothamBlack
    check.TextSize = 14
    check.Parent = box

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -22, 1, 0)
    lbl.Position = UDim2.new(0, 22, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(240, 240, 245)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = holder

    local st = init
    holder.MouseButton1Click:Connect(function()
        st = not st
        check.Text = st and "✓" or ""
        cb(st)
    end)
end

local function addBtn(parent, col, row, text, cb)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.48, 0, 0, 25)
    btn.Position = UDim2.new(col == 1 and 0 or 0.51, 0, 0, (row - 1) * 27)
    btn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = parent
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn
    btn.MouseButton1Click:Connect(function() cb(btn) end)
    return btn
end

-- Вкладки
-- 1. COMBAT
local CombatPage = createTab("COMBAT", 1)
addToggle(CombatPage, 1, 1, "Mobile Aimbot", Config.Aimbot, function(v)
    Config.Aimbot = v
    if FOVCircle then FOVCircle.Visible = v and Config.ShowFOV end
end)
addToggle(CombatPage, 1, 2, "WallCheck (Стены)", Config.WallCheck, function(v) Config.WallCheck = v end)
addToggle(CombatPage, 1, 3, "Show FOV Circle", Config.ShowFOV, function(v)
    Config.ShowFOV = v
    if FOVCircle then FOVCircle.Visible = v and Config.Aimbot end
end)
addToggle(CombatPage, 1, 4, "No Recoil (Отдача)", Config.NoRecoil, function(v) Config.NoRecoil = v end)
addToggle(CombatPage, 1, 5, "Head Hitbox", Config.HitboxExpand, function(v) Config.HitboxExpand = v end)

addBtn(CombatPage, 2, 1, "FOV: " .. Config.FOVRadius, function(b)
    local f = {70, 110, 155, 210}
    local idx = 1
    for i, v in ipairs(f) do if v == Config.FOVRadius then idx = (i % #f) + 1 break end end
    Config.FOVRadius = f[idx]
    if FOVCircle then FOVCircle.Radius = Config.FOVRadius end
    b.Text = "FOV: " .. Config.FOVRadius
end)

addBtn(CombatPage, 2, 2, "Smooth: " .. Config.AimSmooth, function(b)
    local s = {0.15, 0.25, 0.40, 0.65}
    local idx = 1
    for i, v in ipairs(s) do if v == Config.AimSmooth then idx = (i % #s) + 1 break end end
    Config.AimSmooth = s[idx]
    b.Text = "Smooth: " .. Config.AimSmooth
end)

addBtn(CombatPage, 2, 3, "Hitbox: " .. Config.HitboxSize, function(b)
    local h = {2.5, 4.0, 5.5}
    local idx = 1
    for i, v in ipairs(h) do if v == Config.HitboxSize then idx = (i % #h) + 1 break end end
    Config.HitboxSize = h[idx]
    b.Text = "Hitbox: " .. Config.HitboxSize
end)

-- 2. ESP
local EspPage = createTab("ESP", 2)
addToggle(EspPage, 1, 1, "Players ESP + HP", Config.PlayerESP, function(v) Config.PlayerESP = v end)
addToggle(EspPage, 1, 2, "Loot / Crates / Bags", Config.LootESP, function(v) Config.LootESP = v end)
addToggle(EspPage, 1, 3, "Ores (Sulfur/Iron)", Config.OreESP, function(v) Config.OreESP = v end)

addBtn(EspPage, 2, 1, "Dist: " .. Config.MaxESPDist .. "m", function(b)
    local d = {350, 650, 1000, 1500}
    local idx = 1
    for i, v in ipairs(d) do if v == Config.MaxESPDist then idx = (i % #d) + 1 break end end
    Config.MaxESPDist = d[idx]
    b.Text = "Dist: " .. Config.MaxESPDist .. "m"
end)

-- 3. WORLD & MOVE
local WorldPage = createTab("WORLD", 3)
addToggle(WorldPage, 1, 1, "Fast Loot (0.05s)", Config.FastLoot, function(v) Config.FastLoot = v end)
addToggle(WorldPage, 1, 2, "Fullbright + NoFog", Config.Fullbright, function(v) Config.Fullbright = v end)
addToggle(WorldPage, 1, 3, "Safe Sprint (+20%)", Config.SafeSprint, function(v) Config.SafeSprint = v end)
addToggle(WorldPage, 1, 4, "Double Jump", Config.DoubleJump, function(v) Config.DoubleJump = v end)

local UnhookBtn = addBtn(WorldPage, 2, 4, "UNHOOK (Выгрузить)", function()
    IsUnloaded = true
    for _, c in pairs(Connections) do if c then c:Disconnect() end end
    table.clear(Connections)
    if FOVCircle then pcall(function() FOVCircle:Remove() end) end
    for _, entry in pairs(DrawCache) do
        if entry.box then pcall(function() entry.box:Remove() end) end
        if entry.txt then pcall(function() entry.txt:Remove() end) end
    end
    table.clear(DrawCache)
    -- Возврат стандартных хитбоксов
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local head = plr.Character:FindFirstChild("Head")
            if head and head:IsA("BasePart") then
                head.Size = Vector3.new(2, 1, 1)
                head.Transparency = 0
            end
        end
    end
    sg:Destroy()
end)

selectTab("COMBAT")

-- 4. Fast Loot (открытие ящиков/дверей/лута без долгого зажатия)
Connections.Prompt = ProximityPromptService.PromptShown:Connect(function(prompt)
    if IsUnloaded or not Config.FastLoot then return end
    pcall(function()
        if prompt.HoldDuration > 0.05 then
            prompt.HoldDuration = 0.05
        end
    end)
end)

-- 5. Safe Double Jump + Anti-AFK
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
    bindHumanoid(char)
end)

Connections.Jump = UserInputService.JumpRequest:Connect(function()
    if IsUnloaded or not Config.DoubleJump then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum and JumpCount < 2 then
        JumpCount = JumpCount + 1
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

Connections.AntiAfk = LocalPlayer.Idled:Connect(function()
    if IsUnloaded then return end
    pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end)
end)

-- 6. Вспомогательная проверка видимости для Aimbot (WallCheck)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function isTargetVisible(targetPart, targetChar)
    if not Config.WallCheck then return true end
    local myChar = LocalPlayer.Character
    if not myChar then return false end
    rayParams.FilterDescendantsInstances = {myChar, targetChar, Camera}
    local origin = Camera.CFrame.Position
    local dir = targetPart.Position - origin
    local result = Workspace:Raycast(origin, dir, rayParams)
    return result == nil
end

local function getClosestTargetInFOV()
    local bestPart = nil
    local bestDist = Config.FOVRadius
    local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            local head = plr.Character:FindFirstChild("Head")
            if hum and head and hum.Health > 0 then
                local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
                if onScreen and screenPos.Z > 0 then
                    local mag = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if mag < bestDist and isTargetVisible(head, plr.Character) then
                        bestDist = mag
                        bestPart = head
                    end
                end
            end
        end
    end
    return bestPart
end

-- 7. Фоновый сканер лута и руд (раз в 1.5 сек, без нагрузки на FPS)
task.spawn(function()
    while not IsUnloaded do
        task.wait(1.5)
        if IsUnloaded then break end

        -- No Recoil: обнуляем атрибуты/числа отдачи в экипированном оружии
        if Config.NoRecoil and LocalPlayer.Character then
            local tool = LocalPlayer.Character:FindFirstChildWhichIsA("Tool")
            if tool then
                for k, _ in pairs(tool:GetAttributes()) do
                    local low = string.lower(k)
                    if string.find(low, "recoil") or string.find(low, "kick") or string.find(low, "spread") or string.find(low, "sway") then
                        pcall(function() tool:SetAttribute(k, 0) end)
                    end
                end
                for _, v in ipairs(tool:GetDescendants()) do
                    if v:IsA("NumberValue") or v:IsA("IntValue") then
                        local low = string.lower(v.Name)
                        if string.find(low, "recoil") or string.find(low, "spread") or string.find(low, "kick") then
                            pcall(function() v.Value = 0 end)
                        end
                    end
                end
            end
        end

        -- Hitbox Expander
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local head = plr.Character:FindFirstChild("Head")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if head and head:IsA("BasePart") and hum and hum.Health > 0 then
                    if Config.HitboxExpand then
                        pcall(function()
                            head.Size = Vector3.new(Config.HitboxSize, Config.HitboxSize, Config.HitboxSize)
                            head.Transparency = 0.6
                            head.CanCollide = false
                        end)
                    else
                        pcall(function()
                            head.Size = Vector3.new(2, 1, 1)
                            head.Transparency = 0
                        end)
                    end
                end
            end
        end

        -- Обновление списка лута и руды
        table.clear(WorldItems)
        if Config.LootESP or Config.OreESP then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("Model") or obj:IsA("BasePart") then
                    if not obj:FindFirstAncestorOfClass("Player") and not Players:GetPlayerFromCharacter(obj) then
                        local low = string.lower(obj.Name)
                        local category = nil
                        if Config.LootESP and (string.find(low, "crate") or string.find(low, "chest") or string.find(low, "loot") or string.find(low, "bag") or string.find(low, "drop") or string.find(low, "box")) then
                            category = "LOOT"
                        elseif Config.OreESP and (string.find(low, "sulfur") or string.find(low, "metal") or string.find(low, "iron") or string.find(low, "ore") or string.find(low, "stone")) then
                            category = "ORE"
                        end
                        if category then
                            local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                            if part then
                                WorldItems[obj] = {part = part, name = obj.Name, cat = category}
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- 8. Главный цикл рендера: Aimbot, Drawing ESP, Fullbright, Safe Sprint
local function getOrCreateDraw(key, color)
    if DrawCache[key] then return DrawCache[key] end
    if not hasDrawing then return nil end
    local box = Drawing.new("Square")
    box.Thickness = 1.3
    box.Filled = false
    box.Color = color
    box.Visible = false

    local txt = Drawing.new("Text")
    txt.Size = 13
    txt.Center = true
    txt.Outline = true
    txt.Color = color
    txt.Visible = false

    DrawCache[key] = {box = box, txt = txt}
    return DrawCache[key]
end

Connections.Render = RunService.RenderStepped:Connect(function(dt)
    if IsUnloaded then return end

    Camera = Workspace.CurrentCamera
    if not Camera then return end

    -- Fullbright & No Fog
    if Config.Fullbright then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
    end

    -- Safe Sprint (+20%)
    if Config.SafeSprint and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        local root = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hum and root and hum.Health > 0 and not hum.Sit and hum.MoveDirection.Magnitude > 0.1 then
            local extra = math.max(16, hum.WalkSpeed) * Config.SprintBoost * dt
            root.CFrame = root.CFrame + (hum.MoveDirection * extra)
        end
    end

    -- Обновление круга FOV и Mobile Aimbot
    if FOVCircle then
        FOVCircle.Position = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
        FOVCircle.Visible = Config.Aimbot and Config.ShowFOV
    end

    if Config.Aimbot then
        local targetHead = getClosestTargetInFOV()
        if targetHead then
            local curCF = Camera.CFrame
            local goalCF = CFrame.new(curCF.Position, targetHead.Position)
            Camera.CFrame = curCF:Lerp(goalCF, Config.AimSmooth)
        end
    end

    -- Отрисовка Drawing ESP
    if not hasDrawing then return end
    local activeKeys = {}
    local camPos = Camera.CFrame.Position

    -- Игроки
    if Config.PlayerESP then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 then
                    local dist = (root.Position - camPos).Magnitude
                    if dist <= Config.MaxESPDist then
                        local pos, onScreen = Camera:WorldToViewportPoint(root.Position)
                        local entry = getOrCreateDraw(plr, Color3.fromRGB(245, 45, 85))
                        if entry then
                            activeKeys[plr] = true
                            if onScreen and pos.Z > 0 then
                                local h = math.clamp(2200 / pos.Z, 18, 180)
                                local w = h * 0.6
                                entry.box.Size = Vector2.new(w, h)
                                entry.box.Position = Vector2.new(pos.X - w * 0.5, pos.Y - h * 0.5)
                                entry.box.Visible = true

                                entry.txt.Text = string.format("%s [%d HP | %dm]", plr.Name, math.floor(hum.Health), math.floor(dist))
                                entry.txt.Position = Vector2.new(pos.X, pos.Y - h * 0.5 - 15)
                                entry.txt.Visible = true
                            else
                                entry.box.Visible = false
                                entry.txt.Visible = false
                            end
                        end
                    end
                end
            end
        end
    end

    -- Лут и Руда
    for obj, info in pairs(WorldItems) do
        if obj and obj.Parent and info.part and info.part.Parent then
            local show = (info.cat == "LOOT" and Config.LootESP) or (info.cat == "ORE" and Config.OreESP)
            if show then
                local dist = (info.part.Position - camPos).Magnitude
                if dist <= Config.MaxESPDist then
                    local pos, onScreen = Camera:WorldToViewportPoint(info.part.Position)
                    local col = (info.cat == "LOOT") and Color3.fromRGB(255, 210, 50) or Color3.fromRGB(90, 220, 255)
                    local entry = getOrCreateDraw(obj, col)
                    if entry then
                        activeKeys[obj] = true
                        if onScreen and pos.Z > 0 then
                            entry.box.Visible = false
                            entry.txt.Text = string.format("%s [%dm]", info.name, math.floor(dist))
                            entry.txt.Position = Vector2.new(pos.X, pos.Y)
                            entry.txt.Visible = true
                        else
                            entry.txt.Visible = false
                        end
                    end
                end
            end
        end
    end

    -- Скрываем неактивные рисунки
    for k, entry in pairs(DrawCache) do
        if not activeKeys[k] then
            entry.box.Visible = false
            entry.txt.Visible = false
            if typeof(k) == "Instance" and not k.Parent then
                pcall(function() entry.box:Remove() end)
                pcall(function() entry.txt:Remove() end)
                DrawCache[k] = nil
            end
        end
    end
end)

