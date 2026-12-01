import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'dashboard_screen.dart';
import 'customer_create_screen.dart';
import 'customers_screen.dart';
import 'intake_screen.dart';

/// KIA booking-first flow: create / pick a booking, then add bags to it.
class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  final query = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  bool loading = true;
  /// OPEN | PENDING_PAYMENT | ALL
  String statusFilter = 'OPEN';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final all = asList(await AppScope.of(context).api.get('/api/v1/bookings'));
      if (!mounted) return;
      setState(() {
        rows = all;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
      rethrow;
    }
  }

  List<Map<String, dynamic>> get _filtered {
    final q = query.text.trim().toLowerCase();
    return rows.where((row) {
      final status = row['status']?.toString() ?? '';
      if (statusFilter != 'ALL' && status != statusFilter) return false;
      if (q.isEmpty) return true;
      final hay = [
        row['bookingNumber'],
        row['customerName'],
        row['internationalArrivalFlight'],
        row['bookingReference'],
        row['zanzibarHotel'],
        row['status'],
      ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bookings'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => guard(context, _load),
            icon: const Icon(Icons.refresh_rounded),
          ),
          TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerListScreen())),
            child: const Text('Customers'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: GoLyt.cyan,
        foregroundColor: GoLyt.white,
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const BookingCreateScreen()));
          if (!mounted) return;
          await guard(context, _load);
        },
        icon: const Icon(Icons.add),
        label: const Text('New booking'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Website and desk bookings need PSP payment before bags. Prefer Card (CRDB); mobile money also works. Unpaid desk bookings stay PENDING_PAYMENT until paid.',
              style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600, height: 1.35),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: query,
              decoration: const InputDecoration(
                labelText: 'Booking, name, flight, hotel, ref',
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: (_) => setState(() {}),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: DropdownButtonFormField<String>(
              value: statusFilter,
              decoration: const InputDecoration(labelText: 'Status filter'),
              items: const [
                DropdownMenuItem(value: 'OPEN', child: Text('Open (ready for bags)')),
                DropdownMenuItem(value: 'PENDING_PAYMENT', child: Text('Unpaid (collect PSP)')),
                DropdownMenuItem(value: 'ALL', child: Text('All statuses')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => statusFilter = value);
              },
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    color: GoLyt.cyan,
                    onRefresh: () => guard(context, _load),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      children: list.isEmpty
                          ? [
                              Text(
                                statusFilter == 'OPEN'
                                    ? 'No open bookings. Collect desk PSP or wait for website pay, then intake bags.'
                                    : statusFilter == 'PENDING_PAYMENT'
                                        ? 'No unpaid bookings. Desk walk-ups appear here until PSP succeeds.'
                                        : 'No bookings match that search.',
                                style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600),
                              ),
                            ]
                          : list.map((row) => _BookingTile(booking: row, onChanged: _load)).toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({required this.booking, required this.onChanged});
  final Map<String, dynamic> booking;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final open = booking['status']?.toString() == 'OPEN';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GoCard(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => BookingDetailScreen(id: (booking['id'] as num).toInt())),
          );
          await onChanged();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking['bookingNumber']?.toString() ?? '—',
                    style: GoogleFonts.manrope(color: GoLyt.navy, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                StatusChip(label: booking['status']?.toString() ?? '—'),
              ],
            ),
            const SizedBox(height: 4),
            Text(booking['customerName']?.toString() ?? '—', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, color: GoLyt.text)),
            Text(
              [
                '${booking['internationalArrivalFlight'] ?? '—'}',
                'KIA ${booking['kiaArrivalDate'] ?? '—'}',
                'ZNZ ${booking['zanzibarTravelDate'] ?? '—'}',
                if ((booking['zanzibarDepartureDate']?.toString() ?? '').isNotEmpty)
                  'depart ${booking['zanzibarDepartureDate']}',
              ].join(' · '),
              style: GoogleFonts.manrope(color: GoLyt.muted, fontSize: 12, fontWeight: FontWeight.w600),
            ),
            if (open) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonal(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => IntakeScreen(bookingId: (booking['id'] as num).toInt())),
                    );
                    await onChanged();
                  },
                  child: const Text('Add bag'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class BookingCreateScreen extends StatefulWidget {
  const BookingCreateScreen({
    super.key,
    this.customerId,
    this.customerName,
    this.customerPassport,
    this.customerNationality,
  });

  final int? customerId;
  final String? customerName;
  final String? customerPassport;
  final String? customerNationality;

  @override
  State<BookingCreateScreen> createState() => _BookingCreateScreenState();
}

class _BookingCreateScreenState extends State<BookingCreateScreen> {
  static const _addFlight = '__add__';

  final fields = <String, TextEditingController>{
    'internationalArrivalFlight': TextEditingController(),
    'kiaArrivalDate': TextEditingController(),
    'zanzibarTravelDate': TextEditingController(),
    'zanzibarDepartureDate': TextEditingController(),
    'zanzibarFlight': TextEditingController(),
    'tourOperator': TextEditingController(),
    'bookingReference': TextEditingController(),
    'zanzibarHotel': TextEditingController(),
    'notes': TextEditingController(),
    'bagCount': TextEditingController(text: '1'),
  };
  final customerQuery = TextEditingController();
  final _customerDebounce = Debouncer();
  List<Map<String, dynamic>> customerHits = [];
  Map<String, String> intlFlightOptions = {};
  Map<String, String> znzFlightOptions = {};
  String intlFlight = '';
  String znzFlight = '';
  int? customerId;
  String? customerName;
  String? customerPassport;
  String? customerNationality;
  bool searching = false;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    customerId = widget.customerId;
    customerName = widget.customerName;
    customerPassport = widget.customerPassport;
    customerNationality = widget.customerNationality;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await guard(context, _loadFlights);
      if (customerId == null && mounted) {
        await guard(context, _searchCustomers);
      }
    });
  }

  Future<void> _loadFlights() async {
    final api = AppScope.of(context).api;
    final intl = asList(await api.get('/api/v1/public/flights?corridor=INTERNATIONAL_ARRIVAL'));
    final znz = asList(await api.get('/api/v1/public/flights?corridor=ZNZ'));
    if (!mounted) return;
    setState(() {
      intlFlightOptions = _flightOptions(intl);
      znzFlightOptions = _flightOptions(znz);
    });
  }

  Map<String, String> _flightOptions(List<Map<String, dynamic>> rows) {
    final options = <String, String>{};
    for (final row in rows) {
      final code = row['code']?.toString() ?? '';
      if (code.isEmpty) continue;
      options[code] = row['label']?.toString().isNotEmpty == true ? row['label'].toString() : code;
    }
    options[_addFlight] = 'Other / add flight…';
    return options;
  }

  Future<void> _onFlightChanged(String corridor, String next) async {
    if (next != _addFlight) {
      setState(() {
        if (corridor == 'ZNZ') {
          znzFlight = next;
          fields['zanzibarFlight']!.text = next;
        } else {
          intlFlight = next;
          fields['internationalArrivalFlight']!.text = next;
        }
      });
      return;
    }
    final entered = await _promptFlight(corridor == 'ZNZ' ? 'Zanzibar flight' : 'International arrival flight');
    if (entered == null || entered.trim().isEmpty) return;
    final created = asMap(await AppScope.of(context).api.post('/api/v1/flights', {
      'corridor': corridor,
      'code': entered.trim(),
    }));
    final code = created['code']?.toString() ?? entered.trim().toUpperCase();
    final label = created['label']?.toString().isNotEmpty == true ? created['label'].toString() : code;
    if (!mounted) return;
    setState(() {
      if (corridor == 'ZNZ') {
        znzFlightOptions = {...znzFlightOptions}..remove(_addFlight);
        znzFlightOptions[code] = label;
        znzFlightOptions[_addFlight] = 'Other / add flight…';
        znzFlight = code;
        fields['zanzibarFlight']!.text = code;
      } else {
        intlFlightOptions = {...intlFlightOptions}..remove(_addFlight);
        intlFlightOptions[code] = label;
        intlFlightOptions[_addFlight] = 'Other / add flight…';
        intlFlight = code;
        fields['internationalArrivalFlight']!.text = code;
      }
    });
  }

  Future<String?> _promptFlight(String title) async {
    final controller = TextEditingController();
    try {
      return showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'e.g. KQ 480'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Add'),
            ),
          ],
        ),
      );
    } finally {
      // Dialog owns the controller until dismissed; dispose after frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    _customerDebounce.dispose();
    customerQuery.dispose();
    super.dispose();
  }

  String _value(String key) => fields[key]!.text.trim();

  DateTime? _parseYmd(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return null;
    return DateTime(int.parse(match.group(1)!), int.parse(match.group(2)!), int.parse(match.group(3)!));
  }

  void _validateStayDates() {
    final kia = _parseYmd(_value('kiaArrivalDate'));
    final travel = _parseYmd(_value('zanzibarTravelDate'));
    final departure = _parseYmd(_value('zanzibarDepartureDate'));
    if (kia == null || travel == null || departure == null) {
      throw ApiException('Enter KIA arrival, Zanzibar arrival, and Zanzibar departure dates.', 400);
    }
    if (travel.isBefore(kia)) {
      throw ApiException('Zanzibar arrival must be on or after KIA arrival.', 400);
    }
    final minDeparture = DateTime(travel.year, travel.month, travel.day + 2);
    if (departure.isBefore(minDeparture)) {
      throw ApiException('Zanzibar departure must be at least two days after Zanzibar arrival so bags can transfer.', 400);
    }
  }


  Future<void> _searchCustomers() async {
    setState(() => searching = true);
    try {
      final q = customerQuery.text.trim();
      final path = q.isEmpty ? '/api/v1/customers' : '/api/v1/customers?q=${Uri.encodeQueryComponent(q)}';
      final all = asList(await AppScope.of(context).api.get(path));
      if (!mounted) return;
      setState(() => customerHits = all);
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  void _pickCustomer(Map<String, dynamic> row) {
    setState(() {
      customerId = (row['id'] as num).toInt();
      customerName = row['fullName']?.toString();
      customerPassport = row['passportNumber']?.toString();
      customerNationality = row['nationality']?.toString();
      customerHits = [];
      customerQuery.clear();
    });
  }

  Future<void> _save() async {
    if (customerId == null) {
      throw ApiException('Pick an existing customer first. Add people under Customers.', 400);
    }
    final hotel = _value('zanzibarHotel');
    if (hotel.isEmpty) {
      throw ApiException('Zanzibar hotel is required for hotel delivery.', 400);
    }
    final bagCount = int.tryParse(_value('bagCount')) ?? 0;
    if (bagCount < 1) {
      throw ApiException('Bag count must be at least 1.', 400);
    }
    setState(() => busy = true);
    try {
      _validateStayDates();
      final api = AppScope.of(context).api;
      final quote = asMap(await api.post('/api/v1/staff/quotations', {
        'bagCount': bagCount,
      }));
      final quotationId = (quote['id'] as num).toInt();
      final booking = asMap(await api.post('/api/v1/bookings', {
        'customerId': customerId,
        'quotationId': quotationId,
        'internationalArrivalFlight': _value('internationalArrivalFlight'),
        'kiaArrivalDate': _value('kiaArrivalDate'),
        'zanzibarTravelDate': _value('zanzibarTravelDate'),
        'zanzibarDepartureDate': _value('zanzibarDepartureDate'),
        'zanzibarFlight': _value('zanzibarFlight'),
        'tourOperator': _value('tourOperator'),
        'bookingReference': _value('bookingReference'),
        'zanzibarHotel': hotel,
        'notes': _value('notes'),
      }));
      if (!mounted) return;
      final id = (booking['id'] as num).toInt();
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => BookingDetailScreen(id: id, justCreated: true)),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New booking')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Desk walk-up: create a priced booking, collect PSP payment, then add bags. Hotel is required.',
            style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          const SectionTitle('Pricing'),
          LabeledField(label: 'Bag count', controller: fields['bagCount']!),
          const SizedBox(height: 12),
          const SectionTitle('Customer'),
          if (customerId != null) ...[
            GoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(customerName ?? 'Customer #$customerId', style: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: GoLyt.navy)),
                  const SizedBox(height: 4),
                  Text(
                    '${customerPassport ?? ''} · ${customerNationality ?? ''}',
                    style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      customerId = null;
                      customerName = null;
                      customerPassport = null;
                      customerNationality = null;
                    }),
                    child: const Text('Change customer'),
                  ),
                ],
              ),
            ),
          ] else ...[
            TextField(
              controller: customerQuery,
              decoration: InputDecoration(
                hintText: 'Search name, phone, passport…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : null,
              ),
              onChanged: (_) => _customerDebounce.run(() {
                if (mounted) guard(context, _searchCustomers);
              }),
            ),
            const SizedBox(height: 8),
            GoActionButton(
              secondary: true,
              icon: Icons.person_add_alt_1_outlined,
              label: 'Add new customer',
              onPressed: () async {
                final created = await Navigator.push<Map<String, dynamic>>(
                  context,
                  MaterialPageRoute(builder: (_) => const CustomerCreateScreen()),
                );
                if (created != null && mounted) _pickCustomer(created);
              },
            ),
            if (customerHits.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Recent / matching customers',
                style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ],
            ...customerHits.map((row) {
              final name = row['fullName']?.toString() ?? 'Customer';
              final passport = row['passportNumber']?.toString() ?? '';
              final nationality = row['nationality']?.toString() ?? '';
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GoCard(
                  onTap: () => _pickCustomer(row),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: GoLyt.navy)),
                      Text('$passport · $nationality', style: GoogleFonts.manrope(color: GoLyt.muted, fontSize: 13)),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SectionTitle('Trip'),
          if (intlFlightOptions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Loading flights…'),
            )
          else
            ChoiceField(
              key: ValueKey('intl-$intlFlight-${intlFlightOptions.length}'),
              label: 'International arrival flight',
              value: intlFlight,
              options: intlFlightOptions,
              onChanged: (next) => guard(context, () => _onFlightChanged('INTERNATIONAL_ARRIVAL', next)),
            ),
          DateField(label: 'KIA arrival date', controller: fields['kiaArrivalDate']!),
          DateField(label: 'Zanzibar arrival date', controller: fields['zanzibarTravelDate']!),
          DateField(label: 'Zanzibar departure date', controller: fields['zanzibarDepartureDate']!),
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Bags may fly the day after ZNZ arrival, within two days, and before departure.',
              style: TextStyle(color: GoLyt.muted, fontWeight: FontWeight.w600, height: 1.35),
            ),
          ),
          if (znzFlightOptions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Loading Zanzibar flights…'),
            )
          else
            ChoiceField(
              key: ValueKey('znz-$znzFlight-${znzFlightOptions.length}'),
              label: 'Zanzibar flight (optional)',
              value: znzFlight,
              options: znzFlightOptions,
              onChanged: (next) => guard(context, () => _onFlightChanged('ZNZ', next)),
            ),
          LabeledField(label: 'Tour operator', controller: fields['tourOperator']!, required: false),
          LabeledField(label: 'Booking reference', controller: fields['bookingReference']!, required: false),
          LabeledField(label: 'Zanzibar hotel', controller: fields['zanzibarHotel']!),
          LabeledField(label: 'Notes', controller: fields['notes']!, required: false),
          const SizedBox(height: 8),
          GoActionButton(
            label: busy ? 'Saving…' : 'Create unpaid booking',
            onPressed: busy ? null : () => guard(context, _save),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({required this.id, this.justCreated = false, super.key});
  final int id;
  final bool justCreated;

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  Map<String, dynamic>? booking;
  List<Map<String, dynamic>> bags = [];
  String? error;
  bool paying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final api = AppScope.of(context).api;
      final detail = asMap(await api.get('/api/v1/bookings/${widget.id}'));
      final number = detail['bookingNumber']?.toString() ?? '';
      final found = number.isEmpty
          ? <Map<String, dynamic>>[]
          : asList(await api.get('/api/v1/bags?q=${Uri.encodeQueryComponent(number)}'));
      if (!mounted) return;
      setState(() {
        booking = detail;
        bags = found;
        error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  Future<void> _collectPayment(String provider) async {
    final item = booking;
    if (item == null) return;
    final quotationId = (item['quotationId'] as num?)?.toInt();
    if (quotationId == null) {
      throw ApiException('This booking has no quotation. Recreate it with a priced service.', 400);
    }
    setState(() => paying = true);
    try {
      final api = AppScope.of(context).api;
      final payment = asMap(await api.post('/api/v1/payments/staff-initiate', {
        'provider': provider,
        'bookingId': widget.id,
        'quotationId': quotationId,
      }));
      final paymentId = (payment['id'] as num).toInt();
      final checkout = payment['checkoutUrl']?.toString();
      final ref = payment['externalRef']?.toString();
      final amount = payment['amountMinor'];
      final currency = payment['currency']?.toString() ?? 'TZS';
      if (!mounted) return;

      final sandboxCheckout = checkout != null && checkout.contains('sandbox');
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Collect payment'),
          content: Text(
            'Charge $currency ${amount ?? '—'} via $provider.\n\n'
            '${sandboxCheckout ? 'Open the checkout link for the passenger, or complete sandbox payment in local/dev.' : 'Open the CRDB / card checkout link for the passenger.'}',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            if (sandboxCheckout)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'sandbox'),
                child: const Text('Sandbox complete'),
              ),
            if (checkout != null && checkout.isNotEmpty)
              FilledButton(
                onPressed: () => Navigator.pop(ctx, 'open'),
                child: const Text('Open checkout'),
              ),
          ],
        ),
      );

      if (action == 'open' && checkout != null) {
        final uri = Uri.tryParse(checkout);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } else if (action == 'sandbox') {
        await api.post(
          '/api/v1/payments/sandbox/complete?paymentId=$paymentId${ref == null || ref.isEmpty ? '' : '&ref=${Uri.encodeQueryComponent(ref)}'}',
          {},
        );
      }
      if (!mounted) return;
      await _load();
    } finally {
      if (mounted) setState(() => paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = booking;
    final open = item?['status']?.toString() == 'OPEN';
    final unpaid = item?['status']?.toString() == 'PENDING_PAYMENT';
    return Scaffold(
      appBar: AppBar(title: Text(item?['bookingNumber']?.toString() ?? 'Booking')),
      floatingActionButton: open
          ? FloatingActionButton.extended(
              backgroundColor: GoLyt.cyan,
              foregroundColor: GoLyt.white,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => IntakeScreen(bookingId: widget.id)),
                );
                if (!mounted) return;
                await guard(context, _load);
              },
              icon: const Icon(Icons.luggage_outlined),
              label: const Text('Add bag'),
            )
          : null,
      body: item == null
          ? Center(child: error == null ? const CircularProgressIndicator() : Text(error!))
          : RefreshIndicator(
              color: GoLyt.cyan,
              onRefresh: () => guard(context, _load),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  if (widget.justCreated)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GoCard(
                        child: Text(
                          unpaid
                              ? 'Booking created as PENDING_PAYMENT. Collect Card (CRDB) or Mobile money, then add bags.'
                              : 'Booking is ready. Add each physical bag with Add bag.',
                          style: GoogleFonts.manrope(color: GoLyt.navy, fontWeight: FontWeight.w700, height: 1.35),
                        ),
                      ),
                    ),
                  GoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(item['customerName']?.toString() ?? '—', style: GoogleFonts.manrope(color: GoLyt.navy, fontSize: 20, fontWeight: FontWeight.w800)),
                            ),
                            StatusChip(label: item['status']?.toString() ?? '—'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _line('Booking', item['bookingNumber']?.toString() ?? '—'),
                        _line('Quote', item['quotationId']?.toString() ?? '—'),
                        _line('Arrival flight', item['internationalArrivalFlight']?.toString() ?? '—'),
                        _line('KIA arrival', item['kiaArrivalDate']?.toString() ?? '—'),
                        _line('ZNZ arrival', item['zanzibarTravelDate']?.toString() ?? '—'),
                        _line('ZNZ departure', item['zanzibarDepartureDate']?.toString() ?? '—'),
                        _line('Bag travel window', bagTravelWindowText(item)),
                        _line('ZNZ flight', item['zanzibarFlight']?.toString() ?? '—'),
                        _line('Hotel', item['zanzibarHotel']?.toString() ?? '—'),
                        _line('Reference', item['bookingReference']?.toString() ?? '—'),
                        _line('Notes', item['notes']?.toString() ?? '—'),
                      ],
                    ),
                  ),
                  if (unpaid) ...[
                    const SizedBox(height: 16),
                    const SectionTitle('Collect service fee'),
                    Text(
                      'Passenger pays via PSP at the desk (prefer Card / CRDB). Bags unlock when status becomes OPEN.',
                      style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600, height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    GoActionButton(
                      label: paying ? 'Starting…' : 'Card (CRDB)',
                      onPressed: paying ? null : () => guard(context, () => _collectPayment('CARD')),
                    ),
                    const SizedBox(height: 8),
                    GoActionButton(
                      secondary: true,
                      label: paying ? 'Starting…' : 'Mobile money',
                      onPressed: paying ? null : () => guard(context, () => _collectPayment('MOBILE_MONEY')),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const SectionTitle('Bags on this booking'),
                  if (!open)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'This booking is ${item['status']}. Bags can only be added while status is OPEN.',
                        style: GoogleFonts.manrope(color: GoLyt.warning, fontWeight: FontWeight.w700),
                      ),
                    ),
                  if (bags.isEmpty)
                    Text('No bags yet. Use Add bag for each suitcase or duffel.', style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600))
                  else
                    ...bags.map((bag) => BagTile(bag: bag)),
                ],
              ),
            ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600))),
          Expanded(child: Text(value.isEmpty ? '—' : value, style: GoogleFonts.manrope(color: GoLyt.navy, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
