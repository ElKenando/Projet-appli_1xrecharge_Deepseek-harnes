import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import '../domain/promotion_model.dart';
import '../data/promotion_service.dart';

class PromotionsScreen extends ConsumerWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listAsync = ref.watch(promotionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Promotions')),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (promos) => RefreshIndicator(
          onRefresh: () async => ref.refresh(promotionsProvider.future),
          child: ListView.builder(
            itemCount: promos.length,
            itemBuilder: (_, i) {
              final p = promos[i];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                child: ListTile(
                  leading: p.imageUrl != null
                      ? Image.network(p.imageUrl!, width: 56, height: 56, fit: BoxFit.cover)
                      : const Icon(Icons.local_offer, size: 36),
                  title: Text(p.title, style: Theme.of(context).textTheme.titleMedium),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.description),
                      const SizedBox(height: 6),
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.active ? Colors.green.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(p.badge, style: TextStyle(color: p.active ? Colors.green : Colors.grey)),
                        ),
                        const SizedBox(width: 8),
                        Text('Jusqu\'au ${p.validUntil.day}/${p.validUntil.month}/${p.validUntil.year}',
                            style: Theme.of(context).textTheme.bodySmall),
                      ]),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.open_in_new),
                    onPressed: () async {
                      if (p.deepLink != null) await launchUrl(Uri.parse(p.deepLink!));
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

final promotionsProvider = FutureProvider<List<Promotion>>((ref) async {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.mobcash.example'));
  return PromotionService(dio).list();
});