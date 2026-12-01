import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'booking_screen.dart';
import 'customers_screen.dart';
import 'manifest_screen.dart';
import 'ops_screens.dart';
import 'shipment_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.name.isEmpty ? 'Menu' : session.name, style: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: GoLyt.navy, fontSize: 17)),
            Text('Go light. Explore more.', style: GoogleFonts.manrope(color: GoLyt.muted, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const BrandLogo(height: 56, compact: false),
          const SizedBox(height: 18),
          if (session.isKia) ...[
            const SectionTitle('KIA tools'),
            MenuActionTile(
              label: 'Customers',
              icon: Icons.people_outline,
              onTap: () => _open(context, const CustomerListScreen()),
            ),
            MenuActionTile(
              label: 'Bookings',
              icon: Icons.event_note_outlined,
              onTap: () => _open(context, const BookingListScreen()),
            ),
            MenuActionTile(
              label: 'Manifests',
              icon: Icons.airplane_ticket_outlined,
              onTap: () => _open(context, const ManifestListScreen()),
            ),
            MenuActionTile(
              label: 'Shipments',
              icon: Icons.request_quote_outlined,
              onTap: () => _open(context, const ShipmentListScreen()),
            ),
            MenuActionTile(
              label: 'Exceptions',
              icon: Icons.report_outlined,
              onTap: () => _open(context, const ExceptionsScreen()),
            ),
            MenuActionTile(
              label: 'Reports',
              icon: Icons.table_chart_outlined,
              onTap: () => _open(context, const ReportsScreen()),
            ),
          ],
          if (session.isZnz) ...[
            const SectionTitle('Zanzibar tools'),
            MenuActionTile(
              label: 'Receiving',
              icon: Icons.move_to_inbox_outlined,
              onTap: () => _open(context, const ReceivingScreen()),
            ),
            MenuActionTile(
              label: 'Storage',
              icon: Icons.warehouse_outlined,
              onTap: () => _open(context, const StorageScreen()),
            ),
            MenuActionTile(
              label: 'Hotel delivery',
              icon: Icons.hotel_outlined,
              onTap: () => _open(context, const HotelDeliveryScreen()),
            ),
            MenuActionTile(
              label: 'Collection (legacy)',
              icon: Icons.how_to_reg_outlined,
              onTap: () => _open(context, const CollectionScreen()),
            ),
            MenuActionTile(
              label: 'Exceptions',
              icon: Icons.report_outlined,
              onTap: () => _open(context, const ExceptionsScreen()),
            ),
          ],
          const SizedBox(height: 8),
          MenuActionTile(
            label: 'Sign out',
            icon: Icons.logout_rounded,
            destructive: true,
            onTap: () => session.logout(),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}
