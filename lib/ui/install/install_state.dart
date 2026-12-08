/// What this device can do about installing the app.
enum InstallState {
  /// One tap installs it (Android, and Chrome or Edge on a computer).
  ready,

  /// Already opened as an installed app.
  installed,

  /// iPhone or iPad: only the Share menu can add it.
  ios,

  /// Anything else: follow the written steps.
  manual,
}
