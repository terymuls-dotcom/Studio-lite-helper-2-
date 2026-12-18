import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const String mobileStudioPluginSource = r'''--!strict
-- Studio Lite Helper: mobile-friendly plugin UI with a manual AI handoff.
-- The host application's native dock title bar controls moving/resizing the widget.
-- AI apps are opened by the user; this plugin does not read other apps or bypass permissions.

local HttpService = game:GetService("HttpService")
local BRIDGE_URL = "http://127.0.0.1:8765"
local MAX_CODE_LENGTH = 100000
local HISTORY_LIMIT = 8

local toolbar = plugin:CreateToolbar("Studio Lite Helper")
local openButton = toolbar:CreateButton("OpenHelper", "Open Studio Lite Helper", "")
openButton.ClickableWhenViewportHidden = true

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Float,
    true,
    false,
    430,
    680,
    300,
    360
)

local widget = plugin:CreateDockWidgetPluginGuiAsync(
    "StudioLiteHelperMobileV2",
    widgetInfo
)
widget.Title = "Studio Lite Helper"

local COLORS = {
    background = Color3.fromRGB(17, 23, 35),
    panel = Color3.fromRGB(25, 34, 50),
    field = Color3.fromRGB(10, 15, 25),
    accent = Color3.fromRGB(54, 105, 174),
    accentAlt = Color3.fromRGB(42, 76, 119),
    text = Color3.fromRGB(235, 241, 250),
    muted = Color3.fromRGB(163, 178, 199),
    good = Color3.fromRGB(117, 218, 158),
    warn = Color3.fromRGB(255, 202, 112),
    bad = Color3.fromRGB(255, 128, 128),
}

local root = Instance.new("Frame")
root.Name = "HelperRoot"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = COLORS.background
root.BorderSizePixel = 0
root.Parent = widget

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 46)
header.BackgroundColor3 = COLORS.panel
header.BorderSizePixel = 0
header.Parent = root

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -54, 1, 0)
title.Position = UDim2.fromOffset(14, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.Text = "STUDIO LITE HELPER"
title.TextSize = 15
title.TextColor3 = COLORS.text
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local minimizeButton = Instance.new("TextButton")
minimizeButton.Size = UDim2.fromOffset(42, 34)
minimizeButton.Position = UDim2.new(1, -48, 0, 6)
minimizeButton.BackgroundColor3 = COLORS.accentAlt
minimizeButton.BorderSizePixel = 0
minimizeButton.Font = Enum.Font.GothamBold
minimizeButton.Text = "−"
minimizeButton.TextSize = 22
minimizeButton.TextColor3 = COLORS.text
minimizeButton.Parent = header

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Content"
scroll.Position = UDim2.fromOffset(0, 46)
scroll.Size = UDim2.new(1, 0, 1, -46)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 7
scroll.CanvasSize = UDim2.fromOffset(0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.Parent = root

local content = Instance.new("Frame")
content.Name = "ContentLayout"
content.Size = UDim2.new(1, -20, 0, 0)
content.Position = UDim2.fromOffset(10, 10)
content.BackgroundTransparency = 1
content.AutomaticSize = Enum.AutomaticSize.Y
content.Parent = scroll

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = content

local padding = Instance.new("UIPadding")
padding.PaddingBottom = UDim.new(0, 14)
padding.Parent = content

local function makeLabel(text, height, order, color, textSize)
    local item = Instance.new("TextLabel")
    item.Size = UDim2.new(1, 0, 0, height)
    item.LayoutOrder = order
    item.BackgroundTransparency = 1
    item.Font = Enum.Font.Gotham
    item.TextSize = textSize or 12
    item.TextColor3 = color or COLORS.text
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.TextYAlignment = Enum.TextYAlignment.Center
    item.TextWrapped = true
    item.Text = text
    item.Parent = content
    return item
end

local function makeButton(text, order, color)
    local item = Instance.new("TextButton")
    item.Size = UDim2.new(1, 0, 0, 40)
    item.LayoutOrder = order
    item.BackgroundColor3 = color or COLORS.accent
    item.BorderSizePixel = 0
    item.AutoButtonColor = true
    item.Font = Enum.Font.GothamSemibold
    item.TextSize = 13
    item.TextColor3 = COLORS.text
    item.TextWrapped = true
    item.Text = text
    item.Parent = content
    return item
end

local function makeTextBox(placeholder, height, order, multiLine)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, 0, 0, height)
    box.LayoutOrder = order
    box.BackgroundColor3 = COLORS.field
    box.BorderSizePixel = 0
    box.ClearTextOnFocus = false
    box.Font = Enum.Font.Code
    box.TextSize = 13
    box.TextColor3 = COLORS.text
    box.PlaceholderColor3 = COLORS.muted
    box.PlaceholderText = placeholder
    box.Text = ""
    box.TextWrapped = not multiLine
    box.MultiLine = multiLine == true
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextYAlignment = multiLine and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
    box.Parent = content
    return box
end

local function makeDivider(order)
    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, 0, 0, 1)
    line.LayoutOrder = order
    line.BackgroundColor3 = Color3.fromRGB(55, 69, 91)
    line.BorderSizePixel = 0
    line.Parent = content
end

local minimized = false
minimizeButton.MouseButton1Click:Connect(function()
    minimized = not minimized
    scroll.Visible = not minimized
    minimizeButton.Text = minimized and "+" or "−"
    root.BackgroundTransparency = 0
end)

local status = makeLabel("Status: Ready. Open the Helper app to use the bridge.", 38, 1, COLORS.muted)
status.BackgroundColor3 = COLORS.panel
status.BackgroundTransparency = 0

local function setStatus(message, color)
    status.Text = "Status: " .. message
    status.TextColor3 = color or COLORS.muted
end

makeLabel("1. DESCRIBE YOUR BUILD", 22, 2, COLORS.warn, 12)
local prompt = makeTextBox("Describe the Roblox feature, UI, map, or script you want.", 76, 3, true)

makeLabel("2. SEND TO YOUR HELPER APP", 22, 4, COLORS.warn, 12)
makeButton("Check Helper connection", 5, COLORS.accentAlt)
local sendTaskButton = makeButton("Send task to Helper app", 6)

makeDivider(7)
makeLabel("3. REVIEW AI-GENERATED LUAU", 22, 8, COLORS.warn, 12)
local code = makeTextBox("Paste the AI-generated Luau here, or retrieve it from Helper.", 250, 9, true)
code.TextYAlignment = Enum.TextYAlignment.Top

local modeLabel = makeLabel("Insert destination", 22, 10, COLORS.muted, 12)
local modeButtons = Instance.new("Frame")
modeButtons.Size = UDim2.new(1, 0, 0, 40)
modeButtons.LayoutOrder = 11
modeButtons.BackgroundTransparency = 1
modeButtons.Parent = content

local modeLayout = Instance.new("UIListLayout")
modeLayout.FillDirection = Enum.FillDirection.Horizontal
modeLayout.Padding = UDim.new(0, 6)
modeLayout.SortOrder = Enum.SortOrder.LayoutOrder
modeLayout.Parent = modeButtons

local selectedMode = "Script"
local modeControls = {}

local function setMode(mode)
    selectedMode = mode
    for name, control in pairs(modeControls) do
        control.BackgroundColor3 = name == mode and COLORS.accent or COLORS.accentAlt
    end
    modeLabel.Text = "Insert destination: " .. mode
end

for index, mode in ipairs({"Script", "LocalScript", "ModuleScript"}) do
    local control = Instance.new("TextButton")
    control.Size = UDim2.new(1 / 3, -5, 1, 0)
    control.LayoutOrder = index
    control.BackgroundColor3 = COLORS.accentAlt
    control.BorderSizePixel = 0
    control.Font = Enum.Font.GothamSemibold
    control.TextSize = 11
    control.TextColor3 = COLORS.text
    control.Text = mode
    control.Parent = modeButtons
    modeControls[mode] = control
    control.MouseButton1Click:Connect(function()
        setMode(mode)
    end)
end
setMode("Script")

local validation = makeLabel("Code check: Waiting for code.", 38, 12, COLORS.muted)
local historyLabel = makeLabel("Recent tasks: none", 52, 13, COLORS.muted)
local history = {}

local function addHistory(taskText)
    table.insert(history, 1, string.sub(taskText, 1, 110))
    while #history > HISTORY_LIMIT do
        table.remove(history)
    end
    historyLabel.Text = "Recent tasks:\n• " .. table.concat(history, "\n• ")
end

local function validateCode()
    local source = code.Text
    if source == "" then
        validation.Text = "Code check: Paste or retrieve code first."
        validation.TextColor3 = COLORS.warn
        return false
    end
    if #source > MAX_CODE_LENGTH then
        validation.Text = "Code check: Too large. Maximum is 100,000 characters."
        validation.TextColor3 = COLORS.bad
        return false
    end
    if not string.find(source, "%S") then
        validation.Text = "Code check: The editor is empty."
        validation.TextColor3 = COLORS.warn
        return false
    end

    local warnings = {}
    if string.find(source, "YOUR_") then
        table.insert(warnings, "contains placeholder text")
    end
    if string.find(source, "TODO") then
        table.insert(warnings, "contains TODO markers")
    end
    if string.find(source, "loadstring%s*%(") then
        table.insert(warnings, "uses loadstring; inspect carefully")
    end

    if #warnings > 0 then
        validation.Text = "Code check: Review required: " .. table.concat(warnings, "; ")
        validation.TextColor3 = COLORS.warn
    else
        validation.Text = "Code check: Basic checks passed. This does not prove the code is safe or error-free."
        validation.TextColor3 = COLORS.good
    end
    return true
end

local function bridgeRequest(path, method, body)
    local options = {
        Url = BRIDGE_URL .. path,
        Method = method,
        Headers = {["Content-Type"] = "application/json"},
    }

    if body ~= nil then
        options.Body = HttpService:JSONEncode(body)
    end

    local ok, response = pcall(function()
        return HttpService:RequestAsync(options)
    end)

    if not ok then
        setStatus(
            "Connection failed. Confirm the Helper app is open and HTTP requests are allowed. "
            .. tostring(response),
            COLORS.bad
        )
        return nil
    end

    if not response.Success then
        setStatus("Bridge returned HTTP " .. tostring(response.StatusCode), COLORS.bad)
        return nil
    end

    local decodedOk, decoded = pcall(function()
        return HttpService:JSONDecode(response.Body)
    end)

    if not decodedOk or type(decoded) ~= "table" then
        setStatus("Bridge response was not valid JSON.", COLORS.bad)
        return nil
    end

    return decoded
end

local connectionButton = content:FindFirstChildWhichIsA("TextButton")
if connectionButton then
    connectionButton.MouseButton1Click:Connect(function()
        local result = bridgeRequest("/health", "GET")
        if result and result.ok then
            setStatus("Connected to Studio Lite Helper.", COLORS.good)
        elseif result then
            setStatus("Unexpected health response.", COLORS.warn)
        end
    end)
end

sendTaskButton.MouseButton1Click:Connect(function()
    local taskText = string.gsub(prompt.Text, "^%s*(.-)%s*$", "%1")
    if taskText == "" then
        setStatus("Describe your task before sending it.", COLORS.warn)
        return
    end
    if #taskText > 12000 then
        setStatus("Task is too long. Keep it under 12,000 characters.", COLORS.warn)
        return
    end

    local result = bridgeRequest("/plugin/task", "POST", {
        task = "Generate Roblox Luau for this task. Return code and state whether it belongs in a Script, LocalScript, or ModuleScript. Explain setup requirements. Task: " .. taskText
    })

    if result and result.accepted then
        addHistory(taskText)
        setStatus("Task delivered. In Helper, send it to your chosen AI app, then import the answer.", COLORS.good)
    end
end)

makeButton("Get AI response from Helper", 14, COLORS.accentAlt).MouseButton1Click:Connect(function()
    local result = bridgeRequest("/plugin/result", "GET")
    if result and result.ready and type(result.code) == "string" then
        code.Text = result.code
        validateCode()
        setStatus("Response received. Review it before inserting.", COLORS.good)
    elseif result and result.ready == false then
        setStatus("No response queued. Import the AI answer in Helper, then send it to the plugin.", COLORS.warn)
    end
end)

makeButton("Check code", 15, COLORS.accentAlt).MouseButton1Click:Connect(function()
    validateCode()
end)

makeButton("Insert reviewed code", 16).MouseButton1Click:Connect(function()
    if not validateCode() then
        return
    end

    local source = code.Text
    local ok, message = pcall(function()
        local target
        local instance

        if selectedMode == "Script" then
            target = game:GetService("ServerScriptService")
            instance = Instance.new("Script")
        elseif selectedMode == "LocalScript" then
            local starterPlayer = game:GetService("StarterPlayer")
            target = starterPlayer:FindFirstChild("StarterPlayerScripts")
            if not target then
                target = Instance.new("StarterPlayerScripts")
                target.Parent = starterPlayer
            end
            instance = Instance.new("LocalScript")
        else
            target = game:GetService("ReplicatedStorage")
            instance = Instance.new("ModuleScript")
        end

        instance.Name = "HelperGenerated" .. selectedMode
        instance.Source = source
        instance.Parent = target
    end)

    if ok then
        setStatus("Inserted " .. selectedMode .. ". Review it in Explorer before running.", COLORS.good)
    else
        setStatus("Insert failed: " .. tostring(message), COLORS.bad)
    end
end)

makeButton("Clear editor", 17, COLORS.accentAlt).MouseButton1Click:Connect(function()
    code.Text = ""
    validateCode()
    setStatus("Editor cleared.")
end)

makeLabel(
    "Compatibility note: This plugin uses Roblox Studio plugin APIs and HttpService loopback requests. Mobile Studio may not support every API or localhost request. A failed connection is not proof that the Helper app is broken.",
    70,
    18,
    COLORS.muted,
    11
)

openButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)

setStatus("Ready. Use the host's dock title bar to move the plugin. The − button hides the content.", COLORS.good)


class PluginCodeScreen extends StatelessWidget {
  const PluginCodeScreen({super.key});

  static const String _geminiPrompt =
      'Convert the following Roblox Studio plugin source code into a valid downloadable .lua file. Preserve the code exactly. Do not rewrite, simplify, or omit any lines. Name the file StudioLiteHelper.plugin.lua. If you cannot create a file, return the complete source in one code block.';

  Future<void> _copy(BuildContext context, String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mobile Studio Plugin Code')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Studio Lite Helper plugin',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text(
              'Copy the full Lua source, then paste it into Gemini and ask it to create the .lua file.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _copy(context, mobileStudioPluginSource, 'Full plugin code copied.'),
              icon: const Icon(Icons.copy),
              label: const Text('Copy full plugin code'),
            ),
            OutlinedButton.icon(
              onPressed: () => _copy(context, '$_geminiPrompt\n\n$mobileStudioPluginSource', 'Gemini conversion prompt and code copied.'),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Copy Gemini prompt + code'),
            ),
            const SizedBox(height: 12),
            const Text('SOURCE PREVIEW',
                style: TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF080D15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    mobileStudioPluginSource,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11, height: 1.35),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
