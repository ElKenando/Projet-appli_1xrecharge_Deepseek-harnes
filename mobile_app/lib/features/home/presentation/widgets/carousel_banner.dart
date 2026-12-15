import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/app_localizations.dart';

const _whatsappAdUrl = 'https://wa.me/22899787845?text=Bonjour%2C%20je%20veux%20diffuser%20ma%20publicit%C3%A9%20sur%20Mobcash.';
const _downloadUrl = 'https://reffpa.com/L?tag=d_1712345m_4129c_&site=1712345&ad=4129';
const _promoCode = 'gagne228';

const _weekdays = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const _months = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];

String _todayLabel() {
  final n = DateTime.now();
  final wd = _weekdays[n.weekday - 1];
  return '${wd[0].toUpperCase()}${wd.substring(1)} ${n.day} ${_months[n.month - 1]}';
}

String _kickoffLabel() {
  final n = DateTime.now();
  final ko = DateTime(n.year, n.month, n.day, 20, 45);
  return ko.isAfter(n) ? "Aujourd'hui · 20:45" : 'Demain · 20:45';
}

class CarouselBanner extends StatefulWidget {
  const CarouselBanner({super.key});
  @override
  State<CarouselBanner> createState() => _CarouselBannerState();
}

class _CarouselBannerState extends State<CarouselBanner> {
  final _ctrl = PageController();
  int _page = 0;
  List<_Banner>? _banners;

  @override
  void initState() {
    super.initState();
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 5));
      if (!_ctrl.hasClients) return false;
      if (_banners == null) return true;
      _page = (_page + 1) % _banners!.length;
      _ctrl.animateToPage(_page, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
      return true;
    });
  }

  Future<void> _launch(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossible d\'ouvrir le lien. Vérifie ta connexion internet.')));
    }
  }

  Future<void> _downloadApp() async {
    await Clipboard.setData(const ClipboardData(text: _promoCode));
    await _launch(_downloadUrl);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code promo $_promoCode copié : utilise-le lors de ton inscription')));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _banners ??= _buildBanners();
  }

  List<_Banner> _buildBanners() {
    final tr = AppLocalizations.of(context)!;
    return [
      _Banner(
        tr.t('adSpace', 'Espace publicité', 'Advertising space'),
        tr.t('adSpaceSub', 'Ton annonce ici — contacte-nous sur WhatsApp', 'Your ad here — contact us on WhatsApp'),
        const Color(0xFFD97706),
        tr.t('contactUs', 'Contactez-nous', 'Contact us'),
        () => _launch(_whatsappAdUrl),
        icon: FontAwesomeIcons.whatsapp,
      ),
      _Banner(
        tr.t('dailyProno', 'Pronostic du jour', 'Bet of the day'),
        '${_todayLabel()} · Arsenal vs Chelsea (${_kickoffLabel()})',
        Colors.blue,
        tr.t('carouselJoin', 'Participer', 'Join'),
        () => context.push('/games'),
      ),
      _Banner(
        '1xBet',
        tr.t('oneXbetSub', 'Télécharge l’appli 1xBet : 300% de bonus, moto en jeu et plus !', 'Download the 1xBet app: 300% bonus, motorbike to win and more!'),
        const Color(0xFFC8102E),
        tr.t('carouselDownloadApp', 'Télécharger l’appli', 'Download the app'),
        _downloadApp,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_banners == null) return const SizedBox(height: 124);
    final banners = _banners!;
    return Column(
      children: [
        SizedBox(height: 124, child: PageView.builder(
          controller: _ctrl,
          itemCount: banners.length,
          itemBuilder: (_, i) => Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [banners[i].color, banners[i].color.withValues(alpha: 0.7)]),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(banners[i].title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(banners[i].subtitle, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: banners[i].onTap,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (banners[i].icon != null) ...[
                                FaIcon(banners[i].icon!, color: Colors.black87, size: 14),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                banners[i].actionLabel,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(banners.length, (i) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: 8, height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: i == _page ? Colors.teal : Colors.grey[300]),
          )),
        ),
      ]);
  }
}

class _Banner {
  final String title, subtitle;
  final Color color;
  final String actionLabel;
  final VoidCallback onTap;
  final FaIconData? icon;
  const _Banner(this.title, this.subtitle, this.color, this.actionLabel, this.onTap, {this.icon});
}
