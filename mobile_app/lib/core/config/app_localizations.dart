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

  // --- Mon compte / Connexion ---
  String get myAccount => t('myAccount', 'Mon compte', 'My account');
  String get loginTitle => t('loginTitle', 'Connecte-toi à ton compte', 'Sign in to your account');
  String get loginSub => t('loginSub', 'Seuls ton ID 1xBet et ton numéro WhatsApp sont nécessaires pour accéder à ton profil.', 'Only your 1xBet ID and your WhatsApp number are needed to access your profile.');
  String get playerIdLabel => t('playerIdLabel', 'ID 1xBet', '1xBet ID');
  String get playerIdRequired => t('playerIdRequired', 'Entre ton ID 1xBet', 'Enter your 1xBet ID');
  String get playerIdInvalid => t('playerIdInvalid', 'ID invalide (3 caractères min., sans espace)', 'Invalid ID (min. 3 characters, no spaces)');
  String get whatsappLabel => t('whatsappLabel', 'Numéro WhatsApp', 'WhatsApp number');
  String get whatsappRequired => t('whatsappRequired', 'Entre ton numéro WhatsApp', 'Enter your WhatsApp number');
  String get whatsappInvalid => t('whatsappInvalid', 'Numéro WhatsApp invalide', 'Invalid WhatsApp number');
  String get login => t('login', 'Se connecter', 'Sign in');
  String get loginPrivacy => t('loginPrivacy', 'Ces deux informations servent uniquement à identifier ton compte Mobcash.', 'These two details are only used to identify your Mobcash account.');
  String get loginFailed => t('loginFailed', 'Connexion impossible. Vérifie ton ID 1xBet et ton WhatsApp, puis réessaie.', 'Could not sign in. Check your 1xBet ID and WhatsApp, then try again.');
  String get invalidPlayerId => t('invalidPlayerId', 'Cet ID 1xBet n\'existe pas.', 'This 1xBet ID does not exist.');
  String get logout => t('logout', 'Se déconnecter', 'Log out');
  String get appVersion => t('appVersion', 'Version', 'Version');

  // --- Vérification WhatsApp ---
  String get codeTitle => t('codeTitle', 'Vérification WhatsApp', 'WhatsApp Verification');
  String get codeSub => t('codeSub', 'Un code à 4 chiffres a été envoyé sur WhatsApp au', 'A 4-digit code has been sent to WhatsApp at');
  String get codeLabel => t('codeLabel', 'Code reçu', 'Code received');
  String get codeRequired => t('codeRequired', 'Entre le code à 4 chiffres', 'Enter the 4-digit code');
  String get verify => t('verify', 'Vérifier', 'Verify');
  String get invalidCode => t('invalidCode', 'Code incorrect. Réessaie.', 'Invalid code. Try again.');
  String get verifyFailed => t('verifyFailed', 'Échec de la vérification.', 'Verification failed.');
  String get back => t('back', 'Retour', 'Back');
  String get codePrivacy => t('codePrivacy', 'Ce code est à usage unique et expire dans 5 minutes.', 'This code is single-use and expires in 5 minutes.');

  // --- Pays ---
  String get countryLabel => t('countryLabel', 'Pays', 'Country');

  // --- Portefeuille promo ---
  String get promoWallet => t('promoWallet', 'Portefeuille promo', 'Promo wallet');
  String get promoWalletSub => t('promoWalletSub', 'Solde promo disponible', 'Available promo balance');
  String get pointsAvailable => t('pointsAvailable', 'points disponibles', 'points available');

  // --- Palier ambassadeur ---
  String get ambassadorTier => t('ambassadorTier', 'Palier d\'ambassadeur', 'Ambassador tier');
  String get tierWord => t('tierWord', 'Palier', 'Tier');
  String get tierMax => t('tierMax', 'Tu es au palier maximum. Bravo !', 'You are at the top tier. Congrats!');
  String get tierProgressSub => t('tierProgressSub', 'Plus que', 'Only');
  String get godchildrenToNext => t('godchildrenToNext', 'filleul(s) pour le palier suivant', 'godchild(ren) to the next tier');
  String get godchildren => t('godchildren', 'filleul(s) actif(s)', 'active godchild(ren)');
  String get seeReferralProgram => t('seeReferralProgram', 'Voir mon programme Parrainer', 'View my Refer program');

  // --- Aide / Partage ---
  String get helpSupport => t('helpSupport', 'Aide et support', 'Help & support');
  String get helpSupportSub => t('helpSupportSub', 'WhatsApp 7j/7 — dépôt, retrait, paris', 'WhatsApp 7 days a week — deposits, withdrawals, bets');
  String get shareApp => t('shareApp', 'Partager l\'application', 'Share the app');
  String get shareAppSub => t('shareAppSub', 'Téléchargement 1xBet, parrainage et code promo', '1xBet download, referral and promo code');
  String get shareAppText => t('shareAppText', 'Découvre Mobcash, l\'application de guichet numérique 1xBet !', 'Discover Mobcash, the 1xBet digital kiosk app!');
  String get shareDownload => t('shareDownload', 'Télécharge l\'appli 1xBet', 'Download the 1xBet app');
  String get shareReferral => t('shareReferral', 'Rejoins-moi avec mon lien de parrainage', 'Join me with my referral link');
  String get sharePromo => t('sharePromo', 'Code promo à l\'inscription', 'Promo code at sign-up');
  String get shareDownloadTitle => t('shareDownloadTitle', 'Lien de téléchargement 1xBet', '1xBet download link');
  String get shareReferralTitle => t('shareReferralTitle', 'Mon lien de parrainage', 'My referral link');
  String get shareReferralText => t('shareReferralText', 'Rejoins-moi sur Mobcash avec mon code de parrainage', 'Join me on Mobcash with my referral code');
  String get shareReferralBonus => t('shareReferralBonus', 'gagne jusqu\'à 300% de bonus à l\'inscription !', 'get up to 300% bonus when signing up!');
  String get sharePromoTitle => t('sharePromoTitle', 'Code promo 1xBet', '1xBet promo code');
  String get sharePromoText => t('sharePromoText', 'Inscris-toi sur 1xBet avec le code promo', 'Sign up on 1xBet with the promo code');
  String get sharePromoBonus => t('sharePromoBonus', 'et profite de jusqu\'à 300% de bonus', 'and enjoy up to 300% bonus');

  // --- Historique ---
  String get history => t('history', 'Historique', 'History');
  String get success => t('success', 'réussi', 'successful');
}
