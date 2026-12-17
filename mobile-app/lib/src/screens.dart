import 'dart:io';

import 'package:flutter/material.dart';

import 'companion_api.dart';
import 'models.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.status, required this.snapshot, required this.offline, required this.onRefresh, required this.onConnect});
  final Map<String, dynamic>? status;
  final Map<String, dynamic>? snapshot;
  final bool offline;
  final Future<void> Function({bool silent}) onRefresh;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final connected = status?['studioConnected'] == true;
    final approvals = status?['pendingPreviews'] as List<dynamic>? ?? const [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _ConnectionBanner(offline: offline, connected: connected),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(colors: [Color(0xFF213B68), Color(0xFF142035)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            border: Border.all(color: const Color(0xFF384D70)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('CURRENT WORKSPACE', style: TextStyle(color: Color(0xFFADC4F2), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              const SizedBox(height: 9),
              Text(snapshot?['gameName'] as String? ?? 'No Studio project selected', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text(connected ? 'Roblox Studio is reporting from the paired desktop.' : 'Pair a desktop to inspect its Roblox Studio session.', style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.5)),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _Pill(label: offline ? 'OFFLINE CACHE' : 'SYNC ONLINE', good: !offline),
                _Pill(label: connected ? 'STUDIO CONNECTED' : 'STUDIO WAITING', good: connected),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 4 : 2,
          crossAxisSpacing: 9,
          mainAxisSpacing: 9,
          childAspectRatio: 1.55,
          children: [
            _MetricCard(icon: Icons.account_tree_outlined, label: 'Hierarchy items', value: (snapshot?['instanceCount'] ?? 0).toString()),
            _MetricCard(icon: Icons.fact_check_outlined, label: 'Change reviews', value: approvals.length.toString()),
            _MetricCard(icon: Icons.tag_outlined, label: 'Place ID', value: (snapshot?['placeId'] ?? '—').toString()),
            _MetricCard(icon: Icons.sync_outlined, label: 'Last update', value: _relativeTime(status?['lastHeartbeatUnix'])),
          ],
        ),
        const SizedBox(height: 14),
        const _SectionCard(
          title: 'Mobile workspace',
          subtitle: 'Review your project while away from the desktop.',
          child: Column(children: [
            _FeatureRow(icon: Icons.code, title: 'Scripts and hierarchy', detail: 'Read-only inspection from the Studio companion.'),
            Divider(height: 18),
            _FeatureRow(icon: Icons.inventory_2_outlined, title: 'Assets and previews', detail: 'Lightweight previews; heavy editing remains desktop-side.'),
            Divider(height: 18),
            _FeatureRow(icon: Icons.notifications_active_outlined, title: 'Task notifications', detail: 'Review blockers and approved changes from your phone.'),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: onConnect, icon: const Icon(Icons.devices), label: const Text('Connect desktop'))),
          const SizedBox(width: 8),
          IconButton.filledTonal(tooltip: 'Refresh', onPressed: () => onRefresh(), icon: const Icon(Icons.refresh)),
        ]),
      ],
    );
  }
}

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key, required this.snapshot, required this.offline});
  final Map<String, dynamic>? snapshot;
  final bool offline;

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final raw = widget.snapshot?['instances'] as List<dynamic>? ?? const [];
    final items = raw.whereType<Map<String, dynamic>>().where((item) {
      final query = _search.toLowerCase();
      return query.isEmpty || (item['name'] as String? ?? '').toLowerCase().contains(query) || (item['className'] as String? ?? '').toLowerCase().contains(query);
    }).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Projects', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(widget.offline ? 'Cached DataModel snapshot' : 'Live DataModel snapshot', style: const TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 14),
        TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search instances by name or class', border: OutlineInputBorder()),
          onChanged: (value) => setState(() => _search = value),
        ),
        const SizedBox(height: 12),
        if (widget.snapshot == null)
          const _EmptyState(icon: Icons.folder_open, title: 'No project snapshot', detail: 'Connect the desktop helper and refresh the hierarchy from the Studio plugin.')
        else
          _SectionCard(
            title: widget.snapshot?['gameName'] as String? ?? 'Current place',
            subtitle: (widget.snapshot?['instanceCount'] ?? items.length).toString() + ' instances · Place ' + (widget.snapshot?['placeId'] ?? 'unknown').toString(),
            child: Column(children: [
              for (final item in items.take(250)) _InstanceRow(item: item),
              if (items.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No matching instances.', style: TextStyle(color: Colors.white54))),
            ]),
          ),
      ],
    );
  }
}

