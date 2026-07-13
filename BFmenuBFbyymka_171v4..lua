if getgenv().BFmenuBF_Loaded then return end
getgenv().BFmenuBF_Loaded = true

-- ============================================
-- Служебные функции
-- ============================================
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VirtualInput = game:GetService("VirtualInputManager")
local TweenService = game:GetService("TweenService")

local function getParent()
    if gethui then return gethui() end
    return game:GetService("CoreGui") or LP:WaitForChild("PlayerGui")
end

local function getNearestEnemy()
    local nearest, minDist = nil, math.huge
    local char = LP.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return nil end
    local rootPos = char.HumanoidRootPart.Position
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("Model") and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
            if v.Name ~= LP.Name and v:FindFirstChild("HumanoidRootPart") then
                local dist = (v.HumanoidRootPart.Position - rootPos).Magnitude
                if dist < minDist then
                    minDist = dist
                    nearest = v
                end
            end
        end
    end
    return nearest
end

local function getGroundHeight(position)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Blacklist
    rayParams.FilterDescendantsInstances = {LP.Character}
    local ray = workspace:Raycast(position, Vector3.new(0, -500, 0), rayParams)
    if ray then return ray.Position.Y else return position.Y - 50 end
end

-- ============================================
-- Состояние
-- ============================================
local farmEnabled = false
local farmLoop = nil
local fruitCollectEnabled = false
local fruitLoop = nil
local autoQuestEnabled = false
local questLoop = nil
local flyHeight = 8
local currentFarmMode = "Level"
local currentSea = 1

-- ============================================
-- Создание GUI (адаптивное под телефон)
-- ============================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BFmenuBF_GUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = getParent()

local mainFrame = Instance.new("Frame")
mainFrame.Parent = screenGui
mainFrame.Size = UDim2.new(0.92, 0, 0.82, 0)
mainFrame.Position = UDim2.new(0.04, 0, 0.09, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(18, 20, 38)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Visible = true

local gradient = Instance.new("UIGradient")
gradient.Parent = mainFrame
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 32, 58)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 15, 32))
})
gradient.Rotation = 45

local cornerMain = Instance.new("UICorner")
cornerMain.Parent = mainFrame
cornerMain.CornerRadius = UDim.new(0, 16)

local shadow = Instance.new("ImageLabel")
shadow.Parent = mainFrame
shadow.Size = UDim2.new(1, 30, 1, 30)
shadow.Position = UDim2.new(0, -15, 0, -15)
shadow.BackgroundTransparency = 1
shadow.Image = "rbxassetid://13160494876"
shadow.ImageTransparency = 0.5
shadow.ZIndex = 0

-- Заголовок
local titleBar = Instance.new("Frame")
titleBar.Parent = mainFrame
titleBar.Size = UDim2.new(1, 0, 0, 42)
titleBar.BackgroundColor3 = Color3.fromRGB(40, 44, 80)
titleBar.BorderSizePixel = 0
local titleCorner = Instance.new("UICorner")
titleCorner.Parent = titleBar
titleCorner.CornerRadius = UDim.new(0, 16)
local titleGrad = Instance.new("UIGradient")
titleGrad.Parent = titleBar
titleGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(55, 60, 115)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(32, 35, 65))
})

