import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

/// Scans a pre-printed unused bag label and pops with the canonical code.
class LabelScanScreen extends StatefulWidget {
  const LabelScanScreen({super.key});

  @override
  State<LabelScanScreen> createState() => _LabelScanScreenState();
}

class _LabelScanScreenState extends State<LabelScanScreen> {
  final code = TextEditingController();
  bool opening = false;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _resolve(String raw) async {
    if (opening) return;
    final value = raw.trim();
    if (value.isEmpty) return;
    setState(() => opening = true);
    try {
      final result = asMap(await AppScope.of(context).api.post('/api/v1/qr/resolve', {'code': value}));
      if (!mounted) return;
      final type = result['type']?.toString();
      final resolved = result['code']?.toString();
      if (type == 'UNUSED_LABEL' && resolved != null && resolved.isNotEmpty) {
        Navigator.pop(context, resolved);
        return;
      }
      if (type == 'BAG') {
        throw ApiException('That QR is already registered as a bag. Scan an unused sticker.', 400);
      }
      throw ApiException('Unused bag label not found. Scan a pre-printed sticker from stock.', 404);
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan bag label')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              'Scan a pre-printed GoLyt sticker, or enter the code below.',
              style: TextStyle(color: GoLyt.muted, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: MobileScanner(
                onDetect: (capture) {
                  final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
                  if (raw != null) {
                    guard(context, () => _resolve(raw));
                  }
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: code,
                    decoration: const InputDecoration(labelText: 'Label code'),
                    textCapitalization: TextCapitalization.characters,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: opening ? null : () => guard(context, () => _resolve(code.text)),
                  child: Text(opening ? '…' : 'Use'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
