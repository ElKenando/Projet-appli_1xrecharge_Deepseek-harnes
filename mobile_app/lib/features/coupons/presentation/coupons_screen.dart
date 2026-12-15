import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:share_plus/share_plus.dart';
import '../domain/coupon_model.dart';
import '../data/coupon_service.dart';

const _navy = Color(0xFF0E2A3F);
const _green = Color(0xFF0ABF7C);
const _gold = Color(0xFFE8B93C);

const _weekdays = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const _months = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
const _palettes = <List<Color>>[
  [Color(0xFF0E2A3F), Color(0xFF1D5C8A)],
  [Color(0xFF7A0C1E), Color(0xFFC8102E)],
  [Color(0xFF3B1470), Color(0xFF7C3AED)],
  [Color(0xFF065F46), Color(0xFF0ABF7C)],
  [Color(0xFF92400E), Color(0xFFD97706)],
];
const _seedIcons = [Icons.sports_soccer, Icons.emoji_events, Icons.casino, Icons.sports_basketball, Icons.directions_bike];

String _fmt(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
    buf.write(s[i]);
  }
  return buf.toString();
}

class CouponsScreen extends ConsumerStatefulWidget {
  const CouponsScreen({super.key});
  @override
  ConsumerState<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends ConsumerState<CouponsScreen> {
  int _tab = 0;
  List<Coupon> _all = [];
  bool _loading = true;
  String? _copiedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.mobcash.example'));
    final list = await CouponService(dio).list();
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  List<Coupon> get _today => _all.where((c) => c.status == 'today' || c.status == 'pending').toList();
  List<Coupon> get _results => _all.where((c) => c.isResult).toList();

  String get _dateLabel {
    final n = DateTime.now();
    final wd = _weekdays[n.weekday - 1];
    return '${wd[0].toUpperCase()}${wd.substring(1)} ${n.day} ${_months[n.month - 1]}';
  }

  String get _resultsLabel => DateTime.now().hour >= 20 ? 'Résultats du jour' : 'Résultats d\'hier';

  Future<void> _copy(Coupon c) async {
    await Clipboard.setData(ClipboardData(text: c.code));
    if (!mounted) return;
    setState(() => _copiedId = c.id);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Code copié : ${c.code}')));
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _copiedId == c.id) setState(() => _copiedId = null);
    });
  }

  Future<void> _share(Coupon c) async {
    await Share.share('Mon coupon Mobcash : ${c.code} — ${c.title}${c.matchLabel != null ? ' (${c.matchLabel})' : ''}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F8),
      appBar: AppBar(title: const Text('Coupons'), backgroundColor: Colors.transparent, elevation: 0),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.grey.shade200)),
            child: Row(children: [
              _segTab('Coupons du jour', 0),
              _segTab('Résultats', 1),
            ]),
          ),
        ),
        Expanded(child: _tab == 0 ? _todayList() : _resultsList()),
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

  Widget _todayList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_today.isEmpty) return _empty('Aucun coupon pour le moment', 'Revenez plus tard dans la journée : de nouveaux coupons sont publiés chaque jour.', onRetry: _retry);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_dateLabel, style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 15)),
          const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.autorenew, size: 14, color: _green), SizedBox(width: 4), Text('Nouveaux chaque jour', style: TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w600))]),
        ]),
        const SizedBox(height: 14),
        for (final c in _today) ...[
          _couponCard(c),
          const SizedBox(height: 16),
        ],
        const Text('Les coupons expirent à minuit. Nouveaux coupons chaque matin — résultats publiés chaque soir.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.4)),
      ],
    );
  }

  Widget _resultsList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_results.isEmpty) return _empty('Aucun résultat pour le moment', 'Les captures des tickets du jour sont publiées chaque soir après les matchs. Revenez plus tard.', onRetry: _retry);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Text(_resultsLabel, style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 6),
        const Text('Les images des tickets du jour, avec le verdict gagné / perdu.', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 14),
        for (final c in _results) ...[
          _couponCard(c),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  void _retry() {
    setState(() => _loading = true);
    _load();
  }

  Widget _empty(String title, String subtitle, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.confirmation_number_outlined, size: 56, color: Colors.grey),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 16), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.4), textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Réessayer', style: TextStyle(fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(backgroundColor: _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _couponCard(Coupon c) {
    final palette = _palettes[c.imageSeed % _palettes.length];
    final copied = _copiedId == c.id;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(children: [
          Container(
            height: 128,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: palette, begin: Alignment.topLeft, end: Alignment.bottomRight),
              image: (c.imageUrl != null && c.imageUrl!.isNotEmpty) ? DecorationImage(image: NetworkImage(c.imageUrl!), fit: BoxFit.cover) : null,
            ),
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _badge(c),
                const Spacer(),
                if (c.odds != null)
                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(999)), child: Text('Cote ${c.odds!.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
              ]),
              const Spacer(),
              Text(c.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19)),
              if (c.matchLabel != null) Text(c.matchLabel!, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
            ]),
          ),
          Positioned(right: -12, bottom: -20, child: Icon(_seedIcons[c.imageSeed % _seedIcons.length], size: 120, color: Colors.white.withOpacity(0.16))),
        ]),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (c.isResult) ...[
              _screenshotZone(c),
              const SizedBox(height: 12),
            ],
            if (c.description.isNotEmpty) ...[
              Text(c.description, style: const TextStyle(color: _navy, fontSize: 13, height: 1.35)),
              const SizedBox(height: 12),
            ],
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('CODE DU COUPON', style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1.2)),
                Text(c.code, style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1, fontFamily: 'monospace')),
              ])),
              FilledButton.icon(
                onPressed: () => _copy(c),
                icon: Icon(copied ? Icons.check : Icons.copy, size: 16),
                label: Text(copied ? 'Copié !' : 'Copier le code', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                style: FilledButton.styleFrom(backgroundColor: copied ? _navy : _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
              ),
              IconButton(icon: const Icon(Icons.ios_share, color: _navy), onPressed: () => _share(c)),
            ]),
            if (c.isResult && c.gain != null) ...[
              const SizedBox(height: 12),
              Row(children: [
                Icon(c.isWon ? Icons.emoji_events : Icons.cancel, color: c.isWon ? Colors.green.shade700 : const Color(0xFFC8102E), size: 18),
                const SizedBox(width: 6),
                Text(c.isWon ? 'Gagné : +${_fmt(c.gain!)} FCFA' : 'Perdu : -${_fmt(c.gain!)} FCFA', style: TextStyle(color: c.isWon ? Colors.green.shade700 : const Color(0xFFC8102E), fontWeight: FontWeight.bold, fontSize: 14)),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }

  /// Zone « capture d'écran du combiné » affichée dans les résultats :
  /// la vraie capture publiée par l'agent (imageUrl) ou son emplacement.
  Widget _screenshotZone(Coupon c) {
    final hasImage = c.imageUrl != null && c.imageUrl!.isNotEmpty;
    if (hasImage) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showScreenshot(c),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(c.imageUrl!, height: 180, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _screenshotPlaceholder(c)),
        ),
      );
    }
    return _screenshotPlaceholder(c);
  }

  Widget _screenshotPlaceholder(Coupon c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFF7F9FB), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: Column(children: [
        const Icon(Icons.image_outlined, color: _green, size: 30),
        const SizedBox(height: 8),
        Text(c.isWon ? 'Capture du combiné gagnant' : 'Capture du ticket', style: const TextStyle(color: _navy, fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        const Text('La capture publiée par votre agent en fin de journée s\'affichera ici.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.3)),
        if (c.isWon && c.gain != null) ...[
          const SizedBox(height: 8),
          Text('+${_fmt(c.gain!)} FCFA', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 15)),
        ],
      ]),
    );
  }

  void _showScreenshot(Coupon c) {
    if (c.imageUrl == null || c.imageUrl!.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(children: [
          InteractiveViewer(child: Image.network(c.imageUrl!)),
          Positioned(top: 0, right: 0, child: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.of(context).pop())),
        ]),
      ),
    );
  }

  Widget _badge(Coupon c) {
    if (c.isWon) return _pill(const Color(0xFF12B76A), Icons.check, 'GAGNÉ');
    if (c.isLost) return _pill(const Color(0xFFC8102E), Icons.close, 'PERDU');
    return _pill(_gold, Icons.today, 'AUJOURD\'HUI', darkText: true);
  }

  Widget _pill(Color bg, IconData icon, String label, {bool darkText = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: darkText ? _navy : Colors.white),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: darkText ? _navy : Colors.white, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.6)),
      ]),
    );
  }
}

final couponsProvider = FutureProvider<List<Coupon>>((ref) async {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.mobcash.example'));
  return CouponService(dio).list();
});
