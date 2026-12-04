-- Arseny V2 | Украсть яйцо (Collect Rare Pets) - Mobile Delta Executor
-- Features: Bypass SpeedHack (outruns 900T/9Qa requirements), Instant Steal (0s HoldDuration), Auto Steal Aura,
-- Save Base + Instant TP to Base + Auto Return on Steal, Noclip, Anti-Ragdoll, Auto 2X/Rewards, Auto Collect Cash, Rare Egg ESP, Unhook

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    -- STEAL
    InstantSteal = true,
    AutoStealAura = false,
    StealRadius = 24,
    AutoReturnBase = false,
    NoSlowdown = true,

    -- SPEED & MOVE
    SpeedHack = true,
    SpeedValue = 110, -- Обгоняет требования 900T / 9Qa через CFrame-сдвиг
    Noclip = false,
    InfJump = true,
    AntiRagdoll = true,

    -- FARM & 2X
    Auto2X = true,
    AutoCollectCash = true,
    AutoBuySpeed = false,

    -- VISUALS
    EggESP = true,
    PlayerESP = false
}

local Connections = {}
local EspCache = {}
local SavedBaseCFrame = nil
local IsUnloaded = false

-- 1. Очистка предыдущих копий Arseny V2
local GUI_NAME = "Arseny_V2"
local guiParent = (gethui and gethui()) or CoreGui
for _, child in ipairs(guiParent:GetChildren()) do
    if child.Name == GUI_NAME or string.find(child.Name, "Arseny") then
        child:Destroy()
    end
end

-- 2. Автопоиск базы игрока по нику/DisplayName при запуске
local function autoDetectBase()
    local myName = string.lower(LocalPlayer.Name)
    local myDisplay = string.lower(LocalPlayer.DisplayName)
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            local n = string.lower(obj.Name)
            if string.find(n, myName, 1, true) or string.find(n, myDisplay, 1, true) then
                local cf = obj:IsA("Model") and obj:GetPivot() or obj.CFrame
                if cf then
                    SavedBaseCFrame = cf + Vector3.new(0, 4, 0)
                    return true
                end
            end
        end
    end
    return false
end
pcall(autoDetectBase)

-- 3. Главное меню Arseny V2 (Touch-Safe)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local function makeMobileDraggable(dragHandle, targetFrame)
    local dragging = false
    local dragInput, dragStart, startPos

    local c1 = dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    local c2 = dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)

    local c3 = UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)

    table.insert(Connections, c1)
    table.insert(Connections, c2)
    table.insert(Connections, c3)
end

-- Плавающая круглая кнопка сворачивания (V2)
local MiniIcon = Instance.new("TextButton")
MiniIcon.Name = "MiniIcon"
MiniIcon.Size = UDim2.new(0, 46, 0, 46)
MiniIcon.Position = UDim2.new(0.03, 0, 0.18, 0)
MiniIcon.BackgroundColor3 = Color3.fromRGB(32, 10, 18)
MiniIcon.Text = "V2"
MiniIcon.TextColor3 = Color3.fromRGB(240, 35, 75)
MiniIcon.Font = Enum.Font.GothamBlack
MiniIcon.TextSize = 15
MiniIcon.Visible = false
MiniIcon.AutoButtonColor = false
MiniIcon.Parent = ScreenGui

local MiniCorner = Instance.new("UICorner")
MiniCorner.CornerRadius = UDim.new(1, 0)
MiniCorner.Parent = MiniIcon

local MiniStroke = Instance.new("UIStroke")
MiniStroke.Color = Color3.fromRGB(240, 35, 75)
MiniStroke.Thickness = 2
MiniStroke.Parent = MiniIcon

makeMobileDraggable(MiniIcon, MiniIcon)

-- Плавающая быстрая кнопка TP НА БАЗУ
local QuickTPBtn = Instance.new("TextButton")
QuickTPBtn.Name = "QuickTPBtn"
QuickTPBtn.Size = UDim2.new(0, 105, 0, 34)
QuickTPBtn.Position = UDim2.new(0.82, 0, 0.25, 0)
QuickTPBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
QuickTPBtn.Text = "TP НА БАЗУ"
QuickTPBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
QuickTPBtn.Font = Enum.Font.GothamBlack
QuickTPBtn.TextSize = 11
QuickTPBtn.Parent = ScreenGui

