import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as framework;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:openvine/l10n/generated/app_localizations.dart';
import 'package:openvine/l10n/loaded_app_localizations.dart';

export 'package:openvine/l10n/generated/app_localizations.dart'
    hide lookupAppLocalizations;

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// The localizations for [locale], without waiting.
///
/// `flutter gen-l10n` runs with `use-deferred-loading`, so its own
/// `lookupAppLocalizations` returns a `Future` even where nothing is deferred.
/// This one does not: native builds and tests compile every locale in and
/// resolve it immediately.
///
/// On the web a locale other than English is a deferred library, and until it
/// has been downloaded this returns English. Startup downloads the UI language
/// before any context-less caller exists (`preloadAppUiLocalizations`), and
/// `LocaleCubit` downloads a newly chosen one before switching to it.
AppLocalizations lookupAppLocalizations(Locale locale) =>
    loadedAppLocalizations(locale) ??
    loadedAppLocalizations(const Locale('en'))!;

/// Every delegate an app-root widget in this app registers.
///
/// Two departures from the generated [AppLocalizations.localizationsDelegates]:
///
/// * The app's own strings load through a delegate that resolves synchronously
///   wherever the locale is already compiled in, instead of the generated one,
///   which always waits for a deferred library. Only the web defers, so native
///   builds and tests still paint translated text in their first frame.
/// * Flutter 3.50's `flutter gen-l10n` emits `material_ui`'s
///   `GlobalMaterialLocalizations.delegates` (in its order; a test pins that).
///   The framework `flutter_localizations` delegates stay appended for any
///   third-party package that still reads the legacy framework
///   `MaterialLocalizations` or `CupertinoLocalizations` types (#8916).
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
      _AppLocalizationsLoader(),
      ...GlobalMaterialLocalizations.delegates,
      // Kept for third-party packages still reading framework MaterialLocalizations.
      // ignore: deprecated_member_use
      framework.GlobalMaterialLocalizations.delegate,
      // Kept for third-party packages still reading framework CupertinoLocalizations.
      // ignore: deprecated_member_use
      framework.GlobalCupertinoLocalizations.delegate,
    ];

/// Loads [AppLocalizations] synchronously when the locale is already
/// available, and from its deferred library otherwise.
class _AppLocalizationsLoader extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsLoader();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) {
    final loaded = loadedAppLocalizations(locale);
    if (loaded != null) return SynchronousFuture(loaded);
    return ensureAppLocalizationsLoaded(
      locale,
    ).then((_) => loadedAppLocalizations(locale)!);
  }

  @override
  bool shouldReload(_AppLocalizationsLoader old) => false;
}
