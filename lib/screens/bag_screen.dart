import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../custody_location.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'intake_screen.dart';

class BagScreen extends StatefulWidget {
  const BagScreen({required this.id, super.key});
  final int id;

  @override
  State<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends State<BagScreen> {
  Map<String, dynamic>? bag;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final result = asMap(await AppScope.of(context).api.get('/api/v1/bags/${widget.id}'));
      if (mounted) setState(() { bag = result; error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  bool allows(String action) => ((bag?['allowedActions'] as List?) ?? []).contains(action);

  Future<void> _photo(String stage) async {
    final shot = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 72);
    if (shot == null || !mounted) return;
    await AppScope.of(context).api.upload('/api/v1/bags/${widget.id}/photos?stage=$stage', shot);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final item = bag;
    return Scaffold(
      appBar: AppBar(title: Text(item?['code']?.toString() ?? 'Bag')),
      body: item == null
          ? Center(child: error == null ? const CircularProgressIndicator() : Text(error!))
          : DefaultTabController(
              length: 5,
              child: Column(
                children: [
                  Material(
                    color: GoLyt.white,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item['customer']['fullName'].toString(), style: const TextStyle(fontSize: 20, color: GoLyt.navy, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          StatusChip(label: item['statusLabel'].toString(), exception: item['exceptionState']?.toString()),
                          const SizedBox(height: 8),
                          const TabBar(
                            isScrollable: true,
                            labelColor: GoLyt.navy,
                            indicatorColor: GoLyt.blue,
                            tabs: [
                              Tab(text: 'Overview'),
                              Tab(text: 'Photos'),
                              Tab(text: 'Custody'),
                              Tab(text: 'Audit'),
                              Tab(text: 'Exceptions'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _overview(item),
                        _photos(item),
                        _custody(item),
                        _audit(item),
                        _exceptions(item),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _overview(Map<String, dynamic> item) {
    final customer = asMap(item['customer']);
    final manifest = item['manifest'] == null ? null : asMap(item['manifest']);
    final bookingNumber = customer['bookingNumber']?.toString();
    final bookingId = customer['bookingId'];
    final bookingLabel = (bookingNumber != null && bookingNumber.isNotEmpty && bookingNumber != 'null')
        ? (bookingId != null ? '$bookingNumber (#$bookingId)' : bookingNumber)
        : (bookingId == null ? '—' : '#$bookingId');
    final airline = manifest?['airline']?.toString();
    final flight = manifest?['flightNumber']?.toString();
    final airlineLabel = [
      if (airline != null && airline.isNotEmpty) airline,
      if (flight != null && flight.isNotEmpty) flight,
    ].join(' · ');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _line(
                'Customer',
                customer['fullName']?.toString() ?? '—',
                onView: () => _showCustomerInfo(customer, bookingLabel),
              ),
              _line('Booking', bookingLabel),
              _line('KIA arrival', customer['kiaArrivalDate']?.toString() ?? '—'),
              _line('Phone', customer['phone']?.toString() ?? '—'),
              _line('Passport', customer['passportNumber']?.toString() ?? '—'),
              if (airlineLabel.isNotEmpty) _line('Airline to ZNZ', airlineLabel),
              if (manifest != null)
                _line(
                  'Manifest',
                  manifest['number']?.toString() ?? '—',
                  onView: () => _showManifestInfo(manifest),
                ),
              _line('Weight', '${item['weightKg']} kg'),
              _line('Seal', item['sealNumber']?.toString() ?? 'Not sealed'),
              _line('Location', item['currentLocation'].toString()),
              _line('Storage', item['storageCode']?.toString() ?? '—'),
              _line('Condition', item['condition']?.toString() ?? '—'),
              _line('Colour', item['color'].toString()),
              _line('Type', item['bagType'].toString()),
              _line('Description', item['description'].toString()),
              _line('Zanzibar arrival', customer['zanzibarTravelDate']?.toString() ?? '—'),
              _line('Zanzibar departure', customer['zanzibarDepartureDate']?.toString() ?? '—'),
              _line('Bag travel window', bagTravelWindowText(customer)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: FutureBuilder<List<int>>(
            future: AppScope.of(context).api.bytes('/api/v1/bags/${widget.id}/qr'),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
              return Image.memory(
                Uint8List.fromList(snapshot.data!),
                width: 160,
                height: 160,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  width: 160,
                  height: 160,
                  child: Center(child: Icon(Icons.qr_code_2, size: 64, color: GoLyt.muted)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        GoActionButton(
          secondary: true,
          icon: Icons.print_outlined,
          label: 'Print QR label',
          onPressed: () => _printLabel(item),
        ),
        if (allows('share')) ...[
          const SizedBox(height: 10),
          GoActionButton(
            icon: Icons.chat_outlined,
            label: 'Share via WhatsApp',
            onPressed: () => _share(item, whatsapp: true),
          ),
          const SizedBox(height: 10),
          GoActionButton(
            secondary: true,
            icon: Icons.email_outlined,
            label: 'Share via email',
            onPressed: () => _share(item, whatsapp: false),
          ),
        ],
        if (AppScope.of(context).isKia) ...[
          const SizedBox(height: 10),
          GoActionButton(
            secondary: true,
            icon: Icons.luggage_outlined,
            label: 'Add another bag to this booking',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => IntakeScreen(bookingId: (customer['bookingId'] as num).toInt()))),
          ),
        ],
        const SizedBox(height: 16),
        if (allows('receive')) _ReceiveForm(bag: item, onDone: _load, onPhoto: _photo),
        if (allows('seal')) _SealForm(bag: item, onDone: _load, onPhoto: _photo),
        if (allows('addToManifest') && AppScope.of(context).isKia) ...[
          GoActionButton(
            label: 'Submit to Finance (shipment)',
            onPressed: () => guard(context, () async {
              final created = asMap(await AppScope.of(context).api.post('/api/v1/shipments', {
                'bagIds': [widget.id],
                'notes': 'Submitted from bag ${item['code']}',
              }));
              await AppScope.of(context).api.post('/api/v1/shipments/${created['id']}/submit');
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Shipment ${created['code']} submitted to Finance')),
                );
              }
              await _load();
            }),
          ),
          const SizedBox(height: 10),
        ],
        if (allows('receiveZnz')) _ZnzForm(bag: item, onDone: _load, onPhoto: _photo),
        if (allows('transitHotel')) ...[
          GoActionButton(
            label: 'En route to hotel',
            onPressed: () => guard(context, () async {
              await AppScope.of(context).api.post('/api/v1/bags/${widget.id}/transit-hotel', await custodyLocation());
              await _load();
            }),
          ),
          const SizedBox(height: 10),
        ],
        if (allows('deliverHotel')) DeliverHotelForm(bagId: widget.id, onPhoto: _photo, onDone: _load),
        if (allows('store')) _StoreForm(onDone: _load, bagId: widget.id),
        if (allows('ready')) ...[
          GoActionButton(
            label: 'Mark ready for hotel delivery',
            onPressed: () => guard(context, () async { await AppScope.of(context).api.post('/api/v1/bags/${widget.id}/ready'); await _load(); }),
          ),
          const SizedBox(height: 10),
        ],
        if (allows('release')) _ReleaseForm(bagId: widget.id, onDone: _load),
        if (allows('cancel')) TextButton(onPressed: () => guard(context, () async { await AppScope.of(context).api.post('/api/v1/bags/${widget.id}/cancel'); await _load(); }), child: const Text('Cancel booking')),
        if (allows('exception')) _ExceptionForm(bagId: widget.id, onDone: _load),
        if (allows('correct')) _CorrectForm(bagId: widget.id, onDone: _load),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _photos(Map<String, dynamic> item) {
    final photos = (item['photos'] as List).map(asMap).toList();
    final session = AppScope.of(context);
    final stages = <String, String>{
      if (session.isKia) 'KIA_FULL': 'Full bag',
      if (session.isKia) 'KIA_TAG': 'Tag side',
      if (session.isKia) 'KIA_SEAL': 'Seal',
      if (session.isZnz) 'ZNZ_CONDITION': 'Arrival condition',
      if (session.isZnz) 'ZNZ_SEAL': 'Arrival seal',
      if (session.isZnz) 'HOTEL_DELIVERY': 'Hotel delivery',
      if (session.canWrite) 'EXCEPTION': 'Exception',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: stages.entries.map((entry) => OutlinedButton(onPressed: () => guard(context, () => _photo(entry.key)), child: Text(entry.value))).toList(),
        ),
        const SizedBox(height: 12),
        if (photos.isEmpty) const Text('No photos yet.'),
        ...photos.map((photo) {
          final id = (photo['id'] as num).toInt();
          return GoCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(width: 56, height: 56, child: _mediaImage(id, fit: BoxFit.cover)),
              ),
              title: Text(photo['stage'].toString()),
              subtitle: Text('${photo['capturedBy']} · ${pretty(photo['capturedAt'])}'),
              onTap: () => showDialog<void>(
                context: context,
                builder: (context) => Dialog(
                  child: InteractiveViewer(child: _mediaImage(id, fit: BoxFit.contain)),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }


  Widget _mediaImage(int id, {BoxFit fit = BoxFit.cover}) {
    final session = AppScope.of(context);
    final root = session.api.baseUrl.endsWith('/') ? session.api.baseUrl.substring(0, session.api.baseUrl.length - 1) : session.api.baseUrl;
    return Image.network(
      '$root/api/v1/media/$id',
      fit: fit,
      headers: {
        'Accept': 'image/*',
        if (session.api.token != null) 'Authorization': 'Bearer ${session.api.token}',
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const ColoredBox(
          color: GoLyt.border,
          child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
        );
      },
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: GoLyt.border,
        child: Center(child: Icon(Icons.broken_image_outlined, color: GoLyt.muted)),
      ),
    );
  }

  Widget _custody(Map<String, dynamic> item) {
    final rows = (item['custody'] as List).map(asMap).toList();
    if (rows.isEmpty) return const Center(child: Text('No custody events yet.'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: rows.map((row) => GoCard(child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(row['eventType'].toString().replaceAll('_', ' ')),
        subtitle: Text('${row['userName']} · ${row['location']}\n${pretty(row['createdAt'])}${row['notes'] == null ? '' : '\n${row['notes']}'}'),
      ))).toList(),
    );
  }

  Widget _audit(Map<String, dynamic> item) {
    final rows = (item['audits'] as List).map(asMap).toList();
    if (rows.isEmpty) return const Center(child: Text('No audit records yet.'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: rows.map((row) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text('${pretty(row['createdAt'])} — ${row['userName']} — ${row['action']}', style: const TextStyle(color: GoLyt.text)),
      )).toList(),
    );
  }

  Widget _exceptions(Map<String, dynamic> item) {
    final rows = (item['exceptions'] as List).map(asMap).toList();
    if (rows.isEmpty) return const Center(child: Text('No exceptions.'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: rows.map((row) => GoCard(child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text('${row['typeLabel']} · ${row['priority']}'),
        subtitle: Text('${row['status']}\n${row['description']}'),
      ))).toList(),
    );
  }

  Widget _line(String label, String value, {VoidCallback? onView}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: GoLyt.lightBlue))),
          Expanded(child: Text(value, style: const TextStyle(color: GoLyt.navy, fontWeight: FontWeight.w600))),
          if (onView != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              tooltip: 'View $label',
              onPressed: onView,
              icon: const Icon(Icons.visibility_outlined, color: GoLyt.cyan, size: 22),
            ),
        ],
      ),
    );
  }

  void _showCustomerInfo(Map<String, dynamic> customer, String bookingLabel) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Customer'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogLine('Name', customer['fullName']?.toString() ?? '—'),
              _dialogLine('Phone', customer['phone']?.toString() ?? '—'),
              _dialogLine('Email', customer['email']?.toString() ?? '—'),
              _dialogLine('Nationality', customer['nationality']?.toString() ?? '—'),
              _dialogLine('Passport', customer['passportNumber']?.toString() ?? '—'),
              _dialogLine('Booking', bookingLabel),
              _dialogLine('KIA arrival', customer['kiaArrivalDate']?.toString() ?? '—'),
              _dialogLine('Arrival flight', customer['internationalArrivalFlight']?.toString() ?? '—'),
              _dialogLine('Zanzibar arrival', customer['zanzibarTravelDate']?.toString() ?? '—'),
              _dialogLine('Zanzibar departure', customer['zanzibarDepartureDate']?.toString() ?? '—'),
              _dialogLine('Bag travel window', bagTravelWindowText(customer)),
              _dialogLine('Zanzibar flight', customer['zanzibarFlight']?.toString() ?? '—'),
              _dialogLine('Hotel', customer['zanzibarHotel']?.toString() ?? '—'),
              _dialogLine('Tour operator', customer['tourOperator']?.toString() ?? '—'),
              _dialogLine('Booking ref', customer['bookingReference']?.toString() ?? '—'),
              _dialogLine('Notes', customer['notes']?.toString() ?? '—'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showManifestInfo(Map<String, dynamic> manifest) {
    final airline = manifest['airline']?.toString();
    final flight = manifest['flightNumber']?.toString();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Manifest'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogLine('Number', manifest['number']?.toString() ?? '—'),
              _dialogLine('Airline to ZNZ', (airline == null || airline.isEmpty) ? '—' : airline),
              _dialogLine('Flight', (flight == null || flight.isEmpty) ? '—' : flight),
              _dialogLine('Status', manifest['status']?.toString() ?? '—'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _dialogLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: GoLyt.lightBlue, fontWeight: FontWeight.w600))),
          Expanded(child: Text(value, style: const TextStyle(color: GoLyt.navy, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }

  Future<void> _share(Map<String, dynamic> item, {required bool whatsapp}) async {
    final message = item['shareMessage'].toString();
    final uri = whatsapp
        ? Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}')
        : Uri.parse('mailto:${asMap(item['customer'])['email']}?subject=${Uri.encodeComponent('Your GoLyt luggage ${item['code']}')}&body=${Uri.encodeComponent(message)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _printLabel(Map<String, dynamic> item) async {
    final qr = Uint8List.fromList(await AppScope.of(context).api.bytes('/api/v1/bags/${widget.id}/qr'));
    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a6,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text('GoLyt', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0x071C37))),
          pw.SizedBox(height: 8),
          pw.Text(item['code'].toString(), style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Image(pw.MemoryImage(qr), width: 140, height: 140),
          pw.SizedBox(height: 8),
          pw.Text('Kilimanjaro → Zanzibar'),
          pw.Text(asMap(item['customer'])['fullName'].toString()),
        ],
      ),
    ));
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }
}

class _ReceiveForm extends StatefulWidget {
  const _ReceiveForm({required this.bag, required this.onDone, required this.onPhoto});
  final Map<String, dynamic> bag;
  final Future<void> Function() onDone;
  final Future<void> Function(String stage) onPhoto;

  @override
  State<_ReceiveForm> createState() => _ReceiveFormState();
}

class _ReceiveFormState extends State<_ReceiveForm> {
  late final weight = TextEditingController(text: widget.bag['weightKg'].toString());
  final note = TextEditingController();
  String condition = 'GOOD';
  bool confirmed = false;

  @override
  void dispose() {
    weight.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Receive at KIA'),
          LabeledField(label: 'Weight (kg)', controller: weight, keyboard: const TextInputType.numberWithOptions(decimal: true)),
          ChoiceField(label: 'Condition', value: condition, options: const {'GOOD': 'Good', 'MINOR': 'Minor existing damage', 'DAMAGED': 'Damaged'}, onChanged: (value) => setState(() => condition = value)),
          if (condition == 'DAMAGED') LabeledField(label: 'Damage note', controller: note),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: confirmed,
            onChanged: (value) => setState(() => confirmed = value ?? false),
            title: const Text('Customer confirms personal effects and no prohibited items'),
          ),
          OutlinedButton(onPressed: () => guard(context, () => widget.onPhoto('KIA_FULL')), child: const Text('Capture full bag')),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => guard(context, () => widget.onPhoto('KIA_TAG')), child: const Text('Capture tag side')),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => guard(context, () async {
              await AppScope.of(context).api.post('/api/v1/bags/${widget.bag['id']}/receive', {
                ...await custodyLocation(),
                'weightKg': double.tryParse(weight.text) ?? 0,
                'condition': condition,
                'prohibitedConfirmed': confirmed,
                'damageNote': note.text,
              });
              await widget.onDone();
            }),
            child: const Text('Confirm receipt'),
          ),
        ],
      ),
    );
  }
}

