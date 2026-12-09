import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MoneyText extends StatelessWidget {
  const MoneyText(
    this.amount, {
    super.key,
    this.showSign = false,
    this.style,
  });

  final int amount;
  final bool showSign;
  final TextStyle? style;

  static final _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  String get formatted {
    final sign = amount < 0
        ? '-'
        : showSign && amount > 0
            ? '+'
            : '';
    return '$sign${_formatter.format(amount.abs())}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = style ?? theme.textTheme.titleLarge;
    final effective = (base ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
    );

    return Semantics(
      label: formatted,
      excludeSemantics: true,
      child: Text(formatted, style: effective),
    );
  }
}
