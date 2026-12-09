import 'package:flutter/material.dart';

import '../../core/widgets/empty_state.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.bar_chart_outlined,
      title: 'Ringkasan belum ada',
      message: 'Setelah transaksi pertama tersimpan, ringkasan bulanan akan muncul di sini.',
    );
  }
}
