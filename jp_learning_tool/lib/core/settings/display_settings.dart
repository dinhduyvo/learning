import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global display preferences for Japanese readings and Vietnamese meanings.
class DisplaySettingsController extends ChangeNotifier {
  static const _showReadingKey = 'display_show_reading';
  static const _showMeaningViKey = 'display_show_meaning_vi';

  bool _showReading = true;
  bool _showMeaningVi = true;
  void Function(bool showReading, bool showMeaningVi)? onSettingsChanged;

  DisplaySettingsController({this.onSettingsChanged});

  bool get showReading => _showReading;
  bool get showMeaningVi => _showMeaningVi;

  /// Applies remote profile preferences locally without re-triggering cloud sync.
  Future<void> applyRemoteSettings({
    required bool showReading,
    required bool showMeaningVi,
  }) async {
    _showReading = showReading;
    _showMeaningVi = showMeaningVi;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_showReadingKey, _showReading);
      await prefs.setBool(_showMeaningViKey, _showMeaningVi);
    } catch (_) {
      // Keep in-memory state if disk write fails.
    }
  }

  /// Loads persisted preferences, falling back to `true` on any read error.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _showReading = prefs.getBool(_showReadingKey) ?? true;
      _showMeaningVi = prefs.getBool(_showMeaningViKey) ?? true;
    } catch (_) {
      _showReading = true;
      _showMeaningVi = true;
    }
    notifyListeners();
  }

  /// Toggles reading visibility immediately and persists to [SharedPreferences].
  Future<void> toggleReading() async {
    _showReading = !_showReading;
    notifyListeners();
    onSettingsChanged?.call(_showReading, _showMeaningVi);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_showReadingKey, _showReading);
    } catch (_) {
      // Keep in-memory state if disk write fails.
    }
  }

  /// Toggles Vietnamese meaning visibility immediately and persists to [SharedPreferences].
  Future<void> toggleMeaningVi() async {
    _showMeaningVi = !_showMeaningVi;
    notifyListeners();
    onSettingsChanged?.call(_showReading, _showMeaningVi);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_showMeaningViKey, _showMeaningVi);
    } catch (_) {
      // Keep in-memory state if disk write fails.
    }
  }
}

/// Provides [DisplaySettingsController] to descendants and rebuilds listeners on change.
class DisplaySettingsScope extends InheritedNotifier<DisplaySettingsController> {
  static final DisplaySettingsController _fallback =
      DisplaySettingsController();

  const DisplaySettingsScope({
    super.key,
    required DisplaySettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static DisplaySettingsController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<DisplaySettingsScope>()
        ?.notifier;
  }

  static DisplaySettingsController of(BuildContext context) {
    return maybeOf(context) ?? _fallback;
  }
}

/// Compact pair of header icon buttons to toggle reading and Vietnamese meaning globally.
class DisplayToggleButtons extends StatelessWidget {
  const DisplayToggleButtons({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = DisplaySettingsScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final mutedColor = colors.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: Semantics(
            toggled: settings.showReading,
            child: IconButton(
              tooltip: 'Ẩn/Hiện phiên âm',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                settings.showReading
                    ? Icons.subtitles_outlined
                    : Icons.subtitles_off_outlined,
                color: settings.showReading ? colors.primary : mutedColor,
              ),
              onPressed: settings.toggleReading,
            ),
          ),
        ),
        MergeSemantics(
          child: Semantics(
            toggled: settings.showMeaningVi,
            child: IconButton(
              tooltip: 'Ẩn/Hiện nghĩa tiếng Việt',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.translate_rounded,
                color: settings.showMeaningVi ? colors.primary : mutedColor,
              ),
              onPressed: settings.toggleMeaningVi,
            ),
          ),
        ),
      ],
    );
  }
}
