import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'booking_screen.dart';
import 'dashboard_screen.dart';

class BagsScreen extends StatefulWidget {
  const BagsScreen({super.key});

  @override
  State<BagsScreen> createState() => _BagsScreenState();
}

class _BagsScreenState extends State<BagsScreen> {
  final query = TextEditingController();
  final _searchDebounce = Debouncer();
  List<Map<String, dynamic>> bags = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _searchDebounce.dispose();
    query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() => loading = true);
    try {
      final q = Uri.encodeQueryComponent(query.text.trim());
      final result = asList(await AppScope.of(context).api.get('/api/v1/bags?q=$q'));
      if (mounted) setState(() => bags = result);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kia = AppScope.of(context).isKia;
    return Scaffold(
      appBar: AppBar(title: const Text('Bags')),
      floatingActionButton: kia
          ? FloatingActionButton.extended(
              backgroundColor: GoLyt.cyan,
              foregroundColor: GoLyt.white,
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const BookingListScreen()));
                if (mounted) _search();
              },
              icon: const Icon(Icons.event_note_outlined),
              label: const Text('Bookings'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: query,
                    decoration: const InputDecoration(
                      labelText: 'Bag, name, phone, passport, seal, manifest',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (_) => _searchDebounce.run(() {
                      if (mounted) guard(context, _search);
                    }),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    children: bags.isEmpty ? const [Text('No bags match that search.')] : bags.map((bag) => BagTile(bag: bag)).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