local titleText = Instance.new("TextLabel")
titleText.Parent = titleBar
titleText.Size = UDim2.new(1, -80, 1, 0)
titleText.Position = UDim2.new(0, 12, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = "⚡ BFmenuBF"
titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 20
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.TextYAlignment = Enum.TextYAlignment.Center

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Parent = titleBar
minimizeBtn.Size = UDim2.new(0, 40, 0, 32)
minimizeBtn.Position = UDim2.new(1, -48, 0, 5)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(80, 85, 140)
minimizeBtn.BorderSizePixel = 0
minimizeBtn.Text = "➖"
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 22
local minCorner = Instance.new("UICorner")
minCorner.Parent = minimizeBtn
minCorner.CornerRadius = UDim.new(0, 8)

-- Иконка разворачивания
local iconBtn = Instance.new("TextButton")
iconBtn.Parent = screenGui
iconBtn.Size = UDim2.new(0, 60, 0, 60)
iconBtn.Position = UDim2.new(1, -75, 1, -75)
iconBtn.BackgroundColor3 = Color3.fromRGB(40, 44, 90)
iconBtn.BorderSizePixel = 0
iconBtn.Text = "⚡"
iconBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
iconBtn.Font = Enum.Font.GothamBold
iconBtn.TextSize = 30
iconBtn.Visible = false
local iconCorner = Instance.new("UICorner")
iconCorner.Parent = iconBtn
iconCorner.CornerRadius = UDim.new(1, 0)

-- Контейнер вкладок
local tabContainer = Instance.new("Frame")
tabContainer.Parent = mainFrame
tabContainer.Size = UDim2.new(1, 0, 0, 42)
tabContainer.Position = UDim2.new(0, 0, 0, 42)
tabContainer.BackgroundColor3 = Color3.fromRGB(25, 28, 55)
tabContainer.BorderSizePixel = 0
tabContainer.ClipsDescendants = true

local function createTab(name, icon)
    local btn = Instance.new("TextButton")
    btn.Parent = tabContainer
    btn.Size = UDim2.new(0.25, 0, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(25, 28, 55)
    btn.BorderSizePixel = 0
    btn.Text = icon .. " " .. name
    btn.TextColor3 = Color3.fromRGB(190, 190, 235)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.AutoButtonColor = false
    local grad = Instance.new("UIGradient")
    grad.Parent = btn
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 35, 65)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(22, 25, 50))
    })
    grad.Visible = false
    btn.MouseEnter:Connect(function() grad.Visible = true end)
    btn.MouseLeave:Connect(function() grad.Visible = false end)
    return btn
end

local tabFarm = createTab("Фарм", "⚔️")
local tabFruits = createTab("Фрукты", "🍎")
local tabTeleport = createTab("ТП", "🚀")
local tabSettings = createTab("Настройки", "⚙️")

local contentContainer = Instance.new("Frame")
contentContainer.Parent = mainFrame
contentContainer.Size = UDim2.new(1, 0, 1, -84)
contentContainer.Position = UDim2.new(0, 0, 0, 84)
contentContainer.BackgroundTransparency = 1
contentContainer.BorderSizePixel = 0
contentContainer.ClipsDescendants = true

local pages = {}
local function createPage(name)
    local page = Instance.new("ScrollingFrame")
    page.Parent = contentContainer
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.Visible = false
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = Color3.fromRGB(70, 75, 130)
    pages[name] = page
    return page
end

local pageFarm = createPage("Farm")
local pageFruits = createPage("Fruits")
local pageTeleport = createPage("Teleport")
local pageSettings = createPage("Settings")
pageFarm.Visible = true

tabFarm.MouseButton1Click:Connect(function()
    for _, p in pairs(pages) do p.Visible = false end
    pageFarm.Visible = true
    updatePageCanvas(pageFarm)
end)
tabFruits.MouseButton1Click:Connect(function()
    for _, p in pairs(pages) do p.Visible = false end
    pageFruits.Visible = true
    updatePageCanvas(pageFruits)
end)
tabTeleport.MouseButton1Click:Connect(function()
    for _, p in pairs(pages) do p.Visible = false end
    pageTeleport.Visible = true
    updatePageCanvas(pageTeleport)
end)
tabSettings.MouseButton1Click:Connect(function()
    for _, p in pairs(pages) do p.Visible = false end
    pageSettings.Visible = true
    updatePageCanvas(pageSettings)
end)

