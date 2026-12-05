import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bag_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? data;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final result = asMap(await AppScope.of(context).api.get('/api/v1/dashboard'));
      if (mounted) setState(() { data = result; error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Could not reach the GoLyt server.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final board = data;
    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(height: 34, compact: true),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, color: GoLyt.cyanDeep),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: GoLyt.cyan,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text(session.name, style: GoogleFonts.manrope(color: GoLyt.navy, fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              '${_role(session.role)} · Go light. Explore more.',
              style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            const CorridorBanner(),
            const SizedBox(height: 16),
            if (error != null) Text(error!, style: GoogleFonts.manrope(color: GoLyt.error, fontWeight: FontWeight.w700)),
            if (board == null && error == null)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (board != null) ...[
              GridView.count(
                crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 3 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: [
                  MetricCard(label: 'Received today', value: '${board['receivedToday']}'),
                  MetricCard(label: 'Ready for airline', value: '${board['readyForAirline']}'),
                  MetricCard(label: 'In airline custody', value: '${board['inAirlineCustody']}'),
                  MetricCard(label: 'Zanzibar storage', value: '${board['zanzibarStorage']}'),
                  MetricCard(label: 'Ready for hotel delivery', value: '${board['readyForCollection']}'),
                  MetricCard(label: 'Open exceptions', value: '${board['openExceptions']}', alert: (board['openExceptions'] as num) > 0),
                ],
              ),
              const SizedBox(height: 18),
              const SectionTitle('Alerts'),
              ...((board['alerts'] as List).isEmpty
                  ? [
                      GoCard(
                        child: Text('No open alerts. Operations are green.', style: GoogleFonts.manrope(color: GoLyt.success, fontWeight: FontWeight.w700)),
                      ),
                    ]
                  : (board['alerts'] as List).map((item) {
                      final alert = asMap(item);
                      final red = alert['level'] == 'RED';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GoCard(
                          child: Row(
                            children: [
                              Icon(Icons.circle, size: 10, color: red ? GoLyt.error : GoLyt.warning),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  alert['message'].toString(),
                                  style: GoogleFonts.manrope(color: GoLyt.text, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    })),
              const SizedBox(height: 12),
              const SectionTitle('Recent bags'),
              ...((board['recent'] as List).map((item) => BagTile(bag: asMap(item)))),
            ],
          ],
        ),
      ),
    );
  }

  String _role(String role) {
    return switch (role) {
      'ADMIN' => 'Operations lead',
      'KIA_OFFICER' => 'KIA officer',
      'ZNZ_OFFICER' => 'Zanzibar officer',
      'READONLY' => 'Management',
      _ => role,
    };
  }
}

class BagTile extends StatelessWidget {
  const BagTile({required this.bag, super.key});
  final Map<String, dynamic> bag;

  String? get _airlineLabel {
    final airline = bag['airline']?.toString();
    final flight = bag['flightNumber']?.toString();
    final parts = [
      if (airline != null && airline.isNotEmpty) airline,
      if (flight != null && flight.isNotEmpty) flight,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final airlineLabel = _airlineLabel;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GoCard(
        borderColor: GoLyt.navy,
        borderWidth: 1.6,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BagScreen(id: (bag['id'] as num).toInt()))),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(bag['code'].toString(), style: GoogleFonts.manrope(color: GoLyt.navy, fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(bag['customerName'].toString(), style: GoogleFonts.manrope(color: GoLyt.text, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    (bag['phone']?.toString().isNotEmpty == true) ? bag['phone'].toString() : '—',
                    style: GoogleFonts.manrope(fontSize: 13, color: GoLyt.text, fontWeight: FontWeight.w600),
                  ),
                  if (airlineLabel != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Airline to ZNZ: $airlineLabel',
                      style: GoogleFonts.manrope(fontSize: 12, color: GoLyt.cyanDeep, fontWeight: FontWeight.w700),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    '${bag['currentLocation']} · ${pretty(bag['updatedAt'])}',
                    style: GoogleFonts.manrope(fontSize: 12, color: GoLyt.muted, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            StatusChip(label: bag['statusLabel'].toString(), exception: bag['exceptionState']?.toString()),
          ],
        ),
      ),
    );
  }
}