class _SealForm extends StatefulWidget {
  const _SealForm({required this.bag, required this.onDone, required this.onPhoto});
  final Map<String, dynamic> bag;
  final Future<void> Function() onDone;
  final Future<void> Function(String stage) onPhoto;

  @override
  State<_SealForm> createState() => _SealFormState();
}

class _SealFormState extends State<_SealForm> {
  final seal = TextEditingController();
  final note = TextEditingController();
  String condition = 'GOOD';
  bool acceptOver = false;

  @override
  void dispose() {
    seal.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heavy = ((widget.bag['weightKg'] as num?) ?? 0) > 20;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Security seal'),
            if (heavy) const Text('Bag exceeds the 20 kg standard limit.', style: TextStyle(color: GoLyt.warning, fontWeight: FontWeight.w700)),
            LabeledField(label: 'Seal number', controller: seal),
            ChoiceField(label: 'Condition', value: condition, options: const {'GOOD': 'Good', 'MINOR': 'Minor existing damage', 'DAMAGED': 'Damaged'}, onChanged: (value) => setState(() => condition = value)),
            if (condition == 'DAMAGED') LabeledField(label: 'Damage note', controller: note),
            if (heavy) CheckboxListTile(contentPadding: EdgeInsets.zero, value: acceptOver, onChanged: (value) => setState(() => acceptOver = value ?? false), title: const Text('Accept overweight and open a supervisor exception')),
            OutlinedButton(onPressed: () => guard(context, () => widget.onPhoto('KIA_SEAL')), child: const Text('Capture seal photo')),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => guard(context, () async {
                await AppScope.of(context).api.post('/api/v1/bags/${widget.bag['id']}/seal', {
                  'sealNumber': seal.text,
                  'condition': condition,
                  'acceptOverweight': acceptOver,
                  'damageNote': note.text,
                });
                await widget.onDone();
              }),
              child: const Text('Confirm seal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZnzForm extends StatefulWidget {
  const _ZnzForm({required this.bag, required this.onDone, required this.onPhoto});
  final Map<String, dynamic> bag;
  final Future<void> Function() onDone;
  final Future<void> Function(String stage) onPhoto;

  @override
  State<_ZnzForm> createState() => _ZnzFormState();
}

class _ZnzFormState extends State<_ZnzForm> {
  final observed = TextEditingController();
  final note = TextEditingController();
  String condition = 'GOOD';
  bool intact = true;
  bool damaged = false;

  @override
  void dispose() {
    observed.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Receive in Zanzibar'),
          Text('Expected seal: ${widget.bag['sealNumber'] ?? '—'}', style: const TextStyle(color: GoLyt.navy, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          LabeledField(label: 'Seal observed', controller: observed),
          CheckboxListTile(contentPadding: EdgeInsets.zero, value: intact, onChanged: (value) => setState(() { intact = value ?? false; if (intact) damaged = false; }), title: const Text('Seal intact')),
          CheckboxListTile(contentPadding: EdgeInsets.zero, value: damaged, onChanged: (value) => setState(() { damaged = value ?? false; if (damaged) intact = false; }), title: const Text('Seal damaged')),
          ChoiceField(label: 'Condition', value: condition, options: const {'GOOD': 'Good', 'MINOR': 'Minor existing damage', 'DAMAGED': 'Damaged'}, onChanged: (value) => setState(() => condition = value)),
          LabeledField(label: 'Exception note', controller: note, required: false),
          OutlinedButton(onPressed: () => guard(context, () => widget.onPhoto('ZNZ_CONDITION')), child: const Text('Capture arrival photo')),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => guard(context, () => widget.onPhoto('ZNZ_SEAL')), child: const Text('Capture seal photo')),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => guard(context, () async {
              await AppScope.of(context).api.post('/api/v1/bags/${widget.bag['id']}/receive-znz', {
                ...await custodyLocation(),
                'sealObserved': observed.text,
                'sealIntact': intact,
                'sealDamaged': damaged,
                'condition': condition,
                'exceptionNote': note.text,
              });
              await widget.onDone();
            }),
            child: const Text('Confirm receipt'),
          ),
        ],
      ),
    );
  }
}

