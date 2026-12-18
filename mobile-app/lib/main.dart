import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import 'src/local_cache.dart';
import 'src/ai_handoff_screen.dart';
import 'src/studio_lite_bridge_screen.dart';
import 'src/skill_library_screen.dart';
import 'src/studio_lite_workspace_screen.dart';
import 'src/floating_assistant.dart';
import 'src/local_plugin_bridge.dart';
import 'src/plugin_code_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cache = LocalCache();
  await cache.open();
  try { await LocalPluginBridge.instance.start(); } catch (_) { /* UI reports bridge availability. */ }
  runApp(StudioLiteApp(cache: cache));
}

@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: FloatingAssistantOverlay(),
  ));
}

class StudioLiteApp extends StatelessWidget {
  const StudioLiteApp({super.key, required this.cache});
  final LocalCache cache;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Studio Lite Helper',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF83A6FF),
          brightness: Brightness.dark,
          surface: const Color(0xFF111827),
        ),
        scaffoldBackgroundColor: const Color(0xFF0A0F18),
        useMaterial3: true,
        cardTheme: const CardThemeData(
          color: Color(0xFF131D2D),
          margin: EdgeInsets.zero,
          elevation: 0,
        ),
      ),
      home: HelperHome(cache: cache),
    );
  }
}

class HelperHome extends StatefulWidget {
  const HelperHome({super.key, required this.cache});
  final LocalCache cache;

  @override
  State<HelperHome> createState() => _HelperHomeState();
}

class _HelperHomeState extends State<HelperHome> {
  int _selectedIndex = 0;
  StreamSubscription<dynamic>? _overlaySubscription;

  @override
  void initState() {
    super.initState();
    _overlaySubscription = FlutterOverlayWindow.overlayListener.listen((message) {
      if (!mounted || message is! Map) return;
      final action = message['action'];
      if (action == 'open_ai_handoff') {
        setState(() => _selectedIndex = 2);
      } else if (action == 'open_bridge') {
        setState(() => _selectedIndex = 3);
      } else if (action == 'open_workspace') {
        setState(() => _selectedIndex = 0);
      }
    });
  }

  @override
  void dispose() {
    _overlaySubscription?.cancel();
    super.dispose();
  }

  Future<void> _showFloatingAssistantControls() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFF131D2D),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Floating assistant',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'Use quick AI sharing and bridge-package copying from a draggable shortcut over other apps.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final granted = await FloatingAssistantOverlayController.requestPermission();
                  if (!mounted || !sheetContext.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(granted ? 'Overlay permission granted.' : 'Overlay permission was not granted.')),
                  );
                },
                icon: const Icon(Icons.security),
                label: const Text('Grant display-over-apps permission'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final granted = await FloatingAssistantOverlayController.hasPermission();
                  if (!granted) {
                    if (!sheetContext.mounted) return;
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(content: Text('Grant overlay permission first.')),
                    );
                    return;
                  }
                  await FloatingAssistantOverlayController.show();
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
                icon: const Icon(Icons.picture_in_picture_alt),
                label: const Text('Start floating assistant'),
              ),
              TextButton.icon(
                onPressed: () async {
                  await FloatingAssistantOverlayController.close();
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Stop floating assistant'),
              ),
              const Text(
                'The overlay only shares text you choose and copies a validated starter package. It does not read other apps or control Roblox.',
                style: TextStyle(fontSize: 12, color: Colors.white54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      StudioLiteWorkspaceScreen(cache: widget.cache),
      const SkillLibraryScreen(),
      const AiHandoffScreen(),
      const StudioLiteBridgeScreen(),
      const PluginCodeScreen(),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 760;
      return Scaffold(
        body: SafeArea(
          child: Row(children: [
            if (wide)
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (value) => setState(() => _selectedIndex = value),
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports), label: Text('Studio Lite')),
                  NavigationRailDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: Text('Skills')),
                  NavigationRailDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub), label: Text('AI Handoff')),
                  NavigationRailDestination(icon: Icon(Icons.extension_outlined), selectedIcon: Icon(Icons.extension), label: Text('Bridge')),
                  NavigationRailDestination(icon: Icon(Icons.code), selectedIcon: Icon(Icons.code), label: Text('Plugin Code')),
                ],
              ),
            Expanded(child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 15, 10, 12),
                child: Row(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: const Color(0xFF20365C), borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: const Text('SL', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFBBD0FF))),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Studio Lite Helper', style: TextStyle(fontWeight: FontWeight.w800)),
                    Text('Made for the Studio Lite Roblox game', style: TextStyle(fontSize: 11, color: Colors.white54)),
                  ])),
                  IconButton(
                    tooltip: 'Floating assistant',
                    onPressed: _showFloatingAssistantControls,
                    icon: const Icon(Icons.picture_in_picture_alt),
                  ),
                ]),
              ),
              Expanded(child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: KeyedSubtree(key: ValueKey(_selectedIndex), child: pages[_selectedIndex]),
              )),
            ])),
          ]),
        ),
        bottomNavigationBar: wide ? null : NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (value) => setState(() => _selectedIndex = value),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports), label: 'Studio Lite'),
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Skills'),
            NavigationDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub), label: 'AI Handoff'),
            NavigationDestination(icon: Icon(Icons.extension_outlined), selectedIcon: Icon(Icons.extension), label: 'Bridge'),
            NavigationDestination(icon: Icon(Icons.code), selectedIcon: Icon(Icons.code), label: 'Plugin Code'),
          ],
        ),
      );
    });
  }
}
