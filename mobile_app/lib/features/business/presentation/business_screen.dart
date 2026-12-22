import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/config/app_localizations.dart';
import '../domain/profile_model.dart';
import 'profile_provider.dart';

const _navy = Color(0xFF0E2A3F);
const _green = Color(0xFF0ABF7C);
const _gold = Color(0xFFE8B93C);
const _red = Color(0xFFC8102E);
const _whatsappGreen = Color(0xFF25D366);
const _download1xBetUrl = 'https://reffpa.com/L?tag=d_1712345m_4129c_&site=1712345&ad=4129';
const _promoCode = 'gagne228';
// À garder synchronisé avec `version:` dans pubspec.yaml.
const _appVersion = '1.0.0+1';

String _fmt(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  if (v < 0) buf.write('-');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _normalizeWhatsapp(String raw) => raw.replaceAll(RegExp(r'[\s.\-]'), '');

// --- Pays supportés pour WhatsApp (indicatif pré-rempli) ---
const _countries = [
  CountryInfo('Togo', 'TG', '+228', '🇹🇬'),
  CountryInfo('Bénin', 'BJ', '+229', '🇧🇯'),
  CountryInfo('Ghana', 'GH', '+233', '🇬🇭'),
  CountryInfo('Nigeria', 'NG', '+234', '🇳🇬'),
  CountryInfo('Côte d\'Ivoire', 'CI', '+225', '🇨🇮'),
  CountryInfo('Sénégal', 'SN', '+221', '🇸🇳'),
  CountryInfo('Cameroun', 'CM', '+237', '🇨🇲'),
  CountryInfo('France', 'FR', '+33', '🇫🇷'),
  CountryInfo('Maroc', 'MA', '+212', '🇲🇦'),
  CountryInfo('Algérie', 'DZ', '+213', '🇩🇿'),
  CountryInfo('Tunisie', 'TN', '+216', '🇹🇳'),
];

class CountryInfo {
  final String name;
  final String code;
  final String dialCode;
  final String flag;
  const CountryInfo(this.name, this.code, this.dialCode, this.flag);
}

class BusinessScreen extends ConsumerStatefulWidget {
  const BusinessScreen({super.key});

  @override
  ConsumerState<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends ConsumerState<BusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  CountryInfo _selectedCountry = _countries.first; // Togo par défaut

  @override
  void dispose() {
    _idCtrl.dispose();
    _whatsappCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(AppLocalizations tr) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final fullNumber = _selectedCountry.dialCode + _normalizeWhatsapp(_whatsappCtrl.text);
    final ok = await ref.read(profileProvider.notifier).login(_idCtrl.text.trim(), fullNumber);
    if (!mounted) return;
    if (!ok) {
      final state = ref.read(profileProvider);
      String msg;
      if (state.error == 'invalid_player_id') {
        msg = tr.t('invalidPlayerId', 'Cet ID 1xBet n\'existe pas.', 'This 1xBet ID does not exist.');
      } else {
        msg = tr.t('loginFailed', 'Connexion impossible. Vérifie ton ID 1xBet et ton WhatsApp, puis réessaie.', 'Could not sign in. Check your 1xBet ID and WhatsApp, then try again.');
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _verifyCode(AppLocalizations tr) async {
    if (!(_codeCtrl.text.trim().length == 4)) return;
    final ok = await ref.read(profileProvider.notifier).verifyWhatsAppCode(_codeCtrl.text.trim());
    if (!mounted) return;
    if (!ok) {
      final state = ref.read(profileProvider);
      String msg = state.error == 'invalid_code'
          ? tr.t('invalidCode', 'Code incorrect. Réessaie.', 'Invalid code. Try again.')
          : tr.t('verifyFailed', 'Échec de la vérification.', 'Verification failed.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context)!;
    final en = Localizations.localeOf(context).languageCode == 'en';
    final state = ref.watch(profileProvider);
    final profile = state.profile;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F8),
      appBar: AppBar(
        title: Text(tr.t('myAccount', 'Mon compte', 'My account')),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (profile != null)
            IconButton(
              tooltip: tr.t('logout', 'Se déconnecter', 'Log out'),
              icon: const Icon(Icons.logout, color: _navy),
              onPressed: () => ref.read(profileProvider.notifier).logout(),
            ),
        ],
      ),
      body: state.awaitingWhatsAppCode
          ? _whatsappCodeForm(tr, state.pendingPlayerId!, state.pendingWhatsapp!, state.loading)
          : profile == null
              ? _loginForm(tr, state.loading)
              : _account(profile, tr, en),
    );
  }

  // ============================================================
  //  Formulaire de connexion — design professionnel
  // ============================================================
  Widget _loginForm(AppLocalizations tr, bool loading) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          // --- Logo / Avatar ---
          Center(
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF12344D), Color(0xFF1B5E8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF12344D).withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.lock_outline, color: Colors.white, size: 34),
            ),
          ),
          const SizedBox(height: 20),
          // --- Titre ---
          Text(
            tr.t('loginTitle', 'Connecte-toi à ton compte', 'Sign in to your account'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _navy, letterSpacing: -0.3),
          ),
          const SizedBox(height: 8),
          Text(
            tr.t('loginSub', 'Seuls ton ID 1xBet et ton numéro WhatsApp sont nécessaires pour accéder à ton profil.', 'Only your 1xBet ID and your WhatsApp number are needed to access your profile.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.grey, height: 1.4),
          ),
          const SizedBox(height: 28),

          // --- Carte blanche contenant le formulaire ---
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- Label ID 1xBet ---
                Text(
                  tr.t('playerIdLabel', 'ID 1xBet', '1xBet ID'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy),
                ),
                const SizedBox(height: 8),
                // --- Champ ID 1xBet ---
                TextFormField(
                  controller: _idCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'XXXXXXXXXXXXX',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    prefixIcon: Icon(Icons.person_outline, color: Colors.grey.shade500),
                    filled: true,
                    fillColor: const Color(0xFFF6F8FA),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _green, width: 1.6),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.red.shade300),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Colors.red, width: 1.6),
                    ),
                  ),
                  style: const TextStyle(fontSize: 15),
                  validator: (v) {
                    final value = (v ?? '').trim();
                    if (value.isEmpty) return tr.t('playerIdRequired', 'Entre ton ID 1xBet', 'Enter your 1xBet ID');
                    if (!RegExp(r'^\d+$').hasMatch(value)) {
                      return tr.t('playerIdInvalid', 'ID invalide (chiffres uniquement)', 'Invalid ID (digits only)');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // --- Label Numéro WhatsApp ---
                Row(
                  children: [
                    Icon(Icons.chat_bubble_outline, size: 15, color: _whatsappGreen),
                    const SizedBox(width: 5),
                    Text(
                      tr.t('whatsappLabel', 'Numéro WhatsApp', 'WhatsApp number'),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // --- Ligne : Sélecteur de pays + Champ numéro ---
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sélecteur d'indicatif pays
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F8FA),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: PopupMenuButton<CountryInfo>(
                        initialValue: _selectedCountry,
                        onSelected: (c) => setState(() => _selectedCountry = c),
                        position: PopupMenuPosition.under,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        color: Colors.white,
                        itemBuilder: (_) => _countries
                            .map((c) => PopupMenuItem(
                                  value: c,
                                  height: 48,
                                  child: Row(
                                    children: [
                                      Text(c.flag, style: const TextStyle(fontSize: 20)),
                                      const SizedBox(width: 10),
                                      Expanded(child: Text(c.name, style: const TextStyle(fontSize: 14))),
                                      const SizedBox(width: 8),
                                      Text(c.dialCode, style: TextStyle(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ))
                            .toList(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_selectedCountry.flag, style: const TextStyle(fontSize: 20)),
                              const SizedBox(width: 6),
                              Text(
                                _selectedCountry.dialCode,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _navy),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Colors.grey.shade600),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Champ numéro WhatsApp (local)
                    Expanded(
                      child: TextFormField(
                        controller: _whatsappCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(tr),
                        decoration: InputDecoration(
                          hintText: '99 87 78 45',
                          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                          filled: true,
                          fillColor: const Color(0xFFF6F8FA),
                          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: _whatsappGreen, width: 1.6),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: Colors.red.shade300),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Colors.red, width: 1.6),
                          ),
                        ),
                        style: const TextStyle(fontSize: 15, letterSpacing: 0.5),
                        validator: (v) {
                          final value = _normalizeWhatsapp(v ?? '');
                          if (value.isEmpty) return tr.t('whatsappRequired', 'Entre ton numéro WhatsApp', 'Enter your WhatsApp number');
                          if (!RegExp(r'^\d{8,10}$').hasMatch(value)) {
                            return tr.t('whatsappLocalInvalid', '8 à 10 chiffres, sans indicatif', '8 to 10 digits, without country code');
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                // --- Bouton Se connecter ---
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : () => _submit(tr),
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      disabledBackgroundColor: _green.withValues(alpha: 0.6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      elevation: 0,
                    ),
                    child: loading
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.login_rounded, size: 19),
                              const SizedBox(width: 8),
                              Text(tr.t('login', 'Se connecter', 'Sign in'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // --- Note de confidentialité ---
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shield_outlined, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr.t('loginPrivacy', 'Ces deux informations servent uniquement à identifier ton compte Mobcash.', 'These two details are only used to identify your Mobcash account.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '${tr.t('appVersion', 'Version', 'Version')} $_appVersion',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // ============================================================
  //  Formulaire du code de vérification WhatsApp
  // ============================================================
  Widget _whatsappCodeForm(AppLocalizations tr, String playerId, String whatsapp, bool loading) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: Color(0xFF12344D), shape: BoxShape.circle),
              child: const Icon(Icons.sms_outlined, color: Colors.white, size: 34),
            ),
          ),
          const SizedBox(height: 16),
          Text(tr.t('codeTitle', 'Vérification WhatsApp', 'WhatsApp verification'), textAlign: TextAlign.center, style: const TextStyle(color: _navy, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('$playerId · $whatsapp', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          TextFormField(controller: _codeCtrl, maxLength: 4, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr.t('verificationCode', 'Code à 4 chiffres', '4-digit code')), onFieldSubmitted: (_) => _verifyCode(tr)),
          FilledButton(onPressed: loading ? null : () => _verifyCode(tr), child: Text(tr.t('verify', 'Vérifier', 'Verify'))),
          TextButton(onPressed: loading ? null : () { _codeCtrl.clear(); ref.read(profileProvider.notifier).cancelWhatsAppVerification(); }, child: Text(tr.t('changeNumber', 'Modifier le numéro', 'Change number'))),
        ],
      ),
    );
  }

  Widget _account(UserProfile profile, AppLocalizations tr, bool en) {
    final tier = profile.currentTier;
    final next = profile.nextTier;
    final initial = profile.playerId.isNotEmpty ? profile.playerId.substring(0, 1).toUpperCase() : '?';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _profileCard(profile, initial, tr),
        const SizedBox(height: 14),
        _promoWalletCard(profile, tr),
        const SizedBox(height: 14),
        _ambassadorCard(profile, tier, next, tr, en),
        const SizedBox(height: 14),
        _actionsRow(tr),
        const SizedBox(height: 14),
        _moreCard(profile, tr),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => ref.read(profileProvider.notifier).logout(),
          icon: const Icon(Icons.logout, color: _red, size: 18),
          label: Text(tr.t('logout', 'Se déconnecter', 'Log out'), style: const TextStyle(color: _red, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 4),
        Text(
          '${tr.t('appVersion', 'Version', 'Version')} $_appVersion',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _profileCard(UserProfile profile, String initial, AppLocalizations tr) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
      child: Row(children: [
        CircleAvatar(radius: 28, backgroundColor: _navy, child: Text(initial, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(profile.playerId, style: const TextStyle(color: _navy, fontSize: 18, fontWeight: FontWeight.bold)),
          Text(tr.t('playerIdLabel', 'ID 1xBet', '1xBet ID'), style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.chat_bubble_outline, color: _green, size: 15),
            const SizedBox(width: 5),
            Text(profile.whatsappNumber, style: const TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ])),
      ]),
    );
  }

  Widget _promoWalletCard(UserProfile profile, AppLocalizations tr) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0B2233), Color(0xFF14415F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.account_balance_wallet, color: _gold, size: 20),
          const SizedBox(width: 8),
          Text(tr.t('promoWallet', 'Portefeuille promo', 'Promo wallet'), style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 10),
        Text('${_fmt(profile.promoWalletBalanceFcfa)} FCFA', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(
          '${tr.t('promoWalletSub', 'Solde promo disponible', 'Available promo balance')} — ${_fmt(profile.pointsAvailable)} ${tr.t('pointsAvailable', 'points disponibles', 'points available')}',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ]),
    );
  }

  Widget _ambassadorCard(UserProfile profile, AmbassadorTier tier, AmbassadorTier? next, AppLocalizations tr, bool en) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.military_tech, color: _navy, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(tr.t('ambassadorTier', 'Palier d’ambassadeur', 'Ambassador tier'), style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold))),
          Container(width: 42, height: 42, decoration: const BoxDecoration(color: Color(0xFFFFF8E6), shape: BoxShape.circle), child: const Icon(Icons.emoji_events, color: _gold, size: 22)),
        ]),
        const SizedBox(height: 8),
        Text('${tr.t('tierWord', 'Palier', 'Tier')} ${tier.level} - ${tier.name(en)}', style: const TextStyle(color: _navy, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(
          next == null
              ? tr.t('tierMax', 'Tu es au palier maximum. Bravo !', 'You are at the top tier. Congrats!')
              : '${tr.t('tierProgressSub', 'Plus que', 'Only')} ${profile.godchildrenToNext} ${tr.t('godchildrenToNext', 'filleul(s) pour le palier suivant', 'godchild(ren) to the next tier')} (${next.name(en)}).',
          style: const TextStyle(color: Colors.grey, fontSize: 12, height: 1.35),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: next == null ? 1 : (profile.godchildrenCount / next.minGodchildren).clamp(0, 1).toDouble(),
            backgroundColor: const Color(0xFFE8EEF3),
            color: _gold,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.people, color: _navy, size: 16),
          const SizedBox(width: 5),
          Text('${profile.godchildrenCount} ${tr.t('godchildren', 'filleul(s) actif(s)', 'active godchild(ren)')}',
              style: const TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => context.push('/referral'),
            icon: const Icon(Icons.card_giftcard, size: 18),
            label: Text(tr.t('seeReferralProgram', 'Voir mon programme Parrainer', 'View my Refer program'), style: const TextStyle(fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _navy,
              side: const BorderSide(color: _navy),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              padding: const EdgeInsets.symmetric(vertical: 11),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _moreCard(UserProfile profile, AppLocalizations tr) {
    final referralCode = profile.playerId.toUpperCase();
    final referralLink = 'https://mobcash.app/r/$referralCode';
    final downloadLabel = tr.t('shareDownload', 'Télécharge l’appli 1xBet', 'Download the 1xBet app');
    final referralLabel = tr.t('shareReferral', 'Rejoins-moi avec mon lien de parrainage', 'Join me with my referral link');
    final promoLabel = tr.t('sharePromo', 'Code promo à l’inscription', 'Promo code at sign-up');

    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
      child: Column(children: [
        _moreTile(
          Icons.support_agent,
          const Color(0xFFBFF0D2),
          const Color(0xFF0E7A4F),
          tr.t('helpSupport', 'Aide et support', 'Help & support'),
          tr.t('helpSupportSub', 'WhatsApp 7j/7 — dépôt, retrait, paris', 'WhatsApp 7 days a week — deposits, withdrawals, bets'),
          () => context.go('/contact'),
        ),
        Divider(height: 1, indent: 68, color: Colors.grey.shade200),
        _moreTile(
          Icons.share,
          const Color(0xFFDDD6FF),
          const Color(0xFF5B4BC4),
          tr.t('shareApp', 'Partager l’application', 'Share the app'),
          tr.t('shareAppSub', 'Téléchargement 1xBet, parrainage et code promo', '1xBet download, referral and promo code'),
          () => Share.share(
            '${tr.t('shareAppText', 'Découvre Mobcash, l’application de guichet numérique 1xBet !', 'Discover Mobcash, the 1xBet digital kiosk app!')}\n'
            '• $downloadLabel : $_download1xBetUrl\n'
            '• $referralLabel : $referralLink\n'
            '• $promoLabel : $_promoCode',
          ),
        ),
        Divider(height: 1, indent: 68, color: Colors.grey.shade200),
        _moreTile(
          Icons.download,
          const Color(0xFFFCE8A6),
          _navy,
          tr.t('shareDownloadTitle', 'Lien de téléchargement 1xBet', '1xBet download link'),
          _download1xBetUrl,
          () => Share.share('$downloadLabel : $_download1xBetUrl'),
        ),
        Divider(height: 1, indent: 68, color: Colors.grey.shade200),
        _moreTile(
          Icons.card_giftcard,
          const Color(0xFFDDD6FF),
          const Color(0xFF5B4BC4),
          tr.t('shareReferralTitle', 'Mon lien de parrainage', 'My referral link'),
          referralLink,
          () => Share.share(
            '${tr.t('shareReferralText', 'Rejoins-moi sur Mobcash avec mon code de parrainage', 'Join me on Mobcash with my referral code')} $referralCode : $referralLink — ${tr.t('shareReferralBonus', 'gagne jusqu’à 300% de bonus à l’inscription !', 'get up to 300% bonus when signing up!')}',
          ),
        ),
        Divider(height: 1, indent: 68, color: Colors.grey.shade200),
        _moreTile(
          Icons.confirmation_number_outlined,
          const Color(0xFFBFF0D2),
          const Color(0xFF0E7A4F),
          tr.t('sharePromoTitle', 'Code promo 1xBet', '1xBet promo code'),
          _promoCode,
          () => Share.share(
            '${tr.t('sharePromoText', 'Inscris-toi sur 1xBet avec le code promo', 'Sign up on 1xBet with the promo code')} $_promoCode ${tr.t('sharePromoBonus', 'et profite de jusqu’à 300% de bonus', 'and enjoy up to 300% bonus')} : $_download1xBetUrl',
          ),
        ),
      ]),
    );
  }

  Widget _moreTile(IconData icon, Color bg, Color fg, String title, String subtitle, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, color: fg, size: 21)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: _navy, fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12), overflow: TextOverflow.ellipsis),
          ])),
          const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
        ]),
      ),
    );
  }

  Widget _actionsRow(AppLocalizations tr) {
    Widget action(IconData icon, String label, String route, Color fg) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push(route),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.grey.shade200)),
            child: Column(children: [
              Icon(icon, color: fg, size: 24),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12)),
            ]),
          ),
        ),
      );
    }

    return Row(children: [
      action(Icons.download, tr.homeDeposit, '/deposit', const Color(0xFF0E7A4F)),
      const SizedBox(width: 10),
      action(Icons.upload, tr.homeWithdraw, '/withdraw', _red),
      const SizedBox(width: 10),
      action(Icons.history, tr.t('history', 'Historique', 'History'), '/history', _navy),
    ]);
  }
}
