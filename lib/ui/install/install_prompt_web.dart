import 'dart:js_interop';

import 'install_state.dart';

// These live in web/index.html, which must catch the browser's offer to
// install before the app has loaded.
@JS('yogaInstallState')
external JSString _state();

@JS('yogaInstall')
external JSPromise<JSAny?> _install();

@JS('window.addEventListener')
external void _listen(JSString type, JSFunction listener);

@JS('window.removeEventListener')
external void _stopListening(JSString type, JSFunction listener);

InstallState installState() => InstallState.values.byName(_state().toDart);

Future<void> install() async {
  await _install().toDart;
}

/// Calls [changed] when installing becomes possible or finishes. Returns a
/// function that stops listening.
void Function() onInstallChange(void Function() changed) {
  final listener = ((JSAny? _) => changed()).toJS;
  _listen('yoga-install'.toJS, listener);
  return () => _stopListening('yoga-install'.toJS, listener);
}
