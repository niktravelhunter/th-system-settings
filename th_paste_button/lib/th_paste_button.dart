/// Apple's own Paste button as a widget, and whether the clipboard holds a web link.
///
/// The phone shows no notice and asks nothing: the button is Apple's (`UIPasteControl`), and the
/// question about the link reads nothing.
///
/// iOS 16 and later only. Everywhere else [ThPasteControl.hasWebLink] answers no and the button
/// draws nothing.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class ThPasteControl extends StatefulWidget {
  const ThPasteControl({super.key, required this.ground, required this.ink, required this.onPaste});

  /// The button's own colours. The phone draws its label, in its own font and the phone's language.
  /// Without enough contrast between the two, or with anything drawn over the button, the phone asks
  /// after all.
  final Color ground;
  final Color ink;

  /// The text or the link that lay on the clipboard; empty where it could not be read.
  final ValueChanged<String> onPaste;

  static const String _name = 'th_paste_button';
  static const MethodChannel _phone = MethodChannel(_name);

  static bool get _onIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Whether a web link lies on the clipboard, by the phone's own question, which reads nothing.
  /// No on a phone that has no Paste button.
  static Future<bool> hasWebLink() async {
    if (!_onIOS) return false;
    try {
      return await _phone.invokeMethod<bool>('hasWebLink') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  State<ThPasteControl> createState() => _ThPasteControlState();
}

class _ThPasteControlState extends State<ThPasteControl> {
  MethodChannel? _button;

  void _listen(int id) {
    if (!mounted) return;
    _button?.setMethodCallHandler(null);
    _button = MethodChannel('${ThPasteControl._name}/$id')
      ..setMethodCallHandler((call) async {
        if (mounted && call.method == 'paste') {
          widget.onPaste(call.arguments as String? ?? '');
        }
      });
  }

  @override
  void dispose() {
    _button?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ThPasteControl._onIOS) return const SizedBox.shrink();
    final colors = {'ground': widget.ground.toARGB32(), 'ink': widget.ink.toARGB32()};
    return UiKitView(
      // The phone's button takes its colours once.
      key: ValueKey(Object.hash(colors['ground'], colors['ink'])),
      viewType: ThPasteControl._name,
      creationParams: colors,
      creationParamsCodec: const StandardMessageCodec(),
      // The touch goes to the phone at once: its button trusts only a real one.
      gestureRecognizers: const {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
      onPlatformViewCreated: _listen,
    );
  }
}
