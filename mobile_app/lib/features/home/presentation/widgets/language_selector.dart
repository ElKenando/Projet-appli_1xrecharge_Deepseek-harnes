import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/language_provider.dart';

class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(languageProvider);
    return PopupMenuButton<Locale>(
      icon: const Icon(Icons.language),
      tooltip: 'Langue',
      onSelected: (l) => ref.read(languageProvider.notifier).setLocale(l),
      itemBuilder: (_) => supportedAppLocales.map((l) => PopupMenuItem(
        value: l,
        child: Row(children: [
          Text(l.languageCode.toUpperCase()),
          if (l == locale) const Icon(Icons.check, size: 18),
        ]),
      )).toList(),
    );
  }
}