class _StoreForm extends StatefulWidget {
  const _StoreForm({required this.bagId, required this.onDone});
  final int bagId;
  final Future<void> Function() onDone;

  @override
  State<_StoreForm> createState() => _StoreFormState();
}

class _StoreFormState extends State<_StoreForm> {
  List<Map<String, dynamic>> slots = [];
  String? code;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final rows = asList(await AppScope.of(context).api.get('/api/v1/storage'));
      final open = rows.where((row) => row['status'] == 'Available').toList();
      if (mounted) setState(() { slots = open; code = open.isEmpty ? null : open.first['code'].toString(); });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Assign storage'),
            if (code == null) const Text('No storage positions are free.'),
            if (code != null)
              ChoiceField(
                label: 'Storage location',
                value: code!,
                options: {for (final slot in slots) slot['code'].toString(): slot['code'].toString()},
                onChanged: (value) => setState(() => code = value),
              ),
            FilledButton(
              onPressed: code == null ? null : () => guard(context, () async {
                await AppScope.of(context).api.post('/api/v1/bags/${widget.bagId}/store', {'storageCode': code});
                await widget.onDone();
              }),
              child: const Text('Store bag'),
            ),
          ],
        ),
      ),
    );
  }
}

class DeliverHotelForm extends StatefulWidget {
  const DeliverHotelForm({super.key, this.endpoint, required this.bagId, required this.onPhoto, required this.onDone});
  final int bagId;
  final String? endpoint;
  final Future<void> Function(String stage) onPhoto;
  final Future<void> Function() onDone;

