--!strict
-- Studio Lite Helper Roblox Studio plugin.
-- Install as a local Studio plugin. This plugin never executes remote source code.
-- It applies only typed, allow-listed operations that have been explicitly approved
-- in the desktop/mobile companion review UI.

local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local Selection = game:GetService("Selection")
local LogService = game:GetService("LogService")
local RunService = game:GetService("RunService")

local BASE_URL = "http://127.0.0.1:43821"
local TOKEN_SETTING = "StudioLiteHelperBridgeToken"
local MAX_SNAPSHOT_ITEMS = 2000
local MAX_SNAPSHOT_DEPTH = 6
local MAX_LOG_BATCH = 80

local toolbar = plugin:CreateToolbar("Studio Lite Helper")
local toggleButton = toolbar:CreateButton("StudioLiteToggle", "Open Studio Lite Helper", "")
toggleButton.ClickableWhenViewportHidden = true

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Right,
    false,
    false,
    370,
    510,
    300,
    360
)
local widget = plugin:CreateDockWidgetPluginGuiAsync("StudioLiteHelperWidgetV2", widgetInfo)
widget.Title = "Studio Lite Helper"

local root = Instance.new("Frame")
root.Name = "Root"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = Color3.fromRGB(20, 27, 39)
root.BorderSizePixel = 0
root.Parent = widget

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 12)
padding.PaddingBottom = UDim.new(0, 12)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.Parent = root

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 9)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = root

local function makeLabel(text, height, order)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, 0, 0, height)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextColor3 = Color3.fromRGB(220, 229, 243)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextWrapped = true
    label.Text = text
    label.LayoutOrder = order
    label.Parent = root
    return label
end

local function makeButton(text, order)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 34)
    button.BackgroundColor3 = Color3.fromRGB(44, 64, 101)
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 12
    button.TextColor3 = Color3.fromRGB(245, 248, 255)
    button.Text = text
    button.LayoutOrder = order
    button.Parent = root
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = button
    return button
end

