import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../data/combo_verification_service.dart';

const _navy = Color(0xFF0E2A3F);
const _green = Color(0xFF0ABF7C);
const _gold = Color(0xFFE8B93C);

const _pronoHome = 'Arsenal';
const _pronoAway = 'Chelsea';
const String? _pronoHomeLogo = null;
const String? _pronoAwayLogo = null;
const _pronoPrize = '10 000 FCFA + 1 moto';
const _comboPrize = '25 000 FCFA par gagnant';
const _participantsStart = 128;

class _Participant {
  final String playerId;
  final String code;
  final int matches;
  final double odds;
  final String status; // 'attente' | 'gagnant' | 'perdu'
  const _Participant(this.playerId, this.code, this.matches, this.odds, this.status);
}

const _demoParticipants = [
  _Participant('22899787845', 'VB7K2Q9X', 4, 3.45, 'gagnant'),
  _Participant('1029384756', 'GA1N228', 5, 5.20, 'gagnant'),
  _Participant('7770011223', 'MOTO300', 3, 2.10, 'perdu'),
  _Participant('5551022033', 'JACKP90', 6, 8.75, 'attente'),
  _Participant('9900117762', 'SOIR777', 3, 2.30, 'perdu'),
  _Participant('3344556677', 'COMBO12', 4, 4.10, 'attente'),
];

