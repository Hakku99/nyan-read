import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A document another app asked us to open, already copied to a temporary
/// file we own ([path]); [name] is its display name with extension.
typedef OpenedDocument = ({String path, String name});

/// Small OS integrations implemented in MainActivity / AppDelegate.
/// Everything here is a no-op on platforms without a native handler.
class SystemChannel {
  const SystemChannel._();

  static const MethodChannel _channel =
      MethodChannel('com.example.nyan_read/system');

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Best-effort: a failure only means the screen follows the system timeout.
  static Future<void> setKeepScreenOn(bool on) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('setKeepScreenOn', {'on': on});
    } catch (e) {
      debugPrint('setKeepScreenOn failed: ${e.runtimeType}');
    }
  }

  /// Makes the next launch screen match the app theme: [dark] or light, or the
  /// system's own when null. Best-effort; needs Android 12.
  static Future<void> setLaunchScreenDark(bool? dark) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('setLaunchScreenDark', {'dark': dark});
    } catch (e) {
      debugPrint('setLaunchScreenDark failed: ${e.runtimeType}');
    }
  }

  /// [onOpened] fires when a document arrives while the app is running. It
  /// carries no data; the listener calls [takeOpenedDocument].
  static void listenForOpenedDocuments(VoidCallback? onOpened) {
    if (!_supported) return;
    _channel.setMethodCallHandler(onOpened == null
        ? null
        : (call) async {
            if (call.method == 'documentOpened') onOpened();
          });
  }

  /// The waiting document, once; null when there is none. Throws when the
  /// other app's document could not be read.
  static Future<OpenedDocument?> takeOpenedDocument() async {
    if (!_supported) return null;
    final Map<String, String>? reply;
    try {
      reply = await _channel
          .invokeMapMethod<String, String>('takeOpenedDocument');
    } on MissingPluginException {
      return null;
    }
    final path = reply?['path'];
    final name = reply?['name'];
    if (path == null || name == null) return null;
    return (path: path, name: name);
  }
}
