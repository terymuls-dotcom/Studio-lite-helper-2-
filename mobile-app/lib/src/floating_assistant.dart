import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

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
      height: 76,
      width: 76,
      alignment: OverlayAlignment.centerRight,
      overlayTitle: 'Studio Lite Helper',
      overlayContent: 'Floating shortcut is active',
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
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: _expanded ? 220 : 64,
            height: _expanded ? 150 : 64,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF17243A),
              borderRadius: BorderRadius.circular(_expanded ? 20 : 32),
              border: Border.all(color: const Color(0xFF83A6FF), width: 1.5),
              boxShadow: const [
                BoxShadow(color: Colors.black45, blurRadius: 14, spreadRadius: 2),
              ],
            ),
            child: _expanded
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFFBBD0FF), size: 25),
                      const SizedBox(height: 5),
                      const Text('Studio Lite Helper',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      const Text('Tap the app to use AI handoff and bridge tools.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, fontSize: 11)),
                      const SizedBox(height: 5),
                      TextButton(
                        onPressed: FloatingAssistantOverlayController.close,
                        child: const Text('Close bubble'),
                      ),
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
