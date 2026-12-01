import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'booking_screen.dart';
import 'customer_create_screen.dart';

/// Find or create a person (customer). Trips are created separately as bookings.
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final query = TextEditingController();
  final _searchDebounce = Debouncer();
  List<Map<String, dynamic>> rows = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchDebounce.dispose();
    query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final q = query.text.trim();
      final path = q.isEmpty ? '/api/v1/customers' : '/api/v1/customers?q=${Uri.encodeQueryComponent(q)}';
      final all = asList(await AppScope.of(context).api.get(path));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => guard(context, _load),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: GoLyt.cyan,
        foregroundColor: GoLyt.white,
        onPressed: () async {
          final created = await Navigator.push<Map<String, dynamic>>(
            context,
            MaterialPageRoute(builder: (_) => const CustomerCreateScreen()),
          );
          if (!mounted) return;
          if (created != null) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BookingCreateScreen(
                  customerId: (created['id'] as num).toInt(),
                  customerName: created['fullName']?.toString(),
                  customerPassport: created['passportNumber']?.toString(),
                  customerNationality: created['nationality']?.toString(),
                ),
              ),
            );
          }
          if (!mounted) return;
          await guard(context, _load);
        },
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Add customer'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Customers are people. Find or add a traveller here, then create a booking (trip) for them.',
              style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600, height: 1.35),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: query,
              decoration: const InputDecoration(
                hintText: 'Search name, phone, passport…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _searchDebounce.run(() {
                if (mounted) guard(context, _load);
              }),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                    ? Center(
                        child: Text(
                          'No customers found. Tap Add customer.',
                          style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final id = (row['id'] as num).toInt();
                          final name = row['fullName']?.toString() ?? 'Customer';
                          final passport = row['passportNumber']?.toString() ?? '';
                          final nationality = row['nationality']?.toString() ?? '';
                          final phone = row['phone']?.toString() ?? '';
                          return GoCard(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BookingCreateScreen(
                                    customerId: id,
                                    customerName: name,
                                    customerPassport: passport,
                                    customerNationality: nationality,
                                  ),
                                ),
                              );
                              if (!mounted) return;
                              await guard(context, _load);
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: GoLyt.navy)),
                                const SizedBox(height: 4),
                                Text(
                                  '$passport · $nationality',
                                  style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                if (phone.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(phone, style: GoogleFonts.manrope(color: GoLyt.muted, fontSize: 13)),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  'Tap to create booking →',
                                  style: GoogleFonts.manrope(color: GoLyt.cyan, fontWeight: FontWeight.w700, fontSize: 12),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
