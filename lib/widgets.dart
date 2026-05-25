import 'package:flutter/material.dart';
import 'core/theme.dart';

// ── Allergen pill ─────────────────────────────────────────────────────────────
class AllergenPill extends StatelessWidget {
  final String? code;
  final double fontSize;

  const AllergenPill(this.code, {super.key, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    if (code == null || code!.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFE0E0E0),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text('—',
            style: TextStyle(fontSize: fontSize, color: const Color(0xFF424242), fontWeight: FontWeight.w600)),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: allergenColor(code),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        code!,
        style: TextStyle(
          fontSize: fontSize,
          color: allergenText(code),
          fontWeight: FontWeight.w700,
          fontFamily: 'JetBrainsMono',
        ),
      ),
    );
  }
}

// ── Position badge ────────────────────────────────────────────────────────────
class PositionBadge extends StatelessWidget {
  final String? position;
  const PositionBadge(this.position, {super.key});

  @override
  Widget build(BuildContext context) {
    if (position == null || position!.isEmpty) return const SizedBox.shrink();
    final isFirst = position == 'first';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isFirst ? AppColors.accentDim : AppColors.errBg,
        borderRadius: BorderRadius.circular(3),
        border: Border(
          left: BorderSide(
            color: isFirst ? AppColors.accent : AppColors.err,
            width: 2,
          ),
        ),
      ),
      child: Text(
        position!.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.06,
          color: isFirst ? const Color(0xFF7A4F00) : AppColors.err,
        ),
      ),
    );
  }
}

// ── Lock badge ────────────────────────────────────────────────────────────────
class LockBadge extends StatelessWidget {
  const LockBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.accentDim,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.accent, width: 0.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.lock, size: 9, color: AppColors.locked),
        const SizedBox(width: 3),
        Text('LOCKED',
            style: TextStyle(
              fontSize: 9, fontWeight: FontWeight.w700,
              color: AppColors.locked, letterSpacing: 0.05,
            )),
      ]),
    );
  }
}

// ── Position pill ─────────────────────────────────────────────────────────────
class PositionPill extends StatelessWidget {
  final String? position;
  final double fontSize;
  const PositionPill(this.position, {super.key, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    if (position == null) return const SizedBox.shrink();
    final isFirst = position == 'first';
    const purple = Color(0xFF7C3AED);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: purple.withOpacity(0.12),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: purple.withOpacity(0.4), width: 0.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(isFirst ? '▲' : '▼',
            style: TextStyle(fontSize: fontSize - 2, color: purple)),
        const SizedBox(width: 3),
        Text(isFirst ? 'FIRST' : 'LAST',
            style: TextStyle(
                fontSize: fontSize - 1, fontWeight: FontWeight.w700,
                color: purple, letterSpacing: 0.3,
                fontFamily: 'JetBrainsMono')),
      ]),
    );
  }
}


class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: planStatusBg(status),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        planStatusLabel(status).toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.05,
          color: planStatusColor(status),
          fontFamily: 'JetBrainsMono',
        ),
      ),
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  const SectionHeader(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Text(title, style: AppText.sectionHead),
        const SizedBox(width: 10),
        const Expanded(child: Divider()),
      ]),
    );
  }
}

// ── KPI cell ──────────────────────────────────────────────────────────────────
class KpiCell extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color? valueColor;

  const KpiCell({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: valueColor ?? AppColors.text,
            )),
        const SizedBox(height: 3),
        Text(label, style: AppText.caps),
        if (sub != null) ...[
          const SizedBox(height: 1),
          Text(sub!, style: AppText.monoMuted),
        ],
      ]),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final String message;
  final String? sub;
  final Widget? action;
  final IconData icon;

  const EmptyState({
    super.key,
    required this.message,
    this.sub,
    this.action,
    this.icon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 40, color: AppColors.border),
          const SizedBox(height: 14),
          Text(message,
              style: const TextStyle(fontSize: 14, color: AppColors.textDim),
              textAlign: TextAlign.center),
          if (sub != null) ...[
            const SizedBox(height: 6),
            Text(sub!,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: 20),
            action!,
          ],
        ]),
      ),
    );
  }
}

// ── Loading indicator ─────────────────────────────────────────────────────────
class AppLoading extends StatelessWidget {
  final String? message;
  const AppLoading({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(message!, style: AppText.monoMuted),
        ],
      ]),
    );
  }
}

// ── Error banner ──────────────────────────────────────────────────────────────
class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorBanner(this.message, {super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(children: [
        const Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.err),
        const SizedBox(width: 10),
        Expanded(
            child: Text(message,
                style: const TextStyle(fontSize: 13, color: AppColors.err))),
        if (onRetry != null)
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry',
                style: TextStyle(color: AppColors.err, fontSize: 12)),
          ),
      ]),
    );
  }
}

// ── Confirmation dialog ───────────────────────────────────────────────────────
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: destructive
              ? ElevatedButton.styleFrom(backgroundColor: AppColors.err,
                  foregroundColor: Colors.white)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

// ── Snackbar helpers ──────────────────────────────────────────────────────────
void showSuccess(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: AppColors.ok,
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 3),
  ));
}

void showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: AppColors.err,
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 5),
  ));
}