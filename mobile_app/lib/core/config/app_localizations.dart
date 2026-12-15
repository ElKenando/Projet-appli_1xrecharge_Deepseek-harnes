import 'package:flutter/widgets.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) =>
      AppLocalizations(Localizations.localeOf(context));

  String t(String key, String fr, String en) =>
      locale.languageCode == 'en' ? en : fr;

  String get homeDeposit => t('homeDeposit', 'Dépôt', 'Deposit');
  String get homeWithdraw => t('homeWithdraw', 'Retrait', 'Withdrawal');
  String get txPlayerId => t('txPlayerId', 'Identifiant joueur', 'Player ID');
  String get txAmount => t('txAmount', 'Montant', 'Amount');
  String get txFee => t('txFee', 'Frais', 'Fees');
  String get txNet => t('txNet', 'Net', 'Net');
  String get confirm => t('confirm', 'Confirmer', 'Confirm');
  String get cancel => t('cancel', 'Annuler', 'Cancel');
}
