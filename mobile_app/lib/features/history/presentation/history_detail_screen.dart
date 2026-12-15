import 'package:flutter/material.dart';
import '../domain/history_transaction_model.dart';

class HistoryDetailScreen extends StatelessWidget {
  final HistoryTransaction tx;
  const HistoryDetailScreen({required this.tx, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx.reference)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('RÃ©fÃ©rence', tx.reference),
            _row('Type', tx.type),
            _row('Moyen', tx.method),
            _row('Montant', '${tx.amount} FCFA'),
            _row('Frais', '${tx.fee} FCFA'),
            _row('Net', '${tx.netAmount} FCFA'),
            _row('Statut', tx.status),
            _row('Date', '${tx.createdAt.day}/${tx.createdAt.month}/${tx.createdAt.year} ${tx.createdAt.hour}:${tx.createdAt.minute}'),
            const SizedBox(height: 24),
            FilledButton(onPressed: () {}, child: const Text('Voir le reÃ§u')),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label), Text(value)]),
      );
}