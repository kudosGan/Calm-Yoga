import 'install_state.dart';

InstallState installState() => InstallState.manual;

Future<void> install() async {}

/// Calls [changed] when installing becomes possible or finishes. Returns a
/// function that stops listening.
void Function() onInstallChange(void Function() changed) => () {};
