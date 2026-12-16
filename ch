-- Blox Fruits: xem toàn bộ kho đồ + số lượng
-- Script chỉ ĐỌC dữ liệu, không mua/bán/trade gì cả.
repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local CommF = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")

local TYPE_NAMES = {
    ["Blox Fruit"] = "TRÁI ÁC QUỶ",
    ["Sword"] = "KIẾM",
    ["Gun"] = "SÚNG",
    ["Wear"] = "PHỤ KIỆN",
    ["Material"] = "NGUYÊN LIỆU",
}
local ORDER = { "Blox Fruit", "Sword", "Gun", "Wear", "Material" }

local function getData(command)
    local ok, result = pcall(function()
        return CommF:InvokeServer(command)
    end)
    if ok and type(result) == "table" then
        return result
    end
    warn("Không lấy được dữ liệu:", command, result)
    return {}
end

-- Gom đồ theo loại, cộng dồn số lượng theo tên
local function scan()
    local groups = {}

    local function add(item, forcedType)
        if type(item) ~= "table" or not item.Name then return end
        local t = forcedType or item.Type or "Khác"
        groups[t] = groups[t] or {}
        groups[t][item.Name] = (groups[t][item.Name] or 0) + (item.Count or 1)
    end

    for _, item in pairs(getData("getInventory")) do
        add(item)
    end

    -- Nếu kho chung không trả về trái nào thì đọc riêng kho trái
    if not groups["Blox Fruit"] then
        for _, fruit in pairs(getData("getInventoryFruits")) do
            add(fruit, "Blox Fruit")
        end
    end

    return groups
end

local function buildLines(groups)
    local lines, done = {}, {}

    local function addGroup(t)
        local items = groups[t]
        if not items or done[t] then return end
        done[t] = true

        local names = {}
        for name in pairs(items) do
            table.insert(names, name)
        end
        table.sort(names)

        table.insert(lines, "== " .. (TYPE_NAMES[t] or tostring(t)) .. " (" .. #names .. " loại) ==")
        for _, name in ipairs(names) do
            table.insert(lines, name .. "  x" .. tostring(items[name]))
        end
    end

    for _, t in ipairs(ORDER) do addGroup(t) end
    for t in pairs(groups) do addGroup(t) end -- các loại khác nếu có

    if #lines == 0 then
        table.insert(lines, "Không đọc được đồ nào, xem lỗi ở F9")
    end
    return lines
end

-- ===== Giao diện =====
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("KhoDoGui")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "KhoDoGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 320, 0.7, 0)
frame.Position = UDim2.new(0.5, -160, 0.15, 0)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local function make(class, props)
    local obj = Instance.new(class)
    obj.Font = Enum.Font.GothamBold
    obj.TextSize = 14
    obj.TextColor3 = Color3.new(1, 1, 1)
    for key, value in pairs(props) do
        obj[key] = value
    end
    return obj
end

make("TextLabel", {
    Text = "KHO ĐỒ BLOX FRUIT", BackgroundTransparency = 1,
    Size = UDim2.new(1, -40, 0, 36), Parent = frame,
})
local closeBtn = make("TextButton", {
    Text = "X", BackgroundColor3 = Color3.fromRGB(190, 60, 60),
    Size = UDim2.new(0, 30, 0, 28), Position = UDim2.new(1, -34, 0, 4), Parent = frame,
})
local reloadBtn = make("TextButton", {
    Text = "Tải lại", BackgroundColor3 = Color3.fromRGB(50, 110, 200),
    Size = UDim2.new(0.5, -9, 0, 30), Position = UDim2.new(0, 6, 1, -36), Parent = frame,
})
local copyBtn = make("TextButton", {
    Text = "Copy", BackgroundColor3 = Color3.fromRGB(60, 150, 90),
    Size = UDim2.new(0.5, -9, 0, 30), Position = UDim2.new(0.5, 3, 1, -36), Parent = frame,
})

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -12, 1, -78)
scroll.Position = UDim2.new(0, 6, 0, 36)
scroll.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = frame

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local currentText = ""

local function refresh()
    local lines = buildLines(scan())
    currentText = table.concat(lines, "\n")

    for _, child in ipairs(scroll:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end

    for i, line in ipairs(lines) do
        print(line)
        make("TextLabel", {
            Text = "  " .. line, LayoutOrder = i, BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, Size = UDim2.new(1, -8, 0, 20),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = line:sub(1, 2) == "==" and Color3.fromRGB(255, 210, 80) or Color3.new(1, 1, 1),
            Parent = scroll,
        })
    end
end

closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)
reloadBtn.MouseButton1Click:Connect(refresh)
copyBtn.MouseButton1Click:Connect(function()
    if setclipboard then
        setclipboard(currentText)
        copyBtn.Text = "Đã copy!"
    else
        copyBtn.Text = "Không hỗ trợ"
    end
    task.wait(1.5)
    copyBtn.Text = "Copy"
end)

refresh()
