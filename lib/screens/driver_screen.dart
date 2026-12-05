import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../api.dart';
import '../custody_location.dart';
import '../session.dart';
import '../widgets.dart';
import 'bag_screen.dart' show DeliverHotelForm;

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});
  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  List<Map<String, dynamic>>? rows;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() async {
    try {
      final result = asList(
        await AppScope.of(context).api.get('/api/v1/deliveries/mine'),
      );
      if (mounted) {
        setState(() {
          rows = result;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Future<void> action(Future<void> Function() work) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await guard(context, work);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> fail(Api api, String path) async {
    String reason = '';
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report failed delivery'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Reason'),
          onChanged: (v) => reason = v.trim(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, reason),
            child: const Text('Report'),
          ),
        ],
      ),
    );
    if (value == null) return;
    if (value.isEmpty) {
      throw ApiException('Enter the reason delivery failed.', 400);
    }
    Map<String, dynamic> fix = {};
    try {
      fix = await custodyLocation();
    } on ApiException {
      /* A failure may be reported without GPS. */
    }
    await api.post('$path/fail', {'reason': value, ...fix});
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My deliveries'),
        actions: [
          IconButton(
            onPressed: load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: session.logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      body: error != null
          ? Center(child: Text(error!))
          : rows == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (rows!.isEmpty) const Text('No deliveries assigned.'),
                  for (final row in rows!)
                    Card(
                      key: ValueKey(row['id']),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _assignment(session.api, row),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _assignment(Api api, Map<String, dynamic> row) {
    final path = '/api/v1/deliveries/${row['id']}';
    final status = row['status'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${row['bagCode']} · ${row['hotel']}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(status.toString().replaceAll('_', ' ')),
        if (row['notes'] != null) Text(row['notes'].toString()),
        if (row['failedReason'] != null) Text(row['failedReason'].toString()),
        if (status == 'ASSIGNED')
          FilledButton(
            onPressed: busy
                ? null
                : () => action(() async {
                    await api.post(
                      '$path/start-transit',
                      await custodyLocation(),
                    );
                    if (mounted) await load();
                  }),
            child: const Text('Start transit'),
          ),
        if (status == 'IN_TRANSIT')
          DeliverHotelForm(
            bagId: row['bagId'] as int,
            endpoint: '$path/complete',
            onDone: load,
            onPhoto: (_) async {
              final shot = await ImagePicker().pickImage(
                source: ImageSource.camera,
                imageQuality: 72,
              );
              if (shot == null) {
                throw ApiException(
                  'Take a delivery photo before confirming handover.',
                  400,
                );
              }
              await api.upload('$path/photo', shot);
            },
          ),
        if (status == 'ASSIGNED' || status == 'IN_TRANSIT')
          TextButton(
            onPressed: busy ? null : () => action(() => fail(api, path)),
            child: const Text('Report failed delivery'),
          ),
      ],
    );
  }
}
