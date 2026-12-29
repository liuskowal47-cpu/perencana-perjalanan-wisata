import 'package:material_ui/material_ui.dart';

import '../services/database_helper.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeSettingKey = 'theme_mode';

  final DatabaseHelper _db;
  ThemeMode _themeMode = ThemeMode.light;

  ThemeProvider({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> loadTheme() async {
    try {
      final saved = await _db.getSetting(_themeSettingKey);
      if (saved == 'dark') {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.light;
      }
      notifyListeners();
    } catch (_) {
      // Tetap gunakan tema terang bawaan jika pembacaan preferensi gagal.
    }
  }

  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      await _db.setSetting(
        _themeSettingKey,
        _themeMode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Perubahan UI tetap aktif walau penyimpanan preferensi tidak tersedia.
    }
  }
}
