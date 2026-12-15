import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../domain/history_transaction_model.dart';
import '../data/history_service.dart';
import 'history_detail_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String? _typeFilter;
  String? _methodFilter;
  String? _statusFilter;
  String _search = '';

  final _types = ['deposit', 'withdraw'];
  final _methods = ['flooz', 'tmoney', 'pispi'];
  final _statuses = ['INITIATED', 'PENDING_PAYMENT', 'PROCESSING_MOBCASH', 'COMPLETED', 'FAILED', 'MANUAL_REVIEW'];

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (all) {
          final filtered = all.where((t) {
            if (_typeFilter != null && t.type != _typeFilter) return false;
            if (_methodFilter != null && t.method != _methodFilter) return false;
            if (_statusFilter != null && t.status != _statusFilter) return false;
            if (_search.isNotEmpty && !t.reference.toLowerCase().contains(_search.toLowerCase())) return false;
            return true;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Rechercher rÃ©fÃ©rence',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ..._types.map((t) => _chip(t, t, _typeFilter == t, () => setState(() => _typeFilter = _typeFilter == t ? null : t))),
                    ..._methods.map((m) => _chip(m.toUpperCase(), m, _methodFilter == m, () => setState(() => _methodFilter = _methodFilter == m ? null : m))),
                    ..._statuses.map((s) => _chip(s, s, _statusFilter == s, () => setState(() => _statusFilter = _statusFilter == s ? null : s))),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => ref.refresh(historyProvider.future),
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final t = filtered[i];
                      return ListTile(
                        title: Text(t.reference, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${t.type} Â· ${t.method} Â· ${t.createdAt.day}/${t.createdAt.month}/${t.createdAt.year}'),
                        trailing: Text('${t.amount} FCFA', style: TextStyle(fontWeight: FontWeight.bold, color: t.type == 'deposit' ? Colors.green : Colors.red)),
                        leading: Container(
                          width: 12, height: 12,
                          decoration: BoxDecoration(
                            color: _statusColor(t.status),
                            shape: BoxShape.circle,
                          ),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => HistoryDetailScreen(tx: t)),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, String value, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 12, color: selected ? Colors.white : null)),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: Colors.teal,
        backgroundColor: Colors.grey[100],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );

  Color _statusColor(String s) {
    switch (s) {
      case 'COMPLETED': return Colors.green;
      case 'FAILED': return Colors.red;
      case 'MANUAL_REVIEW': return Colors.orange;
      case 'PENDING_PAYMENT': case 'PROCESSING_MOBCASH': return Colors.blue;
      default: return Colors.grey;
    }
  }
}

final historyProvider = FutureProvider<List<HistoryTransaction>>((ref) async {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.mobcash.example'));
  return HistoryService(dio).list();
});