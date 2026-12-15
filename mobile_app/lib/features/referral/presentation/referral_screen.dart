import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

const _navy = Color(0xFF0E2A3F);
const _green = Color(0xFF0ABF7C);
const _gold = Color(0xFFE8B93C);
const _code = 'LESSOURIES2';
const _link = 'https://mobcash.app/r/LESSOURIES2';
const _pointsAvailable = 2500;
const _pointsTotal = 7600;
const _godchildren = 12;
const _walletFcfa = 12500;

String _fmt(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
    buf.write(s[i]);
  }
  return buf.toString();
}

class _Tier {
  final String name;
  final int minGodchildren;
  final String advantage;
  final IconData icon;
  final Color color;
  const _Tier(this.name, this.minGodchildren, this.advantage, this.icon, this.color);
}

class _Gain {
  final String title;
  final String date;
  final int fcfa;
  final int points;
  const _Gain(this.title, this.date, this.fcfa, this.points);
}

const _tiers = [
  _Tier('Palier 1 - Ambassadeur', 1, '20% sur le 1er dépôt du filleul - 1 pt / 1 000 FCFA déposés', Icons.star_outline, Color(0xFF8A9BA8)),
  _Tier('Palier 2 - Bronze', 5, '25% sur le 1er dépôt - 2 pts / 1 000 FCFA - badge Bronze', Icons.military_tech, Color(0xFFB0793C)),
  _Tier('Palier 3 - Argent', 15, '30% sur le 1er dépôt - 3 pts / 1 000 FCFA - retraits prioritaires', Icons.military_tech, Color(0xFF9AA7B4)),
  _Tier('Palier 4 - Or', 30, '35% sur le 1er dépôt - 4 pts / 1 000 FCFA - cadeaux et bonus exclusifs', Icons.emoji_events, Color(0xFFE8B93C)),
];

const _gains = [
  _Gain('1er dépôt de Kossi A.', '8 déc. - 19:24', 1000, 200),
  _Gain('Dépôts de Awa D.', '6 déc. - 12:03', 250, 50),
  _Gain('1er dépôt de Mensah K.', '3 déc. - 21:47', 750, 150),
  _Gain('Dépôts de Fatou B.', '30 nov. - 09:15', 400, 80),
  _Gain('1er dépôt de Yao S.', '27 nov. - 17:52', 600, 120),
];

