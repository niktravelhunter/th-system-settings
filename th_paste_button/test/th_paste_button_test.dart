import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:th_paste_button/th_paste_button.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const phone = MethodChannel('th_paste_button');

  /// On [platform], with [answer] as the phone's side.
  Future<(bool, int)> ask(TargetPlatform platform, Future<Object?>? Function(MethodCall)? answer) async {
    var asked = 0;
    debugDefaultTargetPlatformOverride = platform;
    messenger.setMockMethodCallHandler(phone, answer == null ? null : (call) {
      expect(call.method, 'hasWebLink');
      asked++;
      return answer(call);
    });
    try {
      return (await ThPasteControl.hasWebLink(), asked);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(phone, null);
    }
  }

  test('hasWebLink: yes, no, nothing, an error, nobody there', () async {
    expect(await ask(TargetPlatform.iOS, (_) async => true), (true, 1));
    expect(await ask(TargetPlatform.iOS, (_) async => false), (false, 1));
    expect(await ask(TargetPlatform.iOS, (_) async => null), (false, 1));
    expect(await ask(TargetPlatform.iOS, (_) => throw PlatformException(code: 'x')), (false, 1));
    expect(await ask(TargetPlatform.iOS, null), (false, 0));
  });

  test('hasWebLink: Android is not asked', () async {
    expect(await ask(TargetPlatform.android, (_) async => true), (false, 0));
  });

  testWidgets('the button hands over what the phone hands over', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final made = <Map>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') made.add(call.arguments as Map);
      return null;
    });
    final pasted = <String>[];
    await t.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: ThPasteControl(ground: const Color(0xFF112233), ink: const Color(0xFFEEDDCC), onPaste: pasted.add),
    ));
    await t.pump();
    expect(made.single['viewType'], 'th_paste_button');
    final params = const StandardMessageCodec().decodeMessage(ByteData.sublistView(made.single['params'] as Uint8List));
    expect(params, {'ground': 0xFF112233, 'ink': 0xFFEEDDCC});

    Future<void> paste(Object? text) => messenger.handlePlatformMessage(
        'th_paste_button/${made.single['id']}', const StandardMethodCodec().encodeMethodCall(MethodCall('paste', text)), (_) {});
    await paste('https://example.com/i/ABCD-EFG');
    await paste(null);
    expect(pasted, ['https://example.com/i/ABCD-EFG', '']);

    await t.pumpWidget(const SizedBox());
    await paste('late');
    expect(pasted, hasLength(2));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Android draws nothing', (t) async {
    await t.pumpWidget(Center(child: ThPasteControl(ground: const Color(0xFF000000), ink: const Color(0xFFFFFFFF), onPaste: (_) {})));
    expect(find.byType(UiKitView), findsNothing);
    expect(t.getSize(find.byType(ThPasteControl)), Size.zero);
  });
}
