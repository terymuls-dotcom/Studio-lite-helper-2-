import 'package:flutter/material.dart';

import 'src/local_cache.dart';
import 'src/ai_handoff_screen.dart';
import 'src/studio_lite_bridge_screen.dart';
import 'src/skill_library_screen.dart';
import 'src/studio_lite_workspace_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cache = LocalCache();
  await cache.open();
  runApp(StudioLiteApp(cache: cache));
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      StudioLiteWorkspaceScreen(cache: widget.cache),
      const SkillLibraryScreen(),
      const AiHandoffScreen(),
      const StudioLiteBridgeScreen(),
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
                ],
              ),
            Expanded(child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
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
          ],
        ),
      );
    });
  }
}