const _incomingPool = [
  _Participant('6060607070', 'NEWCODE1', 3, 2.45, 'attente'),
  _Participant('1122334455', 'PARIS99', 4, 3.80, 'attente'),
  _Participant('9988776655', 'WINNER7', 5, 6.10, 'attente'),
  _Participant('1234567890', 'SLIP228', 3, 2.05, 'attente'),
  _Participant('7778889990', 'GOAL215', 4, 2.90, 'attente'),
  _Participant('4455667788', 'TOP228X', 6, 9.30, 'attente'),
];

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});
  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int _tab = 0;
  int _scoreA = 1;
  int _scoreB = 0;
  bool _pronoDone = false;
  int _participants = _participantsStart;
  List<_Participant> _liveParticipants = List.of(_demoParticipants);
  int _incomingIdx = 0;
  String? _highlightId;
  Timer? _feedTimer;
  bool _comboDone = false;
  final _idCtrl = TextEditingController();
  final _couponCodeCtrl = TextEditingController();
  final _matchesCtrl = TextEditingController();
  final _oddsCtrl = TextEditingController();
  String? _submittedCouponCode;
  int _submittedMatches = 0;
  double _submittedOdds = 0;
  bool _validating = false;
  String? _submittedId;
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _feedTimer = Timer.periodic(const Duration(seconds: 10), (_) => _onFeedTick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _feedTimer?.cancel();
    _idCtrl.dispose();
    _couponCodeCtrl.dispose();
    _matchesCtrl.dispose();
    _oddsCtrl.dispose();
    super.dispose();
  }

  static const _demoDepositedIds = {'1029384756', '7770011223', '2289900112'};

  String _maskId(String id) {
    if (id.length <= 5) return '${id.isNotEmpty ? id[0] : ''}•••${id.isNotEmpty ? id[id.length - 1] : ''}';
    return '${id.substring(0, 3)}•••${id.substring(id.length - 3)}';
  }

  /// Flux en direct (simulation en attendant le backend) : un nouveau
  /// participant rejoint la liste toutes les 10 s, et le compteur de
  /// pronostics augmente lui aussi au fur et a mesure.
  void _onFeedTick() {
    if (!mounted) return;
    setState(() {
      _participants += 1 + (_incomingIdx % 2);
      if (_incomingIdx < _incomingPool.length) {
        final entry = _incomingPool[_incomingIdx];
        _liveParticipants = [entry, ..._liveParticipants];
        _highlightId = entry.playerId;
        _incomingIdx++;
      } else {
        _highlightId = null;
      }
    });
  }

  String get _enteredId => _idCtrl.text.trim();

  /// Controle du depot du jour declenche uniquement au moment de valider :
  /// si aucun depot n'a ete fait aujourd'hui sur l'ID, on propose de recharger le compte.
  Future<bool> _depositOkAtValidation() async {
    final id = _enteredId;
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entre ton ID joueur pour participer')));
      return false;
    }
    setState(() => _validating = true);
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return false;
    final ok = _demoDepositedIds.contains(id);
    setState(() => _validating = false);
    if (!ok) await _showReloadDialog(id);
    return ok;
  }

  Future<void> _showReloadDialog(String id) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [Icon(Icons.warning_amber, color: Color(0xFFD97706)), SizedBox(width: 8), Text('Dépôt requis')]),
        content: Text('Aucun dépôt effectué aujourd\'hui sur l\'ID ${_maskId(id)}. Pour participer, recharge ton compte avec un dépôt minimum de 500 FCFA sur cet ID, puis réessaie.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Plus tard')),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push('/deposit');
            },
            style: FilledButton.styleFrom(backgroundColor: _gold, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
            child: const Text('Recharger 500 FCFA', style: TextStyle(color: _navy, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  DateTime get _kickoff {
    var k = DateTime(_now.year, _now.month, _now.day, 20, 45);
    if (!k.isAfter(_now)) k = k.add(const Duration(days: 1));
    return k;
  }

  DateTime get _closure => _kickoff.subtract(const Duration(minutes: 30));
  bool get _closed => !_closure.isAfter(_now);

  String get _remainingLabel {
    final d = _closure.difference(_now);
    if (d.isNegative) return 'Clôture atteinte';
    if (d.inDays >= 1) return 'Clôture dans ${d.inDays} j ${d.inHours % 24} h';
    return 'Clôture dans ${d.inHours} h ${d.inMinutes % 60} min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F8),
      appBar: AppBar(title: const Text('Jeux & concours'), backgroundColor: Colors.transparent, elevation: 0),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.grey.shade200)),
            child: Row(children: [_segTab('Pronostic du match', 0), _segTab('Combinés gagnants', 1)]),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: _tab == 0 ? _pronoTab() : _comboTab(),
          ),
        ),
      ]),
    );
  }

  Widget _segTab(String label, int index) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: selected ? _navy : Colors.transparent, borderRadius: BorderRadius.circular(999)),
          child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: selected ? Colors.white : _navy, fontWeight: FontWeight.bold, fontSize: 13)),
        ),
      ),
    );
  }

  Decoration _cardDeco() => BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200));

  List<Widget> _pronoTab() {
    return [
      _matchHero(),
      const SizedBox(height: 16),
      _pronoCard(),
      const SizedBox(height: 16),
      _lastDrawCard(),
    ];
  }

  static const _teamColors = [Color(0xFF1D5C8A), Color(0xFFC8102E), Color(0xFF065F46), Color(0xFF6D28D9), Color(0xFFD97706), Color(0xFF0F766E), Color(0xFFBE185D), Color(0xFF0E2A3F)];

  /// Logo d'equipe automatique genere depuis le nom de l'equipe fournie :
  /// image reseau si logoUrl est fourni, sinon monogramme dont la couleur
  /// est derivee du nom (toujours la meme pour une meme equipe).
  Widget _teamLogo(String name, double size, {String? logoUrl}) {
    if (logoUrl != null && logoUrl.isNotEmpty) {
      return ClipOval(child: Image.network(logoUrl, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _teamMonogram(name, size)));
    }
    return _teamMonogram(name, size);
  }

  Widget _teamMonogram(String name, double size) {
    final idx = name.codeUnits.fold<int>(0, (a, b) => a + b) % _teamColors.length;
    final clean = name.replaceAll(' ', '');
    final initials = clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
    return Container(width: size, height: size, decoration: BoxDecoration(color: _teamColors[idx], shape: BoxShape.circle), child: Center(child: Text(initials, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: size * 0.34))));
  }

  Widget _matchHero() {
    final ko = _kickoff;
    final dayLabel = ko.day == _now.day ? 'Aujourd\'hui' : 'Demain';
    final hh = ko.hour.toString().padLeft(2, '0');
    final mm = ko.minute.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF0B2233), Color(0xFF1D5C8A)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(22)),
      child: Column(children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(999)), child: const Text('MATCH DU JOUR', style: TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.6))),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(999)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(_closed ? Icons.lock : Icons.timer, size: 13, color: Colors.white), const SizedBox(width: 4), Text(_remainingLabel, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))])),
        ]),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          Column(children: [_teamLogo(_pronoHome, 56, logoUrl: _pronoHomeLogo), const SizedBox(height: 8), Text(_pronoHome, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))]),
          const Text('VS', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 20)),
          Column(children: [_teamLogo(_pronoAway, 56, logoUrl: _pronoAwayLogo), const SizedBox(height: 8), Text(_pronoAway, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))]),
        ]),
        const SizedBox(height: 14),
        Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.schedule, color: Colors.white70, size: 16), const SizedBox(width: 6), Text('$dayLabel · Coup d\'envoi $hh:$mm', style: const TextStyle(color: Colors.white70, fontSize: 13))]),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(999)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.emoji_events, size: 15, color: _navy), SizedBox(width: 6), Text('Lot à gagner : $_pronoPrize', style: TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 12))])),
      ]),
    );
  }

  /// Champ ID joueur : la verification du depot du jour se fait au moment de la validation.
  Widget _idField() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Ton ID joueur', style: TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextField(
        controller: _idCtrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          hintText: 'Ex. : 1029384756',
          prefixIcon: const Icon(Icons.person_outline, color: Colors.grey),
          filled: true,
          fillColor: const Color(0xFFF2F5F8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      const SizedBox(height: 4),
      const Text('Démo : l\'ID 1029384756 a fait un dépôt aujourd\'hui.', style: TextStyle(color: Colors.grey, fontSize: 11)),
    ]);
  }

  Widget _pronoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ton pronostic', style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Entre ton ID, compose ton score, puis valide : ton dépôt du jour sera vérifié à la validation.', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 12),
        _idField(),
        const SizedBox(height: 16),
        if (!_pronoDone) ...[
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _stepper(_pronoHome, _scoreA, (v) => setState(() => _scoreA = v)),
            const Text('-', style: TextStyle(color: Colors.grey, fontSize: 24, fontWeight: FontWeight.bold)),
            _stepper(_pronoAway, _scoreB, (v) => setState(() => _scoreB = v)),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (_closed || _validating) ? null : () async {
                if (await _depositOkAtValidation()) {
                  setState(() {
                    _pronoDone = true;
                    _participants++;
                    _submittedId = _enteredId;
                  });
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pronostic enregistré : $_scoreA - $_scoreB')));
                }
              },
              style: FilledButton.styleFrom(backgroundColor: _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(vertical: 14)),
              child: _validating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text(_closed ? 'Concours terminé' : 'Valider mon pronostic', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFE6F8F0), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Icon(Icons.check_circle, color: _green, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Pronostic enregistré', style: TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 14)),
                Text('$_pronoHome $_scoreA - $_scoreB $_pronoAway', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Text('ID ${_maskId(_submittedId ?? '')}', style: const TextStyle(color: Colors.grey, fontSize: 11, fontFamily: 'monospace')),
              ])),
              if (!_closed)
                OutlinedButton(
                  onPressed: () => setState(() {
                    _pronoDone = false;
                    _participants--;
                  }),
                  style: OutlinedButton.styleFrom(foregroundColor: _navy, side: BorderSide(color: Colors.grey.shade300), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
                  child: const Text('Modifier', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.people, color: Colors.grey, size: 16),
          const SizedBox(width: 6),
          Text('$_participants pronostics enregistrés', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFFF3D6), borderRadius: BorderRadius.circular(999)), child: const Text('5 gagnants max', style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.bold))),
        ]),
      ]),
    );
  }

  Widget _stepper(String team, int value, ValueChanged<int> onChanged) {
    return Column(children: [
      _teamLogo(team, 44),
      const SizedBox(height: 6),
      Text(team, style: const TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w600)),
      Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: const Icon(Icons.remove_circle_outline, color: _navy), onPressed: value > 0 ? () => onChanged(value - 1) : null),
        Text('$value', style: const TextStyle(color: _navy, fontSize: 26, fontWeight: FontWeight.bold)),
        IconButton(icon: const Icon(Icons.add_circle_outline, color: _green), onPressed: value < 9 ? () => onChanged(value + 1) : null),
      ]),
    ]);
  }

  Widget _rulesCard(String title, List<String> rules) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.rule, color: _navy, size: 20), const SizedBox(width: 8), Text(title, style: const TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold))]),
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

  Widget _lastDrawCard() {
    const winners = ['228997••845', '102938••756', '777001••122', '555102••203', '990011••776'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.emoji_events, color: _gold, size: 20),
          const SizedBox(width: 8),
          const Expanded(child: Text('Dernier tirage', style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFFF3D6), borderRadius: BorderRadius.circular(999)), child: const Text('5 gagnants', style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 10),
        const Text('Real Madrid 2 - 1 Barcelone', style: TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 15)),
        const Text('Score gagnant : 2-1 · 47 bons scores · 5 gagnants tirés au sort', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final w in winners) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFF2F5F8), borderRadius: BorderRadius.circular(999)), child: Text(w, style: const TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'monospace')))]),
      ]),
    );
  }

  String _oddsFmt(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

  List<Widget> _comboTab() {
    return [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF3B1470), Color(0xFF7C3AED)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(22)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(Icons.emoji_events, color: _gold, size: 26), SizedBox(width: 10), Text('Le combiné gagnant', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))]),
          SizedBox(height: 10),
          Text('Tu as joué ton combiné sur 1xBet ? Donne son code ci-dessous : s\'il est gagnant et conforme aux règles, tu fais partie des gagnants !', style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.45)),
          SizedBox(height: 12),
          Row(children: [Icon(Icons.emoji_events, color: _gold, size: 18), SizedBox(width: 6), Text('Lot de la campagne : $_comboPrize', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))]),
        ]),
      ),
      const SizedBox(height: 16),
      _comboForm(),
      const SizedBox(height: 16),
      _participantsCard(),
      const SizedBox(height: 16),
      _rulesCard('Règles du combiné gagnant', [
        'Un seul coupon par candidat : un coupon validé ne peut pas être remplacé.',
        'Nombre de matchs minimum dans le coupon : 3.',
        'Cote totale minimum du coupon : 2,00.',
        'Le coupon est gagnant uniquement si tous ses matchs sont gagnants.',
        'Clôture 30 minutes avant le premier match du combiné.',
        'Un dépôt effectué aujourd\'hui sur ton ID est requis pour participer (vérifié à la validation).',
      ]),
    ];
  }

  InputDecoration _fieldDeco(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.grey, size: 20),
      filled: true,
      fillColor: const Color(0xFFF2F5F8),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Widget _comboForm() {
    final matches = int.tryParse(_matchesCtrl.text.trim());
    final odds = double.tryParse(_oddsCtrl.text.trim().replaceAll(',', '.'));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ton combiné gagnant', style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Entre le code du combiné que TU as joué sur 1xBet.', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 12),
        _idField(),
        const SizedBox(height: 12),
        const Text('Code de ton combiné', style: TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: _couponCodeCtrl,
          textCapitalization: TextCapitalization.characters,
          enabled: !_comboDone,
          style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, letterSpacing: 1, fontFamily: 'monospace'),
          decoration: _fieldDeco('Ex. : VB7K2Q9X', Icons.confirmation_number_outlined),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Nombre de matchs', style: TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _matchesCtrl, keyboardType: TextInputType.number, enabled: !_comboDone, onChanged: (_) => setState(() {}), decoration: _fieldDeco('Min. 3', Icons.sports_soccer)),
            if (matches != null && matches < 3) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Minimum 3 matchs', style: TextStyle(color: Color(0xFFC8102E), fontSize: 11))),
          ])),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Cote totale', style: TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(controller: _oddsCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), enabled: !_comboDone, onChanged: (_) => setState(() {}), decoration: _fieldDeco('Min. 2,00', Icons.trending_up)),
            if (odds != null && odds < 2) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Cote minimum : 2,00', style: TextStyle(color: Color(0xFFC8102E), fontSize: 11))),
          ])),
        ]),
        const SizedBox(height: 14),
        if (!_comboDone)
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _validating ? null : _submitCombo,
              style: FilledButton.styleFrom(backgroundColor: _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(vertical: 14)),
              child: _validating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Valider mon combiné', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFE6F8F0), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Icon(Icons.check_circle, color: _green, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Combiné enregistré', style: TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 14)),
                Text('Code $_submittedCouponCode • $_submittedMatches matchs • cote ${_oddsFmt(_submittedOdds)} • ID ${_maskId(_submittedId ?? '')}', style: const TextStyle(color: Colors.grey, fontSize: 12, height: 1.3)),
                const Text('Un seul coupon par candidat : ce coupon est définitif.', style: TextStyle(color: Colors.grey, fontSize: 11)),
              ])),
            ]),
          ),
      ]),
    );
  }

  Future<void> _submitCombo() async {
    final code = _couponCodeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entre le code de ton combiné gagnant')));
      return;
    }
    final matches = int.tryParse(_matchesCtrl.text.trim()) ?? 0;
    if (matches < 3) {
      await _showComboError('Combiné trop court', 'Ton coupon doit contenir au moins 3 matchs pour participer.');
      return;
    }
    final odds = double.tryParse(_oddsCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    if (odds < 2) {
      await _showComboError('Cote trop faible', 'La cote totale de ton combiné doit être d\'au moins 2,00 pour participer.');
      return;
    }
    setState(() => _validating = true);
    final verdict = await ComboVerificationService(Dio(BaseOptions(baseUrl: 'https://api.mobcash.example'))).verify(playerId: _enteredId, code: code, declaredMatches: matches, declaredOdds: odds);
    if (!mounted) return;
    setState(() => _validating = false);
    if (!verdict.eligible) {
      if (verdict.reasonCodes.length == 1 && verdict.reasonCodes.first == 'no_deposit') {
        await _showReloadDialog(_enteredId);
      } else {
        await _showComboError('Coupon non admissible', '• ${verdict.messages.join('\n• ')}');
      }
      return;
    }
    setState(() {
      _comboDone = true;
      _submittedId = _enteredId;
      _submittedCouponCode = code;
      _submittedMatches = verdict.matches;
      _submittedOdds = verdict.odds;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Combiné vérifié et enregistré ! Bonne chance')));
  }

  Future<void> _showComboError(String title, String message) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [const Icon(Icons.warning_amber, color: Color(0xFFD97706)), const SizedBox(width: 8), Text(title)]),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: FilledButton.styleFrom(backgroundColor: _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
            child: const Text('J\'ai compris', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String status) {
    Color bg;
    Color fg;
    IconData icon;
    String label;
    if (status == 'gagnant') {
      bg = const Color(0xFFE6F8F0);
      fg = Colors.green.shade700;
      icon = Icons.check_circle;
      label = 'Gagnant';
    } else if (status == 'perdu') {
      bg = const Color(0xFFFDECEC);
      fg = const Color(0xFFC8102E);
      icon = Icons.cancel;
      label = 'Perdu';
    } else {
      bg = const Color(0xFFFFF3D6);
      fg = const Color(0xFF92600A);
      icon = Icons.schedule;
      label = 'En attente';
    }
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 13, color: fg), const SizedBox(width: 4), Text(label, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold))]));
  }

  Widget _participantRow({required String playerId, required String code, required int matches, required double odds, required String status, bool isMe = false, bool isNew = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: isMe ? const Color(0xFFE6F8F0) : isNew ? const Color(0xFFFFF8E6) : const Color(0xFFF7F9FB), borderRadius: BorderRadius.circular(14), border: Border.all(color: isMe ? _green.withOpacity(0.35) : isNew ? _gold : Colors.grey.shade200)),
      child: Row(children: [
        Container(width: 38, height: 38, decoration: BoxDecoration(color: isMe ? _green : _navy, shape: BoxShape.circle), child: const Icon(Icons.person, color: Colors.white, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(_maskId(playerId), style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)),
            if (isMe) ...[
              const SizedBox(width: 8),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(999)), child: const Text('TOI', style: TextStyle(color: _navy, fontSize: 9, fontWeight: FontWeight.bold))),
            ] else if (isNew) ...[
              const SizedBox(width: 8),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(999)), child: const Text('NOUVEAU', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))),
            ],
          ]),
          Text('Code $code • $matches matchs • cote ${_oddsFmt(odds)}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ])),
        _statusChip(status),
      ]),
    );
  }

  Widget _participantsCard() {
    final total = _liveParticipants.length + (_comboDone ? 1 : 0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.people, color: _navy, size: 20),
          const SizedBox(width: 8),
          const Expanded(child: Text('Participants', style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.bold))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFF2F5F8), borderRadius: BorderRadius.circular(999)), child: Text('$total coupons', style: const TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.bold))),
          IconButton(icon: const Icon(Icons.refresh, color: _navy, size: 20), tooltip: 'Actualiser', onPressed: _onFeedTick),
        ]),
        const SizedBox(height: 6),
        const Text('Liste actualisée en direct au fur et à mesure des participations. IDs partiellement masqués, statuts mis à jour après les matchs.', style: TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 12),
        if (_comboDone) ...[
          _participantRow(playerId: _submittedId ?? '', code: _submittedCouponCode ?? '', matches: _submittedMatches, odds: _submittedOdds, status: 'attente', isMe: true),
          const SizedBox(height: 10),
        ],
        for (var i = 0; i < _liveParticipants.length; i++) ...[
          _participantRow(playerId: _liveParticipants[i].playerId, code: _liveParticipants[i].code, matches: _liveParticipants[i].matches, odds: _liveParticipants[i].odds, status: _liveParticipants[i].status, isNew: _liveParticipants[i].playerId == _highlightId),
          if (i < _liveParticipants.length - 1) const SizedBox(height: 10),
        ],
      ]),
    );
  }
}
