import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Gera e persiste um identificador único para este aparelho (`device_id_v1`).
/// Usado no controle de anotador único por pelada (SH6).
class DeviceIdStore {
  static const String prefsKey = 'device_id_v1';
  static String? _cached;

  static Future<String> getOrCreate() async {
    if (_cached != null && _cached!.isNotEmpty) return _cached!;
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(prefsKey);
    if (id == null || id.trim().isEmpty) {
      id = const Uuid().v4();
      await prefs.setString(prefsKey, id);
    }
    _cached = id;
    return id;
  }

  static void clearMemoryCache() {
    _cached = null;
  }
}
