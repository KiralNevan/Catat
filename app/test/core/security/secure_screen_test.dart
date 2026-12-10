import 'package:catat/core/security/secure_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('catat/secure_screen');
  final calls = <bool>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setEnabled') {
        calls.add(call.arguments as bool);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('scope menyalakan dan mematikan FLAG_SECURE', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SecureScreenScope(
          enabled: true,
          child: Text('rahasia'),
        ),
      ),
    );
    await tester.pump();
    expect(calls, [true]);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(calls, [true, false]);
  });

  testWidgets('scope nonaktif tidak memanggil channel', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SecureScreenScope(
          enabled: false,
          child: Text('boleh'),
        ),
      ),
    );
    await tester.pump();
    expect(calls, isEmpty);
  });
}
