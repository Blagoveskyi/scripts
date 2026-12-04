-- Arseny V2.1 (BAC-8516 Safe) | Украсть яйцо (Collect Rare Pets) - Mobile Delta Executor
-- Anti-Kick: No RemoteEvent honeypot spam, Client Kick Hook, Safe Velocity SpeedHack, Smooth Glide to Base (no instant TP kick), Safe Proximity Trigger

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local Config = {
    -- STEAL
    InstantSteal = true,
    AutoStealAura = false,
    StealRadius = 18,
    AutoGlideBase = false,

    -- SPEED & MOVE (Безопасные лимиты под античит BAC)
    SpeedHack = true,
    SpeedValue = 48, -- Безопасный диапазон 36-68 без кика за телепорт
    GlideSpeed = 72, -- Скорость плавного полёта на базу
    Noclip = false,
    InfJump = true,
    AntiRagdoll = true,

    -- FARM & 2X (Только безопасные клики по GUI, без спама RemoteEvent)
    AutoCollectCash = true,
    AutoClaimGUI = false,

    -- VISUALS
    EggESP = true,
    PlayerESP = false
}

local Connections = {}
local EspCache = {}
local SavedBaseCFrame = nil
local IsUnloaded = false
local IsGliding = false

-- 1. Очистка предыдущих копий
local GUI_NAME = "Arseny_V2"
local guiParent = (gethui and gethui()) or CoreGui
for _, child in ipairs(guiParent:GetChildren()) do
    if child.Name == GUI_NAME or string.find(child.Name, "Arseny") then
        child:Destroy()
    end
end

-- 2. Блокировка клиентского вызова :Kick()
if hookmetamethod and newcclosure and checkcaller and getnamecallmethod then
    pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if not IsUnloaded and self == LocalPlayer and (method == "Kick" or method == "kick") and not checkcaller() then
                return nil
            end
            return oldNamecall(self, ...)
        end))
    end)
end

-- 3. Автопоиск базы игрока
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

-- 4. Главное меню Arseny V2.1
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

-- Плавный безопасный полёт (Glide) к базе вместо телепорта
local function glideToBase()
    if IsGliding then return end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    if not SavedBaseCFrame then
        autoDetectBase()
    end
    if not SavedBaseCFrame then return end

    IsGliding = true
    task.spawn(function()
        local targetPos = SavedBaseCFrame.Position
        local startTime = tick()
        while not IsUnloaded and IsGliding and root and root.Parent and (tick() - startTime) < 8 do
            local diff = targetPos - root.Position
            local dist = diff.Magnitude
            if dist <= 4 then
                break
            end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    p.CanCollide = false
                end
            end
            local dir = diff.Unit
            root.AssemblyLinearVelocity = dir * Config.GlideSpeed
            RunService.Heartbeat:Wait()
        end
        if root and root.Parent then
            root.AssemblyLinearVelocity = Vector3.zero
        end
        IsGliding = false
    end)
end

local QuickTPBtn = Instance.new("TextButton")
QuickTPBtn.Name = "QuickTPBtn"
QuickTPBtn.Size = UDim2.new(0, 112, 0, 34)
QuickTPBtn.Position = UDim2.new(0.80, 0, 0.25, 0)
QuickTPBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
QuickTPBtn.Text = "НА БАЗУ (SAFE)"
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

QuickTPBtn.MouseButton1Click:Connect(glideToBase)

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
BrandLabel.Size = UDim2.new(0, 250, 1, 0)
BrandLabel.Position = UDim2.new(0, 12, 0, 0)
BrandLabel.BackgroundTransparency = 1
BrandLabel.Text = "Arseny V2.1 (BAC Safe)"
BrandLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
BrandLabel.Font = Enum.Font.GothamBlack
BrandLabel.TextSize = 14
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

-- Вкладка 1: STEAL
local StealPage = createTab("STEAL", 1)
addCheckbox(StealPage, 1, 1, "Fast Prompt Steal", Config.InstantSteal, function(v) Config.InstantSteal = v end)
addCheckbox(StealPage, 1, 2, "Auto Steal Aura", Config.AutoStealAura, function(v) Config.AutoStealAura = v end)
addCheckbox(StealPage, 1, 3, "Auto Glide Base", Config.AutoGlideBase, function(v) Config.AutoGlideBase = v end)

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

