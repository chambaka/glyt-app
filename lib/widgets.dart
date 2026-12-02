import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'api.dart';
import 'theme.dart';

String pretty(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty || raw == 'null') return '—';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('dd MMM yyyy, HH:mm').format(parsed.toLocal());
}

Future<void> guard(
  BuildContext context,
  Future<void> Function() action, {
  String errorTitle = 'Something went wrong',
}) async {
  try {
    await action();
  } on ApiException catch (error) {
    if (context.mounted) {
      await showErrorDialog(context, error.message, title: errorTitle);
    }
  } catch (_) {
    if (context.mounted) {
      await showErrorDialog(context, 'Could not reach the GoLyt server.', title: errorTitle);
    }
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> showErrorDialog(
  BuildContext context,
  String message, {
  String title = 'Something went wrong',
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
      ],
    ),
  );
}

String bagTravelWindowText(Map<String, dynamic>? row) {
  if (row == null) return '—';
  final earliest = row['bagTravelEarliest']?.toString();
  final latest = row['bagTravelLatest']?.toString();
  if (earliest == null || earliest.isEmpty || earliest == 'null') return '—';
  if (latest == null || latest.isEmpty || latest == 'null' || latest == earliest) {
    return earliest;
  }
  return '$earliest → $latest';
}

/// Runs [action] after [delay] of quiet; use for search-as-you-type.
class Debouncer {
  Debouncer({this.delay = const Duration(milliseconds: 280)});
  final Duration delay;
  Timer? _timer;

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() {
    _timer?.cancel();
  }
}

/// Official wordmark. Use [compact] in app bars; full mark (with tagline) on login.
class BrandLogo extends StatelessWidget {
  const BrandLogo({this.height = 48, this.compact = false, this.onPlate = false, super.key});

  final double height;
  final bool compact;
  final bool onPlate;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      compact ? 'assets/brand/logo_mark.png' : 'assets/brand/logo.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
    if (!onPlate) return image;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: height * 0.28, vertical: height * 0.18),
      decoration: BoxDecoration(
        color: GoLyt.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: GoLyt.navy.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: image,
    );
  }
}

class GoCard extends StatelessWidget {
  const GoCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
    this.borderWidth = 1.5,
    super.key,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final card = Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: borderColor ?? GoLyt.border,
          width: borderColor == null ? 1 : borderWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(padding: padding, child: child),
      ),
    );
    return card;
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({required this.label, this.exception, super.key});
  final String label;
  final String? exception;

  @override
  Widget build(BuildContext context) {
    final open = exception == 'OPEN';
    final color = open
        ? GoLyt.error
        : label.toLowerCase().contains('ready')
            ? GoLyt.success
            : label.toLowerCase().contains('airline')
                ? GoLyt.navy
                : GoLyt.cyan;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Text(
        open ? '$label · exception' : label,
        style: GoogleFonts.manrope(color: color, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}

class LabeledField extends StatelessWidget {
  const LabeledField({
    required this.label,
    required this.controller,
    this.keyboard,
    this.required = true,
    this.obscure = false,
    super.key,
  });
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboard;
  final bool required;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: obscure,
        decoration: InputDecoration(labelText: required ? label : '$label (optional)'),
      ),
    );
  }
}

class DateField extends StatelessWidget {
  const DateField({required this.label, required this.controller, this.required = true, super.key});
  final String label;
  final TextEditingController controller;
  final bool required;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(controller.text) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    controller.text = DateFormat('yyyy-MM-dd').format(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        readOnly: true,
        onTap: () => _pick(context),
        decoration: InputDecoration(
          labelText: required ? label : '$label (optional)',
          suffixIcon: const Icon(Icons.calendar_today_outlined, color: GoLyt.cyanDeep),
        ),
      ),
    );
  }
}

