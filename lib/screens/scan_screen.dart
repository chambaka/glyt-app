import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bag_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final code = TextEditingController();
  bool opening = false;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _open(String raw) async {
    if (opening) return;
    final value = raw.trim();
    if (value.isEmpty) return;
    setState(() => opening = true);
    try {
      final bag = asMap(await AppScope.of(context).api.post('/api/v1/qr/scan', {'code': value}));
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => BagScreen(id: (bag['id'] as num).toInt())));
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan bag'), actions: const [Padding(padding: EdgeInsets.only(right: 12), child: BrandLogo(height: 28, compact: true))]),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text('Point at a GoLyt bag QR, or enter the code below.', style: TextStyle(color: GoLyt.muted, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: MobileScanner(
                onDetect: (capture) {
                  final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
                  if (raw != null) {
                    guard(context, () => _open(raw));
                  }
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: TextField(controller: code, decoration: const InputDecoration(labelText: 'Bag ID'), textCapitalization: TextCapitalization.characters)),
                const SizedBox(width: 8),
                FilledButton(onPressed: () => guard(context, () => _open(code.text)), child: const Text('Open')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
