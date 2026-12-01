import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api.dart';
import '../nationalities.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

/// Create / reuse a person. Passport + nationality is the unique identity key.
/// Always pops with the saved customer map so callers decide the next step.
class CustomerCreateScreen extends StatefulWidget {
  const CustomerCreateScreen({super.key});

  @override
  State<CustomerCreateScreen> createState() => _CustomerCreateScreenState();
}

class _CustomerCreateScreenState extends State<CustomerCreateScreen> {
  final fields = <String, TextEditingController>{
    'fullName': TextEditingController(),
    'phone': TextEditingController(),
    'email': TextEditingController(),
    'passportNumber': TextEditingController(),
  };
  String nationality = Nationalities.defaultCode;
  bool busy = false;

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _value(String key) => fields[key]!.text.trim();

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      final customer = asMap(await AppScope.of(context).api.post('/api/v1/customers', {
        'fullName': _value('fullName'),
        'phone': _value('phone'),
        'email': _value('email'),
        'nationality': nationality,
        'passportNumber': _value('passportNumber'),
      }));
      if (!mounted) return;
      Navigator.pop(context, customer);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add customer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'If this passport and nationality already exist, contact details are updated and the same person is reused.',
            style: GoogleFonts.manrope(color: GoLyt.muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          LabeledField(label: 'Full name', controller: fields['fullName']!),
          LabeledField(label: 'Mobile / WhatsApp', controller: fields['phone']!, keyboard: TextInputType.phone),
          LabeledField(label: 'Email', controller: fields['email']!, keyboard: TextInputType.emailAddress),
          ChoiceField(
            label: 'Nationality',
            value: nationality,
            options: Nationalities.asOptions,
            onChanged: (value) => setState(() => nationality = value),
          ),
          LabeledField(label: 'Passport number', controller: fields['passportNumber']!),
          const SizedBox(height: 8),
          GoActionButton(
            label: busy ? 'Saving…' : 'Save customer',
            onPressed: busy ? null : () => guard(context, _save),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