addActionButton(StealPage, 2, 2, "Glide To Base", function()
    glideToBase()
end)

addActionButton(StealPage, 2, 3, "Aura Dist: " .. Config.StealRadius, function(btn)
    local r = {14, 18, 24, 32}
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

-- Вкладка 2: SPEED
local MovePage = createTab("SPEED", 2)
addCheckbox(MovePage, 1, 1, "Safe Velocity Speed", Config.SpeedHack, function(v) Config.SpeedHack = v end)
addCheckbox(MovePage, 1, 2, "Noclip (Стены)", Config.Noclip, function(v) Config.Noclip = v end)
addCheckbox(MovePage, 1, 3, "Infinite Jump", Config.InfJump, function(v) Config.InfJump = v end)
addCheckbox(MovePage, 1, 4, "Anti-Ragdoll", Config.AntiRagdoll, function(v) Config.AntiRagdoll = v end)

addActionButton(MovePage, 2, 1, "Speed: " .. Config.SpeedValue, function(btn)
    local speeds = {34, 42, 48, 58, 68}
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

addActionButton(MovePage, 2, 2, "Glide: " .. Config.GlideSpeed, function(btn)
    local g = {55, 72, 90, 110}
    local nextIdx = 1
    for i, s in ipairs(g) do
        if s == Config.GlideSpeed then
            nextIdx = (i % #g) + 1
            break
        end
    end
    Config.GlideSpeed = g[nextIdx]
    btn.Text = "Glide: " .. Config.GlideSpeed
end)

-- Вкладка 3: FARM & 2X (Без опасного спама RemoteEvent)
local FarmPage = createTab("FARM & 2X", 3)
addCheckbox(FarmPage, 1, 1, "Auto Collect Cash", Config.AutoCollectCash, function(v) Config.AutoCollectCash = v end)
addCheckbox(FarmPage, 1, 2, "Auto Claim 2X GUI", Config.AutoClaimGUI, function(v) Config.AutoClaimGUI = v end)

addActionButton(FarmPage, 2, 1, "Click 2X / Free GUI", function(btn)
    btn.Text = "Clicking..."
    for _, gui in ipairs(LocalPlayer.PlayerGui:GetDescendants()) do
        if (gui:IsA("TextButton") or gui:IsA("ImageButton")) and gui.Visible then
            local low = string.lower(gui.Name)
            local txt = gui:IsA("TextButton") and string.lower(gui.Text) or ""
            if string.find(low, "2x") or string.find(low, "claim") or string.find(txt, "2x") or string.find(txt, "claim") then
                pcall(function()
                    if firesignal then
                        firesignal(gui.MouseButton1Click)
                        firesignal(gui.Activated)
                    end
                end)
            end
        end
    end
    task.delay(0.8, function()
        if btn then btn.Text = "Click 2X / Free GUI" end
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
UnhookBtn.Text = "UNHOOK (Выгрузить Arseny V2.1)"
UnhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
UnhookBtn.Font = Enum.Font.GothamBlack
UnhookBtn.TextSize = 12
UnhookBtn.Parent = VisPage
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 6)
uc.Parent = UnhookBtn

selectTab("STEAL")

-- 5. Безопасная активация промпта без изменения HoldDuration (чтобы не триггерить BAC)
Connections.PromptBegan = ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, plr)
    if IsUnloaded or plr ~= LocalPlayer then return end
    if Config.InstantSteal and fireproximityprompt then
        task.defer(function()
            pcall(function()
                fireproximityprompt(prompt)
            end)
        end)
    end
end)

Connections.PromptTriggered = ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
    if IsUnloaded or plr ~= LocalPlayer then return end
    local act = string.lower((prompt.ActionText or "") .. " " .. (prompt.ObjectText or "") .. " " .. prompt.Name)
    if string.find(act, "steal") or string.find(act, "egg") or string.find(act, "grab") or string.find(act, "take") or string.find(act, "украсть") then
        if Config.AutoGlideBase then
            task.wait(0.15)
            glideToBase()
        end
    end
end)

-- 6. Infinite Jump
Connections.JumpReq = UserInputService.JumpRequest:Connect(function()
    if IsUnloaded or not Config.InfJump then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- 7. Anti-AFK
Connections.AntiAfk = LocalPlayer.Idled:Connect(function()
    if IsUnloaded then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

-- 8. Фоновый цикл (Auto Steal Aura, Auto Collect Cash, Safe GUI Claim)
task.spawn(function()
    while not IsUnloaded do
        task.wait(0.45)
        if IsUnloaded then break end

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")

        if root and Config.AutoStealAura and fireproximityprompt then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local pPart = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent or obj.Parent:FindFirstChildWhichIsA("BasePart"))
                    if pPart and (pPart.Position - root.Position).Magnitude <= Config.StealRadius then
                        local textAll = string.lower((obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. obj.Name)
                        if string.find(textAll, "steal") or string.find(textAll, "egg") or string.find(textAll, "take") or string.find(textAll, "grab") or string.find(textAll, "украсть") then
                            pcall(function()
                                fireproximityprompt(obj)
                            end)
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
                    if string.find(low, "collect") or string.find(low, "cash") or string.find(low, "money") or string.find(low, "coin") then
                        pcall(function()
                            firetouchinterest(root, p, 0)
                            firetouchinterest(root, p, 1)
                        end)
                    end
                end
            end
        end

        if Config.AutoClaimGUI and firesignal then
            for _, gui in ipairs(LocalPlayer.PlayerGui:GetDescendants()) do
                if (gui:IsA("TextButton") or gui:IsA("ImageButton")) and gui.Visible then
                    local low = string.lower(gui.Name)
                    local txt = gui:IsA("TextButton") and string.lower(gui.Text) or ""
                    if string.find(low, "2x") or string.find(txt, "claim") then
                        pcall(function()
                            firesignal(gui.MouseButton1Click)
                        end)
                    end
                end
            end
        end
    end
end)

-- 9. ESP на редкие яйца и игроков
local function clearAllESP()
    for _, entry in pairs(EspCache) do
        if entry.hl then entry.hl:Destroy() end
        if entry.bb then entry.bb:Destroy() end
    end
    table.clear(EspCache)
end

task.spawn(function()
    while not IsUnloaded do
        task.wait(0.8)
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
                                hl.Parent = guiParent

                                local bb = Instance.new("BillboardGui")
                                bb.Name = "AP_EggTag"
                                bb.Size = UDim2.new(0, 150, 0, 28)
                                bb.StudsOffset = Vector3.new(0, 3, 0)
                                bb.AlwaysOnTop = true
                                bb.Adornee = targetPart
                                bb.Parent = guiParent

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
                    hl.Parent = guiParent
                    EspCache[plr.Character] = {hl = hl}
                end
            end
        end
    end
end)

-- 10. Физика: Safe Velocity SpeedHack (без CFrame-телепорта и без изменения WalkSpeed)
Connections.Physics = RunService.Heartbeat:Connect(function()
    if IsUnloaded or IsGliding then return end

    local char = LocalPlayer.Character
    if not char then return end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end

    if Config.AntiRagdoll then
        if hum.PlatformStand then hum.PlatformStand = false end
        if hum:GetState() == Enum.HumanoidStateType.Ragdoll or hum:GetState() == Enum.HumanoidStateType.FallingDown then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end

    if Config.SpeedHack and hum.MoveDirection.Magnitude > 0 then
        local curVel = root.AssemblyLinearVelocity
        local targetVel = hum.MoveDirection * Config.SpeedValue
        root.AssemblyLinearVelocity = Vector3.new(targetVel.X, curVel.Y, targetVel.Z)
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

-- 11. Полный Unhook
local function fullUnhook()
    if IsUnloaded then return end
    IsUnloaded = true
    IsGliding = false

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