local qCorner = Instance.new("UICorner")
qCorner.CornerRadius = UDim.new(0, 8)
qCorner.Parent = QuickTPBtn
local qStroke = Instance.new("UIStroke")
qStroke.Color = Color3.fromRGB(255, 255, 255)
qStroke.Thickness = 1.2
qStroke.Parent = QuickTPBtn
makeMobileDraggable(QuickTPBtn, QuickTPBtn)

local function teleportToBase()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    if not SavedBaseCFrame then
        autoDetectBase()
    end

    if SavedBaseCFrame then
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = SavedBaseCFrame
    end
end

QuickTPBtn.MouseButton1Click:Connect(teleportToBase)

-- Основное окно меню
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 410, 0, 245)
MainFrame.Position = UDim2.new(0.5, -205, 0.10, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 8, 14)
MainFrame.BorderSizePixel = 0
MainFrame.Active = false
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainGradient = Instance.new("UIGradient")
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(45, 10, 24)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(18, 6, 12)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 14, 32))
})
MainGradient.Rotation = 35
MainGradient.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(145, 22, 50)
MainStroke.Thickness = 1.3
MainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 30)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = MainFrame
makeMobileDraggable(Header, MainFrame)

local BrandLabel = Instance.new("TextLabel")
BrandLabel.Size = UDim2.new(0, 230, 1, 0)
BrandLabel.Position = UDim2.new(0, 12, 0, 0)
BrandLabel.BackgroundTransparency = 1
BrandLabel.Text = "Arseny V2"
BrandLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
BrandLabel.Font = Enum.Font.GothamBlack
BrandLabel.TextSize = 15
BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
BrandLabel.Active = false
BrandLabel.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 22)
MinBtn.Position = UDim2.new(1, -34, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.Parent = Header

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 6)
MinCorner.Parent = MinBtn

MinBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    MiniIcon.Visible = true
end)

MiniIcon.MouseButton1Click:Connect(function()
    MiniIcon.Visible = false
    MainFrame.Visible = true
end)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 92, 1, -36)
Sidebar.Position = UDim2.new(0, 8, 0, 32)
Sidebar.BackgroundTransparency = 1
Sidebar.Active = false
Sidebar.Parent = MainFrame

local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 5)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -110, 1, -38)
ContentArea.Position = UDim2.new(0, 106, 0, 32)
ContentArea.BackgroundTransparency = 1
ContentArea.Active = false
ContentArea.Parent = MainFrame

local Pages = {}
local SideButtons = {}

local function selectTab(tabName)
    for name, page in pairs(Pages) do
        page.Visible = (name == tabName)
    end
    for name, btn in pairs(SideButtons) do
        if name == tabName then
            btn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
            btn.BackgroundTransparency = 0
        else
            btn.BackgroundTransparency = 1
        end
    end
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
    page.Active = false
    page.Parent = ContentArea

    Pages[name] = page
    SideButtons[name] = btn

    btn.MouseButton1Click:Connect(function()
        selectTab(name)
    end)

    return page
end

