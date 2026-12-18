--!strict
-- Studio Lite Helper NEXT
-- A new plugin implementation with a tabbed workspace and a separate widget identity.
-- AI handoff is user-mediated through the Helper Android app.

local HttpService = game:GetService("HttpService")
local Selection = game:GetService("Selection")
local BRIDGE = "http://127.0.0.1:8765"
local MAX_SOURCE = 100000

local toolbar = plugin:CreateToolbar("Helper NEXT")
local toggle = toolbar:CreateButton("HelperNext", "Open Studio Lite Helper NEXT", "")
toggle.ClickableWhenViewportHidden = true

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Float, true, false, 520, 720, 340, 420
)
local widget = plugin:CreateDockWidgetPluginGuiAsync("StudioLiteHelperNEXT_2026", widgetInfo)
widget.Title = "Studio Lite Helper NEXT"

local C = {
    bg = Color3.fromRGB(13, 18, 29),
    panel = Color3.fromRGB(23, 31, 47),
    field = Color3.fromRGB(8, 13, 22),
    line = Color3.fromRGB(48, 64, 88),
    blue = Color3.fromRGB(52, 112, 190),
    blue2 = Color3.fromRGB(37, 73, 122),
    white = Color3.fromRGB(239, 244, 252),
    muted = Color3.fromRGB(157, 174, 198),
    green = Color3.fromRGB(110, 220, 160),
    orange = Color3.fromRGB(255, 195, 105),
    red = Color3.fromRGB(255, 120, 120),
}

local function new(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props) do
        (object :: any)[key] = value
    end
    object.Parent = parent
    return object
end

local shell = new("Frame", {
    Name = "NextShell", Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = C.bg, BorderSizePixel = 0,
}, widget)

local top = new("Frame", {
    Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
}, shell)

