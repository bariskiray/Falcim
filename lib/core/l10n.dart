import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

/// Kısayol: `context.l10n.anahtar`. `nullable-getter: false` olduğundan
/// `AppLocalizations.of` her zaman non-null döner.
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
