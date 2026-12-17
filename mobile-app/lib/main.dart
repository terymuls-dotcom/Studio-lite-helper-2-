import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'src/companion_api.dart';
import 'src/local_cache.dart';
import 'src/models.dart';
import 'src/screens.dart';
import 'src/skill_library_screen.dart';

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
      home: CompanionHome(cache: cache),
    );
  }
}

class CompanionHome extends StatefulWidget {
  const CompanionHome({super.key, required this.cache});

  final LocalCache cache;

  @override
  State<CompanionHome> createState() => _CompanionHomeState();
}

class _CompanionHomeState extends State<CompanionHome> {
  static const _secureStorage = FlutterSecureStorage();
  CompanionCredentials? _credentials;
  CompanionApi? _api;
  Map<String, dynamic>? _status;
  Map<String, dynamic>? _snapshot;
  bool _offline = true;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  int _selectedIndex = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _initialize();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _refresh(silent: true),
    );
  }

  Future<void> _initialize() async {
    try {
      final saved = await _secureStorage.read(key: 'desktop_pairing_v1');
      if (saved != null) {
        _credentials = CompanionCredentials.fromJson(
          jsonDecode(saved) as Map<String, dynamic>,
        );
        _api = CompanionApi(_credentials!);
      }
      final cachedStatus = await widget.cache.read('status');
      final cachedSnapshot = await widget.cache.read('snapshot');
      if (cachedStatus != null) _status = cachedStatus;
      if (cachedSnapshot != null) _snapshot = cachedSnapshot;
      await _refresh(silent: true);
    } catch (error) {
      _error = 'Unable to restore local workspace: $error';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh({bool silent = false}) async {
    final api = _api;
    if (api == null) {
      if (!silent && mounted) setState(() => _error = 'Pair a desktop helper to synchronize project state.');
      return;
    }
    if (!silent && mounted) setState(() => _busy = true);
    try {
      final status = await api.getStatus();
      final snapshot = await api.getSnapshot();
      await widget.cache.write('status', status);
      if (snapshot != null) await widget.cache.write('snapshot', snapshot);
      if (!mounted) return;
      setState(() {
        _status = status;
        _snapshot = snapshot ?? _snapshot;
        _offline = false;
        _error = null;
      });
    } catch (error) {
      final cachedStatus = await widget.cache.read('status');
      final cachedSnapshot = await widget.cache.read('snapshot');
      if (!mounted) return;
      setState(() {
        if (cachedStatus != null) _status = cachedStatus;
        if (cachedSnapshot != null) _snapshot = cachedSnapshot;
        _offline = true;
        _error = 'Desktop unavailable. Showing last saved data.';
      });
    } finally {
      if (mounted) setState(() {
        _busy = false;
        _loading = false;
      });
    }
  }

  Future<void> _pairDesktop() async {
    final result = await showDialog<CompanionCredentials>(
      context: context,
      builder: (_) => PairDesktopDialog(),
    );
    if (result == null) return;
    await _secureStorage.write(
      key: 'desktop_pairing_v1',
      value: jsonEncode(result.toJson()),
    );
    setState(() {
      _credentials = result;
      _api = CompanionApi(result);
      _offline = true;
    });
    await _refresh();
  }

  Future<void> _disconnect() async {
    final api = _api;
    if (api != null && !_offline) {
      try {
        await api.revokeDevice();
      } catch (error) {
        _showMessage('Could not revoke the desktop grant while offline: $error');
      }
    }
    await _secureStorage.delete(key: 'desktop_pairing_v1');
    setState(() {
      _credentials = null;
      _api = null;
      _offline = true;
      _status = null;
      _snapshot = null;
    });
  }

  Future<void> _approve(String id, bool approve) async {
    if (_api == null || _offline) {
      _showMessage('Connect to the desktop before reviewing changes.');
      return;
    }
    try {
      await _api!.reviewPreview(id, approve: approve);
      await _refresh(silent: true);
      _showMessage(approve ? 'Change proposal approved.' : 'Change proposal rejected.');
    } catch (error) {
      _showMessage('Review failed: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _api?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final pages = [
      HomeScreen(
        status: _status,
        snapshot: _snapshot,
        offline: _offline,
        onRefresh: _refresh,
        onConnect: _pairDesktop,
      ),
      ProjectsScreen(snapshot: _snapshot, offline: _offline),
      const SkillLibraryScreen(),
      CollaborationScreen(),
      QueueScreen(
        status: _status,
        offline: _offline,
        onReview: _approve,
        onRefresh: _refresh,
      ),
      MoreScreen(
        credentials: _credentials,
        offline: _offline,
        error: _error,
        onConnect: _pairDesktop,
        onDisconnect: _disconnect,
        onRefresh: _refresh,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (wide)
                  NavigationRail(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (value) => setState(() => _selectedIndex = value),
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Home')),
                      NavigationRailDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: Text('Projects')),
                      NavigationRailDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub), label: Text('Skills') ),
                      NavigationRailDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub), label: Text('AI team')),
                      NavigationRailDestination(icon: Icon(Icons.view_list_outlined), selectedIcon: Icon(Icons.view_list), label: Text('Queue')),
                      NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('More')),
                    ],
                  ),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(
                        offline: _offline,
                        busy: _busy,
                        onRefresh: _refresh,
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 160),
                          child: KeyedSubtree(
                            key: ValueKey(_selectedIndex),
                            child: pages[_selectedIndex],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (value) => setState(() => _selectedIndex = value),
                  destinations: const [
                    NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
                    NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Projects'),
                    NavigationDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub), label: 'Skills'),
                    NavigationDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub), label: 'AI team'),
                    NavigationDestination(icon: Icon(Icons.view_list_outlined), selectedIcon: Icon(Icons.view_list), label: 'Queue'),
                    NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more), label: 'More'),
                  ],
                ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.offline,
    required this.busy,
    required this.onRefresh,
  });

  final bool offline;
  final bool busy;
  final Future<void> Function({bool silent}) onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF20365C),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Text('SL', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFBBD0FF))),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Studio Lite Helper', style: TextStyle(fontWeight: FontWeight.w800)),
                Text('Mobile companion', style: TextStyle(fontSize: 11, color: Colors.white54)),
              ],
            ),
          ),
          Icon(
            offline ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
            color: offline ? Colors.amber : Colors.greenAccent,
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Refresh desktop state',
            onPressed: busy ? null : () => onRefresh(),
            icon: busy
                ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }
}
