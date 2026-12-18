import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/auth/account_service.dart';
import 'package:catat/core/auth/auth_service.dart';
import 'package:catat/core/auth/profile.dart';
import 'package:catat/core/auth/profile_repository.dart';
import 'package:catat/core/security/app_lock.dart';
import 'package:catat/core/security/secure_store.dart';
import 'package:catat/core/sync/connectivity_service.dart';
import 'package:catat/core/sync/edge_client.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:catat/features/capture/speech_service.dart';
import 'package:catat/features/notifications/notification_scheduler.dart';

class InMemorySecureStore implements SecureStore {
  bool _onboardingDone = false;
  int _reminderHour = 20;
  String? _tone;
  bool _upgradePrompted = false;
  bool _widgetShowTotal = false;
  bool _reminderEnabled = false;
  DateTime? _reminderStartDate;
  String? _llmConsentChoice;
  bool _glassEffects = true;
  String _appearanceMode = 'light';

  @override
  Future<bool> onboardingDone() async => _onboardingDone;

  @override
  Future<void> setOnboardingDone(bool value) async {
    _onboardingDone = value;
  }

  @override
  Future<int> reminderHour() async => _reminderHour;

  @override
  Future<void> setReminderHour(int hour) async {
    _reminderHour = hour;
  }

  @override
  Future<String?> localTone() async => _tone;

  @override
  Future<void> setLocalTone(String? tone) async {
    _tone = tone;
  }

  @override
  Future<bool> upgradePrompted() async => _upgradePrompted;

  @override
  Future<void> setUpgradePrompted(bool value) async {
    _upgradePrompted = value;
  }

  @override
  Future<bool> widgetShowTotal() async => _widgetShowTotal;

  @override
  Future<void> setWidgetShowTotal(bool value) async {
    _widgetShowTotal = value;
  }

  @override
  Future<bool> reminderEnabled() async => _reminderEnabled;

  @override
  Future<void> setReminderEnabled(bool value) async {
    _reminderEnabled = value;
  }

  @override
  Future<DateTime?> reminderStartDate() async => _reminderStartDate;

  @override
  Future<void> setReminderStartDate(DateTime value) async {
    _reminderStartDate = value;
  }

  @override
  Future<bool> glassEffects() async => _glassEffects;

  @override
  Future<void> setGlassEffects(bool value) async {
    _glassEffects = value;
  }

  @override
  Future<String> appearanceMode() async => _appearanceMode;

  @override
  Future<void> setAppearanceMode(String value) async {
    _appearanceMode = value;
  }

  @override
  Future<String?> llmConsentChoice() async => _llmConsentChoice;

  @override
  Future<void> setLlmConsentChoice(String? value) async {
    _llmConsentChoice = value;
  }

  @override
  Future<void> clear() async {
    _onboardingDone = false;
    _reminderHour = 20;
    _tone = null;
    _upgradePrompted = false;
    _widgetShowTotal = false;
    _reminderEnabled = false;
    _reminderStartDate = null;
    _llmConsentChoice = null;
    _glassEffects = true;
    _appearanceMode = 'light';
  }
}

class TestProfileRepository implements ProfileRepository {
  TestProfileRepository({UserProfile? profile})
    : profile =
          profile ??
          const UserProfile(
            id: 'fake-user',
            plan: 'free',
            timezone: 'Asia/Jakarta',
            tone: ProfileTone.santai,
          );

  UserProfile profile;
  int ensureCalls = 0;

  @override
  Future<UserProfile> ensureProfile(
    String userId, {
    int retries = 3,
    Duration retryDelay = const Duration(milliseconds: 300),
  }) async {
    ensureCalls++;
    return profile;
  }

  @override
  Future<void> updatePreferences({
    required String userId,
    required ProfileTone tone,
    String? timezone,
    int? paydayDay,
  }) async {
    profile = profile.copyWith(tone: tone, paydayDay: paydayDay);
  }

  @override
  Future<void> updateLlmConsent({
    required String userId,
    required bool granted,
  }) async {
    profile = profile.copyWith(
      llmConsentAt: granted ? DateTime.now() : null,
      clearLlmConsent: !granted,
    );
  }
}

class FakeAccountService implements AccountService {
  bool fail = false;
  String failCode = 'delete_failed';
  String failMessage = 'Gagal menghapus akun.';
  int calls = 0;
  String? lastConfirm;

  @override
  Future<void> deleteAccount({required String confirm}) async {
    calls++;
    lastConfirm = confirm;
    if (fail) {
      throw AccountDeleteException(failCode, failMessage);
    }
  }
}

class FakeAuthService implements AuthService {
  FakeAuthService({this.session});

  AuthSession? session;
  int anonymousCalls = 0;
  int signOutCalls = 0;
  String? linkedEmail;

  @override
  Future<AuthSession?> currentSession() async => session;

  @override
  Future<AuthSession> signInAnonymously() async {
    anonymousCalls++;
    return session ??= const AuthSession(
      userId: 'fake-user',
      isAnonymous: true,
    );
  }

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> sendEmailOtp(String email) async {}

  @override
  Future<AuthSession> verifyEmailOtp(String email, String token) async {
    return session ??= const AuthSession(
      userId: 'fake-user',
      isAnonymous: false,
    );
  }

