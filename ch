-- Blox Fruits: đọc kho đồ từ bảng Items đang hiện trên màn hình
-- Không gọi lệnh nào lên server, chỉ đọc chữ trong giao diện.

local Players = game:GetService("Players")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("KhoDoGui")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "KhoDoGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Size = UDim2.new(0, 300, 0, 36)
button.Position = UDim2.new(0.5, -150, 0, 4)
button.BackgroundColor3 = Color3.fromRGB(60, 150, 90)
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextSize = 14
button.Text = "Mở Items rồi cuộn hết kho"
button.Parent = gui

local found = {} -- found[tên khung cuộn][chữ trong 1 ô] = true
local total = 0

local function isShown(obj)
    while obj and obj ~= playerGui do
        if obj:IsA("GuiObject") and not obj.Visible then return false end
        if obj:IsA("ScreenGui") and not obj.Enabled then return false end
        obj = obj.Parent
    end
    return true
end

local function isNumber(s)
    return s:match("^[xX]?%s*[%d%.,]+%s*$") ~= nil
end

local function scan()
    local tiles = {} -- gom chữ theo từng ô đồ

    for _, obj in ipairs(playerGui:GetDescendants()) do
        if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and not obj:IsDescendantOf(gui) then
            local scroll = obj:FindFirstAncestorWhichIsA("ScrollingFrame")
            local text = obj.ContentText
            if scroll and text ~= "" and isShown(obj) then
                local key = obj.Parent == scroll and obj or obj.Parent
                tiles[key] = tiles[key] or { scroll = scroll, texts = {} }
                if not table.find(tiles[key].texts, text) then
                    table.insert(tiles[key].texts, text)
                end
            end
        end
    end

    for _, tile in pairs(tiles) do
        -- tên đứng trước, số lượng đứng sau
        table.sort(tile.texts, function(a, b)
            local na, nb = isNumber(a), isNumber(b)
            if na ~= nb then return nb end
            return a < b
        end)

        local path = tile.scroll:GetFullName():match("PlayerGui%.(.*)") or tile.scroll.Name
        local line = table.concat(tile.texts, " | ")
        found[path] = found[path] or {}
        if not found[path][line] then
            found[path][line] = true
            total = total + 1
        end
    end
end

local running = true

button.MouseButton1Click:Connect(function()
    if not running then
        gui:Destroy()
        return
    end
    running = false

    local out = {}
    for path, lines in pairs(found) do
        table.insert(out, "== " .. path .. " ==")
        local sorted = {}
        for line in pairs(lines) do
            table.insert(sorted, line)
        end
        table.sort(sorted)
        for _, line in ipairs(sorted) do
            table.insert(out, line)
        end
    end

    for _, line in ipairs(out) do
        print(line)
    end

    if total == 0 then
        button.Text = "Không đọc được ô nào, bấm để đóng"
    elseif setclipboard then
        setclipboard(table.concat(out, "\n"))
        button.Text = "Đã copy! Bấm để đóng"
    else
        button.Text = "Xem kết quả ở F9, bấm để đóng"
    end
end)

while running and gui.Parent do
    scan()
    if running then
        button.Text = "Cuộn hết kho rồi bấm đây (" .. total .. " ô)"
    end
    task.wait(0.3)
end
