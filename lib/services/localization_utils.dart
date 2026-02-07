import 'package:flutter/widgets.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

String localizedCareType(BuildContext context, String type) {
  final l10n = AppLocalizations.of(context)!;
  switch (type.toLowerCase()) {
    case 'watered':
      return l10n.watered;
    case 'pruned':
      return l10n.pruned;
    case 'fertilized':
      return l10n.fertilized;
    case 'repotted':
      return l10n.repotted;
    default:
      return type;
  }
}
 