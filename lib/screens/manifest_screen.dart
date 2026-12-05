import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../api.dart';
import '../custody_location.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

class ManifestListScreen extends StatefulWidget {
  const ManifestListScreen({super.key});

  @override
  State<ManifestListScreen> createState() => _ManifestListScreenState();
}

class _ManifestListScreenState extends State<ManifestListScreen> {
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
    final result = asList(await AppScope.of(context).api.get('/api/v1/manifests'));
    if (mounted) setState(() => rows = result);
  }

  List<Map<String, dynamic>> get _filtered {
    final q = filter.text.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows.where((row) {
      final hay = [
        row['number'],
        row['airline'],
        row['flightNumber'],
        row['status'],
      ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = AppScope.of(context).isKia;
    final visible = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manifests'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => guard(context, _load),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              backgroundColor: GoLyt.navy,
              foregroundColor: GoLyt.white,
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const ManifestCreateScreen()));
                if (mounted) _load();
              },
              icon: const Icon(Icons.add),
              label: const Text('Create'),
            )
          : null,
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
                  ? const [Text('No manifests match that search.')]
                  : visible
                      .map((row) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GoCard(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(row['number'].toString(), style: const TextStyle(color: GoLyt.navy, fontWeight: FontWeight.w800)),
                                subtitle: Text('${row['airline']} ${row['flightNumber']} · ${row['bagCount']} bags · ${row['totalWeight']} kg'),
                                trailing: StatusChip(label: row['status'].toString()),
                                onTap: () async {
                                  await Navigator.push(context, MaterialPageRoute(builder: (_) => ManifestDetailScreen(id: (row['id'] as num).toInt())));
                                  if (mounted) _load();
                                },
                              ),
                            ),
                          ))
                      .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class ManifestCreateScreen extends StatefulWidget {
  const ManifestCreateScreen({super.key});

  @override
  State<ManifestCreateScreen> createState() => _ManifestCreateScreenState();
}

class _ManifestCreateScreenState extends State<ManifestCreateScreen> {
  final flight = TextEditingController();
  final date = TextEditingController();
  final notes = TextEditingController();
  String airline = '';
  Map<String, String> airlineOptions = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAirlines());
  }

  Future<void> _loadAirlines() async {
    final rows = asList(await AppScope.of(context).api.get('/api/v1/config/airlines?active=true'));
    if (!mounted) return;
    final options = <String, String>{};
    for (final row in rows) {
      final name = row['name']?.toString() ?? '';
      final code = row['code']?.toString() ?? '';
      if (name.isEmpty) continue;
      options[name] = code.isEmpty ? name : '$code — $name';
    }
    setState(() {
      airlineOptions = options;
      if (airline.isEmpty && options.isNotEmpty) {
        airline = options.keys.first;
      }
    });
  }

  @override
  void dispose() {
    flight.dispose();
    date.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New manifest')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (airlineOptions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Loading airlines…'),
            )
          else
            ChoiceField(
              label: 'Airline',
              value: airline,
              options: airlineOptions,
              onChanged: (next) => setState(() => airline = next),
            ),
          LabeledField(label: 'Flight number', controller: flight),
          DateField(label: 'Date', controller: date, required: false),
          LabeledField(label: 'Notes', controller: notes, required: false),
          FilledButton(
            onPressed: airline.isEmpty
                ? null
                : () => guard(context, () async {
                      final created = asMap(await AppScope.of(context).api.post('/api/v1/manifests', {
                        'airline': airline,
                        'flightNumber': flight.text,
                        'manifestDate': date.text,
                        'route': 'JRO-ZNZ',
                        'notes': notes.text,
                      }));
                      if (!context.mounted) return;
                      await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ManifestDetailScreen(id: (created['id'] as num).toInt())));
                    }),
            child: const Text('Create manifest'),
          ),
        ],
      ),
    );
  }
}

class ManifestDetailScreen extends StatefulWidget {
  const ManifestDetailScreen({required this.id, super.key});
  final int id;

  @override
  State<ManifestDetailScreen> createState() => _ManifestDetailScreenState();
}