-- Функция обновления размера прокрутки
local function updatePageCanvas(page)
    local maxY = 0
    for _, child in pairs(page:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextButton") or child:IsA("TextLabel") then
            local pos = child.Position
            local size = child.Size
            local y = pos.Y.Offset + size.Y.Offset
            if y > maxY then maxY = y end
        end
    end
    page.CanvasSize = UDim2.new(0, 0, 0, maxY + 20)
end

-- ============================================
-- Элементы управления (уменьшенные)
-- ============================================
local function createToggle(parent, text, default, callback)
    local frame = Instance.new("Frame")
    frame.Parent = parent
    frame.Size = UDim2.new(1, -16, 0, 38)
    frame.Position = UDim2.new(0, 8, 0, #parent:GetChildren() * 44 + 8)
    frame.BackgroundColor3 = Color3.fromRGB(30, 33, 62)
    frame.BorderSizePixel = 0
    local corner = Instance.new("UICorner")
    corner.Parent = frame
    corner.CornerRadius = UDim.new(0, 10)
    local grad = Instance.new("UIGradient")
    grad.Parent = frame
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 40, 75)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 27, 55))
    })

    local label = Instance.new("TextLabel")
    label.Parent = frame
    label.Size = UDim2.new(0.65, 0, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(235, 235, 255)
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 15
    label.TextXAlignment = Enum.TextXAlignment.Left

    local btn = Instance.new("TextButton")
    btn.Parent = frame
    btn.Size = UDim2.new(0, 55, 0, 30)
    btn.Position = UDim2.new(1, -62, 0, 4)
    btn.BackgroundColor3 = default and Color3.fromRGB(0, 200, 100) or Color3.fromRGB(70, 70, 120)
    btn.BorderSizePixel = 0
    btn.Text = default and "ON" or "OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 15
    local btnCorner = Instance.new("UICorner")
    btnCorner.Parent = btn
    btnCorner.CornerRadius = UDim.new(0, 8)

    local state = default
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(0, 200, 100) or Color3.fromRGB(70, 70, 120)
        btn.Text = state and "ON" or "OFF"
        callback(state)
        updatePageCanvas(parent)
    end)
    return btn
end

local function createSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame")
    frame.Parent = parent
    frame.Size = UDim2.new(1, -16, 0, 52)
    frame.Position = UDim2.new(0, 8, 0, #parent:GetChildren() * 54 + 8)
    frame.BackgroundColor3 = Color3.fromRGB(30, 33, 62)
    frame.BorderSizePixel = 0
    local corner = Instance.new("UICorner")
    corner.Parent = frame
    corner.CornerRadius = UDim.new(0, 10)
    local grad = Instance.new("UIGradient")
    grad.Parent = frame
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 40, 75)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 27, 55))
    })

    local label = Instance.new("TextLabel")
    label.Parent = frame
    label.Size = UDim2.new(0.6, 0, 0.4, 0)
    label.Position = UDim2.new(0, 12, 0, 2)
    label.BackgroundTransparency = 1
    label.Text = text .. " (" .. tostring(default) .. ")"
    label.TextColor3 = Color3.fromRGB(235, 235, 255)
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 15
    label.TextXAlignment = Enum.TextXAlignment.Left

    local slider = Instance.new("Frame")
    slider.Parent = frame
    slider.Size = UDim2.new(0.8, 0, 0.3, 0)
    slider.Position = UDim2.new(0.1, 0, 0.5, 0)
    slider.BackgroundColor3 = Color3.fromRGB(50, 50, 95)
    slider.BorderSizePixel = 0
    local sliderCorner = Instance.new("UICorner")
    sliderCorner.Parent = slider
    sliderCorner.CornerRadius = UDim.new(0, 6)

    local fill = Instance.new("Frame")
    fill.Parent = slider
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 200, 190)
    fill.BorderSizePixel = 0
    local fillCorner = Instance.new("UICorner")
    fillCorner.Parent = fill
    fillCorner.CornerRadius = UDim.new(0, 6)

    local dragging = false
    local function updateSlider(input)
        local relX = (input.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X
        local val = math.clamp(min + (max - min) * relX, min, max)
        val = math.round(val * 10) / 10
        fill.Size = UDim2.new((val - min) / (max - min), 0, 1, 0)
        label.Text = text .. " (" .. tostring(val) .. ")"
        callback(val)
    end

    slider.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateSlider(input)
        end
    end)
    slider.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    slider.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateSlider(input)
        end
    end)
    return slider
end

local function createButton(parent, text, callback)
    local btn = Instance.new("TextButton")
    btn.Parent = parent
    btn.Size = UDim2.new(0.9, 0, 0, 40)
    btn.Position = UDim2.new(0.05, 0, #parent:GetChildren() * 0.1 + 0.02, 0)
    btn.BackgroundColor3 = Color3.fromRGB(50, 55, 105)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 16
    local corner = Instance.new("UICorner")
    corner.Parent = btn
    corner.CornerRadius = UDim.new(0, 10)
    local grad = Instance.new("UIGradient")
    grad.Parent = btn
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 65, 125)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(42, 46, 95))
    })
    btn.MouseButton1Click:Connect(function()
        callback()
        updatePageCanvas(parent)
    end)
    return btn
end