class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});
  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  String? _copied;

  Future<void> _copy(String key, String value, String msg) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    setState(() => _copied = key);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _copied == key) setState(() => _copied = null);
    });
  }

  void _shareLink() {
    Share.share('Rejoins-moi sur Mobcash avec mon code de parrainage $_code : $_link - gagne jusqu\'à 300% de bonus à l\'inscription !');
  }

  int get _currentTier {
    var idx = 0;
    for (var i = 0; i < _tiers.length; i++) {
      if (_godchildren >= _tiers[i].minGodchildren) idx = i;
    }
    return idx;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F8),
      appBar: AppBar(title: const Text('Parrainer'), backgroundColor: Colors.transparent, elevation: 0),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _hero(),
          const SizedBox(height: 16),
          _codeCard(),
          const SizedBox(height: 16),
          _statsRow(),
          const SizedBox(height: 16),
          _conditionsCard(),
          const SizedBox(height: 16),
          _tiersCard(),
          const SizedBox(height: 16),
          _walletCard(),
          const SizedBox(height: 16),
          _historyCard(),
          const SizedBox(height: 12),
          const Text('Les gains sont calculés sur les dépôts confirmés de tes filleuls.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0B2233), Color(0xFF1D5C8A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle), child: const Icon(Icons.card_giftcard, color: _gold, size: 26)),
          const SizedBox(width: 12),
          const Expanded(child: Text('Parraine et gagne !', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 12),
        const Text('Invite tes amis une seule fois avec ton code : tu gagnes des points à chaque dépôt qu\'ils font - et jusqu\'à 20% sur leur premier dépôt. Plus ils jouent, plus tu gagnes !', style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.45)),
      ]),
    );
  }

  Widget _codeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('TON CODE DE PARRAINAGE', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: [
          const Expanded(child: Text(_code, style: TextStyle(color: _navy, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 1.5, fontFamily: 'monospace'))),
          OutlinedButton.icon(
            onPressed: () => _copy('code', _code, 'Code de parrainage copié : $_code'),
            icon: Icon(_copied == 'code' ? Icons.check : Icons.copy, size: 16),
            label: Text(_copied == 'code' ? 'Copié !' : 'Copier', style: const TextStyle(fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(foregroundColor: _navy, side: BorderSide(color: Colors.grey.shade300), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: const Color(0xFFF2F5F8), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.link, size: 16, color: Colors.grey),
            const SizedBox(width: 8),
            const Expanded(child: Text(_link, style: TextStyle(color: _navy, fontSize: 13), overflow: TextOverflow.ellipsis)),
            InkWell(onTap: () => _copy('link', _link, 'Lien d\'invitation copié'), child: Icon(_copied == 'link' ? Icons.check : Icons.copy, size: 18, color: _green)),
          ]),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _shareLink,
            icon: const Icon(Icons.ios_share, size: 18),
            label: const Text('Partager mon lien', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            style: FilledButton.styleFrom(backgroundColor: _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ),
      ]),
    );
  }

  Decoration _cardDeco() => BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200));

  Widget _statsRow() {
    return Row(children: [
      _statCard('Points disponibles', _fmt(_pointsAvailable), Icons.stars, _gold),
      const SizedBox(width: 10),
      _statCard('Cumulés', _fmt(_pointsTotal), Icons.trending_up, _green),
      const SizedBox(width: 10),
      _statCard('Filleuls', '$_godchildren', Icons.people, _navy),
    ]);
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: _cardDeco(),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(color: _navy, fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _conditionsCard() {
    final rules = [
      'Gagne 20% sur le 1er dépôt de ton filleul (ex. : il dépose 5 000 FCFA, tu gagnes 1 000 FCFA = 200 points).',
      '1 000 FCFA déposés par ton filleul = 1 point.',
      '10 points = 50 FCFA dans ton portefeuille de parrainage, retirables à tout moment.',
      'Plus tu as de filleuls actifs, plus tu montes de palier et plus tes gains augmentent.',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.rule, color: _navy, size: 20), SizedBox(width: 8), Text('Les conditions', style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 12),
        for (final r in rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.check_circle, color: _green, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(r, style: const TextStyle(color: _navy, fontSize: 13, height: 1.35))),
            ]),
          ),
      ]),
    );
  }

  Widget _tiersCard() {
    final current = _currentTier;
    final next = current < _tiers.length - 1 ? _tiers[current + 1] : null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.military_tech, color: _navy, size: 20), SizedBox(width: 8), Text('Tes paliers d\'ambassadeur', style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 6),
        Text(next == null ? 'Tu es au palier maximum : Or. Bravo !' : 'Tu es ${_tiers[current].name} - plus que ${next.minGodchildren - _godchildren} filleul(s) pour le palier suivant (${next.name}).', style: const TextStyle(color: Colors.grey, fontSize: 12, height: 1.35)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(value: next == null ? 1 : _godchildren / next.minGodchildren, backgroundColor: const Color(0xFFE8EEF3), color: _gold, minHeight: 8),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _tiers.length; i++) ...[
          _tierRow(_tiers[i], i == current, i < current),
          if (i < _tiers.length - 1) const SizedBox(height: 10),
        ],
      ]),
    );
  }

  Widget _tierRow(_Tier t, bool isCurrent, bool done) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFFFFF8E6) : const Color(0xFFF7F9FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isCurrent ? _gold : Colors.grey.shade200),
      ),
      child: Row(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(color: t.color.withOpacity(0.15), shape: BoxShape.circle), child: Icon(t.icon, color: t.color, size: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(t.name, style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 14)),
            if (isCurrent) ...[
              const SizedBox(width: 8),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(999)), child: const Text('TON PALIER', style: TextStyle(color: _navy, fontSize: 9, fontWeight: FontWeight.bold))),
            ],
          ]),
          Text('des ${_fmt(t.minGodchildren)} filleul(s) actif(s)', style: const TextStyle(color: Colors.grey, fontSize: 11)),
          Text(t.advantage, style: const TextStyle(color: _navy, fontSize: 12, height: 1.3)),
        ])),
        if (done || isCurrent) const Icon(Icons.check_circle, color: _green, size: 20),
      ]),
    );
  }

  Widget _walletCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0B2233), Color(0xFF14415F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.account_balance_wallet, color: _gold, size: 20), SizedBox(width: 8), Text('Mon portefeuille', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600))]),
        const SizedBox(height: 10),
        Text('${_fmt(_walletFcfa)} FCFA', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
        Text('Solde gagné grâce au parrainage - soit ${_fmt(_pointsAvailable)} points disponibles', style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => context.push('/withdraw'),
            icon: const Icon(Icons.payments, size: 18, color: _navy),
            label: const Text('Retirer mes gains', style: TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 15)),
            style: FilledButton.styleFrom(backgroundColor: _gold, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(vertical: 13)),
          ),
        ),
      ]),
    );
  }

  Widget _historyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.receipt_long, color: _navy, size: 20),
          const SizedBox(width: 8),
          const Expanded(child: Text('Historique des gains', style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFE6F8F0), borderRadius: BorderRadius.circular(999)), child: Text('Cumulé : ${_fmt(_pointsTotal * 5)} FCFA', style: const TextStyle(color: _green, fontWeight: FontWeight.bold, fontSize: 11))),
        ]),
        const SizedBox(height: 12),
        for (var i = 0; i < _gains.length; i++) ...[
          Row(children: [
            Container(width: 38, height: 38, decoration: const BoxDecoration(color: Color(0xFFE6F8F0), shape: BoxShape.circle), child: const Icon(Icons.trending_up, color: _green, size: 18)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_gains[i].title, style: const TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
              Text(_gains[i].date, style: const TextStyle(color: Colors.grey, fontSize: 11)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('+${_fmt(_gains[i].fcfa)} FCFA', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 13)),
              Text('+${_fmt(_gains[i].points)} pts', style: const TextStyle(color: Colors.grey, fontSize: 11)),
            ]),
          ]),
          if (i < _gains.length - 1) const Divider(height: 20),
        ],
      ]),
    );
  }
}
