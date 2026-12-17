import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'local_cache.dart';

class StudioLiteWorkspaceScreen extends StatefulWidget {
  const StudioLiteWorkspaceScreen({super.key, required this.cache});
  final LocalCache cache;

  @override
  State<StudioLiteWorkspaceScreen> createState() => _StudioLiteWorkspaceScreenState();
}

class _StudioLiteWorkspaceScreenState extends State<StudioLiteWorkspaceScreen> {
  static const _templates = <String, String>{
    'Script': '''-- Server Script
-- Paste into a Script in your Studio Lite game.

local Players = game:GetService("Players")

Players.PlayerAdded:Connect(function(player)
    print(player.Name .. " joined the game")
end)
''',
    'LocalScript': '''-- LocalScript
-- Paste into a LocalScript in a supported client location.

local Players = game:GetService("Players")
local player = Players.LocalPlayer

print("Hello, " .. player.Name)
''',
    'ModuleScript': '''-- ModuleScript
-- Paste into a ModuleScript, then require it from another script.

local ExampleModule = {}

function ExampleModule.greet(name: string): string
    return "Hello, " .. name
end

return ExampleModule
''',
    'Forge GUI installer': '''-- Studio Lite Helper: in-game companion GUI
-- Add a ScreenGui under StarterGui, add a LocalScript inside it,
-- then paste this code into that LocalScript.
-- This creates a small, self-contained building panel.
-- Review the code and test in your own Studio Lite project.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local screenGui = script.Parent

if not screenGui:IsA("ScreenGui") then
    warn("Place this LocalScript inside a ScreenGui under StarterGui.")
    return
end

screenGui.Name = "StudioLiteHelperGui"
screenGui.ResetOnSpawn = false

local oldPanel = screenGui:FindFirstChild("HelperPanel")
if oldPanel then oldPanel:Destroy() end

local panel = Instance.new("Frame")
panel.Name = "HelperPanel"
panel.Size = UDim2.fromOffset(250, 190)
panel.Position = UDim2.new(0, 16, 0.5, -95)
panel.BackgroundColor3 = Color3.fromRGB(24, 31, 46)
panel.BorderSizePixel = 0
panel.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 34)
title.Position = UDim2.fromOffset(8, 6)
title.BackgroundTransparency = 1
title.Text = "Studio Lite Helper"
title.TextColor3 = Color3.fromRGB(225, 235, 255)
title.TextSize = 17
title.Font = Enum.Font.GothamBold
title.Parent = panel

local function makeButton(text, y, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -20, 0, 34)
    button.Position = UDim2.fromOffset(10, y)
    button.BackgroundColor3 = Color3.fromRGB(55, 91, 155)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Text = text
    button.TextSize = 13
    button.Font = Enum.Font.GothamSemibold
    button.AutoButtonColor = true
    button.Parent = panel
    local round = Instance.new("UICorner")
    round.CornerRadius = UDim.new(0, 8)
    round.Parent = button
    button.Activated:Connect(callback)
    return button
end

local function createPart(name, size, position, color)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.Color = color
    part.Parent = workspace
end

makeButton("Create a platform", 46, function()
    createPart("HelperPlatform", Vector3.new(12, 1, 12),
        Vector3.new(0, 3, 0), Color3.fromRGB(70, 145, 255))
end)

makeButton("Create a stack of blocks", 86, function()
    for index = 1, 4 do
        createPart("HelperBlock" .. index, Vector3.new(3, 3, 3),
            Vector3.new(0, 4 + (index - 1) * 3, 0),
            Color3.fromRGB(90, 190, 145))
    end
end)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 24)
status.Position = UDim2.fromOffset(10, 130)
status.BackgroundTransparency = 1
status.Text = "Ready - choose a build action"
status.TextColor3 = Color3.fromRGB(190, 205, 230)
status.TextSize = 10
status.Font = Enum.Font.Gotham
status.Parent = panel

makeButton("Close panel", 158, function()
    panel.Visible = false
end)
''',
    'Part setup': '''-- Server Script: create a simple anchored part.

local part = Instance.new("Part")
part.Name = "HelperPart"
part.Size = Vector3.new(4, 1, 4)
part.Position = Vector3.new(0, 5, 0)
part.Anchored = true
part.Parent = workspace
''',
  };

