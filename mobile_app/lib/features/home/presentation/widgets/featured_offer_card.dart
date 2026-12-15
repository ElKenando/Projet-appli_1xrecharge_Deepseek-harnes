import 'package:flutter/material.dart';

class FeaturedOfferCard extends StatelessWidget {
  final int offerIndex;
  const FeaturedOfferCard({required this.offerIndex, super.key});

  static const _titles = ['Bonus +100%', 'Temps fort', 'Nouveau service'];
  static const _subtitles = ['Jusqu\'au 31/12', 'Match du soir', 'Paiement instantanÃ©'];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 260,
    child: Card(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(aspectRatio: 16 / 9, child: Container(decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.blue.withValues(alpha: 0.2), Colors.purple.withValues(alpha: 0.2)]),
          ))),
          Padding(padding: const EdgeInsets.all(12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_titles[offerIndex], style: Theme.of(context).textTheme.titleMedium),
              Text(_subtitles[offerIndex], style: Theme.of(context).textTheme.bodySmall),
            ],
          )),
        ],
      ),
    ),
  );
}
