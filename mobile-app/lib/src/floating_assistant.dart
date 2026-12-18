import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:share_plus/share_plus.dart';

class FloatingAssistantOverlayController {
  static Future<bool> hasPermission() async {
    try {
      return await FlutterOverlayWindow.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    try {
      return await FlutterOverlayWindow.requestPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> show() async {
    await FlutterOverlayWindow.showOverlay(
      enableDrag: true,
      height: 330,
      width: 290,
      alignment: OverlayAlignment.centerRight,
      overlayTitle: 'Studio Lite Helper',
      overlayContent: 'Floating AI handoff and bridge shortcuts are ready',
    );
  }

  static Future<void> close() async {
    try {
      await FlutterOverlayWindow.closeOverlay();
    } catch (_) {
      // It is already closed.
    }
  }
}

class FloatingAssistantOverlay extends StatefulWidget {
  const FloatingAssistantOverlay({super.key});

  @override
  State<FloatingAssistantOverlay> createState() => _FloatingAssistantOverlayState();
}

class _FloatingAssistantOverlayState extends State<FloatingAssistantOverlay> {
  final _request = TextEditingController();
  bool _expanded = false;
  String _status = 'Choose a quick action';

  @override
  void dispose() {
    _request.dispose();
    super.dispose();
  }

  Future<void> _shareAiRequest() async {
    final request = _request.text.trim();
    if (request.isEmpty) {
      setState(() => _status = 'Write a request first.');
      return;
    }
    final prompt = 'You are helping with the Roblox experience Studio Lite. '
        'Generate compatible Luau and explain where to place it. '
        'Do not assume desktop Roblox Studio plugin APIs are available.\n\n'
        'Task: Generate Luau\n\n$request';
    try {
      await Share.share(prompt, subject: 'Studio Lite Helper request');
      if (mounted) setState(() => _status = 'Choose an AI app in the share sheet.');
    } catch (_) {
      if (mounted) setState(() => _status = 'Could not open the share sheet.');
    }
  }

  Future<void> _copyBridgePackage() async {
    final package = {
      'version': 1,
      'operations': [
        {
          'type': 'create_part',
          'name': 'HelperPart',
          'size': [4, 1, 4],
          'position': [0, 5, 0],
          'color': [0.2, 0.6, 1.0],
          'anchored': true,
        }
      ],
    };
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(package)),
    );
    if (mounted) setState(() => _status = 'Bridge JSON copied. Paste it in Studio Lite.');
  }

  Future<void> _openFeature(String action) async {
    await FlutterOverlayWindow.shareData({'action': action});
    await FloatingAssistantOverlayController.close();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {
            if (!_expanded) setState(() => _expanded = true);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: _expanded ? 270 : 68,
            height: _expanded ? 310 : 68,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF17243A),
              borderRadius: BorderRadius.circular(_expanded ? 20 : 34),
              border: Border.all(color: const Color(0xFF83A6FF), width: 1.5),
              boxShadow: const [
                BoxShadow(color: Colors.black45, blurRadius: 14, spreadRadius: 2),
              ],
            ),
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        const Expanded(
                          child: Text('Studio Lite Helper',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _expanded = false),
                          icon: const Icon(Icons.remove, color: Colors.white),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: FloatingAssistantOverlayController.close,
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ]),
                      const Text('AI Handoff',
                          style: TextStyle(color: Color(0xFFBBD0FF), fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _request,
                        minLines: 2,
                        maxLines: 3,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        decoration: const InputDecoration(
                          hintText: 'Describe the Luau or GUI you need...',
                          hintStyle: TextStyle(color: Colors.white54, fontSize: 12),
                          filled: true,
                          fillColor: Color(0xFF0D1728),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.all(9),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FilledButton.icon(
                        onPressed: _shareAiRequest,
                        icon: const Icon(Icons.share, size: 17),
                        label: const Text('Share prompt to AI'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _copyBridgePackage,
                        icon: const Icon(Icons.copy, size: 17),
                        label: const Text('Copy starter bridge package'),
                      ),
                      Row(children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => _openFeature('open_ai_handoff'),
                            child: const Text('Open AI Handoff'),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: () => _openFeature('open_bridge'),
                            child: const Text('Open Bridge'),
                          ),
                        ),
                      ]),
                      Text(_status,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 10)),
                    ],
                  )
                : const Center(
                    child: Text('SL',
                        style: TextStyle(
                            color: Color(0xFFBBD0FF),
                            fontSize: 21,
                            fontWeight: FontWeight.w900)),
                  ),
          ),
        ),
      ),
    );
  }
}
