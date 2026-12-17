import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StudioLiteBridgeScreen extends StatefulWidget {
  const StudioLiteBridgeScreen({super.key});

  @override
  State<StudioLiteBridgeScreen> createState() => _StudioLiteBridgeScreenState();
}

class _StudioLiteBridgeScreenState extends State<StudioLiteBridgeScreen> {
  final _name = TextEditingController(text: 'HelperPart');
  final _sx = TextEditingController(text: '4');
  final _sy = TextEditingController(text: '1');
  final _sz = TextEditingController(text: '4');
  final _px = TextEditingController(text: '0');
  final _py = TextEditingController(text: '5');
  final _pz = TextEditingController(text: '0');
  final _r = TextEditingController(text: '0.2');
  final _g = TextEditingController(text: '0.6');
  final _b = TextEditingController(text: '1');
  bool _anchored = true;

  @override
  void dispose() {
    for (final controller in [_name, _sx, _sy, _sz, _px, _py, _pz, _r, _g, _b]) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _number(TextEditingController controller) => double.tryParse(controller.text.trim());

  Map<String, dynamic>? _package() {
    final name = _name.text.trim();
    final values = [_sx, _sy, _sz, _px, _py, _pz, _r, _g, _b].map(_number).toList();
    if (name.isEmpty || name.length > 40 || values.any((value) => value == null)) return null;
    final v = values.cast<double>();
    if (v[0] < 0.2 || v[1] < 0.2 || v[2] < 0.2 ||
        v[0] > 100 || v[1] > 100 || v[2] > 100) return null;
    if (v[3].abs() > 10000 || v[4].abs() > 10000 || v[5].abs() > 10000) return null;
    if ([v[6], v[7], v[8]].any((c) => c < 0 || c > 1)) return null;
    return {
      'version': 1,
      'operations': [
        {
          'type': 'create_part',
          'name': name,
          'size': [v[0], v[1], v[2]],
          'position': [v[3], v[4], v[5]],
          'color': [v[6], v[7], v[8]],
          'anchored': _anchored,
        }
      ]
    };
  }

  Future<void> _copyPackage() async {
    final data = _package();
    if (data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check the name and numeric limits.')),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bridge package copied. Paste it into the in-game bridge panel.')),
    );
  }

  Widget _field(String label, TextEditingController controller) => SizedBox(
    width: 92,
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
      decoration: InputDecoration(labelText: label, isDense: true, border: const OutlineInputBorder()),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final data = _package();
    final preview = data == null ? 'Enter valid values to preview the package.' :
      const JsonEncoder.withIndent('  ').convert(data);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Text('Studio Lite bridge', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Create a small, validated package and paste it into the Studio Lite in-game bridge. This is a manual handoff, not a live connection.', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 18),
        TextField(controller: _name, maxLength: 40, decoration: const InputDecoration(labelText: 'Part name', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        const Text('Size', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [_field('Width', _sx), _field('Height', _sy), _field('Depth', _sz)]),
        const SizedBox(height: 16),
        const Text('Position', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [_field('X', _px), _field('Y', _py), _field('Z', _pz)]),
        const SizedBox(height: 16),
        const Text('Color (0 to 1)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [_field('Red', _r), _field('Green', _g), _field('Blue', _b)]),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Anchored'),
          subtitle: const Text('Keep the part fixed in place.'),
          value: _anchored,
          onChanged: (value) => setState(() => _anchored = value),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(onPressed: data == null ? null : _copyPackage, icon: const Icon(Icons.copy), label: const Text('Copy bridge package')),
        const SizedBox(height: 18),
        const Text('Package preview', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(10)),
          child: SelectableText(preview, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
        ),
        const SizedBox(height: 14),
        const Text('In Studio Lite, install the bridge LocalScript under StarterPlayerScripts, run your project, paste this package into its panel, then tap Validate and build. Parts are created in the running session only and are not automatically saved to the place.', style: TextStyle(fontSize: 12, color: Colors.white54)),
      ],
    );
  }
}
