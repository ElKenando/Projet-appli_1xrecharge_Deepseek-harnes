import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/config/app_localizations.dart';
import '../view_model/transaction_view_model.dart';
import '../domain/transaction_models.dart';

class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key});
  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  final _formKey = GlobalKey<FormState>();
  final _playerCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _method = 'flooz';
  String? _idem;

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context)!;
    final amount = int.tryParse(_amountCtrl.text) ?? 0;
    final fee = (amount * 0.01).round();
    final net = amount - fee;

    return Scaffold(
      appBar: AppBar(title: Text(tr.homeWithdraw)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(labelText: 'Moyen de paiement'),
              items: const [
                DropdownMenuItem(value: 'flooz', child: Text('Flooz')),
                DropdownMenuItem(value: 'tmoney', child: Text('Tmoney')),
                DropdownMenuItem(value: 'pispi', child: Text('Pispi')),
              ],
              onChanged: (v) => setState(() => _method = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _playerCtrl,
              decoration: InputDecoration(labelText: tr.txPlayerId),
              validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'Numéro cible'),
              validator: (v) => (v == null || v.length < 8) ? 'Numéro invalide' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr.txAmount),
              onChanged: (_) => setState(() {}),
              validator: (v) => (v == null || int.tryParse(v) == null || int.parse(v) <= 0) ? 'Montant invalide' : null,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  Text('${tr.txFee}: $fee FCFA'),
                  Text('${tr.txNet}: $net FCFA'),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                _idem ??= const Uuid().v4();
                await ref.read(transactionViewModelProvider.notifier).submit(
                  type: TransactionType.withdraw,
                  method: _method,
                  playerId: _playerCtrl.text,
                  amount: int.parse(_amountCtrl.text),
                  targetPhone: _phoneCtrl.text,
                  existingKey: _idem,
                );
                if (ref.read(transactionViewModelProvider).hasValue) {
                  if (!context.mounted) return;
                  context.push('/receipt');
                }
              },
              child: Text(tr.confirm),
            ),
          ],
        ),
      ),
    );
  }
}