-- ============================================
-- Страница "Фарм"
-- ============================================
local farmToggle = createToggle(pageFarm, "⚔️ Авто-фарм", false, function(state)
    farmEnabled = state
    if state then startFarm() else stopFarm() end
end)

local modeFrame = Instance.new("Frame")
modeFrame.Parent = pageFarm
modeFrame.Size = UDim2.new(1, -16, 0, 42)
modeFrame.Position = UDim2.new(0, 8, 0, #pageFarm:GetChildren() * 44 + 8)
modeFrame.BackgroundColor3 = Color3.fromRGB(30, 33, 62)
modeFrame.BorderSizePixel = 0
local modeCorner = Instance.new("UICorner")
modeCorner.Parent = modeFrame
modeCorner.CornerRadius = UDim.new(0, 10)
local modeGrad = Instance.new("UIGradient")
modeGrad.Parent = modeFrame
modeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 40, 75)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 27, 55))
})

local modeLabel = Instance.new("TextLabel")
modeLabel.Parent = modeFrame
modeLabel.Size = UDim2.new(0.5, 0, 1, 0)
modeLabel.Position = UDim2.new(0, 12, 0, 0)
modeLabel.BackgroundTransparency = 1
modeLabel.Text = "Режим: Уровень"
modeLabel.TextColor3 = Color3.fromRGB(235, 235, 255)
modeLabel.Font = Enum.Font.GothamMedium
modeLabel.TextSize = 15
modeLabel.TextXAlignment = Enum.TextXAlignment.Left

local modeBtn = Instance.new("TextButton")
modeBtn.Parent = modeFrame
modeBtn.Size = UDim2.new(0, 85, 0, 30)
modeBtn.Position = UDim2.new(1, -92, 0, 6)
modeBtn.BackgroundColor3 = Color3.fromRGB(65, 70, 125)
modeBtn.BorderSizePixel = 0
modeBtn.Text = "Сменить"
modeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 14
local modeBtnCorner = Instance.new("UICorner")
modeBtnCorner.Parent = modeBtn
modeBtnCorner.CornerRadius = UDim.new(0, 8)

local modes = {"Level", "Sword", "Fruit"}
local modeIndex = 1
modeBtn.MouseButton1Click:Connect(function()
    modeIndex = modeIndex % #modes + 1
    currentFarmMode = modes[modeIndex]
    modeLabel.Text = "Режим: " .. currentFarmMode
    updatePageCanvas(pageFarm)
end)

local heightSlider = createSlider(pageFarm, "Высота полёта", 0, 35, flyHeight, function(val)
    flyHeight = val
end)

local questToggle = createToggle(pageFarm, "📜 Авто-квесты", false, function(state)
    autoQuestEnabled = state
    if state then startQuestLoop() else stopQuestLoop() end
end)

updatePageCanvas(pageFarm)

-- ============================================
-- Страница "Фрукты"
-- ============================================
local fruitToggle = createToggle(pageFruits, "🍎 Авто-сбор фруктов", false, function(state)
    fruitCollectEnabled = state
    if state then startFruitCollect() else stopFruitCollect() end
end)

local distanceLabel = Instance.new("TextLabel")
distanceLabel.Parent = pageFruits
distanceLabel.Size = UDim2.new(1, 0, 0, 30)
distanceLabel.Position = UDim2.new(0, 0, 0.2, 0)
distanceLabel.BackgroundTransparency = 1
distanceLabel.Text = "Расстояние: ---"
distanceLabel.TextColor3 = Color3.fromRGB(210, 210, 255)
distanceLabel.Font = Enum.Font.GothamMedium
distanceLabel.TextSize = 16
distanceLabel.TextXAlignment = Enum.TextXAlignment.Center

local tpFruitBtn = createButton(pageFruits, "🍍 Телепорт к фрукту", function()
    teleportToFruit()
end)

spawn(function()
    while wait(2) do
        pcall(function()
            local char = LP.Character
            if not char or not char:FindFirstChild("HumanoidRootPart") then return end
            local root = char.HumanoidRootPart
            local nearestFruit = nil
            local minDist = math.huge
            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("Part") and (v.Name:lower():find("fruit") or v.Name:lower():find("apple") or v.Name:lower():find("banana")) then
                    local dist = (v.Position - root.Position).Magnitude
                    if dist < minDist then
                        minDist = dist
                        nearestFruit = v
                    end
                end
            end
            if nearestFruit then
                distanceLabel.Text = "Расстояние: " .. math.round(minDist) .. " м"
            else
                distanceLabel.Text = "Фрукты не найдены"
            end
        end)
    end
end)

