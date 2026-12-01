import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bag_screen.dart';

class ShipmentListScreen extends StatefulWidget {
  const ShipmentListScreen({super.key});

  @override
  State<ShipmentListScreen> createState() => _ShipmentListScreenState();
}

class _ShipmentListScreenState extends State<ShipmentListScreen> {
  final filter = TextEditingController();
  List<Map<String, dynamic>> rows = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    filter.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final result = asList(await AppScope.of(context).api.get('/api/v1/shipments'));
    if (mounted) setState(() => rows = result);
  }

  List<Map<String, dynamic>> get _filtered {
    final q = filter.text.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows.where((row) {
      final hay = [
        row['code'],
        row['status'],
        row['bookingNumber'],
      ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shipments'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => guard(context, _load),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: filter,
              decoration: const InputDecoration(
                labelText: 'Filter code, booking, status…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: visible.isEmpty
                  ? const [Text('No Finance shipments yet. Submit sealed bags from the bag screen.')]
                  : visible.map((row) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GoCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(row['code'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, color: GoLyt.navy)),
                          subtitle: Text(
                            '${row['status']} · ${row['bagCount']} bags · ${(row['totalWeightKg'] as num?)?.toStringAsFixed(1) ?? '—'} kg'
                            '${row['paymentGateOpen'] == true ? ' · dispatch unlocked' : ''}',
                          ),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => ShipmentDetailScreen(id: (row['id'] as num).toInt())),
                            );
                            if (mounted) _load();
                          },
                        ),
                      ),
                    )).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class ShipmentDetailScreen extends StatefulWidget {
  const ShipmentDetailScreen({super.key, required this.id});

  final int id;

  @override
  State<ShipmentDetailScreen> createState() => _ShipmentDetailScreenState();
}

class _ShipmentDetailScreenState extends State<ShipmentDetailScreen> {
  Map<String, dynamic>? shipment;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final result = asMap(await AppScope.of(context).api.get('/api/v1/shipments/${widget.id}'));
    if (mounted) setState(() => shipment = result);
  }

  @override
  Widget build(BuildContext context) {
    final item = shipment;
    return Scaffold(
      appBar: AppBar(title: Text(item?['code']?.toString() ?? 'Shipment')),
      body: item == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('${item['status']} · ${item['bagCount']} bags · ${(item['totalWeightKg'] as num).toStringAsFixed(1)} kg',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(item['paymentGateOpen'] == true
                    ? 'Payment Completed — airline handover unlocked.'
                    : 'Waiting on Finance Payment Completed before dispatch.'),
                if (item['status'] == 'DRAFT') ...[
                  const SizedBox(height: 12),
                  GoActionButton(
                    label: 'Submit to Finance',
                    onPressed: () => guard(context, () async {
                      await AppScope.of(context).api.post('/api/v1/shipments/${widget.id}/submit');
                      await _load();
                    }),
                  ),
                ],
                const SizedBox(height: 16),
                const SectionTitle('Bags'),
                ...(item['bags'] as List? ?? []).map(asMap).map((bag) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${bag['code']} · ${bag['customerName']}'),
                      subtitle: Text('${bag['status']} · ${bag['weightKg']} kg'),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => BagScreen(id: (bag['id'] as num).toInt())),
                      ),
                    )),
                const SizedBox(height: 12),
                const SectionTitle('Documents'),
                if ((item['missingDocumentTypes'] as List? ?? []).isNotEmpty)
                  Text('Missing: ${(item['missingDocumentTypes'] as List).join(', ')}')
                else
                  const Text('All four Finance documents uploaded.'),
                ...(item['documents'] as List? ?? []).map(asMap).map((doc) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(doc['documentType']?.toString() ?? 'Document'),
                      subtitle: Text(doc['originalFilename']?.toString() ?? ''),
                    )),
              ],
            ),
    );
  }
}
