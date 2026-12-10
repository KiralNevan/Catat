import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Menampilkan nominal sebagai ribuan bertitik ("25.000") saat diketik.
class ThousandsInputFormatter extends TextInputFormatter {
  const ThousandsInputFormatter();

  static final NumberFormat _format = NumberFormat.decimalPattern('id_ID');

  static String format(int value) => _format.format(value);

  static int parse(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final value = parse(newValue.text);
    if (value == 0) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = format(value);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