class ChoiceField extends StatelessWidget {
  const ChoiceField({required this.label, required this.value, required this.options, required this.onChanged, super.key});
  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: options.containsKey(value) ? value : null,
        decoration: InputDecoration(labelText: label),
        isExpanded: true,
        menuMaxHeight: 360,
        items: options.entries
            .map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value, overflow: TextOverflow.ellipsis)))
            .toList(),
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({required this.label, required this.value, this.alert = false, super.key});
  final String label;
  final String value;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return GoCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              fontSize: 10,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w800,
              color: GoLyt.muted,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1,
              color: alert ? GoLyt.error : GoLyt.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Text(
        text,
        style: GoogleFonts.manrope(color: GoLyt.navy, fontSize: 17, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class CorridorBanner extends StatelessWidget {
  const CorridorBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GoLyt.border),
        gradient: LinearGradient(
          colors: [
            GoLyt.cyan.withValues(alpha: 0.12),
            GoLyt.white,
            GoLyt.navy.withValues(alpha: 0.06),
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ORIGIN', style: GoogleFonts.manrope(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: GoLyt.muted)),
                Text('Kilimanjaro', style: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: GoLyt.navy)),
              ],
            ),
          ),
          Text('→', style: GoogleFonts.manrope(fontSize: 22, fontWeight: FontWeight.w800, color: GoLyt.cyanDeep)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('DESTINATION', style: GoogleFonts.manrope(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: GoLyt.muted)),
                Text('Zanzibar', style: GoogleFonts.manrope(fontWeight: FontWeight.w800, color: GoLyt.navy)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Primary action with gradient fill + press depth. Use for key CTAs when you want
/// more presence than the default [FilledButton] theme.
class GoActionButton extends StatefulWidget {
  const GoActionButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.secondary = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final bool secondary;

  @override
  State<GoActionButton> createState() => _GoActionButtonState();
}

class _GoActionButtonState extends State<GoActionButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final secondary = widget.secondary;
    final radius = BorderRadius.circular(GoLyt.buttonRadius);

    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(0, _down && enabled ? 1.5 : 0, 0),
      height: 54,
      width: widget.expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: !enabled
            ? null
            : secondary
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: _down
                        ? const [Color(0xFF0090C8), Color(0xFF007AA8)]
                        : const [Color(0xFF1BB4F0), Color(0xFF0090C8)],
                  ),
        color: !enabled
            ? GoLyt.muted.withValues(alpha: 0.28)
            : secondary
                ? (_down ? GoLyt.cyanSoft : GoLyt.white)
                : null,
        border: Border.all(
          color: !enabled
              ? GoLyt.border
              : secondary
                  ? GoLyt.navy
                  : GoLyt.navySoft.withValues(alpha: 0.35),
          width: secondary ? 1.7 : 1,
        ),
        boxShadow: !enabled
            ? null
            : (_down ? GoLyt.buttonShadowPressed : GoLyt.buttonShadow),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: 20,
              color: !enabled
                  ? GoLyt.white.withValues(alpha: 0.7)
                  : secondary
                      ? GoLyt.navy
                      : GoLyt.white,
            ),
            const SizedBox(width: 10),
          ],
          Text(
            widget.label,
            style: GoogleFonts.manrope(
              color: !enabled
                  ? GoLyt.white.withValues(alpha: 0.85)
                  : secondary
                      ? GoLyt.navy
                      : GoLyt.white,
              fontWeight: FontWeight.w800,
              fontSize: 15,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        child: child,
      ),
    );
  }
}

class MenuActionTile extends StatelessWidget {
  const MenuActionTile({
    required this.label,
    required this.icon,
    required this.onTap,
    this.destructive = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? GoLyt.error : GoLyt.navy;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: GoLyt.white,
        elevation: 3,
        shadowColor: GoLyt.navy.withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GoLyt.buttonRadius),
          side: BorderSide(
            color: destructive ? GoLyt.error.withValues(alpha: 0.35) : GoLyt.border,
            width: 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 5,
                  color: destructive ? GoLyt.error : GoLyt.cyan,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: destructive ? GoLyt.error.withValues(alpha: 0.1) : GoLyt.cyanSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(icon, color: destructive ? GoLyt.error : GoLyt.cyanDeep),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(label, style: GoogleFonts.manrope(color: color, fontWeight: FontWeight.w800, fontSize: 15)),
                        ),
                        Icon(Icons.chevron_right_rounded, color: destructive ? GoLyt.error : GoLyt.muted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
