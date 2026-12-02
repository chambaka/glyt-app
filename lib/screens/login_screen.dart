import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool obscure = true;

  /// Docs screenshot helper: `flutter run/build --dart-define=SHOT_EMAIL=... --dart-define=SHOT_PASSWORD=...`
  static const _shotEmail = String.fromEnvironment('SHOT_EMAIL');
  static const _shotPassword = String.fromEnvironment('SHOT_PASSWORD');

  @override
  void initState() {
    super.initState();
    if (_shotEmail.isNotEmpty && _shotPassword.isNotEmpty) {
      email.text = _shotEmail;
      password.text = _shotPassword;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || busy) return;
        guard(context, () async {
          setState(() => busy = true);
          try {
            await AppScope.of(context).login(email.text, password.text);
          } finally {
            if (mounted) setState(() => busy = false);
          }
        }, errorTitle: 'Sign in failed');
      });
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF001536), GoLyt.navy, Color(0xFF007EB0)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: wide ? 48 : 20, vertical: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 920 : 440),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: _heroCopy()),
                          const SizedBox(width: 28),
                          Expanded(child: _formCard()),
                        ],
                      )
                    : Column(
                        children: [
                          _heroCopy(compact: true),
                          const SizedBox(height: 22),
                          _formCard(),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroCopy({bool compact = false}) {
    return Column(
      crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        BrandLogo(height: compact ? 88 : 108, onPlate: true),
        SizedBox(height: compact ? 18 : 28),
        Text(
          'KILIMANJARO → ZANZIBAR',
          style: GoogleFonts.manrope(
            color: GoLyt.cyanSoft.withValues(alpha: 0.85),
            fontSize: 11,
            letterSpacing: 2.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Officer ops',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: GoogleFonts.manrope(
            color: GoLyt.white,
            fontSize: compact ? 28 : 36,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Receive, seal, manifest, store, and collect — with GoLyt custody clarity.',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: GoogleFonts.manrope(
            color: GoLyt.white.withValues(alpha: 0.78),
            fontSize: 15,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _formCard() {
    return Material(
      color: GoLyt.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 36, offset: const Offset(0, 16)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Staff sign-in', style: GoogleFonts.manrope(color: GoLyt.navy, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              'KIA and Zanzibar officers. Ops lead uses the web console.',
              style: GoogleFonts.manrope(color: GoLyt.muted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 18),
            LabeledField(label: 'Email', controller: email, keyboard: TextInputType.emailAddress),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: password,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => obscure = !obscure),
                    icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: GoLyt.muted),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            GoActionButton(
              label: busy ? 'Signing in…' : 'Enter ops',
              onPressed: busy
                  ? null
                  : () => guard(
                        context,
                        () async {
                          setState(() => busy = true);
                          try {
                            await AppScope.of(context).login(email.text, password.text);
                          } finally {
                            if (mounted) setState(() => busy = false);
                          }
                        },
                        errorTitle: 'Sign in failed',
                      ),
            ),
            const SizedBox(height: 4),
            TextButton(onPressed: () => _forgot(context), child: const Text('Forgot password')),
          ],
        ),
      ),
    );
  }

  Future<void> _forgot(BuildContext context) async {
    final address = TextEditingController(text: email.text);
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset password'),
        content: TextField(controller: address, decoration: const InputDecoration(labelText: 'Email')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Send')),
        ],
      ),
    );
    if (send != true || !context.mounted) return;
    final session = AppScope.of(context);
    final result = asMap(await Api(baseUrl: session.baseUrl).post('/api/v1/auth/forgot-password', {'email': address.text.trim()}));
    if (!context.mounted) return;
    final token = result['resetToken'];
    final extra = kDebugMode && token != null ? '\n\nLocal reset token: $token' : '';
    showMessage(context, '${result['message']}$extra');
  }
}
