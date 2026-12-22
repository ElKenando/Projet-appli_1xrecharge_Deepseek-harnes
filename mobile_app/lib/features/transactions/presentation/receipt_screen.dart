import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../view_model/transaction_view_model.dart';
import '../domain/transaction_models.dart';

class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transactionViewModelProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reçu')),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (res) {
          if (res == null) return const Center(child: Text('Aucune transaction'));
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row('Référence', res.reference),
                _row('Type', res.type == TransactionType.deposit ? 'Dépôt' : 'Retrait'),
                _row('Moyen', res.method),
                _row('Statut', _statusLabel(res.status)),
                _row('Montant', '${res.amount} FCFA'),
                _row('Frais', '${res.fee} FCFA'),
                _row('Net', '${res.netAmount} FCFA'),
                const SizedBox(height: 24),
                Row(children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.copy),
                    label: const Text('Copier'),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: res.reference));
                    },
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Partager'),
                    onPressed: () async {
                      await Share.share('Reçu Mobcash : ${res.reference}');
                    },
                  ),
                ]),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label), Text(value)]),
      );

  String _statusLabel(TransactionStatus s) {
    switch (s) {
      case TransactionStatus.completed: return 'Terminée';
      case TransactionStatus.failed: return 'Échouée';
      case TransactionStatus.manualReview: return 'Révision manuelle';
      case TransactionStatus.pendingPayment: return 'En attente paiement';
      case TransactionStatus.paymentConfirmed: return 'Paiement confirmé';
      case TransactionStatus.processingMobcash: return 'Traitement Mobcash';
      default: return 'Initialisée';
    }
  }
}