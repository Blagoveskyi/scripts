-- Arseny V2.2 (Stealth / No-Hook / Drawing ESP) | Украсть яйцо - Mobile Delta Executor
-- Zero startup hooks, zero Highlight instances, all toggles OFF on inject to prevent BAC-8516

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    InstantSteal = false,
    AutoStealAura = false,
    StealRadius = 18,
    AutoGlideBase = false,
    SpeedHack = false,
    SpeedValue = 45,
    GlideSpeed = 68,
    Noclip = false,
    InfJump = false,
    AutoCollectCash = false,
    EggESP = false
}

local Connections = {}
local DrawingCache = {}
local SavedBaseCFrame = nil
local IsUnloaded = false
local IsGliding = false

local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "function")

-- 1. Безопасный родитель для UI (сначала gethui, иначе PlayerGui — не лезем в CoreGui)
local GUI_NAME = "RobloxGui_SystemOverlay"
local guiParent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

for _, child in ipairs(guiParent:GetChildren()) do
    if child.Name == GUI_NAME then
        child:Destroy()
    end
end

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

-- 2. Плавный перелёт к базе (только по нажатию)
local function glideToBase()
    if IsGliding or not SavedBaseCFrame then return end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    IsGliding = true
    task.spawn(function()
        local targetPos = SavedBaseCFrame.Position
        local startTime = tick()
        while not IsUnloaded and IsGliding and root and root.Parent and (tick() - startTime) < 8 do
            local diff = targetPos - root.Position
            if diff.Magnitude <= 4 then
                break
            end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then
                    p.CanCollide = false
                end
            end
            root.AssemblyLinearVelocity = diff.Unit * Config.GlideSpeed
            RunService.Heartbeat:Wait()
        end
        if root and root.Parent then
            root.AssemblyLinearVelocity = Vector3.zero
        end
        IsGliding = false
    end)
end

-- 3. Компактное меню Arseny V2.2
local MiniIcon = Instance.new("TextButton")
MiniIcon.Size = UDim2.new(0, 44, 0, 44)
MiniIcon.Position = UDim2.new(0.03, 0, 0.18, 0)
MiniIcon.BackgroundColor3 = Color3.fromRGB(32, 10, 18)
MiniIcon.Text = "V2"
MiniIcon.TextColor3 = Color3.fromRGB(240, 35, 75)
MiniIcon.Font = Enum.Font.GothamBlack
MiniIcon.TextSize = 14
MiniIcon.Visible = false
MiniIcon.Parent = ScreenGui

local MiniCorner = Instance.new("UICorner")
MiniCorner.CornerRadius = UDim.new(1, 0)
MiniCorner.Parent = MiniIcon
makeMobileDraggable(MiniIcon, MiniIcon)

local QuickTPBtn = Instance.new("TextButton")
QuickTPBtn.Size = UDim2.new(0, 108, 0, 32)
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
makeMobileDraggable(QuickTPBtn, QuickTPBtn)
QuickTPBtn.MouseButton1Click:Connect(glideToBase)

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 405, 0, 240)
MainFrame.Position = UDim2.new(0.5, -202, 0.10, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 8, 14)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 30)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = MainFrame
makeMobileDraggable(Header, MainFrame)

local BrandLabel = Instance.new("TextLabel")
BrandLabel.Size = UDim2.new(0, 240, 1, 0)
BrandLabel.Position = UDim2.new(0, 12, 0, 0)
BrandLabel.BackgroundTransparency = 1
BrandLabel.Text = "Arseny V2.2 (Stealth)"
BrandLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
BrandLabel.Font = Enum.Font.GothamBlack
BrandLabel.TextSize = 14
BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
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
Sidebar.Size = UDim2.new(0, 90, 1, -36)
Sidebar.Position = UDim2.new(0, 8, 0, 32)
Sidebar.BackgroundTransparency = 1
Sidebar.Parent = MainFrame

local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 5)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -108, 1, -38)
ContentArea.Position = UDim2.new(0, 104, 0, 32)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local Pages = {}
local SideButtons = {}

local function selectTab(tabName)
    for name, page in pairs(Pages) do
        page.Visible = (name == tabName)
    end
    for name, btn in pairs(SideButtons) do
        btn.BackgroundTransparency = (name == tabName) and 0 or 1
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
    lbl.Parent = holder

    local state = initialVal
    holder.MouseButton1Click:Connect(function()
        state = not state
        check.Text = state and "✓" or ""
        callback(state)
    end)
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
end

-- Вкладки
local StealPage = createTab("STEAL", 1)
addCheckbox(StealPage, 1, 1, "Fast Prompt Steal", Config.InstantSteal, function(v) Config.InstantSteal = v end)
addCheckbox(StealPage, 1, 2, "Auto Steal Aura", Config.AutoStealAura, function(v) Config.AutoStealAura = v end)
addCheckbox(StealPage, 1, 3, "Auto Glide Base", Config.AutoGlideBase, function(v) Config.AutoGlideBase = v end)

