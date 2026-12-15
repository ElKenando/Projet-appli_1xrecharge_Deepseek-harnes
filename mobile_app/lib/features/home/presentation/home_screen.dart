import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/app_localizations.dart';
import '../../notifications/presentation/notifications_provider.dart';
import '../../business/presentation/profile_provider.dart';
import 'widgets/carousel_banner.dart';
import 'widgets/language_selector.dart';

const _navy = Color(0xFF0E2A3F);
const _red = Color(0xFFC8102E);
const _green = Color(0xFF0ABF7C);
const _gold = Color(0xFFE8B93C);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F8),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _header(context, tr, ref),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(children: [
                      Expanded(child: _bigAction(context, color: _navy, iconBg: const Color(0xFF12B76A), icon: Icons.download, title: tr.homeDeposit, subtitle: tr.t('depositSub', 'Recharger un compte', 'Top up an account'), onTap: () => context.push('/deposit'))),
                      const SizedBox(width: 12),
                      Expanded(child: _bigAction(context, color: _red, iconBg: Colors.white.withOpacity(0.25), icon: Icons.upload, title: tr.homeWithdraw, subtitle: tr.t('withdrawSub', 'Encaisser tes gains', 'Withdraw your winnings'), onTap: () => context.push('/withdraw'))),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      _shortcut(context, Icons.sports_soccer, const Color(0xFFFCE8A6), _navy, tr.t('games', 'Jeux & concours', 'Games & contests'), () => context.push('/games')),
                      _shortcut(context, Icons.confirmation_number_outlined, const Color(0xFFBFF0D2), const Color(0xFF0E7A4F), tr.t('coupons', 'Coupons', 'Coupons'), () => context.push('/coupons')),
                      _shortcut(context, Icons.card_giftcard, const Color(0xFFDDD6FF), const Color(0xFF5B4BC4), tr.t('refer', 'Parrainer', 'Refer'), () => context.push('/referral')),
                    ]),
                  ),
                  _promoCard(context, tr),
                  const Padding(padding: EdgeInsets.only(bottom: 8), child: CarouselBanner()),
                  Column(children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(tr.t('lastOp', 'Dernière opération', 'Last operation'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _navy)),
                        TextButton(onPressed: () => context.push('/history'), child: Text(tr.t('seeAll', 'Voir tout', 'See all'), style: const TextStyle(color: _green, fontWeight: FontWeight.w600))),
                      ]),
                    ),
                    _operationsCard(tr),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations tr, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider);
    final profile = ref.watch(profileProvider).profile;
    final displayName = profile?.playerId ?? tr.t('guest', 'Invité', 'Guest');
    final initial = profile != null && profile.playerId.isNotEmpty ? profile.playerId.substring(0, 1).toUpperCase() : '?';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      child: Row(children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push('/business'),
          child: CircleAvatar(radius: 26, backgroundColor: _navy, child: Text(initial, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold))),
        ),
        const SizedBox(width: 12),
        Expanded(child: InkWell(
          onTap: () => context.push('/business'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr.t('hello', 'Bonjour,', 'Hello,'), style: const TextStyle(color: Colors.grey, fontSize: 14)),
            Text(displayName, style: const TextStyle(color: _navy, fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
          ]),
        )),
        const LanguageSelector(),
        Stack(clipBehavior: Clip.none, children: [
          Material(
            color: Colors.white,
            shape: CircleBorder(side: BorderSide(color: Colors.grey.shade300)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.push('/notifications'),
              child: SizedBox(width: 46, height: 46, child: Icon(unread > 0 ? Icons.notifications_active : Icons.notifications_none, color: _navy)),
            ),
          ),
          if (unread > 0)
            Positioned(top: -4, right: -4, child: Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1), decoration: BoxDecoration(color: Colors.green.shade600, borderRadius: BorderRadius.circular(10)), child: Text(unread > 99 ? '99+' : '$unread', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)))),
        ]),
      ]),
    );
  }

  Widget _bigAction(BuildContext context, {required Color color, required Color iconBg, required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: Colors.white, size: 24)),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 10),
          Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13)),
        ]),
      ),
    );
  }

  Widget _shortcut(BuildContext context, IconData icon, Color bg, Color fg, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: fg, size: 21)),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(color: _navy, fontWeight: FontWeight.w600, fontSize: 11)),
      ]),
    );
  }

  Widget _promoCard(BuildContext context, AppLocalizations tr) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF12344D), Color(0xFF0A1F33)]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _gold, width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(tr.t('promoCodeLabel', 'Code promo 1xBet :', '1xBet promo code:'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))),
          const SizedBox(width: 12),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              await Clipboard.setData(const ClipboardData(text: 'gagne228'));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('promoCopied', 'Code promo gagne228 copié : utilise-le lors de ton inscription', 'Promo code gagne228 copied: use it when registering'))));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), border: Border.all(color: _gold), borderRadius: BorderRadius.circular(12)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.confirmation_number_outlined, color: _gold, size: 16),
                SizedBox(width: 8),
                Text('gagne228', style: TextStyle(color: _gold, fontSize: 15, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                SizedBox(width: 8),
                Icon(Icons.content_copy, color: _gold, size: 14),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text(tr.t('promoText', 'Télécharge l’application 1xBet, inscris-toi avec le code promo gagne228 et bénéficie de plusieurs avantages :', 'Download the 1xBet app, sign up with promo code gagne228 and enjoy several benefits:'), style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13, height: 1.25)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          _promoChip(Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.star, color: _gold, size: 13), const SizedBox(width: 4), Text(tr.t('bonus300', '300% de Bonus', '300% Bonus'), style: const TextStyle(color: _gold, fontWeight: FontWeight.w600, fontSize: 11))])),
          _promoChip(Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.tv, color: _gold, size: 13), const SizedBox(width: 4), Text(tr.t('smartTv', 'Smart TV', 'Smart TV'), style: const TextStyle(color: _gold, fontWeight: FontWeight.w600, fontSize: 11))])),
          _promoChip(Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.ac_unit, color: _gold, size: 13), const SizedBox(width: 4), Text(tr.t('freezer', 'Congélateur', 'Freezer'), style: const TextStyle(color: _gold, fontWeight: FontWeight.w600, fontSize: 11))])),
          _promoChip(Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.two_wheeler, color: _gold, size: 13), const SizedBox(width: 4), Text(tr.t('motorbike', 'Moto en jeu !', 'Motorbike to win!'), style: const TextStyle(color: _gold, fontWeight: FontWeight.w600, fontSize: 11))])),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: 'gagne228'));
              await launchUrl(Uri.parse('https://reffpa.com/L?tag=d_1712345m_4129c_&site=1712345&ad=4129'), mode: LaunchMode.externalApplication);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('promoCopied', 'Code promo gagne228 copié : utilise-le lors de ton inscription', 'Promo code gagne228 copied: use it when registering'))));
            },
            style: FilledButton.styleFrom(backgroundColor: _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [Text(tr.t('downloadApp', 'Télécharge l’appli 1xBet', 'Download the 1xBet app'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), const SizedBox(width: 8), const Icon(Icons.download, size: 18)]),
          ),
        ]),
      ]),
    );
  }

  Widget _promoChip(Widget child) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(999)), child: child);
  }

  Widget _operationsCard(AppLocalizations tr) {
    final ok = tr.t('success', 'réussi', 'successful');
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.grey.shade200)),
      child: Column(children: [
        _opRow(Colors.green.shade100, Colors.green.shade700, Icons.download, 'Dépôt 1xbet', '1 déc. · 16:59 · $ok', '+300 FCFA', Colors.green.shade700),
        Divider(height: 1, indent: 60, color: Colors.grey.shade200),
        _opRow(Colors.pink.shade100, _red, Icons.upload, 'Retrait 1xbet', '30 nov. · 14:20 · $ok', '-1 500 FCFA', _red),
        Divider(height: 1, indent: 60, color: Colors.grey.shade200),
        _opRow(Colors.green.shade100, Colors.green.shade700, Icons.download, 'Dépôt 1xbet', '28 nov. · 10:15 · $ok', '+1 000 FCFA', Colors.green.shade700),
      ]),
    );
  }

  Widget _opRow(Color bg, Color fg, IconData icon, String title, String subtitle, String amount, Color amountColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(children: [
        Container(width: 34, height: 34, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: fg, size: 17)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: _navy, fontSize: 14)),
          Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ])),
        Text(amount, style: TextStyle(color: amountColor, fontWeight: FontWeight.bold, fontSize: 14)),
      ]),
    );
  }
}
