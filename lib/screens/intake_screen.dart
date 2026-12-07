import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bag_screen.dart';
import 'label_scan_screen.dart';

/// Registers a bag onto an existing booking. Bookings must be created explicitly first.
class IntakeScreen extends StatefulWidget {
  const IntakeScreen({required this.bookingId, super.key});
  final int bookingId;

  @override
  State<IntakeScreen> createState() => _IntakeScreenState();
}

class _IntakeScreenState extends State<IntakeScreen> {
  final fields = <String, TextEditingController>{
    'color': TextEditingController(),
    'weightKg': TextEditingController(),
    'description': TextEditingController(),
    'originalAirlineTag': TextEditingController(),
  };
  String bagType = 'SUITCASE';
  String? labelCode;
  bool busy = false;
  Map<String, dynamic>? booking;
  String? bookingError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBooking());
  }

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _value(String key) => fields[key]!.text.trim();

  Future<void> _loadBooking() async {
    try {
      final row = asMap(await AppScope.of(context).api.get('/api/v1/bookings/${widget.bookingId}'));
      if (mounted) setState(() { booking = row; bookingError = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => bookingError = e.message);
    }
  }

  Future<void> _scanLabel() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const LabelScanScreen()),
    );
    if (!mounted || code == null || code.isEmpty) return;
    setState(() => labelCode = code);
  }

  Future<void> _save() async {
    final current = booking;
    if (current == null) return;
    if (current['status']?.toString() != 'OPEN') {
      throw ApiException('Bags can only be added to OPEN bookings.', 400);
    }
    final sticker = labelCode?.trim();
    if (sticker == null || sticker.isEmpty) {
      throw ApiException('Scan a pre-printed bag label before registering.', 400);
    }
    setState(() => busy = true);
    try {
      final created = asMap(await AppScope.of(context).api.post('/api/v1/bags', {
        'bookingId': widget.bookingId,
        'labelCode': sticker,
        'bag': {
          'bagType': bagType,
          'color': _value('color'),
          'weightKg': double.tryParse(_value('weightKg')) ?? 0,
          'description': _value('description'),
          'originalAirlineTag': _value('originalAirlineTag'),
        },
      }));
      if (!mounted) return;
      await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => BagScreen(id: (created['id'] as num).toInt())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = booking;
    final open = item?['status']?.toString() == 'OPEN';
    return Scaffold(
      appBar: AppBar(title: const Text('Add bag')),
      body: item == null
          ? Center(child: bookingError == null ? const CircularProgressIndicator() : Text(bookingError!))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['bookingNumber']?.toString() ?? '—', style: GoogleFonts.manrope(color: GoLyt.navy, fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(item['customerName']?.toString() ?? '—', style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
                      Text(
                        '${item['status']} · ZNZ ${item['zanzibarTravelDate'] ?? '—'}',
                        style: GoogleFonts.manrope(color: GoLyt.muted, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const SectionTitle('Bag label'),
                const Text('Scan the pre-printed sticker that will stay on this bag.', style: TextStyle(fontSize: 13)),
                const SizedBox(height: 10),
                GoCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          labelCode == null ? 'No sticker scanned' : labelCode!,
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w800,
                            color: labelCode == null ? GoLyt.muted : GoLyt.navy,
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: open && !busy ? () => guard(context, _scanLabel) : null,
                        child: Text(labelCode == null ? 'Scan' : 'Rescan'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const SectionTitle('Bag'),
                const Text('Each physical bag gets its own ID, QR code and photos.', style: TextStyle(fontSize: 13)),
                const SizedBox(height: 10),
                ChoiceField(label: 'Bag type', value: bagType, options: const {'SUITCASE': 'Suitcase', 'DUFFEL': 'Duffel', 'BACKPACK': 'Backpack', 'OTHER': 'Other'}, onChanged: (value) => setState(() => bagType = value)),
                LabeledField(label: 'Colour', controller: fields['color']!),
                LabeledField(label: 'Weight (kg)', controller: fields['weightKg']!, keyboard: const TextInputType.numberWithOptions(decimal: true)),
                LabeledField(label: 'Description', controller: fields['description']!),
                LabeledField(label: 'Original airline tag', controller: fields['originalAirlineTag']!, required: false),
                const SizedBox(height: 8),
                GoActionButton(
                  label: busy ? 'Saving…' : 'Register bag',
                  onPressed: busy || !open || labelCode == null ? null : () => guard(context, _save),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
