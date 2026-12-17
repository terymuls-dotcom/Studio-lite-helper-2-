--!strict
-- Studio Lite Helper in-game bridge prototype.
-- Install as a LocalScript under StarterPlayerScripts in a project you own.
-- This is NOT a desktop Roblox Studio plugin and does not access external apps.
-- Data transfer is explicit: paste a JSON package from Studio Lite Helper.
--
-- Supported package:
-- {
--   "version": 1,
--   "operations": [
--     {"type":"create_part","name":"HelperPart","size":[4,1,4],
--      "position":[0,5,0],"color":[0.2,0.6,1],"anchored":true}
--   ]
-- }
--
-- Created parts exist in the running experience only. They are not saved back
-- into the editable place automatically.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MAX_OPERATIONS = 20
local MAX_TEXT_LENGTH = 12000

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "StudioLiteHelperBridge"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0.88, 0, 0, 330)
panel.Position = UDim2.new(0.06, 0, 0.5, -165)
panel.BackgroundColor3 = Color3.fromRGB(24, 30, 43)
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -48, 0, 38)
title.Position = UDim2.fromOffset(14, 8)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(240, 245, 255)
title.Text = "Studio Lite Helper Bridge"
title.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(30, 30)
close.Position = UDim2.new(1, -38, 0, 8)
close.Text = "×"
close.TextSize = 22
close.Font = Enum.Font.Gotham
close.TextColor3 = Color3.new(1, 1, 1)
close.BackgroundColor3 = Color3.fromRGB(65, 76, 98)
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 7)
close.Activated:Connect(function() gui.Enabled = false end)

local instructions = Instance.new("TextLabel")
instructions.Size = UDim2.new(1, -28, 0, 38)
instructions.Position = UDim2.fromOffset(14, 48)
instructions.BackgroundTransparency = 1
instructions.Font = Enum.Font.Gotham
instructions.TextSize = 11
instructions.TextWrapped = true
instructions.TextXAlignment = Enum.TextXAlignment.Left
instructions.TextColor3 = Color3.fromRGB(183, 196, 218)
instructions.Text = "Paste a version 1 JSON package from Studio Lite Helper. Only approved create_part actions are supported."
instructions.Parent = panel

local input = Instance.new("TextBox")
input.Name = "PackageInput"
input.Size = UDim2.new(1, -28, 0, 150)
input.Position = UDim2.fromOffset(14, 92)
input.BackgroundColor3 = Color3.fromRGB(12, 17, 27)
input.TextColor3 = Color3.fromRGB(225, 235, 250)
input.PlaceholderColor3 = Color3.fromRGB(130, 145, 168)
input.PlaceholderText = "Paste JSON package here..."
input.Text = ""
input.ClearTextOnFocus = false
input.MultiLine = true
input.TextWrapped = false
input.TextXAlignment = Enum.TextXAlignment.Left
input.TextYAlignment = Enum.TextYAlignment.Top
input.Font = Enum.Font.Code
input.TextSize = 12
input.Parent = panel
Instance.new("UICorner", input).CornerRadius = UDim.new(0, 8)

local apply = Instance.new("TextButton")
apply.Size = UDim2.new(1, -28, 0, 38)
apply.Position = UDim2.fromOffset(14, 252)
apply.BackgroundColor3 = Color3.fromRGB(55, 105, 180)
apply.TextColor3 = Color3.new(1, 1, 1)
apply.Font = Enum.Font.GothamBold
apply.TextSize = 13
apply.Text = "Validate and build"
apply.Parent = panel
Instance.new("UICorner", apply).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -28, 0, 28)
status.Position = UDim2.fromOffset(14, 294)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(185, 200, 225)
status.Text = "Ready. Nothing has been changed."
status.Parent = panel

local function vector3FromArray(value, label, minValue, maxValue)
    if type(value) ~= "table" or #value ~= 3 then
        error(label .. " must be an array of three numbers.")
    end
    for index = 1, 3 do
        if type(value[index]) ~= "number" or value[index] ~= value[index]
            or value[index] < minValue or value[index] > maxValue then
            error(label .. " contains an invalid number.")
        end
    end
    return Vector3.new(value[1], value[2], value[3])
end

local function applyPackage(package)
    if type(package) ~= "table" or package.version ~= 1 then
        error("Unsupported package. Expected version 1.")
    end
    if type(package.operations) ~= "table" or #package.operations < 1
        or #package.operations > MAX_OPERATIONS then
        error("Package must contain 1 to " .. MAX_OPERATIONS .. " operations.")
    end

    -- Validate every operation before creating anything.
    local prepared = {}
    for index, operation in ipairs(package.operations) do
        if type(operation) ~= "table" or operation.type ~= "create_part" then
            error("Operation " .. index .. ": only create_part is supported.")
        end
        if type(operation.name) ~= "string" or #operation.name < 1 or #operation.name > 40 then
            error("Operation " .. index .. ": name must be 1 to 40 characters.")
        end
        local size = vector3FromArray(operation.size, "size", 0.2, 100)
        local position = vector3FromArray(operation.position, "position", -10000, 10000)
        local color = vector3FromArray(operation.color, "color", 0, 1)
        if operation.anchored ~= nil and type(operation.anchored) ~= "boolean" then
            error("Operation " .. index .. ": anchored must be true or false.")
        end
        table.insert(prepared, {
            name = operation.name,
            size = size,
            position = position,
            color = Color3.new(color.X, color.Y, color.Z),
            anchored = operation.anchored ~= false,
        })
    end

    local folder = workspace:FindFirstChild("StudioLiteHelperRuntimeBuild")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "StudioLiteHelperRuntimeBuild"
        folder.Parent = workspace
    end

    for _, item in ipairs(prepared) do
        local part = Instance.new("Part")
        part.Name = item.name
        part.Size = item.size
        part.Position = item.position
        part.Color = item.color
        part.Anchored = item.anchored
        part.Parent = folder
    end
    return #prepared
end

apply.Activated:Connect(function()
    if #input.Text > MAX_TEXT_LENGTH then
        status.Text = "Package is too large. Limit: " .. MAX_TEXT_LENGTH .. " characters."
        return
    end
    local decodedOk, package = pcall(function()
        return HttpService:JSONDecode(input.Text)
    end)
    if not decodedOk then
        status.Text = "Invalid JSON. Check the package and try again."
        return
    end
    local ok, result = pcall(applyPackage, package)
    if ok then
        status.Text = "Built " .. tostring(result) .. " part(s) in the running game."
    else
        status.Text = "Not applied: " .. tostring(result)
    end
end)