  final _editor = TextEditingController();
  String _template = 'Script';
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadDraft();
  }

  Future<void> _loadDraft() async {
    final saved = await widget.cache.read('studio_lite_draft');
    if (!mounted) return;
    if (saved != null && saved['source'] is String) {
      _editor.text = saved['source'] as String;
      _template = saved['template'] as String? ?? 'Script';
    } else {
      _editor.text = _templates[_template]!;
    }
    setState(() => _loading = false);
  }

  Future<void> _saveDraft() async {
    setState(() => _saving = true);
    try {
      await widget.cache.write('studio_lite_draft', {
        'template': _template,
        'source': _editor.text,
      });
      if (mounted) _message('Draft saved on this device.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _copyForStudioLite() async {
    await Clipboard.setData(ClipboardData(text: _editor.text));
    if (mounted) {
      _message('Luau copied. Open Studio Lite and paste it into the script editor.');
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    if (data?.text == null || data!.text!.isEmpty) {
      _message('Clipboard does not contain text.');
      return;
    }
    setState(() => _editor.text = data.text!);
    await _saveDraft();
  }

  void _message(String value) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text('Studio Lite workspace',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text(
          'Build Luau scripts here, then copy them into the Studio Lite Roblox game. This works without a PC.',
          style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.sports_esports, color: Color(0xFF9DB9FF)),
                SizedBox(width: 9),
                Expanded(child: Text('Connection method: copy and paste', style: TextStyle(fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 8),
              const Text(
                'Studio Lite runs inside Roblox. It does not expose a supported external plugin or live-control API to this helper, so scripts are transferred through the clipboard.',
                style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.5),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _template,
          decoration: const InputDecoration(labelText: 'Start from a template', border: OutlineInputBorder()),
          items: _templates.keys.map((name) => DropdownMenuItem(value: name, child: Text(name))).toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _template = value;
              _editor.text = _templates[value]!;
            });
          },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _editor,
          minLines: 15,
          maxLines: 28,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.multiline,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.45),
          decoration: const InputDecoration(
            labelText: 'Luau editor',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
            hintText: '-- Write your Luau code here',
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: _copyForStudioLite, icon: const Icon(Icons.copy), label: const Text('Copy for Studio Lite')),
          OutlinedButton.icon(onPressed: _saving ? null : _saveDraft, icon: const Icon(Icons.save_outlined), label: Text(_saving ? 'Saving…' : 'Save draft')),
          OutlinedButton.icon(onPressed: _pasteFromClipboard, icon: const Icon(Icons.content_paste), label: const Text('Paste clipboard')),
        ]),
        const SizedBox(height: 18),
        Text('Use it inside the Roblox game', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const _Step(number: '1', text: 'Tap Copy for Studio Lite above.'),
        const _Step(number: '2', text: 'Switch to Roblox and open the Studio Lite experience.'),
        const _Step(number: '3', text: 'For the Forge GUI installer, create a ScreenGui under StarterGui and add a LocalScript inside it. For other templates, choose the matching script type.'),
        const _Step(number: '4', text: 'Open the LocalScript editor, paste the installer code, and review it before testing. The panel creates simple anchored parts when you tap its buttons.'),
        const _Step(number: '5', text: 'Return here to edit the draft. Save often and keep a backup of your Studio Lite project.'),
        const SizedBox(height: 12),
        const Text(
          'No Roblox password, session cookie or account token is requested. The helper does not read or modify your live Roblox game automatically.',
          style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.5),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(radius: 11, child: Text(number, style: const TextStyle(fontSize: 11))),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 12, height: 1.45))),
    ]),
  );
}