updatePageCanvas(pageFruits)

-- ============================================
-- Страница "ТП"
-- ============================================
local seaFrame = Instance.new("Frame")
seaFrame.Parent = pageTeleport
seaFrame.Size = UDim2.new(1, -16, 0, 42)
seaFrame.Position = UDim2.new(0, 8, 0, 8)
seaFrame.BackgroundColor3 = Color3.fromRGB(30, 33, 62)
seaFrame.BorderSizePixel = 0
local seaCorner = Instance.new("UICorner")
seaCorner.Parent = seaFrame
seaCorner.CornerRadius = UDim.new(0, 10)
local seaGrad = Instance.new("UIGradient")
seaGrad.Parent = seaFrame
seaGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 40, 75)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 27, 55))
})

local seaLabel = Instance.new("TextLabel")
seaLabel.Parent = seaFrame
seaLabel.Size = UDim2.new(0.5, 0, 1, 0)
seaLabel.Position = UDim2.new(0, 12, 0, 0)
seaLabel.BackgroundTransparency = 1
seaLabel.Text = "Море: 1"
seaLabel.TextColor3 = Color3.fromRGB(235, 235, 255)
seaLabel.Font = Enum.Font.GothamMedium
seaLabel.TextSize = 16
seaLabel.TextXAlignment = Enum.TextXAlignment.Left

local seaBtn = Instance.new("TextButton")
seaBtn.Parent = seaFrame
seaBtn.Size = UDim2.new(0, 75, 0, 30)
seaBtn.Position = UDim2.new(1, -82, 0, 6)
seaBtn.BackgroundColor3 = Color3.fromRGB(65, 70, 125)
seaBtn.BorderSizePixel = 0
seaBtn.Text = "Сменить"
seaBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
seaBtn.Font = Enum.Font.GothamBold
seaBtn.TextSize = 14
local seaBtnCorner = Instance.new("UICorner")
seaBtnCorner.Parent = seaBtn
seaBtnCorner.CornerRadius = UDim.new(0, 8)

seaBtn.MouseButton1Click:Connect(function()
    currentSea = currentSea % 3 + 1
    seaLabel.Text = "Море: " .. tostring(currentSea)
    updateIslands()
    updatePageCanvas(pageTeleport)
end)

local islandContainer = Instance.new("Frame")
islandContainer.Parent = pageTeleport
islandContainer.Size = UDim2.new(1, 0, 0.7, 0)
islandContainer.Position = UDim2.new(0, 0, 0.2, 0)
islandContainer.BackgroundTransparency = 1
islandContainer.BorderSizePixel = 0

local islandScroll = Instance.new("ScrollingFrame")
islandScroll.Parent = islandContainer
islandScroll.Size = UDim2.new(1, 0, 1, 0)
islandScroll.BackgroundTransparency = 1
islandScroll.BorderSizePixel = 0
islandScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
islandScroll.ScrollBarThickness = 4
islandScroll.ScrollBarImageColor3 = Color3.fromRGB(70, 75, 130)

local islandsBySea = {
    [1] = {"Pirate Village", "Jungle", "Prison", "Sky Island", "Ice Island"},
    [2] = {"Kingdom of Rose", "Cafe", "Mansion", "Floating Turtle", "Ice Castle"},
    [3] = {"Sea of Treats", "Candy Island", "Dark Island", "Frost Island", "Hydra Island"}
}

local islandButtons = {}

function updateIslands()
    for _, btn in pairs(islandButtons) do btn:Destroy() end
    islandButtons = {}
    local seaIslands = islandsBySea[currentSea] or {}
    local y = 5
    for _, name in ipairs(seaIslands) do
        local btn = Instance.new("TextButton")
        btn.Parent = islandScroll
        btn.Size = UDim2.new(0.9, 0, 0, 38)
        btn.Position = UDim2.new(0.05, 0, 0, y)
        btn.BackgroundColor3 = Color3.fromRGB(45, 50, 95)
        btn.BorderSizePixel = 0
        btn.Text = "📍 " .. name
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.GothamMedium
        btn.TextSize = 16
        local corner = Instance.new("UICorner")
        corner.Parent = btn
        corner.CornerRadius = UDim.new(0, 8)
        local grad = Instance.new("UIGradient")
        grad.Parent = btn
        grad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(55, 60, 115)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 44, 90))
        })
        btn.MouseButton1Click:Connect(function()
            teleportToIsland(name)
        end)
        table.insert(islandButtons, btn)
        y = y + 43
    end
    islandScroll.CanvasSize = UDim2.new(0, 0, 0, y + 10)
