import 'package:flutter/material.dart';

import '../../../core/theme/spacing.dart';

class ReminderPicker extends StatelessWidget {
  const ReminderPicker({
    super.key,
    required this.hour,
    required this.onChanged,
  });

  final int hour;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Jam pengingat',
        prefixIcon: Icon(Icons.notifications_none),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: hour,
          isExpanded: true,
          dropdownColor: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
          items: [
            for (var h = 0; h < 24; h++)
              DropdownMenuItem(
                value: h,
                child: Text('${h.toString().padLeft(2, '0')}.00'),
              ),
          ],
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }
}

class ReminderHint extends StatelessWidget {
  const ReminderHint({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        'Pengingat hanya muncul kalau kamu belum mencatat hari itu. Tidak ada nominal di notifikasi.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
