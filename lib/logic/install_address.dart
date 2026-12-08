/// The web address the QR code should carry, or null if there is none yet.
/// It opens straight on the "Get the app" page, where the Install button is.
///
/// A phone can only use a public, secure (https) address, so a copy running
/// on the teacher's own computer gives no code.
String? installAddress({required String configured, required Uri current}) {
  if (configured.isNotEmpty) {
    return Uri.parse(configured).replace(fragment: '/install').toString();
  }
  const local = {'localhost', '127.0.0.1', '::1', ''};
  if (current.scheme != 'https' || local.contains(current.host)) return null;
  return Uri(
    scheme: current.scheme,
    host: current.host,
    port: current.hasPort ? current.port : null,
    path: current.path,
    fragment: '/install',
  ).toString();
}
