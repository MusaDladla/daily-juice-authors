import 'package:flutter/material.dart';

import '../theme.dart';

/// A titled card grouping one part of the Daily Juice form.
///
/// The header shows the step [number] in a teal ring, which turns into a
/// green tick once the part is [complete]. With a [section] style, its
/// fields, cursor and buttons take that part's colour.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.subtitle,
    this.complete = false,
    this.section,
    this.number,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final SectionStyle? section;

  /// The step number shown until the part is complete.
  final int? number;

  /// Shows a check mark once this part of the Daily Juice is ready.
  final bool complete;

  Widget _badge() => AnimatedSwitcher(
    duration: const Duration(milliseconds: 200),
    child: complete
        ? Container(
            key: const ValueKey(true),
            width: 26,
            height: 26,
            margin: const EdgeInsets.only(right: 10),
            decoration: const BoxDecoration(
              color: Brand.ok,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              size: 16,
              color: Colors.white,
              semanticLabel: 'Complete',
            ),
          )
        : number == null
        ? const SizedBox(key: ValueKey(false))
        : Container(
            key: const ValueKey(false),
            width: 26,
            height: 26,
            margin: const EdgeInsets.only(right: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Brand.teal, width: 2),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Brand.teal,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                height: 1,
              ),
            ),
          ),
  );

  @override
  Widget build(BuildContext context) {
    final s = section;
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _badge(),
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: Brand.heading(19).copyWith(letterSpacing: 0.4),
          ),
        ),
        ?trailing,
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            if (subtitle case final text?) ...[
              const SizedBox(height: 4),
              Text(
                text,
                style: const TextStyle(color: Brand.muted, fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            if (s == null)
              child
            else
              _SectionTheme(color: s.color, child: child),
          ],
        ),
      ),
    );
  }
}

/// Fields, cursor, selection and buttons inside a section take its colour.
class _SectionTheme extends StatelessWidget {
  const _SectionTheme({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final focused = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color, width: 2),
    );
    return Theme(
      data: base.copyWith(
        colorScheme: base.colorScheme.copyWith(primary: color),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          focusedBorder: focused,
          floatingLabelStyle: TextStyle(color: color),
        ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: color,
          selectionColor: color.withValues(alpha: 0.25),
          selectionHandleColor: color,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: base.outlinedButtonTheme.style?.copyWith(
            foregroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? Brand.muted.withValues(alpha: 0.6)
                  : color,
            ),
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.disabled)
                    ? const Color(0xFFD6D4D0)
                    : color,
                width: 1.4,
              ),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: color),
        ),
      ),
      child: child,
    );
  }
}

/// "12 / 171 words" — in the section's colour; amber near the limit.
class LimitCounter extends StatelessWidget {
  const LimitCounter({
    super.key,
    required this.count,
    required this.limit,
    required this.unit,
    this.color,
  });

  final int count;
  final int limit;
  final String unit;

  /// The section colour for the normal state.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final atLimit = count >= limit;
    final near = count >= limit * 0.9;
    final normal = color ?? Brand.muted;
    final textColor = near ? Brand.warning : normal;
    return Semantics(
      label: '$count of $limit $unit used',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: atLimit
              ? const Color(0xFFFDF0E6)
              : (color == null
                    ? const Color(0xFFF1F0EE)
                    : color!.withValues(alpha: 0.12)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          count > limit
              ? '$count / $limit $unit (+${count - limit})'
              : '$count / $limit $unit',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w700,
            fontSize: 13,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Inline message under a field (limit reached, or a validation error).
class FieldMessage extends StatelessWidget {
  const FieldMessage(this.message, {super.key, this.isError = true});

  final String? message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final m = message;
    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      child: m == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isError ? Icons.error_outline : Icons.info_outline,
                    size: 18,
                    color: isError ? Brand.error : Brand.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      m,
                      style: TextStyle(
                        color: isError ? Brand.error : Brand.warning,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