class CollaborationScreen extends StatelessWidget {
  const CollaborationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const clients = [('Gemini', Icons.auto_awesome), ('Claude', Icons.psychology_alt_outlined), ('ChatGPT', Icons.chat_bubble_outline)];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('AI collaboration', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Stage 2 provides the collaboration dashboard. Native AI app detection and orchestration are Stage 5.', style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)),
        const SizedBox(height: 14),
        for (final client in clients)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _SectionCard(
              title: client.$1,
              subtitle: 'Manual handoff · native adapter not yet enabled',
              child: Row(children: [
                Icon(client.$2, color: const Color(0xFF91AEF4)),
                const SizedBox(width: 10),
                const Expanded(child: Text('Use the installed app and share-sheet or clipboard handoff when available.', style: TextStyle(fontSize: 11, color: Colors.white70))),
                const _Pill(label: 'MANUAL', good: false),
              ]),
            ),
          ),
        const _SectionCard(
          title: 'Shared project blackboard',
          subtitle: 'Stage 6',
          child: _FeatureRow(icon: Icons.account_tree_outlined, title: 'Project context', detail: 'The versioned project model is shared; role routing and AI change arbitration are not active yet.'),
        ),
      ],
    );
  }
}

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key, required this.status, required this.offline, required this.onReview, required this.onRefresh});
  final Map<String, dynamic>? status;
  final bool offline;
  final Future<void> Function(String id, bool approve) onReview;
  final Future<void> Function({bool silent}) onRefresh;

  @override
  Widget build(BuildContext context) {
    final previews = status?['pendingPreviews'] as List<dynamic>? ?? const [];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Change reviews', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Review proposals before the Studio plugin applies them.', style: TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 14),
        if (offline) const _ConnectionBanner(offline: true, connected: false),
        if (previews.isEmpty)
          const _EmptyState(icon: Icons.inbox_outlined, title: 'Nothing waiting for review', detail: 'New proposals from the desktop helper will appear here.')
        else
          for (final value in previews)
            if (value is Map<String, dynamic>)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SectionCard(
                  title: value['summary'] as String? ?? 'Untitled change',
                  subtitle: (value['status'] ?? 'pending').toString() + ' · ' + ((value['operations'] as List<dynamic>? ?? const []).length).toString() + ' operations',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((value['operations'] as List<dynamic>? ?? const []).map((operation) => operation is Map ? (operation['kind'] ?? 'operation').toString() : 'operation').join(' · '), style: const TextStyle(fontSize: 11, color: Colors.white70)),
                      if (value['status'] == 'pending')
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Row(children: [
                            Expanded(child: FilledButton(onPressed: offline ? null : () => onReview(value['id'] as String, true), child: const Text('Approve'))),
                            const SizedBox(width: 8),
                            Expanded(child: OutlinedButton(onPressed: offline ? null : () => onReview(value['id'] as String, false), child: const Text('Reject'))),
                          ]),
                        )
                      else
                        const Padding(padding: EdgeInsets.only(top: 8), child: Text('Approved and waiting for the Studio plugin.', style: TextStyle(color: Colors.greenAccent, fontSize: 11))),
                    ],
                  ),
                ),
              ),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () => onRefresh(), icon: const Icon(Icons.refresh), label: const Text('Refresh queue')),
      ],
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.credentials, required this.offline, required this.error, required this.onConnect, required this.onDisconnect, required this.onRefresh});
  final CompanionCredentials? credentials;
  final bool offline;
  final String? error;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;
  final Future<void> Function({bool silent}) onRefresh;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Connection and settings', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Desktop companion',
          subtitle: credentials == null ? 'Not paired' : credentials!.host + ':' + credentials!.port.toString(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FeatureRow(
                icon: offline ? Icons.cloud_off : Icons.cloud_done,
                title: offline ? 'Offline or disconnected' : 'Paired and online',
                detail: credentials == null ? 'Pair using the desktop LAN code and certificate fingerprint.' : 'Device ID: ' + credentials!.deviceId,
              ),
              if (credentials != null) ...[
                const SizedBox(height: 8),
                Text('Pinned TLS SHA-256: ' + credentials!.certificateSha256, style: const TextStyle(fontSize: 9, color: Colors.white54)),
              ],
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: const TextStyle(color: Colors.amber, fontSize: 11)),
              ],
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: FilledButton.icon(onPressed: onConnect, icon: const Icon(Icons.link), label: Text(credentials == null ? 'Pair desktop' : 'Pair another desktop'))),
                if (credentials != null) ...[
                  const SizedBox(width: 8),
                  IconButton(tooltip: 'Unpair', onPressed: onDisconnect, icon: const Icon(Icons.link_off)),
                ],
              ]),
              TextButton.icon(onPressed: () => onRefresh(), icon: const Icon(Icons.refresh, size: 17), label: const Text('Refresh connection')),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _SectionCard(
          title: 'Platform capabilities',
          subtitle: 'Honest operating-system behavior',
          child: Column(children: [
            _FeatureRow(icon: Icons.android, title: 'Android', detail: 'Optional overlay will require user permissions and an ongoing notification.'),
            Divider(height: 18),
            _FeatureRow(icon: Icons.phone_iphone, title: 'iOS / iPadOS', detail: 'No unrestricted system-wide overlay. Supported widgets, share extensions and multitasking only.'),
            Divider(height: 18),
            _FeatureRow(icon: Icons.sync, title: 'Offline', detail: 'Last synchronized snapshot is cached locally; approvals require a live authenticated connection.'),
          ]),
        ),
      ],
    );
  }
}