class _ManifestDetailScreenState extends State<ManifestDetailScreen> {
  Map<String, dynamic>? manifest;
  final selected = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final result = asMap(await AppScope.of(context).api.get('/api/v1/manifests/${widget.id}'));
    if (mounted) setState(() { manifest = result; selected.clear(); });
  }

  @override
  Widget build(BuildContext context) {
    final item = manifest;
    if (item == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final bags = (item['bags'] as List).map(asMap).toList();
    final eligible = (item['eligible'] as List).map(asMap).toList();
    final draft = item['status'] == 'DRAFT';
    final finalised = item['status'] == 'FINALISED';
    final handed = item['status'] == 'HANDED_OVER';
    final departed = item['departedAt'] != null && item['departedAt'].toString().isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(item['number'].toString())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${item['airline']} ${item['flightNumber']}', style: const TextStyle(color: GoLyt.navy, fontSize: 20, fontWeight: FontWeight.w800)),
          Text('${item['route']} · ${item['manifestDate']} · ${item['status']}'),
          Text('${item['bagCount']} bags · ${item['totalWeight']} kg · received ${item['receivedCount']}'),
          if (handed)
            Text(departed
                ? 'Departure confirmed · ${item['departedAt']}'
                : 'Airline handover done — confirm flight departure when the aircraft has left.'),
          const SizedBox(height: 12),
          const SectionTitle('Bags on manifest'),
          ...bags.map((bag) {
            final window = bagTravelWindowText(bag);
            return ListTile(
            title: Text('${bag['code']} · ${bag['customerName']}'),
            subtitle: Text(
              window == '—'
                  ? '${bag['weightKg']} kg · seal ${bag['sealNumber'] ?? '—'} · ${bag['statusLabel']}'
                  : '${bag['weightKg']} kg · seal ${bag['sealNumber'] ?? '—'} · ${bag['statusLabel']} · travel $window',
            ),
          );
          }),
          if (draft) ...[
            const SectionTitle('Eligible sealed bags'),
            ...eligible.map((bag) {
              final window = bagTravelWindowText(bag);
              return CheckboxListTile(
                value: selected.contains((bag['id'] as num).toInt()),
                onChanged: (value) => setState(() {
                  final id = (bag['id'] as num).toInt();
                  if (value == true) {
                    selected.add(id);
                  } else {
                    selected.remove(id);
                  }
                }),
                title: Text('${bag['code']} — ${bag['weightKg']} kg'),
                subtitle: Text(
                  window == '—'
                      ? bag['customerName'].toString()
                      : '${bag['customerName']} · bags $window',
                ),
              );
            }),
            FilledButton(onPressed: selected.isEmpty ? null : () => guard(context, () async {
              await AppScope.of(context).api.post('/api/v1/manifests/${widget.id}/bags', {'bagIds': selected.toList()});
              await _load();
            }), child: const Text('Add selected')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => guard(context, () async {
              await AppScope.of(context).api.post('/api/v1/manifests/${widget.id}/finalise');
              await _load();
            }), child: const Text('Finalise manifest')),
          ],
          if (finalised) ...[
            const SizedBox(height: 8),
            FilledButton(onPressed: () => guard(context, () async {
              await AppScope.of(context).api.post('/api/v1/manifests/${widget.id}/handover');
              await _load();
            }), child: const Text('Confirm airline handover')),
          ],
          if (handed && !departed) ...[
            const SizedBox(height: 8),
            FilledButton(onPressed: () => guard(context, () async {
              await AppScope.of(context).api.post('/api/v1/manifests/${widget.id}/confirm-departure', {
                ...await custodyLocation(),
                'notes': 'Flight departure confirmed',
              });
              await _load();
            }), child: const Text('Confirm flight departure')),
          ],
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => guard(context, _print), child: const Text('Print / save PDF')),
        ],
      ),
    );
  }

  Future<void> _print() async {
    final bytes = Uint8List.fromList(await AppScope.of(context).api.bytes('/api/v1/manifests/${widget.id}/pdf'));
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }
}
