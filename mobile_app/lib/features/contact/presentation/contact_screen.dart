import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/app_localizations.dart';

const _navy = Color(0xFF0E2A3F);
const _whatsappGreen = Color(0xFF25D366);
const _directNumber = '+22899787845';
const _directUrl = 'https://wa.me/22899787845?text=Bonjour%2C%20j%27ai%20besoin%20d%27aide.';
const _groupUrl = 'https://chat.whatsapp.com/I1B6fVKMTkvEKuFXIJ32lk?s=cl&p=a&iam=2';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  Future<void> _launch(BuildContext context, String url, AppLocalizations tr) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr.t('waError', 'Impossible d\'ouvrir WhatsApp. Vérifiez que l\'application est installée.', 'Unable to open WhatsApp. Please check that the app is installed.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F8),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 8),
            Text(tr.t('contactUs', 'Contactez-nous', 'Contact us'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _navy)),
            const SizedBox(height: 6),
            Text(tr.t('contactSub', 'Choisissez une option pour échanger avec nous sur WhatsApp.', 'Choose an option to chat with us on WhatsApp.'), style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 24),
            _optionCard(
              context: context,
              color: _whatsappGreen,
              icon: const FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white, size: 26),
              title: tr.t('whatsappDirect', 'Discuter sur WhatsApp', 'Chat on WhatsApp'),
              subtitle: _directNumber,
              onTap: () => _launch(context, _directUrl, tr),
            ),
            const SizedBox(height: 16),
            _optionCard(
              context: context,
              color: _navy,
              icon: const Icon(Icons.groups, color: Colors.white, size: 28),
              title: tr.t('whatsappGroup', 'Rejoindre le groupe WhatsApp', 'Join the WhatsApp group'),
              subtitle: tr.t('whatsappGroupSub', 'Communauté des joueurs et agents', 'Players and agents community'),
              onTap: () => _launch(context, _groupUrl, tr),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.grey.shade200)),
              child: Row(children: [
                const Icon(Icons.schedule, color: _whatsappGreen, size: 28),
                const SizedBox(width: 12),
                Expanded(child: Text(tr.t('contactInfo', 'Réponse rapide, 7j/7 — assistance dépôt, retrait et paris.', 'Fast reply, 7 days a week — deposit, withdrawal and betting support.'), style: const TextStyle(color: _navy, fontSize: 13, height: 1.3))),
              ]),
            ),
            const Spacer(),
            Center(child: Text(tr.t('contactNote', 'En cliquant, WhatsApp s\'ouvrira dans l\'application.', 'Tapping will open WhatsApp in the app.'), style: const TextStyle(color: Colors.grey, fontSize: 12))),
          ]),
        ),
      ),
    );
  }

  Widget _optionCard({required BuildContext context, required Color color, required Widget icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), shape: BoxShape.circle), child: Center(child: icon)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13)),
          ])),
          const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
        ]),
      ),
    );
  }
}