  @override
  State<DeliverHotelForm> createState() => DeliverHotelFormState();
}

class DeliverHotelFormState extends State<DeliverHotelForm> {
  final staffName = TextEditingController();
  final handoverDate = TextEditingController(
    text: DateTime.now().toIso8601String().substring(0, 10),
  );
  final notes = TextEditingController();
  bool authorityVerified = false;

  @override
  void dispose() {
    staffName.dispose();
    handoverDate.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 10),
      child: GoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Hotel handover (POD)'),
            LabeledField(label: 'Hotel staff full name', controller: staffName),
            LabeledField(label: 'Handover date (YYYY-MM-DD)', controller: handoverDate),
            LabeledField(label: 'Notes', controller: notes, required: false),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: authorityVerified,
              onChanged: (value) => setState(() => authorityVerified = value ?? false),
              title: const Text('Recipient authorised (hotel staff verified)'),
            ),
            FilledButton(
              onPressed: () => guard(context, () async {
                if (staffName.text.trim().isEmpty) {
                  throw ApiException('Hotel staff full name is required.', 400);
                }
                if (!authorityVerified) {
                  throw ApiException('Confirm the recipient is authorised.', 400);
                }
                final api = AppScope.of(context).api;
                await widget.onPhoto('HOTEL_DELIVERY');
                await api.post(widget.endpoint ?? '/api/v1/bags/${widget.bagId}/deliver-hotel', {
                  ...await custodyLocation(),
                  'hotelStaffFullName': staffName.text.trim(),
                  'handoverDate': handoverDate.text.trim(),
                  'authorityVerified': authorityVerified,
                  'notes': notes.text.trim().isEmpty ? null : notes.text.trim(),
                });
                await widget.onDone();
              }),
              child: const Text('Confirm delivered at hotel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReleaseForm extends StatefulWidget {
  const _ReleaseForm({required this.bagId, required this.onDone});
  final int bagId;
  final Future<void> Function() onDone;

  @override
  State<_ReleaseForm> createState() => _ReleaseFormState();
}

class _ReleaseFormState extends State<_ReleaseForm> {
  final collectedBy = TextEditingController();
  final notes = TextEditingController();
  bool verified = false;
  bool confirmed = false;

  @override
  void dispose() {
    collectedBy.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Customer collection (exception / legacy)'),
            LabeledField(label: 'Collected by', controller: collectedBy),
            LabeledField(label: 'Notes', controller: notes, required: false),
            CheckboxListTile(contentPadding: EdgeInsets.zero, value: verified, onChanged: (value) => setState(() => verified = value ?? false), title: const Text('ID verified')),
            CheckboxListTile(contentPadding: EdgeInsets.zero, value: confirmed, onChanged: (value) => setState(() => confirmed = value ?? false), title: const Text('Exception path: bag collected by customer (normal end state is hotel delivery)')),
            FilledButton(
              onPressed: () => guard(context, () async {
                await AppScope.of(context).api.post('/api/v1/bags/${widget.bagId}/release', {
                  'collectedBy': collectedBy.text,
                  'idVerified': verified,
                  'notes': notes.text,
                  'confirmed': confirmed,
                });
                await widget.onDone();
              }),
              child: const Text('Release bag'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExceptionForm extends StatefulWidget {
  const _ExceptionForm({required this.bagId, required this.onDone});
  final int bagId;
  final Future<void> Function() onDone;

  @override
  State<_ExceptionForm> createState() => _ExceptionFormState();
}

class _ExceptionFormState extends State<_ExceptionForm> {
  final description = TextEditingController();
  String type = 'DELAYED';
  String priority = 'NORMAL';

  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Raise exception'),
            ChoiceField(label: 'Type', value: type, options: const {
              'OVERWEIGHT': 'Bag overweight',
              'NOT_RECEIVED': 'Bag not received',
              'DELAYED': 'Bag delayed',
              'SEAL_MISMATCH': 'Seal mismatch',
              'SEAL_DAMAGED': 'Seal damaged',
              'DAMAGED': 'Bag damaged',
              'WRONG_BAG': 'Wrong bag',
              'MANIFEST_DISCREPANCY': 'Manifest discrepancy',
              'COLLECTION_DELAYED': 'Collection delayed',
              'AIRLINE_HANDOVER': 'Airline handover issue',
              'OTHER': 'Other',
            }, onChanged: (value) => setState(() => type = value)),
            ChoiceField(label: 'Priority', value: priority, options: const {'NORMAL': 'Normal', 'HIGH': 'High', 'CRITICAL': 'Critical'}, onChanged: (value) => setState(() => priority = value)),
            LabeledField(label: 'Description', controller: description),
            FilledButton(
              onPressed: () => guard(context, () async {
                await AppScope.of(context).api.post('/api/v1/exceptions', {
                  'bagId': widget.bagId,
                  'type': type,
                  'description': description.text,
                  'priority': priority,
                });
                await widget.onDone();
              }),
              child: const Text('Save exception'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CorrectForm extends StatefulWidget {
  const _CorrectForm({required this.bagId, required this.onDone});
  final int bagId;
  final Future<void> Function() onDone;

  @override
  State<_CorrectForm> createState() => _CorrectFormState();
}

class _CorrectFormState extends State<_CorrectForm> {
  final reason = TextEditingController();
  final storage = TextEditingController();
  String status = 'RECEIVED_KIA';

  @override
  void dispose() {
    reason.dispose();
    storage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Admin correction'),
            ChoiceField(label: 'Status', value: status, options: const {
              'BOOKED': 'Booked',
              'RECEIVED_KIA': 'Received at KIA',
              'SEALED': 'Sealed',
              'HANDED_AIRLINE': 'Handed to airline',
              'RECEIVED_ZNZ': 'Received in Zanzibar',
              'STORED': 'Stored',
              'READY': 'Ready',
              'IN_TRANSIT_HOTEL': 'En route to hotel',
              'DELIVERED_HOTEL': 'Delivered to hotel',
              'COLLECTED': 'Collected',
              'CANCELLED': 'Cancelled',
            }, onChanged: (value) => setState(() => status = value)),
            LabeledField(label: 'Reason', controller: reason),
            LabeledField(label: 'Storage code', controller: storage, required: false),
            OutlinedButton(
              onPressed: () => guard(context, () async {
                await AppScope.of(context).api.post('/api/v1/bags/${widget.bagId}/correct', {
                  'status': status,
                  'reason': reason.text,
                  'storageCode': storage.text,
                });
                await widget.onDone();
              }),
              child: const Text('Record correction'),
            ),
          ],
        ),
      ),
    );
  }
}