local title = makeLabel("Connect Studio to your desktop helper.", 30, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 14

local tokenBox = Instance.new("TextBox")
tokenBox.Size = UDim2.new(1, 0, 0, 34)
tokenBox.BackgroundColor3 = Color3.fromRGB(11, 17, 27)
tokenBox.BorderSizePixel = 0
tokenBox.Font = Enum.Font.Code
tokenBox.TextSize = 11
tokenBox.TextColor3 = Color3.fromRGB(205, 220, 247)
tokenBox.PlaceholderText = "Paste local bridge token from desktop Settings"
tokenBox.ClearTextOnFocus = false
tokenBox.TextXAlignment = Enum.TextXAlignment.Left
tokenBox.Text = tostring(plugin:GetSetting(TOKEN_SETTING) or "")
tokenBox.LayoutOrder = 2
tokenBox.Parent = root
local tokenCorner = Instance.new("UICorner")
tokenCorner.CornerRadius = UDim.new(0, 7)
tokenCorner.Parent = tokenBox

local saveButton = makeButton("Save local bridge token", 3)
local connectButton = makeButton("Check desktop connection", 4)
local snapshotButton = makeButton("Refresh DataModel snapshot", 5)
local scriptButton = makeButton("Inspect selected script", 6)
local applyButton = makeButton("Apply approved change batch", 7)
local status = makeLabel("Bridge: not checked", 44, 8)
status.TextColor3 = Color3.fromRGB(154, 177, 216)
local detail = makeLabel(
    "Changes are previewed and approved in the desktop/mobile helper before this plugin can apply them.",
    60,
    9
)
detail.TextColor3 = Color3.fromRGB(154, 166, 186)

local function getToken()
    local value = tostring(plugin:GetSetting(TOKEN_SETTING) or "")
    if value == "" then
        error("Paste the bridge token from the desktop helper Settings tab.")
    end
    return value
end

local function request(method, path, payload)
    local token = getToken()
    local headers = {
        ["X-Studio-Lite-Token"] = token,
        ["Content-Type"] = "application/json",
        ["Accept"] = "application/json",
    }
    local options = {
        Url = BASE_URL .. path,
        Method = method,
        Headers = headers,
    }
    if payload ~= nil then
        options.Body = HttpService:JSONEncode(payload)
    end

    local ok, response = pcall(function()
        return HttpService:RequestAsync(options)
    end)
    if not ok then
        error("Could not reach desktop helper. Check that it is running and allow this plugin to communicate with localhost. " .. tostring(response))
    end
    if not response.Success then
        error("Desktop bridge returned HTTP " .. tostring(response.StatusCode) .. ": " .. tostring(response.StatusMessage))
    end
    if response.Body == "" then
        return nil
    end
    return HttpService:JSONDecode(response.Body)
end

local function getPathSegments(instance)
    local result = {}
    local current = instance
    while current and current ~= game do
        local parent = current.Parent
        if parent == nil then
            break
        end
        local ordinal = 0
        for _, sibling in ipairs(parent:GetChildren()) do
            if sibling.Name == current.Name and sibling.ClassName == current.ClassName then
                ordinal += 1
            end
            if sibling == current then
                break
            end
        end
        table.insert(result, 1, {
            name = current.Name,
            className = current.ClassName,
            ordinal = math.max(1, ordinal),
        })
        current = parent
    end
    return result
end

local function resolvePath(path)
    local current = game
    for _, segment in ipairs(path) do
        local matching = {}
        for _, child in ipairs(current:GetChildren()) do
            if child.Name == segment.name and child.ClassName == segment.className then
                table.insert(matching, child)
            end
        end
        current = matching[segment.ordinal or 1]
        if current == nil then
            error("Instance path no longer resolves: " .. tostring(segment.name))
        end
    end
    return current
end

local function captureSnapshot()
    local queue = {}
    for _, child in ipairs(game:GetChildren()) do
        table.insert(queue, { instance = child, depth = 0 })
    end

    local entries = {}
    local cursor = 1
    local truncated = false
    while cursor <= #queue do
        if #entries >= MAX_SNAPSHOT_ITEMS then
            truncated = true
            break
        end
        local item = queue[cursor]
        cursor += 1
        local instance = item.instance
        table.insert(entries, {
            name = instance.Name,
            className = instance.ClassName,
            path = getPathSegments(instance),
            depth = item.depth,
        })

        if item.depth < MAX_SNAPSHOT_DEPTH then
            for _, child in ipairs(instance:GetChildren()) do
                table.insert(queue, { instance = child, depth = item.depth + 1 })
            end
        elseif #instance:GetChildren() > 0 then
            truncated = true
        end
    end

    return {
        placeId = tostring(game.PlaceId),
        gameName = tostring(game.Name),
        truncated = truncated,
        instances = entries,
    }
end

local function sendHeartbeat()
    return request("POST", "/v1/plugin/heartbeat", {
        studioVersion = version(),
        placeId = tostring(game.PlaceId),
        gameName = tostring(game.Name),
    })
end

local function refreshSnapshot()
    local snapshot = captureSnapshot()
    local response = request("POST", "/v1/plugin/snapshot", snapshot)
    status.Text = "Snapshot sent: " .. tostring(#snapshot.instances) .. " instances."
    return response
end

local function inspectSelectedScript()
    local selected = Selection:Get()
    local target = selected[1]
    if target == nil or not target:IsA("LuaSourceContainer") then
        error("Select a Script, LocalScript or ModuleScript first.")
    end

    local ok, source = pcall(function()
        return target.Source
    end)
    if not ok then
        error("Roblox Studio did not allow reading this script source.")
    end

    request("POST", "/v1/plugin/selected-script", {
        name = target.Name,
        className = target.ClassName,
        path = getPathSegments(target),
        source = source,
    })
    status.Text = "Selected script sent to desktop for review."
end

local ALLOWED_CLASSES = {
    Folder = true, Model = true, Part = true, MeshPart = true,
    Script = true, LocalScript = true, ModuleScript = true,
    ScreenGui = true, Frame = true, TextLabel = true, TextButton = true,
    StringValue = true, BoolValue = true, NumberValue = true,
}

local ALLOWED_PROPERTIES = {
    Name = true, Anchored = true, CanCollide = true, Transparency = true,
    Size = true, Position = true, Color = true, Material = true, Text = true,
    Visible = true, Enabled = true, BackgroundColor3 = true, TextColor3 = true,
}

local function convertPropertyValue(property, value)
    if property == "Size" or property == "Position" then
        if type(value) ~= "table" then
            error(property .. " requires an object with x, y and z.")
        end
        return Vector3.new(value.x or value.X or 0, value.y or value.Y or 0, value.z or value.Z or 0)
    elseif property == "Color" or property == "BackgroundColor3" or property == "TextColor3" then
        if type(value) ~= "table" then
            error(property .. " requires an object with r, g and b.")
        end
        return Color3.new(value.r or value.R or 0, value.g or value.G or 0, value.b or value.B or 0)
    elseif property == "Material" then
        if type(value) ~= "string" or Enum.Material[value] == nil then
            error("Unknown material value.")
        end
        return Enum.Material[value]
    end
    return value
end

local function applyOperation(operation)
    local kind = operation.kind
    if kind == "create_instance" then
        if not ALLOWED_CLASSES[operation.className] then
            error("Class is not allowed: " .. tostring(operation.className))
        end
        local parent = resolvePath(operation.parentPath or {})
        local created = Instance.new(operation.className)
        created.Name = operation.name
        created.Parent = parent
    elseif kind == "destroy_instance" then
        local target = resolvePath(operation.path)
        target:Destroy()
    elseif kind == "set_property" then
        if not ALLOWED_PROPERTIES[operation.property] then
            error("Property is not allowed: " .. tostring(operation.property))
        end
        local target = resolvePath(operation.path)
        target[operation.property] = convertPropertyValue(operation.property, operation.value)
    elseif kind == "set_attribute" then
        local target = resolvePath(operation.path)
        target:SetAttribute(operation.name, operation.value)
    elseif kind == "add_tag" then
        CollectionService:AddTag(resolvePath(operation.path), operation.tag)
    elseif kind == "remove_tag" then
        CollectionService:RemoveTag(resolvePath(operation.path), operation.tag)
    elseif kind == "update_script_source" then
        local target = resolvePath(operation.path)
        if not target:IsA("LuaSourceContainer") then
            error("Target is not a script container.")
        end
        target.Source = operation.source
    else
        error("Unknown operation kind: " .. tostring(kind))
    end
end

local function applyApprovedBatch()
    if RunService:IsRunning() then
        error("Stop the playtest before applying Studio edits.")
    end
    local approvals = request("GET", "/v1/plugin/approved")
    if type(approvals) ~= "table" or #approvals == 0 then
        status.Text = "No approved change batches are waiting."
        return
    end

    local approval = approvals[1]
    local operations = approval.operations
    if type(operations) ~= "table" or #operations == 0 or #operations > 50 then
        error("The approved operation batch is empty or exceeds the 50-operation limit.")
    end

    local recording = ChangeHistoryService:TryBeginRecording(
        "StudioLiteHelper.ApplyApprovedBatch",
        "Studio Lite Helper: " .. tostring(approval.id)
    )
    if not recording then
        error("Studio could not begin an undoable recording. Check that no other plugin recording is active.")
    end

    local success = true
    local failureMessage = nil
    for index, operation in ipairs(operations) do
        local ok, err = pcall(applyOperation, operation)
        if not ok then
            success = false
            failureMessage = "Operation " .. tostring(index) .. " failed: " .. tostring(err)
            break
        end
    end

    if success then
        ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
        request("POST", "/v1/plugin/complete/" .. approval.id, {
            applied = true,
            message = "Applied " .. tostring(#operations) .. " approved operations.",
        })
        status.Text = "Approved batch applied. Use Studio Undo to reverse it."
    else
        ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
        request("POST", "/v1/plugin/complete/" .. approval.id, {
            applied = false,
            message = failureMessage,
        })
        error(failureMessage)
    end
end

local pendingLogs = {}
LogService.MessageOut:Connect(function(message, messageType)
    table.insert(pendingLogs, {
        timestampUnix = os.time(),
        messageType = tostring(messageType),
        message = string.sub(tostring(message), 1, 2000),
    })
    while #pendingLogs > MAX_LOG_BATCH do
        table.remove(pendingLogs, 1)
    end
end)

local function runUiAction(labelText, callback)
    local ok, result = pcall(callback)
    if ok then
        status.Text = labelText
        detail.Text = tostring(result or "Request completed.")
    else
        status.Text = labelText .. " failed."
        detail.Text = tostring(result)
        warn("[Studio Lite Helper] " .. tostring(result))
    end
end

saveButton.MouseButton1Click:Connect(function()
    local value = string.gsub(tokenBox.Text, "%s+", "")
    if #value < 24 or #value > 100 then
        status.Text = "Token must be a valid desktop bridge token."
        return
    end
    plugin:SetSetting(TOKEN_SETTING, value)
    status.Text = "Token saved to this Studio plugin's settings."
end)

connectButton.MouseButton1Click:Connect(function()
    runUiAction("Checking bridge…", function()
        local health = request("GET", "/health")
        sendHeartbeat()
        return "Connected. Protocol " .. tostring(health.protocolVersion)
    end)
end)

snapshotButton.MouseButton1Click:Connect(function()
    runUiAction("Capturing DataModel…", refreshSnapshot)
end)

scriptButton.MouseButton1Click:Connect(function()
    runUiAction("Inspecting selected script…", inspectSelectedScript)
end)

applyButton.MouseButton1Click:Connect(function()
    runUiAction("Checking approved changes…", applyApprovedBatch)
end)

toggleButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)

-- Reconnect and log streaming are bounded and best-effort. They do not execute edits.
task.spawn(function()
    while plugin do
        task.wait(5)
        local token = plugin:GetSetting(TOKEN_SETTING)
        if type(token) == "string" and token ~= "" then
            pcall(sendHeartbeat)
            if #pendingLogs > 0 then
                local batch = {}
                local amount = math.min(#pendingLogs, MAX_LOG_BATCH)
                for index = 1, amount do
                    table.insert(batch, pendingLogs[index])
                end
                local ok = pcall(function()
                    request("POST", "/v1/plugin/logs", { entries = batch })
                end)
                if ok then
                    for _ = 1, amount do
                        table.remove(pendingLogs, 1)
                    end
                end
            end
        end
    end
end)

plugin.Unloading:Connect(function()
    -- No long-lived recordings or background jobs are left active by this plugin.
end)
