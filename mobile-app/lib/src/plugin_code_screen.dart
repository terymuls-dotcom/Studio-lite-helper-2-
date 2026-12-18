import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const String mobileStudioPluginSource = r'''--!strict
-- Studio Lite Helper portable Roblox Studio plugin.
-- Manual AI handoff: paste reviewed Luau into the editor, then insert it explicitly.
local toolbar = plugin:CreateToolbar("Studio Lite Helper")
local openButton = toolbar:CreateButton("OpenHelper", "Open Studio Lite Helper", "")
openButton.ClickableWhenViewportHidden = true

local info = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, true, false, 440, 600, 340, 440)
local widget = plugin:CreateDockWidgetPluginGuiAsync("StudioLiteHelperPortableV1", info)
widget.Title = "Studio Lite Helper"

local root = Instance.new("Frame")
root.Size = UDim2.fromOffset(380, 540)
root.Position = UDim2.fromOffset(8, 8)
root.Active = true
root.BackgroundColor3 = Color3.fromRGB(20, 27, 40)
root.BorderSizePixel = 0
root.Parent = widget
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 12)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.PaddingBottom = UDim.new(0, 12)
padding.Parent = root
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.Parent = root

local function label(text, height, order)
    local item = Instance.new("TextLabel")
    item.Size = UDim2.new(1, 0, 0, height)
    item.LayoutOrder = order
    item.BackgroundTransparency = 1
    item.Font = Enum.Font.Gotham
    item.TextSize = 12
    item.TextColor3 = Color3.fromRGB(225, 235, 250)
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.TextWrapped = true
    item.Text = text
    item.Parent = root
    return item
end
local function button(text, order)
    local item = Instance.new("TextButton")
    item.Size = UDim2.new(1, 0, 0, 34)
    item.LayoutOrder = order
    item.BackgroundColor3 = Color3.fromRGB(48, 85, 140)
    item.BorderSizePixel = 0
    item.Font = Enum.Font.GothamSemibold
    item.TextSize = 12
    item.TextColor3 = Color3.new(1, 1, 1)
    item.Text = text
    item.Parent = root
    return item
end

local title = label("Studio Lite Helper", 28, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.BackgroundColor3 = Color3.fromRGB(35, 55, 82)
title.BackgroundTransparency = 0
title.Active = true
title.Selectable = true

-- Touch/mouse drag: drag the custom header to reposition the panel
-- inside the plugin host's available widget area.
local UserInputService = game:GetService("UserInputService")
local dragging = false
local dragInput = nil
local dragStart = nil
local startPosition = nil

title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = root.Position
        dragInput = input
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                dragInput = nil
            end
        end)
    end
end)

title.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and dragInput and
        (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local delta = input.Position - dragStart
        local hostSize = widget.AbsoluteSize
        local panelSize = root.AbsoluteSize
        local maxX = math.max(0, hostSize.X - panelSize.X)
        local maxY = math.max(0, hostSize.Y - panelSize.Y)
        local x = math.clamp(startPosition.X.Offset + delta.X, 0, maxX)
        local y = math.clamp(startPosition.Y.Offset + delta.Y, 0, maxY)
        root.Position = UDim2.fromOffset(x, y)
    end
end)
label("Describe your task, send it to an AI app yourself, then paste the returned Luau below. Review before inserting.", 42, 2)

local prompt = Instance.new("TextBox")
prompt.Size = UDim2.new(1, 0, 0, 54)
prompt.LayoutOrder = 3
prompt.BackgroundColor3 = Color3.fromRGB(10, 15, 24)
prompt.TextColor3 = Color3.new(1, 1, 1)
prompt.PlaceholderText = "What do you want to build?"
prompt.Text = ""
prompt.ClearTextOnFocus = false
prompt.TextWrapped = true
prompt.Font = Enum.Font.Gotham
prompt.TextSize = 12
prompt.Parent = root

local code = Instance.new("TextBox")
code.Size = UDim2.new(1, 0, 1, -270)
code.LayoutOrder = 4
code.BackgroundColor3 = Color3.fromRGB(10, 15, 24)
code.TextColor3 = Color3.fromRGB(190, 220, 255)
code.PlaceholderText = "Paste AI-generated Luau here..."
code.Text = ""
code.ClearTextOnFocus = false
code.MultiLine = true
code.TextWrapped = false
code.Font = Enum.Font.Code
code.TextSize = 11
code.TextXAlignment = Enum.TextXAlignment.Left
code.TextYAlignment = Enum.TextYAlignment.Top
code.Parent = root

local status = label("Ready. No network connection or API key required.", 32, 5)
local function setStatus(message) status.Text = message end

local guiCode = [=[local Players = game:GetService("Players")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "HelperStarterGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui
local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(300, 180)
frame.Position = UDim2.new(0.5, -150, 0.5, -90)
frame.BackgroundColor3 = Color3.fromRGB(28, 35, 50)
frame.Parent = gui
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 48)
title.BackgroundTransparency = 1
title.Text = "My New GUI"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 20
title.Parent = frame
local button = Instance.new("TextButton")
button.Size = UDim2.new(1, -32, 0, 44)
button.Position = UDim2.fromOffset(16, 90)
button.Text = "Click Me"
button.Parent = frame
button.Activated:Connect(function() title.Text = "It works!" end)
]=]

local cityCode = [=[local Workspace = game:GetService("Workspace")
local old = Workspace:FindFirstChild("HelperCity")
if old then old:Destroy() end
local city = Instance.new("Folder")
city.Name = "HelperCity"
city.Parent = Workspace
local function part(name, size, position, color, material)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Position = position
    p.Anchored = true
    p.Color = color
    p.Material = material or Enum.Material.Concrete
    p.Parent = city
end
part("GrassBase", Vector3.new(220, 2, 220), Vector3.new(0, -1, 0), Color3.fromRGB(90, 145, 85), Enum.Material.Grass)
part("MainRoad", Vector3.new(22, 0.3, 220), Vector3.new(0, 0.15, 0), Color3.fromRGB(45, 48, 55), Enum.Material.Asphalt)
part("CrossRoad", Vector3.new(220, 0.3, 18), Vector3.new(0, 0.16, 0), Color3.fromRGB(45, 48, 55), Enum.Material.Asphalt)
part("TowerA", Vector3.new(24, 58, 24), Vector3.new(-42, 29, -42), Color3.fromRGB(75, 145, 190))
part("TowerB", Vector3.new(28, 42, 25), Vector3.new(43, 21, -45), Color3.fromRGB(185, 195, 210))
part("Mall", Vector3.new(55, 18, 32), Vector3.new(-48, 9, 48), Color3.fromRGB(205, 170, 115))
part("Hotel", Vector3.new(25, 34, 25), Vector3.new(48, 17, 48), Color3.fromRGB(175, 125, 105))
print("HelperCity created.")
]=]

button("Generate Starter GUI LocalScript", 6).MouseButton1Click:Connect(function()
    code.Text = guiCode
    setStatus("Starter GUI generated. Insert it as a LocalScript.")
end)
button("Generate City Builder Script", 7).MouseButton1Click:Connect(function()
    code.Text = cityCode
    setStatus("City builder generated. Insert as a Script, then run your place.")
end)
button("Insert as Script", 8).MouseButton1Click:Connect(function()
    if code.Text == "" then setStatus("Paste or generate code first.") return end
    local s = Instance.new("Script")
    s.Name = "HelperGeneratedScript"
    s.Source = code.Text
    s.Parent = game:GetService("ServerScriptService")
    setStatus("Script inserted into ServerScriptService. Review before running.")
end)
button("Insert as LocalScript", 9).MouseButton1Click:Connect(function()
    if code.Text == "" then setStatus("Paste or generate code first.") return end
    local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
    if not playerScripts then
        playerScripts = Instance.new("StarterPlayerScripts")
        playerScripts.Parent = game:GetService("StarterPlayer")
    end
    local s = Instance.new("LocalScript")
    s.Name = "HelperGeneratedLocalScript"
    s.Source = code.Text
    s.Parent = playerScripts
    setStatus("LocalScript inserted into StarterPlayerScripts. Review before testing.")
end)
local HttpService = game:GetService("HttpService")
local BRIDGE_URL = "http://127.0.0.1:8765"

local function bridgeRequest(path, method, body)
    local options = {
        Url = BRIDGE_URL .. path,
        Method = method,
        Headers = { ["Content-Type"] = "application/json" },
    }
    if body then options.Body = HttpService:JSONEncode(body) end
    local ok, result = pcall(function()
        return HttpService:RequestAsync(options)
    end)
    if not ok then
        setStatus("Connection failed. Open Studio Lite Helper and allow HTTP requests. " .. tostring(result))
        return nil
    end
    if not result.Success then
        setStatus("Helper returned HTTP " .. tostring(result.StatusCode))
        return nil
    end
    local decodedOk, decoded = pcall(function()
        return HttpService:JSONDecode(result.Body)
    end)
    if not decodedOk then
        setStatus("Helper returned an unreadable response.")
        return nil
    end
    return decoded
end

button("Send task to Helper app", 10).MouseButton1Click:Connect(function()
    if prompt.Text == "" then setStatus("Describe your task first.") return end
    local result = bridgeRequest("/plugin/task", "POST", {
        task = "Generate Roblox Luau for this Studio Lite task. Return code and explain whether it belongs in a Script or LocalScript. Task: " .. prompt.Text
    })
    if result and result.accepted then
        setStatus("Task sent to Helper app. Open AI Handoff, share it to your AI app, then return the response.")
    end
end)

button("Get AI response from Helper", 11).MouseButton1Click:Connect(function()
    local result = bridgeRequest("/plugin/result", "GET")
    if result and result.ready and result.code then
        code.Text = result.code
        setStatus("AI response received. Review it before inserting.")
    elseif result and result.ready == false then
        setStatus("No response yet. Import the AI answer in Helper, then tap Send response to plugin.")
    end
end)

button("Clear Code", 12).MouseButton1Click:Connect(function()
    code.Text = ""
    setStatus("Code cleared.")
end)
openButton.Click:Connect(function() widget.Enabled = not widget.Enabled end)
''';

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