class PairDesktopDialog extends StatefulWidget {
  const PairDesktopDialog({super.key});
  @override
  State<PairDesktopDialog> createState() => _PairDesktopDialogState();
}

class _PairDesktopDialogState extends State<PairDesktopDialog> {
  final _formKey = GlobalKey<FormState>();
  final _host = TextEditingController();
  final _port = TextEditingController(text: '43822');
  final _code = TextEditingController();
  final _fingerprint = TextEditingController();
  bool _pairing = false;
  String? _error;

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    _code.dispose();
    _fingerprint.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _pairing = true; _error = null; });
    try {
      final credentials = await CompanionApi.pair(
        host: _host.text,
        port: int.parse(_port.text),
        pairingCode: _code.text,
        certificateSha256: _fingerprint.text,
        deviceName: Platform.isAndroid ? 'Android companion' : 'iOS companion',
        platform: Platform.isAndroid ? 'android' : 'ios',
      );
      if (mounted) Navigator.of(context).pop(credentials);
    } catch (error) {
      if (mounted) setState(() => _error = 'Pairing failed: $error');
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pair desktop companion'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'On the desktop, enable LAN companion in Settings. Enter its LAN IP address, one-time code and certificate SHA-256 fingerprint. The fingerprint pins the TLS connection; do not accept an unknown fingerprint.',
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
                ),
                const SizedBox(height: 12),
                _dialogField(_host, 'Desktop IP address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the desktop IP address' : null),
                _dialogField(_port, 'Port', keyboardType: TextInputType.number, validator: (v) => int.tryParse(v ?? '') == null ? 'Enter a valid port' : null),
                _dialogField(_code, 'One-time pairing code', validator: (v) => (v == null || v.trim().length < 12) ? 'Enter the full pairing code' : null),
                _dialogField(_fingerprint, 'Certificate SHA-256 fingerprint', maxLines: 3, validator: (v) => (v == null || v.replaceAll(':', '').replaceAll(' ', '').length != 64) ? 'Enter the 64-character SHA-256 fingerprint' : null),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _pairing ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _pairing ? null : _submit, child: _pairing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Pair')),
      ],
    );
  }

  Widget _dialogField(TextEditingController controller, String label, {String? Function(String?)? validator, TextInputType? keyboardType, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
        validator: validator,
      ),
    );
  }
}

class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner({required this.offline, required this.connected});
  final bool offline;
  final bool connected;

  @override
  Widget build(BuildContext context) {
    final color = offline ? Colors.amber : connected ? Colors.greenAccent : Colors.blueAccent;
    final message = offline ? 'Offline mode · cached data only' : connected ? 'Desktop and Studio are connected' : 'Desktop paired · Studio is waiting';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: .28))),
      child: Row(children: [
        Icon(offline ? Icons.cloud_off_outlined : Icons.desktop_windows_outlined, color: color, size: 18),
        const SizedBox(width: 9),
        Expanded(child: Text(message, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Color(0xFF29364A))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 10, height: 1.4)),
          const SizedBox(height: 12),
          child,
        ]),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFF29364A)), borderRadius: BorderRadius.circular(13), color: const Color(0xFF131D2D)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Icon(icon, size: 17, color: const Color(0xFF9DB9FF)),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFF9DB9FF), size: 19),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(detail, style: const TextStyle(color: Colors.white54, fontSize: 10, height: 1.4)),
      ])),
    ]);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.good});
  final String label;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final color = good ? Colors.greenAccent : Colors.amber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _InstanceRow extends StatelessWidget {
  const _InstanceRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final path = item['path'] as List<dynamic>? ?? const [];
    final depth = ((item['depth'] as int?) ?? 0).clamp(0, 10);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(width: depth * 9),
        const Icon(Icons.chevron_right, size: 16, color: Color(0xFF7897D7)),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item['name'] as String? ?? 'Unnamed', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
          Text(path.map((segment) => segment is Map ? segment['name'] : '').where((name) => name != '').join(' / '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, color: Colors.white38)),
        ])),
        const SizedBox(width: 8),
        Text(item['className'] as String? ?? '', style: const TextStyle(fontSize: 9, color: Colors.white54)),
      ]),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(children: [
        Icon(icon, size: 36, color: Colors.white38),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(detail, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.white54, height: 1.5)),
      ]),
    );
  }
}

String _relativeTime(dynamic raw) {
  if (raw is! num) return '—';
  final seconds = DateTime.now().millisecondsSinceEpoch ~/ 1000 - raw.toInt();
  if (seconds < 60) return seconds.clamp(0, 59).toString() + 's';
  if (seconds < 3600) return (seconds ~/ 60).toString() + 'm';
  return (seconds ~/ 3600).toString() + 'h';
}