new("TextLabel", {
    Position = UDim2.fromOffset(16, 7), Size = UDim2.new(1, -80, 0, 24),
    BackgroundTransparency = 1, Text = "STUDIO LITE HELPER  /  NEXT",
    Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = C.white,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local stateLabel = new("TextLabel", {
    Position = UDim2.fromOffset(16, 32), Size = UDim2.new(1, -32, 0, 18),
    BackgroundTransparency = 1, Text = "● Offline until connected",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.orange,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local body = new("Frame", {
    Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -58),
    BackgroundTransparency = 1,
}, shell)

local nav = new("Frame", {
    Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 10),
    BackgroundTransparency = 1,
}, body)
local navLayout = new("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
}, nav)

local pages = {}
local navButtons = {}
local activePage = "Build"

local function makePage(name)
    local page = new("ScrollingFrame", {
        Name = name .. "Page", Position = UDim2.fromOffset(12, 60),
        Size = UDim2.new(1, -24, 1, -72), BackgroundColor3 = C.panel,
        BorderSizePixel = 0, ScrollBarThickness = 6,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    }, body)
    new("UIPadding", {
        PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14),
        PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
    }, page)
    new("UIListLayout", {
        Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    pages[name] = page
    return page
end

local function addLabel(parent, text, order, height)
    return new("TextLabel", {
        LayoutOrder = order, Size = UDim2.new(1, 0, 0, height or 28),
        BackgroundTransparency = 1, Text = text, TextWrapped = true,
        Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.white,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
end

local function addButton(parent, text, order, callback, secondary)
    local button = new("TextButton", {
        LayoutOrder = order, Size = UDim2.new(1, 0, 0, 42),
        BackgroundColor3 = secondary and C.blue2 or C.blue,
        BorderSizePixel = 0, AutoButtonColor = true, Text = text,
        Font = Enum.Font.GothamSemibold, TextSize = 12,
        TextColor3 = C.white,
    }, parent)
    button.Activated:Connect(callback)
    return button
end

local function addInput(parent, hint, order, height, multiline)
    return new("TextBox", {
        LayoutOrder = order, Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = C.field, BorderSizePixel = 0,
        ClearTextOnFocus = false, Text = "", PlaceholderText = hint,
        PlaceholderColor3 = C.muted, TextColor3 = C.white,
        Font = Enum.Font.Code, TextSize = 13, TextWrapped = not multiline,
        MultiLine = multiline == true, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
    }, parent)
end

for _, name in ipairs({"Build", "Bridge", "Code"}) do
    local b = new("TextButton", {
        Size = UDim2.new(1/3, -5, 1, 0), BackgroundColor3 = C.blue2,
        BorderSizePixel = 0, Text = name, TextColor3 = C.white,
        Font = Enum.Font.GothamBold, TextSize = 12,
    }, nav)
    navButtons[name] = b
    b.Activated:Connect(function()
        activePage = name
        for pageName, page in pairs(pages) do
            page.Visible = pageName == name
            navButtons[pageName].BackgroundColor3 = pageName == name and C.blue or C.blue2
        end
    end)
end

local buildPage = makePage("Build")
local bridgePage = makePage("Bridge")
local codePage = makePage("Code")

local taskBox = addInput(buildPage, "Describe what you want to create in Roblox...", 1, 110, true)
local buildNote = addLabel(buildPage,
    "Workflow: send a task to Helper, open your chosen AI app yourself, then import its answer in Helper.", 2, 52)
local buildStatus = addLabel(buildPage, "Ready for a task.", 3, 38)

local bridgeStatus = addLabel(bridgePage, "Bridge status: not checked.", 1, 42)
local bridgeDetails = addLabel(bridgePage,
    "The Android Helper app must be open. This plugin attempts a loopback HTTP connection to 127.0.0.1:8765. Mobile Studio may block this API or address.", 2, 86)

local sourceBox = addInput(codePage, "Paste or retrieve AI-generated Luau here...", 1, 300, true)
sourceBox.TextYAlignment = Enum.TextYAlignment.Top
local codeStatus = addLabel(codePage, "No code loaded.", 2, 42)

local selectedType = "Script"
local typeLabel = addLabel(codePage, "Insert type: Script", 3, 24)
local typeRow = new("Frame", {
    LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 38),
    BackgroundTransparency = 1,
}, codePage)
new("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
}, typeRow)

for _, kind in ipairs({"Script", "LocalScript", "ModuleScript"}) do
    local b = new("TextButton", {
        Size = UDim2.new(1/3, -5, 1, 0), BackgroundColor3 = kind == selectedType and C.blue or C.blue2,
        BorderSizePixel = 0, Text = kind, TextColor3 = C.white,
        Font = Enum.Font.GothamSemibold, TextSize = 10,
    }, typeRow)
    b.Activated:Connect(function()
        selectedType = kind
        typeLabel.Text = "Insert type: " .. kind
        for _, child in ipairs(typeRow:GetChildren()) do
            if child:IsA("TextButton") then
                child.BackgroundColor3 = child.Text == kind and C.blue or C.blue2
            end
        end
    end)
end

local function setState(message, color)
    stateLabel.Text = "● " .. message
    stateLabel.TextColor3 = color or C.muted
end

local function request(path, method, payload)
    local options = {
        Url = BRIDGE .. path,
        Method = method,
        Headers = {["Content-Type"] = "application/json"},
    }
    if payload then options.Body = HttpService:JSONEncode(payload) end

    local ok, response = pcall(function()
        return HttpService:RequestAsync(options)
    end)
    if not ok then
        setState("Connection error", C.red)
        return nil, tostring(response)
    end
    if not response.Success then
        setState("HTTP " .. tostring(response.StatusCode), C.red)
        return nil, response.Body
    end
    local decodedOk, decoded = pcall(function()
        return HttpService:JSONDecode(response.Body)
    end)
    if not decodedOk or type(decoded) ~= "table" then
        setState("Invalid bridge response", C.red)
        return nil, "Bridge did not return valid JSON"
    end
    return decoded, nil
end

addButton(bridgePage, "TEST CONNECTION", 3, function()
    local result, err = request("/health", "GET")
    if result and result.ok then
        bridgeStatus.Text = "Bridge status: CONNECTED"
        setState("Connected to Helper app", C.green)
    else
        bridgeStatus.Text = "Bridge status: unavailable. " .. tostring(err or "")
    end
end, true)

addButton(buildPage, "SEND TASK TO HELPER", 4, function()
    local task = string.gsub(taskBox.Text, "^%s*(.-)%s*$", "%1")
    if task == "" then
        buildStatus.Text = "Enter a task first."
        return
    end
    if #task > 12000 then
        buildStatus.Text = "Task exceeds the 12,000 character limit."
        return
    end
    local result, err = request("/plugin/task", "POST", {
        task = "Create Roblox Luau for this request. State the correct script type and setup steps. Request: " .. task,
    })
    if result and result.accepted then
        buildStatus.Text = "Task sent. Continue in Helper's AI Handoff screen."
        setState("Task delivered", C.green)
    else
        buildStatus.Text = "Could not send task: " .. tostring(err or "unknown error")
    end
end)

addButton(bridgePage, "FETCH AI RESPONSE", 4, function()
    local result, err = request("/plugin/result", "GET")
    if result and result.ready and type(result.code) == "string" then
        sourceBox.Text = result.code
        codeStatus.Text = "Response received. Review before inserting."
        setState("Response received", C.green)
        activePage = "Code"
        for name, page in pairs(pages) do
            page.Visible = name == "Code"
            navButtons[name].BackgroundColor3 = name == "Code" and C.blue or C.blue2
        end
    elseif result and result.ready == false then
        bridgeStatus.Text = "No response queued. Import AI text in Helper first."
    else
        bridgeStatus.Text = "Fetch failed: " .. tostring(err or "unknown error")
    end
end)

addButton(codePage, "CHECK SOURCE", 5, function()
    local source = sourceBox.Text
    if source == "" or not string.find(source, "%S") then
        codeStatus.Text = "Editor is empty."
        return
    end
    if #source > MAX_SOURCE then
        codeStatus.Text = "Source is too large (100,000 character limit)."
        return
    end
    local warnings = {}
    if string.find(source, "loadstring%s*%(") then table.insert(warnings, "loadstring detected") end
    if string.find(source, "TODO") then table.insert(warnings, "TODO marker detected") end
    if #warnings > 0 then
        codeStatus.Text = "Review warnings: " .. table.concat(warnings, ", ")
        setState("Manual review needed", C.orange)
    else
        codeStatus.Text = "Basic text checks passed. This is not a full Luau security or syntax audit."
        setState("Source checked", C.green)
    end
end, true)

addButton(codePage, "INSERT REVIEWED SOURCE", 6, function()
    local source = sourceBox.Text
    if source == "" or not string.find(source, "%S") then
        codeStatus.Text = "Nothing to insert."
        return
    end
    if #source > MAX_SOURCE then
        codeStatus.Text = "Source exceeds the size limit."
        return
    end

    local ok, err = pcall(function()
        local parent
        local instance
        if selectedType == "Script" then
            parent = game:GetService("ServerScriptService")
            instance = Instance.new("Script")
        elseif selectedType == "LocalScript" then
            local starterPlayer = game:GetService("StarterPlayer")
            parent = starterPlayer:FindFirstChild("StarterPlayerScripts")
            if not parent then
                parent = Instance.new("StarterPlayerScripts")
                parent.Parent = starterPlayer
            end
            instance = Instance.new("LocalScript")
        else
            parent = game:GetService("ReplicatedStorage")
            instance = Instance.new("ModuleScript")
        end
        instance.Name = "HelperNext_" .. selectedType
        instance.Source = source
        instance.Parent = parent
        Selection:Set({instance})
    end)

    if ok then
        codeStatus.Text = "Inserted into the selected destination. Inspect it in Explorer."
        setState("Code inserted", C.green)
    else
        codeStatus.Text = "Insert failed: " .. tostring(err)
        setState("Insert failed", C.red)
    end
end)

addButton(codePage, "CLEAR EDITOR", 7, function()
    sourceBox.Text = ""
    codeStatus.Text = "Editor cleared."
end, true)

for name, page in pairs(pages) do
    page.Visible = name == "Build"
    navButtons[name].BackgroundColor3 = name == "Build" and C.blue or C.blue2
end

toggle.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)

setState("NEXT plugin loaded", C.green)
