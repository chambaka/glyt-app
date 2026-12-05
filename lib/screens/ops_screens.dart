import 'dart:convert';

import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bag_screen.dart';
import 'manifest_screen.dart';

class ReceivingScreen extends StatefulWidget {
  const ReceivingScreen({super.key});

  @override
  State<ReceivingScreen> createState() => _ReceivingScreenState();
}

class _ReceivingScreenState extends State<ReceivingScreen> {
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
    final all = asList(await AppScope.of(context).api.get('/api/v1/manifests'));
    if (mounted) setState(() => rows = all.where((row) => row['status'] == 'HANDED_OVER').toList());
  }

  List<Map<String, dynamic>> get _filtered {
    final q = filter.text.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows.where((row) {
      final hay = [row['number'], row['airline'], row['flightNumber'], row['status']]
          .map((v) => v?.toString().toLowerCase() ?? '')
          .join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;
    return Scaffold(
      appBar: AppBar(title: const Text('Zanzibar receiving')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: filter,
              decoration: const InputDecoration(
                labelText: 'Filter number, airline, flight…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: ListView(
        padding: const EdgeInsets.all(16),
        children: visible.isEmpty
            ? const [Text('No manifests are waiting in airline custody.')]
            : visible.map((row) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GoCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(row['number'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, color: GoLyt.navy)),
                    subtitle: Text('${row['receivedCount']} / ${row['bagCount']} received'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ManifestDetailScreen(id: (row['id'] as num).toInt()))),
                    trailing: TextButton(
                      onPressed: () => guard(context, () async {
                        await AppScope.of(context).api.post('/api/v1/manifests/${row['id']}/missing');
                        await _load();
                        if (context.mounted) showMessage(context, 'Missing bags flagged.');
                      }),
                      child: const Text('Flag missing'),
                    ),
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

class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  final filter = TextEditingController();
  List<Map<String, dynamic>> slots = [];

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
    final result = asList(await AppScope.of(context).api.get('/api/v1/storage'));
    if (mounted) setState(() => slots = result);
  }

  List<Map<String, dynamic>> get _filtered {
    final q = filter.text.trim().toLowerCase();
    if (q.isEmpty) return slots;
    return slots.where((slot) {
      final hay = [
        slot['code'],
        slot['status'],
        slot['bagCode'],
        slot['customerName'],
        slot['expectedCollection'],
      ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;
    return Scaffold(
      appBar: AppBar(title: const Text('Storage')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: filter,
              decoration: const InputDecoration(
                labelText: 'Filter slot, bag, customer…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 3 : 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.3,
              children: visible.map((slot) {
                final occupied = slot['status'] == 'Occupied';
                return GoCard(
                  child: InkWell(
                    onTap: occupied && slot['bagId'] != null
                        ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => BagScreen(id: (slot['bagId'] as num).toInt())))
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(slot['code'].toString(), style: const TextStyle(color: GoLyt.navy, fontWeight: FontWeight.w800, fontSize: 18)),
                        Text(occupied ? 'Occupied' : 'Available', style: TextStyle(color: occupied ? GoLyt.blue : GoLyt.success, fontWeight: FontWeight.w700)),
                        if (occupied) Text(slot['bagCode'].toString()),
                        if (occupied) Text(slot['customerName'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (occupied) Text('Collect ${slot['expectedCollection']}', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class HotelDeliveryScreen extends StatefulWidget {
  const HotelDeliveryScreen({super.key});

  @override
  State<HotelDeliveryScreen> createState() => _HotelDeliveryScreenState();
}

class _HotelDeliveryScreenState extends State<HotelDeliveryScreen> {
  final query = TextEditingController();
  final _searchDebounce = Debouncer();
  List<Map<String, dynamic>> bags = [];

  Future<void> _assign(Map<String, dynamic> bag) async {
    final api = AppScope.of(context).api;
    final drivers = asList(await api.get('/api/v1/deliveries/drivers'));
    if (!mounted) return;
    if (drivers.isEmpty) throw ApiException('No active drivers are available.', 400);
    final id = await showDialog<int>(context: context, builder: (ctx) => SimpleDialog(
      title: Text('Assign ${bag['code']} to'),
      children: [
        for (final driver in drivers) SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, driver['id'] as int),
          child: Text('${driver['fullName']}'),
        ),
      ],
    ));
    if (id == null) return;
    await api.post('/api/v1/deliveries/assign', {'bagId': bag['id'], 'driverUserId': id});
    if (mounted) showMessage(context, 'Driver assigned to ${bag['code']}.');
  }

  @override
  void dispose() {
    _searchDebounce.dispose();
    query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = Uri.encodeQueryComponent(query.text.trim());
    final result = asList(await AppScope.of(context).api.get('/api/v1/bags?q=$q'));
    if (mounted) {
      setState(() {
        bags = result.where((bag) {
          final status = bag['status']?.toString() ?? '';
          return status == 'RECEIVED_ZNZ'
              || status == 'STORED'
              || status == 'READY'
              || status == 'IN_TRANSIT_HOTEL';
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hotel delivery')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: query,
            decoration: const InputDecoration(
              labelText: 'Bag, name or phone',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (_) => _searchDebounce.run(() {
              if (mounted) guard(context, _search);
            }),
          ),
          const SizedBox(height: 12),
          const Text('Choose a driver for hotel delivery, or open a bag to see its custody history.'),
          const SizedBox(height: 8),
          ...bags.map((bag) => ListTile(
            title: Text('${bag['code']} · ${bag['customerName']}'),
            subtitle: Text('${bag['phone'] ?? '—'} · ${bag['statusLabel']}'),
            trailing: bag['status'] == 'IN_TRANSIT_HOTEL' ? null : IconButton(
              tooltip: 'Assign driver', icon: const Icon(Icons.person_add_alt),
              onPressed: () => guard(context, () => _assign(bag)),
            ),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BagScreen(id: (bag['id'] as num).toInt()))),
          )),
        ],
      ),
    );
  }
}

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  final query = TextEditingController();
  final _searchDebounce = Debouncer();
  List<Map<String, dynamic>> bags = [];

  @override
  void dispose() {
    _searchDebounce.dispose();
    query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = Uri.encodeQueryComponent(query.text.trim());
    final result = asList(await AppScope.of(context).api.get('/api/v1/bags?q=$q'));
    if (mounted) setState(() => bags = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Collection')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: query,
            decoration: const InputDecoration(
              labelText: 'Bag, name or phone',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (_) => _searchDebounce.run(() {
              if (mounted) guard(context, _search);
            }),
          ),
          const SizedBox(height: 12),
          ...bags.map((bag) => ListTile(
            title: Text('${bag['code']} · ${bag['customerName']}'),
            subtitle: Text('${bag['phone'] ?? '—'} · ${bag['statusLabel']}'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BagScreen(id: (bag['id'] as num).toInt()))),
          )),
        ],
      ),
    );
  }
}

class ExceptionsScreen extends StatefulWidget {
  const ExceptionsScreen({super.key});

  @override
  State<ExceptionsScreen> createState() => _ExceptionsScreenState();
}

class _ExceptionsScreenState extends State<ExceptionsScreen> {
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
    final result = asList(await AppScope.of(context).api.get('/api/v1/exceptions?status=OPEN'));
    if (mounted) setState(() => rows = result);
  }

  List<Map<String, dynamic>> get _filtered {
    final q = filter.text.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows.where((row) {
      final hay = [
        row['bagCode'],
        row['typeLabel'],
        row['priority'],
        row['raisedBy'],
        row['description'],
      ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exceptions'),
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
                labelText: 'Filter bag, type, priority…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: ListView(
        padding: const EdgeInsets.all(16),
        children: visible.isEmpty
            ? const [Text('No matching exceptions.')]
            : visible.map((row) {
                final critical = row['priority'] == 'CRITICAL';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.circle, size: 10, color: critical ? GoLyt.error : GoLyt.warning),
                            const SizedBox(width: 8),
                            Expanded(child: Text('${row['bagCode']} · ${row['typeLabel']}', style: const TextStyle(fontWeight: FontWeight.w800, color: GoLyt.navy))),
                          ],
                        ),
                        Text('${row['priority']} · ${pretty(row['createdAt'])} · ${row['raisedBy']}'),
                        Text(row['description'].toString()),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: () async {
                            final notes = TextEditingController();
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Resolve exception'),
                                content: TextField(controller: notes, decoration: const InputDecoration(labelText: 'Resolution notes')),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                  FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Resolve')),
                                ],
                              ),
                            );
                            if (ok == true && context.mounted) {
                              await guard(context, () async {
                                await AppScope.of(context).api.post('/api/v1/exceptions/${row['id']}/resolve', {'notes': notes.text});
                                await _load();
                              });
                            }
                            notes.dispose();
                          },
                          child: const Text('Resolve'),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const types = {
      'movement': 'Bag movement',
      'manifests': 'Manifests',
      'storage': 'Storage',
      'exceptions': 'Exceptions',
      'daily': 'Daily operations',
      'collections': 'Collections (legacy)',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: types.entries.map((entry) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            onPressed: () => guard(context, () async {
              final bytes = await AppScope.of(context).api.bytes('/api/v1/reports/${entry.key}');
              if (!context.mounted) return;
              final text = utf8.decode(bytes);
              await showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(entry.value),
                  content: SingleChildScrollView(child: SelectableText(text)),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
                ),
              );
            }),
            child: Text(entry.value),
          ),
        )).toList(),
      ),
    );
  }
}

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  List<Map<String, dynamic>> users = [];
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  String role = 'KIA_OFFICER';
  String location = 'KIA';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final result = asList(await AppScope.of(context).api.get('/api/v1/users'));
    if (mounted) setState(() => users = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Add user'),
          LabeledField(label: 'Name', controller: name),
          LabeledField(label: 'Email', controller: email),
          LabeledField(label: 'Phone', controller: phone, required: false),
          LabeledField(label: 'Password', controller: password),
          ChoiceField(label: 'Role', value: role, options: const {'ADMIN': 'Operations lead', 'KIA_OFFICER': 'KIA officer', 'ZNZ_OFFICER': 'Zanzibar officer', 'READONLY': 'Management'}, onChanged: (value) => setState(() => role = value)),
          ChoiceField(label: 'Location', value: location, options: const {'KIA': 'KIA', 'ZNZ': 'Zanzibar', 'ALL': 'All'}, onChanged: (value) => setState(() => location = value)),
          FilledButton(onPressed: () => guard(context, () async {
            await AppScope.of(context).api.post('/api/v1/users', {
              'fullName': name.text,
              'email': email.text,
              'phone': phone.text,
              'password': password.text,
              'role': role,
              'location': location,
              'active': true,
            });
            await _load();
          }), child: const Text('Add user')),
          const SizedBox(height: 16),
          ...users.map((user) => ListTile(
            title: Text(user['fullName'].toString()),
            subtitle: Text('${user['email']} · ${user['role']} · ${user['active'] == true ? 'Active' : 'Disabled'}'),
            trailing: TextButton(
              onPressed: () => guard(context, () async {
                await AppScope.of(context).api.patch('/api/v1/users/${user['id']}', {'active': user['active'] != true});
                await _load();
              }),
              child: Text(user['active'] == true ? 'Disable' : 'Enable'),
            ),
          )),
        ],
      ),
    );
  }
}
