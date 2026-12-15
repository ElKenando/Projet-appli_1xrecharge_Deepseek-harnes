import 'package:flutter/material.dart';

class ActionButton extends StatelessWidget {
  final String label, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  const ActionButton({
    required this.label,
    required this.onTap,
    this.subtitle = 'Flooz Â· Tmoney Â· Pispi',
    this.icon = Icons.arrow_downward,
    this.color = Colors.amber,
    this.enabled = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color),
          ),
          child: Column(children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: color, fontWeight: FontWeight.bold)),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color)),
          ]),
        ),
      );
}