end
updateIslands()
updatePageCanvas(pageTeleport)

-- ============================================
-- Страница "Настройки"
-- ============================================
local infoLabel = Instance.new("TextLabel")
infoLabel.Parent = pageSettings
infoLabel.Size = UDim2.new(1, 0, 0.5, 0)
infoLabel.Position = UDim2.new(0, 0, 0.05, 0)
infoLabel.BackgroundTransparency = 1
infoLabel.Text = "⚡ BFmenuBF\nВерсия 2.1\nДля Blox Fruits\n\nВсе функции работают автономно."
infoLabel.TextColor3 = Color3.fromRGB(210, 210, 240)
infoLabel.Font = Enum.Font.GothamMedium
infoLabel.TextSize = 18
infoLabel.TextXAlignment = Enum.TextXAlignment.Center
infoLabel.TextYAlignment = Enum.TextYAlignment.Top
infoLabel.TextWrapped = true

local clearBtn = createButton(pageSettings, "🧹 Очистить консоль", function()
    if game:GetService("LogService") then
        game:GetService("LogService"):Clear()
    end
end)
updatePageCanvas(pageSettings)

-- ============================================
-- Основная логика (без изменений)
-- ============================================
function startFarm()
    if farmLoop then return end
    farmLoop = RunService.Heartbeat:Connect(function()
        if not farmEnabled then return end
        pcall(function()
            local char = LP.Character
            if not char or not char:FindFirstChild("HumanoidRootPart") or char.Humanoid.Health <= 0 then return end
            local root = char.HumanoidRootPart
            local groundY = getGroundHeight(root.Position)
            local targetY = groundY + flyHeight
            root.CFrame = CFrame.new(root.Position.X, targetY, root.Position.Z)

            local enemy = getNearestEnemy()
            if enemy and enemy:FindFirstChild("HumanoidRootPart") then
                local enemyPos = enemy.HumanoidRootPart.Position
                root.CFrame = CFrame.new(enemyPos + Vector3.new(0, flyHeight, 3))
                wait(0.1)
                VirtualInput:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                wait(0.05)
                VirtualInput:SendMouseButtonEvent(0, 0, 0, false, game, 0)
            end

            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("Part") and (v.Name:lower():find("drop") or v.Name:lower():find("fruit") or v.Name:lower():find("item")) then
                    local dist = (v.Position - root.Position).Magnitude
                    if dist < 40 then
                        root.CFrame = CFrame.new(v.Position + Vector3.new(0, flyHeight, 0))
                    end
                end
            end
        end)
    end)
end

function stopFarm()
    farmEnabled = false
    if farmLoop then
        farmLoop:Disconnect()
        farmLoop = nil
    end
end

