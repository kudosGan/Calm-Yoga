import 'package:shared_preferences/shared_preferences.dart';

/// Where the practice version keeps its single text document.
abstract class Storage {
  Future<String?> read();
  Future<void> write(String text);
}

class DeviceStorage implements Storage {
  static const _key = 'yoga_data_v1';
  final _preferences = SharedPreferencesAsync();

  @override
  Future<String?> read() => _preferences.getString(_key);

  @override
  Future<void> write(String text) => _preferences.setString(_key, text);
}

/// Used by tests.
class MemoryStorage implements Storage {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async => text = value;
}
