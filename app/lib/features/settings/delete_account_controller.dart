import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/auth/account_service.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/auth/bootstrap_controller.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/widgets/widget_service.dart';
import '../notifications/reminder_service.dart';

class DeleteAccountState {
  const DeleteAccountState({this.busy = false, this.done = false, this.error});

  final bool busy;
  final bool done;
  final String? error;
}

class DeleteAccountController extends Notifier<DeleteAccountState> {
  @override
  DeleteAccountState build() => const DeleteAccountState();

  Future<void> delete() async {
    if (state.busy) return;
    state = const DeleteAccountState(busy: true);

    try {
      await ref.read(accountServiceProvider).deleteAccount(confirm: 'HAPUS');
    } on AccountDeleteException catch (error) {
      state = DeleteAccountState(error: error.message);
      return;
    } catch (_) {
      state = const DeleteAccountState(
        error: 'Gagal menghapus akun. Data di HP tetap aman.',
      );
      return;
    }

    await _wipeLocalState();
    state = const DeleteAccountState(done: true);
    ref.invalidate(bootstrapProvider);
  }

  Future<void> _wipeLocalState() async {
    try {
      await ref.read(reminderServiceProvider).disable();
    } catch (error) {
      if (kDebugMode) debugPrint('delete-account: reminder gagal: $error');
    }
    try {
      await ref.read(databaseProvider).wipeAllData();
    } catch (error) {
      if (kDebugMode) debugPrint('delete-account: wipe gagal: $error');
    }
    unawaited(_refreshWidget());
    try {
      await ref.read(authServiceProvider).signOut();
    } catch (error) {
      if (kDebugMode) debugPrint('delete-account: sign out gagal: $error');
    }
    await ref.read(secureStoreProvider).clear();
    await ref.read(analyticsProvider).capture('account_deleted');
  }

  Future<void> _refreshWidget() async {
    try {
      await ref.read(widgetServiceProvider).refreshToday();
    } catch (error) {
      if (kDebugMode) debugPrint('delete-account: widget gagal: $error');
    }
  }
}

final deleteAccountControllerProvider =
    NotifierProvider<DeleteAccountController, DeleteAccountState>(
      DeleteAccountController.new,
    );