function startQuestLoop()
    if questLoop then return end
    questLoop = RunService.Heartbeat:Connect(function()
        if not autoQuestEnabled then return end
        pcall(function()
            local char = LP.Character
            if not char or not char:FindFirstChild("HumanoidRootPart") then return end
            local root = char.HumanoidRootPart

            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("Model") and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") then
                    if v.Name:lower():find("npc") or v.Name:lower():find("quest") or (v:FindFirstChild("Head") and v.Head:FindFirstChild("BillboardGui")) then
                        local npcPos = v.HumanoidRootPart.Position
                        local dist = (npcPos - root.Position).Magnitude
                        if dist < 200 then
                            root.CFrame = CFrame.new(npcPos + Vector3.new(0, flyHeight, 3))
                            wait(0.3)
                            VirtualInput:SendKeyEvent(true, "E", false, game)
                            wait(0.15)
                            VirtualInput:SendKeyEvent(false, "E", false, game)
                            wait(0.6)

                            local function findAcceptButton(gui)
                                for _, child in pairs(gui:GetDescendants()) do
                                    if child:IsA("TextButton") or child:IsA("ImageButton") then
                                        local txt = child.Text or ""
                                        if txt:lower():find("accept") or txt:lower():find("take") or txt:lower():find("quest") then
                                            return child
                                        end
                                    end
                                end
                                return nil
                            end

                            local acceptBtn = nil
                            for _, gui in pairs(game:GetService("CoreGui"):GetChildren()) do
                                if gui:IsA("ScreenGui") then
                                    acceptBtn = findAcceptButton(gui)
                                    if acceptBtn then break end
                                end
                            end
                            if not acceptBtn then
                                for _, gui in pairs(LP.PlayerGui:GetChildren()) do
                                    if gui:IsA("ScreenGui") then
                                        acceptBtn = findAcceptButton(gui)
                                        if acceptBtn then break end
                                    end
                                end
                            end

                            if acceptBtn then
                                local pos = acceptBtn.AbsolutePosition
                                local size = acceptBtn.AbsoluteSize
                                local x = pos.X + size.X/2
                                local y = pos.Y + size.Y/2
                                VirtualInput:SendMouseButtonEvent(x, y, 0, true, game, 0)
                                wait(0.05)
                                VirtualInput:SendMouseButtonEvent(x, y, 0, false, game, 0)
                                wait(0.5)
                                VirtualInput:SendKeyEvent(true, "Escape", false, game)
                                wait(0.1)
                                VirtualInput:SendKeyEvent(false, "Escape", false, game)
                            else
                                VirtualInput:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                                wait(0.05)
                                VirtualInput:SendMouseButtonEvent(0, 0, 0, false, game, 0)
                            end
                            break
                        end
                    end
                end
            end
        end)
    end)
end

function stopQuestLoop()
    autoQuestEnabled = false
    if questLoop then
        questLoop:Disconnect()
        questLoop = nil
    end
end

function startFruitCollect()
    if fruitLoop then return end
    fruitLoop = RunService.Heartbeat:Connect(function()
        if not fruitCollectEnabled then return end
        pcall(function()
            local char = LP.Character
            if not char or not char:FindFirstChild("HumanoidRootPart") then return end
            local root = char.HumanoidRootPart
            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("Part") and (v.Name:lower():find("fruit") or v.Name:lower():find("apple") or v.Name:lower():find("banana")) then
                    local dist = (v.Position - root.Position).Magnitude
                    if dist < 200 then
                        root.CFrame = CFrame.new(v.Position + Vector3.new(0, flyHeight, 0))
                        wait(0.1)
                    end
                end
            end
        end)
    end)
end

function stopFruitCollect()
    fruitCollectEnabled = false
    if fruitLoop then
        fruitLoop:Disconnect()
        fruitLoop = nil
    end
end

function teleportToFruit()
    pcall(function()
        local char = LP.Character
        if not char or not char:FindFirstChild("HumanoidRootPart") then return end
        local root = char.HumanoidRootPart
        for _, v in pairs(workspace:GetDescendants()) do
            if v:IsA("Part") and (v.Name:lower():find("fruit") or v.Name:lower():find("apple") or v.Name:lower():find("banana")) then
                root.CFrame = CFrame.new(v.Position + Vector3.new(0, flyHeight, 0))
                break
            end
        end
    end)
end

function teleportToIsland(name)
    pcall(function()
        local char = LP.Character
        if not char or not char:FindFirstChild("HumanoidRootPart") then return end
        local root = char.HumanoidRootPart
        local found = false
        for _, v in pairs(workspace:GetDescendants()) do
            if v:IsA("Part") and v.Name:lower():find(name:lower()) then
                root.CFrame = CFrame.new(v.Position + Vector3.new(0, flyHeight, 0))
                found = true
                break
            end
        end
        if not found then
            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("Model") and v.Name:lower():find(name:lower()) and v:FindFirstChild("HumanoidRootPart") then
                    root.CFrame = CFrame.new(v.HumanoidRootPart.Position + Vector3.new(0, flyHeight, 0))
                    break
                end
            end
        end
    end)
end

-- ============================================
-- Сворачивание / Разворачивание
-- ============================================
minimizeBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
    iconBtn.Visible = true
end)

iconBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = true
    iconBtn.Visible = false
end)

-- ============================================
-- Перетаскивание (мобильное)
-- ============================================
local dragging = false
local dragInput = nil
local dragStart = nil
local startPos = nil

mainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

mainFrame.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

print("✅ BFmenuBF загружен! Приятной игры!")