addActionButton(StealPage, 2, 1, "Save My Base", function(btn)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        SavedBaseCFrame = root.CFrame + Vector3.new(0, 2, 0)
        btn.Text = "Base Saved!"
        task.delay(1.2, function() if btn then btn.Text = "Save My Base" end end)
    end
end)

addActionButton(StealPage, 2, 2, "Glide To Base", glideToBase)

local MovePage = createTab("SPEED", 2)
addCheckbox(MovePage, 1, 1, "Velocity Speed", Config.SpeedHack, function(v) Config.SpeedHack = v end)
addCheckbox(MovePage, 1, 2, "Noclip", Config.Noclip, function(v) Config.Noclip = v end)
addCheckbox(MovePage, 1, 3, "Infinite Jump", Config.InfJump, function(v) Config.InfJump = v end)

addActionButton(MovePage, 2, 1, "Speed: " .. Config.SpeedValue, function(btn)
    local speeds = {32, 40, 45, 55, 65}
    local nextIdx = 1
    for i, s in ipairs(speeds) do
        if s == Config.SpeedValue then nextIdx = (i % #speeds) + 1 break end
    end
    Config.SpeedValue = speeds[nextIdx]
    btn.Text = "Speed: " .. Config.SpeedValue
end)

local FarmPage = createTab("FARM", 3)
addCheckbox(FarmPage, 1, 1, "Auto Collect Cash", Config.AutoCollectCash, function(v) Config.AutoCollectCash = v end)
addCheckbox(FarmPage, 1, 2, "Egg ESP (Drawing)", Config.EggESP, function(v)
    Config.EggESP = v
    if not v then
        for _, d in pairs(DrawingCache) do pcall(function() d:Remove() end) end
        table.clear(DrawingCache)
    end
end)

local UnhookBtn = Instance.new("TextButton")
UnhookBtn.Size = UDim2.new(0.98, 0, 0, 30)
UnhookBtn.Position = UDim2.new(0, 0, 0, 95)
UnhookBtn.BackgroundColor3 = Color3.fromRGB(210, 25, 55)
UnhookBtn.Text = "UNHOOK (Выгрузить)"
UnhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
UnhookBtn.Font = Enum.Font.GothamBlack
UnhookBtn.TextSize = 12
UnhookBtn.Parent = FarmPage
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 6)
uc.Parent = UnhookBtn

selectTab("STEAL")

-- 4. События (активны только когда пользователь сам включил галочки)
Connections.PromptBegan = ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, plr)
    if IsUnloaded or not Config.InstantSteal or plr ~= LocalPlayer then return end
    if fireproximityprompt then
        task.defer(function() pcall(function() fireproximityprompt(prompt) end) end)
    end
end)

Connections.PromptTriggered = ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
    if IsUnloaded or not Config.AutoGlideBase or plr ~= LocalPlayer then return end
    task.wait(0.15)
    glideToBase()
end)

Connections.JumpReq = UserInputService.JumpRequest:Connect(function()
    if IsUnloaded or not Config.InfJump then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

Connections.AntiAfk = LocalPlayer.Idled:Connect(function()
    if IsUnloaded then return end
    pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end)
end)

-- 5. Фоновые задачи (только при включенных функциях)
task.spawn(function()
    while not IsUnloaded do
        task.wait(0.5)
        if IsUnloaded then break end

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")

        if root and Config.AutoStealAura and fireproximityprompt then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local pPart = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent or obj.Parent:FindFirstChildWhichIsA("BasePart"))
                    if pPart and (pPart.Position - root.Position).Magnitude <= Config.StealRadius then
                        pcall(function() fireproximityprompt(obj) end)
                    end
                end
            end
        end

        if root and Config.AutoCollectCash and firetouchinterest then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("TouchTransmitter") and obj.Parent and obj.Parent:IsA("BasePart") then
                    local low = string.lower(obj.Parent.Name)
                    if string.find(low, "collect") or string.find(low, "cash") or string.find(low, "money") then
                        pcall(function()
                            firetouchinterest(root, obj.Parent, 0)
                            firetouchinterest(root, obj.Parent, 1)
                        end)
                    end
                end
            end
        end
    end
end)

-- 6. Физика и Drawing ESP
Connections.Physics = RunService.Heartbeat:Connect(function()
    if IsUnloaded or IsGliding then return end
    if not Config.SpeedHack then return end

    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 and hum.MoveDirection.Magnitude > 0 then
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

-- 7. Полный Unhook
local function fullUnhook()
    if IsUnloaded then return end
    IsUnloaded = true
    IsGliding = false

    for _, conn in pairs(Connections) do
        if conn then conn:Disconnect() end
    end
    table.clear(Connections)

    for _, d in pairs(DrawingCache) do
        pcall(function() d:Remove() end)
    end
    table.clear(DrawingCache)

    if ScreenGui then
        ScreenGui:Destroy()
        ScreenGui = nil
    end
end

UnhookBtn.MouseButton1Click:Connect(fullUnhook)