local function addCheckbox(parent, col, row, text, initialVal, callback)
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
    box.Active = false
    box.Parent = holder

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 4)
    bc.Parent = box

    local check = Instance.new("TextLabel")
    check.Size = UDim2.new(1, 0, 1, 0)
    check.BackgroundTransparency = 1
    check.Text = initialVal and "✓" or ""
    check.TextColor3 = Color3.fromRGB(245, 30, 75)
    check.Font = Enum.Font.GothamBlack
    check.TextSize = 14
    check.Active = false
    check.Parent = box

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -22, 1, 0)
    lbl.Position = UDim2.new(0, 22, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(240, 240, 245)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Active = false
    lbl.Parent = holder

    local state = initialVal
    holder.MouseButton1Click:Connect(function()
        state = not state
        check.Text = state and "✓" or ""
        callback(state)
    end)
    return holder
end

local function addActionButton(parent, col, row, text, callback)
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

    btn.MouseButton1Click:Connect(function()
        callback(btn)
    end)
    return btn
end

-- Вкладка 1: STEAL (Кража яиц)
local StealPage = createTab("STEAL", 1)
addCheckbox(StealPage, 1, 1, "Instant Steal (0s)", Config.InstantSteal, function(v) Config.InstantSteal = v end)
addCheckbox(StealPage, 1, 2, "Auto Steal Aura", Config.AutoStealAura, function(v) Config.AutoStealAura = v end)
addCheckbox(StealPage, 1, 3, "Auto TP on Steal", Config.AutoReturnBase, function(v) Config.AutoReturnBase = v end)
addCheckbox(StealPage, 1, 4, "No Carry Slow", Config.NoSlowdown, function(v) Config.NoSlowdown = v end)

addActionButton(StealPage, 2, 1, "Save My Base", function(btn)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        SavedBaseCFrame = root.CFrame + Vector3.new(0, 2, 0)
        btn.Text = "Base Saved!"
        task.delay(1.2, function()
            if btn then btn.Text = "Save My Base" end
        end)
    end
end)

addActionButton(StealPage, 2, 2, "TP To Base Now", function()
    teleportToBase()
end)

addActionButton(StealPage, 2, 3, "Aura Dist: " .. Config.StealRadius, function(btn)
    local r = {16, 24, 35, 50}
    local nextIdx = 1
    for i, val in ipairs(r) do
        if val == Config.StealRadius then
            nextIdx = (i % #r) + 1
            break
        end
    end
    Config.StealRadius = r[nextIdx]
    btn.Text = "Aura Dist: " .. Config.StealRadius
end)

-- Вкладка 2: SPEED (Спидхак против 900T / 9Qa требований)
local MovePage = createTab("SPEED", 2)
addCheckbox(MovePage, 1, 1, "Bypass SpeedHack", Config.SpeedHack, function(v) Config.SpeedHack = v end)
addCheckbox(MovePage, 1, 2, "Noclip (Стены)", Config.Noclip, function(v) Config.Noclip = v end)
addCheckbox(MovePage, 1, 3, "Infinite Jump", Config.InfJump, function(v) Config.InfJump = v end)
addCheckbox(MovePage, 1, 4, "Anti-Ragdoll", Config.AntiRagdoll, function(v) Config.AntiRagdoll = v end)

addActionButton(MovePage, 2, 1, "Speed: " .. Config.SpeedValue, function(btn)
    local speeds = {55, 90, 110, 160, 240, 350}
    local nextIdx = 1
    for i, s in ipairs(speeds) do
        if s == Config.SpeedValue then
            nextIdx = (i % #speeds) + 1
            break
        end
    end
    Config.SpeedValue = speeds[nextIdx]
    btn.Text = "Speed: " .. Config.SpeedValue
end)

-- Вкладка 3: FARM & 2X
local FarmPage = createTab("FARM & 2X", 3)
addCheckbox(FarmPage, 1, 1, "Auto 2X / Boosts", Config.Auto2X, function(v) Config.Auto2X = v end)
addCheckbox(FarmPage, 1, 2, "Auto Collect Cash", Config.AutoCollectCash, function(v) Config.AutoCollectCash = v end)
addCheckbox(FarmPage, 1, 3, "Auto Buy Speed", Config.AutoBuySpeed, function(v) Config.AutoBuySpeed = v end)

addActionButton(FarmPage, 2, 1, "Claim All 2X Now", function(btn)
    btn.Text = "Claiming..."
    for _, gui in ipairs(LocalPlayer.PlayerGui:GetDescendants()) do
        if gui:IsA("TextButton") or gui:IsA("ImageButton") then
            local low = string.lower(gui.Name)
            local txt = gui:IsA("TextButton") and string.lower(gui.Text) or ""
            if string.find(low, "2x") or string.find(low, "claim") or string.find(low, "boost")
                or string.find(txt, "2x") or string.find(txt, "claim") or string.find(txt, "free") then
                pcall(function()
                    if firesignal then
                        firesignal(gui.MouseButton1Click)
                        firesignal(gui.Activated)
                    end
                end)
            end
        end
    end
    for _, rem in ipairs(ReplicatedStorage:GetDescendants()) do
        if rem:IsA("RemoteEvent") then
            local low = string.lower(rem.Name)
            if string.find(low, "2x") or string.find(low, "boost") or string.find(low, "reward") or string.find(low, "claim") then
                pcall(function() rem:FireServer() end)
            end
        end
    end
    task.delay(0.8, function()
        if btn then btn.Text = "Claim All 2X Now" end
    end)
end)

-- Вкладка 4: VISUALS & UNHOOK
local VisPage = createTab("VISUALS", 4)
addCheckbox(VisPage, 1, 1, "Rare Egg ESP", Config.EggESP, function(v) Config.EggESP = v end)
addCheckbox(VisPage, 1, 2, "Players ESP", Config.PlayerESP, function(v) Config.PlayerESP = v end)

local UnhookBtn = Instance.new("TextButton")
UnhookBtn.Size = UDim2.new(0.98, 0, 0, 30)
UnhookBtn.Position = UDim2.new(0, 0, 0, 95)
UnhookBtn.BackgroundColor3 = Color3.fromRGB(210, 25, 55)
UnhookBtn.Text = "UNHOOK (Выгрузить Arseny V2)"
UnhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
UnhookBtn.Font = Enum.Font.GothamBlack
UnhookBtn.TextSize = 12
UnhookBtn.Parent = VisPage
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 6)
uc.Parent = UnhookBtn

selectTab("STEAL")

-- 4. Мгновенная кража (0 сек) и автовозврат на базу
Connections.PromptShown = ProximityPromptService.PromptShown:Connect(function(prompt)
    if IsUnloaded then return end
    if Config.InstantSteal then
        pcall(function()
            prompt.HoldDuration = 0
        end)
    end
end)

Connections.PromptTriggered = ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
    if IsUnloaded or plr ~= LocalPlayer then return end
    local act = string.lower((prompt.ActionText or "") .. " " .. (prompt.ObjectText or "") .. " " .. prompt.Name)
    if string.find(act, "steal") or string.find(act, "egg") or string.find(act, "grab") or string.find(act, "take") or string.find(act, "украсть") then
        if Config.AutoReturnBase then
            task.wait(0.12)
            teleportToBase()
        end
    end
end)

-- 5. Infinite Jump
Connections.JumpReq = UserInputService.JumpRequest:Connect(function()
    if IsUnloaded or not Config.InfJump then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- 6. Anti-AFK
Connections.AntiAfk = LocalPlayer.Idled:Connect(function()
    if IsUnloaded then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

-- 7. Фоновый цикл: Auto Steal Aura, Auto Collect Cash, Auto 2X
task.spawn(function()
    while not IsUnloaded do
        task.wait(0.25)
        if IsUnloaded then break end

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")

        if root and (Config.InstantSteal or Config.AutoStealAura) then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    if Config.InstantSteal and obj.HoldDuration > 0 then
                        pcall(function() obj.HoldDuration = 0 end)
                    end
                    if Config.AutoStealAura then
                        local pPart = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent or obj.Parent:FindFirstChildWhichIsA("BasePart"))
                        if pPart and (pPart.Position - root.Position).Magnitude <= Config.StealRadius then
                            local textAll = string.lower((obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. obj.Name)
                            if string.find(textAll, "steal") or string.find(textAll, "egg") or string.find(textAll, "take") or string.find(textAll, "grab") or string.find(textAll, "украсть") then
                                pcall(function()
                                    if fireproximityprompt then
                                        fireproximityprompt(obj)
                                    end
                                end)
                            end
                        end
                    end
                end
            end
        end

        if root and Config.AutoCollectCash and firetouchinterest then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("TouchTransmitter") and obj.Parent and obj.Parent:IsA("BasePart") then
                    local p = obj.Parent
                    local low = string.lower(p.Name .. " " .. (p.Parent and p.Parent.Name or ""))
                    if string.find(low, "collect") or string.find(low, "cash") or string.find(low, "money") or string.find(low, "coin") or string.find(low, "pad") then
                        pcall(function()
                            firetouchinterest(root, p, 0)
                            firetouchinterest(root, p, 1)
                        end)
                    end
                end
            end
        end

        if Config.Auto2X or Config.AutoBuySpeed then
            for _, rem in ipairs(ReplicatedStorage:GetDescendants()) do
                if rem:IsA("RemoteEvent") then
                    local low = string.lower(rem.Name)
                    if Config.Auto2X and (string.find(low, "2x") or string.find(low, "double") or string.find(low, "boost")) then
                        pcall(function() rem:FireServer() end)
                    end
                    if Config.AutoBuySpeed and (string.find(low, "speed") or string.find(low, "upgrade")) then
                        pcall(function() rem:FireServer("Speed") end)
                    end
                end
            end
        end
    end
end)

-- 8. ESP на редкие яйца и игроков
local function clearAllESP()
    for _, entry in pairs(EspCache) do
        if entry.hl then entry.hl:Destroy() end
        if entry.bb then entry.bb:Destroy() end
    end
    table.clear(EspCache)
end

task.spawn(function()
    while not IsUnloaded do
        task.wait(0.6)
        if IsUnloaded then break end

        for inst, entry in pairs(EspCache) do
            if not inst or not inst.Parent then
                if entry.hl then entry.hl:Destroy() end
                if entry.bb then entry.bb:Destroy() end
                EspCache[inst] = nil
            end
        end

        if Config.EggESP then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if (obj:IsA("Model") or obj:IsA("BasePart")) and not EspCache[obj] then
                    local low = string.lower(obj.Name)
                    if string.find(low, "egg") or string.find(low, "trex") or string.find(low, "secret") or string.find(low, "mythic") or string.find(low, "god") then
                        if not obj:FindFirstAncestorOfClass("Player") and not Players:GetPlayerFromCharacter(obj) then
                            local targetPart = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                            if targetPart then
                                local hl = Instance.new("Highlight")
                                hl.Name = "AP_EggESP"
                                hl.Adornee = obj
                                hl.FillColor = Color3.fromRGB(255, 195, 30)
                                hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                                hl.FillTransparency = 0.45
                                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                hl.Parent = CoreGui

                                local bb = Instance.new("BillboardGui")
                                bb.Name = "AP_EggTag"
                                bb.Size = UDim2.new(0, 150, 0, 28)
                                bb.StudsOffset = Vector3.new(0, 3, 0)
                                bb.AlwaysOnTop = true
                                bb.Adornee = targetPart
                                bb.Parent = CoreGui

                                local lbl = Instance.new("TextLabel")
                                lbl.Size = UDim2.new(1, 0, 1, 0)
                                lbl.BackgroundTransparency = 1
                                lbl.Text = obj.Name
                                lbl.TextColor3 = Color3.fromRGB(255, 220, 60)
                                lbl.TextStrokeTransparency = 0.2
                                lbl.Font = Enum.Font.GothamBlack
                                lbl.TextSize = 11
                                lbl.Parent = bb

                                EspCache[obj] = {hl = hl, bb = bb}
                            end
                        end
                    end
                end
            end
        else
            for inst, entry in pairs(EspCache) do
                if not Players:GetPlayerFromCharacter(inst) then
                    if entry.hl then entry.hl:Destroy() end
                    if entry.bb then entry.bb:Destroy() end
                    EspCache[inst] = nil
                end
            end
        end

        if Config.PlayerESP then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character and not EspCache[plr.Character] then
                    local hl = Instance.new("Highlight")
                    hl.Name = "AP_PlrESP"
                    hl.Adornee = plr.Character
                    hl.FillColor = Color3.fromRGB(240, 35, 75)
                    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                    hl.FillTransparency = 0.55
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = CoreGui
                    EspCache[plr.Character] = {hl = hl}
                end
            end
        end
    end
end)

-- 9. Физика: Bypass SpeedHack, No Carry Slowdown, Anti-Ragdoll, Noclip
Connections.Physics = RunService.Heartbeat:Connect(function(dt)
    if IsUnloaded then return end

    local char = LocalPlayer.Character
    if not char then return end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end

    if Config.NoSlowdown and hum.WalkSpeed < 16 then
        hum.WalkSpeed = 16
    end

    if Config.AntiRagdoll then
        if hum.PlatformStand then hum.PlatformStand = false end
        if hum:GetState() == Enum.HumanoidStateType.Ragdoll or hum:GetState() == Enum.HumanoidStateType.FallingDown then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end

    if Config.SpeedHack and hum.MoveDirection.Magnitude > 0 then
        local extra = math.max(0, Config.SpeedValue - 16)
        root.CFrame = root.CFrame + (hum.MoveDirection * extra * dt)
    end
end)

Connections.NoclipLoop = RunService.Stepped:Connect(function()
    if IsUnloaded or not Config.Noclip then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            part.CanCollide = false
        end
    end
end)

-- 10. Полный Unhook
local function fullUnhook()
    if IsUnloaded then return end
    IsUnloaded = true

    for _, conn in pairs(Connections) do
        if conn then conn:Disconnect() end
    end
    table.clear(Connections)

    clearAllESP()

    if ScreenGui then
        ScreenGui:Destroy()
        ScreenGui = nil
    end
end

UnhookBtn.MouseButton1Click:Connect(fullUnhook)

