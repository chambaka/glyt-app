import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/bags_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/driver_screen.dart';
import 'screens/login_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/scan_screen.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session();
  await session.restore();
  runApp(GoLytApp(session: session));
}

class GoLytApp extends StatelessWidget {
  const GoLytApp({required this.session, super.key});
  final Session session;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      session: session,
      child: MaterialApp(
        title: 'GoLyt',
        debugShowCheckedModeBanner: false,
        theme: GoLyt.theme(),
        home: const Gate(),
      ),
    );
  }
}

class Gate extends StatelessWidget {
  const Gate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    if (!session.signedIn) return const LoginScreen();
    if (session.mustChangePassword) return const ChangePasswordScreen();
    if (session.isDriver) return Listener(onPointerDown: (_) => session.touch(), child: const DriverScreen());
    return const Shell();
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardScreen(),
      const ScanScreen(),
      const BagsScreen(),
      const MenuScreen(),
    ];
    return Listener(
      onPointerDown: (_) => AppScope.of(context).touch(),
      child: Scaffold(
        body: pages[index],
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: GoLyt.border)),
            color: GoLyt.white,
          ),
          child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (value) => setState(() => index = value),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.qr_code_scanner_rounded), label: 'Scan'),
              NavigationDestination(icon: Icon(Icons.luggage_outlined), selectedIcon: Icon(Icons.luggage_rounded), label: 'Bags'),
              NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Menu'),
            ],
          ),
        ),
      ),
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final current = TextEditingController();
  final next = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    current.dispose();
    next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const BrandLogo(height: 32, compact: true)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Change password', style: GoogleFonts.manrope(color: GoLyt.navy, fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            'Set a new password before continuing. Use at least 8 characters with a letter and a number.',
            style: GoogleFonts.manrope(color: GoLyt.muted, height: 1.45),
          ),
          const SizedBox(height: 20),
          TextField(controller: current, obscureText: true, decoration: const InputDecoration(labelText: 'Current password')),
          const SizedBox(height: 12),
          TextField(controller: next, obscureText: true, decoration: const InputDecoration(labelText: 'New password')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);
                    try {
                      await AppScope.of(context).changePassword(current.text, next.text);
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
                      }
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
            child: Text(busy ? 'Saving…' : 'Save password'),
          ),
          TextButton(onPressed: () => AppScope.of(context).logout(), child: const Text('Sign out')),
        ],
      ),
    );
  }
}
