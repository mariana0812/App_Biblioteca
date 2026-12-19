import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../view_models/library_view_model.dart';

/// "Mi lectura · 2026 — 13 de 22 libros leídos (59%)".
class ReadingProgressCard extends StatelessWidget {
  const ReadingProgressCard({super.key, required this.vm, this.compact = false});
  final LibraryViewModel vm;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pct = (vm.readRatio * 100).round();
    final owned = vm.ownedBooks.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: compact ? AppColors.card : AppColors.panel,
        border: compact ? Border.all(color: AppColors.line) : null,
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
      ),
      child: Row(children: [
        if (!compact) ...[
          SizedBox(
            width: 52,
            height: 52,
            child: CircularProgressIndicator(
              value: vm.readRatio,
              strokeWidth: 6,
              color: AppColors.accent,
              backgroundColor: const Color(0xFFE2D4C3),
              strokeCap: StrokeCap.round,
            ),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: compact
                      ? Text('Mi lectura · ${DateTime.now().year}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))
                      : Text('Mi lectura · ${DateTime.now().year}', style: AppTheme.serif(18)),
                ),
                if (compact) Text('$pct%', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
              const SizedBox(height: 4),
              Text('${vm.readCount} de $owned libros leídos${compact ? '' : ' ($pct%)'}',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
              if (compact) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: vm.readRatio,
                    minHeight: 6,
                    color: AppColors.accent,
                    backgroundColor: const Color(0xFFEDE4D8),
                  ),
                ),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}
