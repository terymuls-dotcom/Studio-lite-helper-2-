import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'local_plugin_bridge.dart';

class AiHandoffScreen extends StatefulWidget {
  const AiHandoffScreen({super.key});
  @override
  State<AiHandoffScreen> createState() => _AiHandoffScreenState();
}

class _AiHandoffScreenState extends State<AiHandoffScreen> {
  final _promptController = TextEditingController();
  final _responseController = TextEditingController();
  String _task = 'Generate Luau';
  bool _includeContext = true;
  StreamSubscription<String>? _pluginTaskSubscription;
  bool _taskFromPlugin = false;

  @override
  void initState() {
    super.initState();
    _pluginTaskSubscription = LocalPluginBridge.instance.tasks.listen((task) {
      if (!mounted) return;
      setState(() { _promptController.text = task; _taskFromPlugin = true; });
    });
  }

  @override
  void dispose() {
    _pluginTaskSubscription?.cancel();
    _promptController.dispose();
    _responseController.dispose();
    super.dispose();
  }

  String get _handoffText {
    final context = _includeContext
        ? 'You are helping with the Roblox experience Studio Lite. Write compatible Luau code. Explain where the user should place the script (Script, LocalScript, or ModuleScript). Do not assume desktop Roblox Studio plugin APIs are available.\n\n'
        : '';
    return context + 'Task: ' + _task + '\n\n' + _promptController.text.trim();
  }

  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  Future<void> _share() async {
    if (_promptController.text.trim().isEmpty) { _message('Write a request first.'); return; }
    await Share.share(_handoffText, subject: 'Studio Lite Helper request');
  }
  Future<void> _copyPrompt() async {
    if (_promptController.text.trim().isEmpty) { _message('Write a request first.'); return; }
    await Clipboard.setData(ClipboardData(text: _handoffText));
    _message('Prompt copied. Paste it into your AI app.');
  }
  Future<void> _import() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    if (data?.text == null || data!.text!.trim().isEmpty) { _message('Clipboard is empty. Copy the AI response first.'); return; }
    setState(() => _responseController.text = data.text!);
    _message('Response imported. Review it before using it.');
  }
  Future<void> _sendResponseToPlugin() async {
    if (_responseController.text.trim().isEmpty) { _message('Paste or import an AI response first.'); return; }
    LocalPluginBridge.instance.submitResult(_responseController.text);
    _message('Response queued for the Mobile Studio plugin.');
  }
  Future<void> _copyResponse() async {
    if (_responseController.text.trim().isEmpty) { _message('Import or paste an AI response first.'); return; }
    await Clipboard.setData(ClipboardData(text: _responseController.text));
    _message('Response copied.');
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      const Text('AI app handoff', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(LocalPluginBridge.instance.isRunning ? 'Plugin bridge: listening on this device (127.0.0.1:8765)' : 'Plugin bridge: unavailable. Restart the Helper app.', style: const TextStyle(color: Colors.lightGreenAccent, fontSize: 12)),
      if (_taskFromPlugin) const Padding(padding: EdgeInsets.only(top: 6), child: Text('Task received from Mobile Studio plugin.', style: TextStyle(color: Colors.lightBlueAccent))),
      const SizedBox(height: 6),
      const Text('Use AI apps available on your device. The system share sheet lets you choose a compatible app; no AI API key is required.', style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 18),
      DropdownButtonFormField<String>(
        value: _task,
        decoration: const InputDecoration(labelText: 'What should the AI do?', border: OutlineInputBorder()),
        items: const ['Generate Luau', 'Explain Luau', 'Debug Luau', 'Improve Luau', 'Create a GUI'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => _task = v ?? _task),
      ),
      const SizedBox(height: 12),
      TextField(controller: _promptController, minLines: 4, maxLines: 8, decoration: const InputDecoration(labelText: 'Your request', hintText: 'Example: Make a simple inventory GUI with item slots.', alignLabelWithHint: true, border: OutlineInputBorder())),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Include Studio Lite compatibility context'), subtitle: const Text('Helps avoid unsupported desktop-only features.'), value: _includeContext, onChanged: (v) => setState(() => _includeContext = v)),
      Row(children: [Expanded(child: FilledButton.icon(onPressed: _share, icon: const Icon(Icons.share), label: const Text('Share to AI app'))), const SizedBox(width: 8), OutlinedButton.icon(onPressed: _copyPrompt, icon: const Icon(Icons.copy), label: const Text('Copy'))]),
      const SizedBox(height: 24),
      const Text('Bring the answer back', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      const Text('In your AI app, copy its answer. Return here and import it from the clipboard, or paste it below.', style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: _import, icon: const Icon(Icons.content_paste), label: const Text('Import from clipboard')),
      const SizedBox(height: 10),
      TextField(controller: _responseController, minLines: 6, maxLines: 14, decoration: const InputDecoration(labelText: 'AI response / Luau code', hintText: 'Paste the AI response here and review it.', alignLabelWithHint: true, border: OutlineInputBorder())),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: _copyResponse, icon: const Icon(Icons.copy_all), label: const Text('Copy response')),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: _sendResponseToPlugin, icon: const Icon(Icons.send), label: const Text('Send response to plugin')),
      const SizedBox(height: 12),
      const Text('Handoff is user-controlled. This app shares text through the operating system and cannot read another app’s private screen or automatically retrieve its reply. Review generated code before using it.', style: TextStyle(fontSize: 12, color: Colors.white54)),
    ],
  );
}