  @override
  Future<void> linkAnonymousToGoogle() async {
    session = AuthSession(
      userId: session?.userId ?? 'fake-user',
      isAnonymous: false,
    );
  }

  @override
  Future<void> linkAnonymousToEmail(String email) async {
    linkedEmail = email;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    session = null;
  }
}

class TestEdgeClient implements EdgeClient {
  ParseResult? parseResult;
  Object? parseError;
  List<RemoteTransaction> pullRows = [];
  List<RemoteTransaction> pushedEdits = [];
  List<RemoteMerchantRule> pushedRules = [];
  List<RemoteMerchantRule> rules = [];
  List<RemoteWalletRule> pushedWalletRules = [];
  List<RemoteWalletRule> walletRules = [];
  List<RemoteCategoryEdit> pushedCategories = [];
  List<RemoteWalletEdit> pushedWallets = [];
  List<RemoteWalletTransfer> pushedTransfers = [];
  List<RemoteWalletTransfer> pullTransfers = [];
  ReferenceData referenceData = const ReferenceData();
  int parseCalls = 0;
  String? lastSource;

  @override
  Future<ParseResult> parseTransaction({
    required String clientId,
    required String text,
    required DateTime now,
    String source = 'text',
  }) async {
    parseCalls++;
    lastSource = source;
    if (parseError != null) throw parseError!;
    return parseResult ?? const ParseResult(items: []);
  }

  @override
  Future<List<RemoteTransaction>> pullTransactions(DateTime since) async {
    return pullRows;
  }

  @override
  Future<Set<String>> pushTransactionEdits(List<RemoteTransaction> rows) async {
    pushedEdits.addAll(rows);
    return rows.map((row) => row.id).toSet();
  }

  @override
  Future<ReferenceData> pullReferenceData() async => referenceData;

  @override
  Future<void> pushMerchantRules(List<RemoteMerchantRule> rules) async {
    pushedRules.addAll(rules);
  }

  @override
  Future<List<RemoteMerchantRule>> pullMerchantRules() async => rules;

  @override
  Future<void> pushWalletRules(List<RemoteWalletRule> rules) async {
    pushedWalletRules.addAll(rules);
  }

  @override
  Future<List<RemoteWalletRule>> pullWalletRules() async => walletRules;

  @override
  Future<void> pushCategoryEdits(List<RemoteCategoryEdit> edits) async {
    pushedCategories.addAll(edits);
  }

  @override
  Future<void> pushWalletEdits(List<RemoteWalletEdit> edits) async {
    pushedWallets.addAll(edits);
  }

  @override
  Future<Set<String>> pushWalletTransfers(
    List<RemoteWalletTransfer> transfers,
  ) async {
    pushedTransfers.addAll(transfers);
    return transfers.map((transfer) => transfer.id).toSet();
  }

  @override
  Future<List<RemoteWalletTransfer>> pullWalletTransfers() async {
    return pullTransfers;
  }
}

class FakeConnectivity implements ConnectivityService {
  FakeConnectivity({this.online = true});

  bool online;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onOnlineChanged => const Stream<bool>.empty();
}

class FakeSpeechService implements SpeechService {
  FakeSpeechService({this.permissionGranted = true, this.initialText = ''});

  bool permissionGranted;
  String initialText;
  String currentText = '';
  int startCalls = 0;
  int stopCalls = 0;
  bool cancelled = false;
  void Function(String partial)? _onPartial;

  @override
  Future<bool> initialize() async => permissionGranted;

  @override
  Future<void> start({
    required void Function(String partial) onPartial,
    void Function(String message)? onError,
    void Function(double level)? onLevel,
  }) async {
    startCalls++;
    if (!permissionGranted) throw const SpeechPermissionDenied();
    _onPartial = onPartial;
    currentText = initialText;
    if (initialText.isNotEmpty) onPartial(initialText);
    onLevel?.call(2);
  }

  void emit(String text) {
    currentText = text;
    _onPartial?.call(text);
  }

  @override
  Future<String> stop() async {
    stopCalls++;
    return currentText;
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
    currentText = '';
    _onPartial = null;
  }
}

class InMemoryLockStore implements LockStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

class FakeBiometricAuth implements BiometricAuth {
  FakeBiometricAuth({this.available = true, this.result = true});

  bool available;
  bool result;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate() async {
    calls++;
    return result;
  }
}

class TestNotificationScheduler implements NotificationScheduler {
  bool permissionResult = true;
  int cancelAllCalls = 0;
  int cancelTodayCalls = 0;
  int scheduleCalls = 0;

  @override
  Future<bool> requestPermission() async => permissionResult;

  @override
  Future<void> scheduleDaily({
    required int hour,
    required String tone,
    int intervalDays = 1,
    bool includeToday = true,
  }) async {
    scheduleCalls++;
  }

  @override
  Future<void> cancelToday() async {
    cancelTodayCalls++;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }

  @override
  Future<void> rescheduleAfterCapture(DateTime capturedAt) async {}
}

class RecordingAnalytics implements Analytics {
  final events = <String, Map<String, Object?>>{};

  @override
  Future<void> init() async {}

  @override
  Future<void> capture(
    String event, {
    Map<String, Object?> properties = const {},
  }) async {
    events[event] = properties;
  }
}
