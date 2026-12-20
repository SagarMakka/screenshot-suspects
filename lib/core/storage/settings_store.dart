import 'package:shared_preferences/shared_preferences.dart';

class GameSettings {
  const GameSettings({
    required this.soundOn,
    required this.hapticsOn,
    required this.reducedMotion,
    required this.highContrast,
    required this.themeId,
  });

  static const defaults = GameSettings(
    soundOn: true,
    hapticsOn: true,
    reducedMotion: false,
    highContrast: false,
    themeId: 'neon',
  );

  final bool soundOn;
  final bool hapticsOn;
  final bool reducedMotion;
  final bool highContrast;
  final String themeId;

  GameSettings copyWith({
    bool? soundOn,
    bool? hapticsOn,
    bool? reducedMotion,
    bool? highContrast,
    String? themeId,
  }) {
    return GameSettings(
      soundOn: soundOn ?? this.soundOn,
      hapticsOn: hapticsOn ?? this.hapticsOn,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      highContrast: highContrast ?? this.highContrast,
      themeId: themeId ?? this.themeId,
    );
  }
}

class SettingsStore {
  SettingsStore(this._prefs);

  static Future<SettingsStore> open() async {
    return SettingsStore(await SharedPreferences.getInstance());
  }

  final SharedPreferences _prefs;

  GameSettings load() {
    return GameSettings(
      soundOn: _prefs.getBool('sound_on') ?? GameSettings.defaults.soundOn,
      hapticsOn:
          _prefs.getBool('haptics_on') ?? GameSettings.defaults.hapticsOn,
      reducedMotion:
          _prefs.getBool('reduced_motion') ?? GameSettings.defaults.reducedMotion,
      highContrast:
          _prefs.getBool('high_contrast') ?? GameSettings.defaults.highContrast,
      themeId: _prefs.getString('theme_id') ?? GameSettings.defaults.themeId,
    );
  }

  Future<void> save(GameSettings settings) async {
    await _prefs.setBool('sound_on', settings.soundOn);
    await _prefs.setBool('haptics_on', settings.hapticsOn);
    await _prefs.setBool('reduced_motion', settings.reducedMotion);
    await _prefs.setBool('high_contrast', settings.highContrast);
    await _prefs.setString('theme_id', settings.themeId);
  }
}
