import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../auth/llm_consent.dart';
import '../auth/llm_consent_provider.dart';
import '../config/env.dart';
import '../db/app_database.dart';
import 'connectivity_service.dart';
import 'edge_client.dart';
import 'local_edge_client.dart';
import 'supabase_edge_client.dart';
import 'sync_engine.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final connectivityProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityPlusService();
});

final edgeClientProvider = Provider<EdgeClient>((ref) {
  if (Env.hasSupabase) return SupabaseEdgeClient();
  return LocalEdgeClient();
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    db: ref.watch(databaseProvider),
    api: ref.watch(edgeClientProvider),
    connectivity: ref.watch(connectivityProvider),
    canUseLlm: () async => ref.read(llmConsentProvider) == LlmConsent.granted,
  );
  ref.onDispose(() => unawaited(engine.dispose()));
  return engine;
});

final todayTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final database = ref.watch(databaseProvider);
  return database.transactionDao.watchByDay(DateTime.now());
});

final uuidProvider = Provider<Uuid>((ref) => const Uuid());

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
