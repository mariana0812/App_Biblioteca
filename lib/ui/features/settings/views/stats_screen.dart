import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../domain/models/book.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/status_widgets.dart';
import '../../library/views/reading_progress_card.dart';

/// Cuánto has comprado y leído.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).library;
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      appBar: canPop ? AppBar(title: const Text('Estadísticas y compras')) : null,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final owned = vm.ownedBooks;
            final withPrice = owned.where((b) => b.purchase?.price != null).toList();
            final stores = vm.stores.where((s) => s.books > 0).toList();
            final maxBooks = stores.fold(1, (m, s) => s.books > m ? s.books : m);
            final spending = vm.stores.where((s) => s.spent > 0).toList()
              ..sort((a, b) => b.spent.compareTo(a.spent));
            final byCollection = vm.collectionCounts.entries.where((e) => e.value > 0).toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            final maxCollection = byCollection.isEmpty ? 1 : byCollection.first.value;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 32),
                  children: [
                    if (!canPop) ...[
                      Text('Estadísticas y compras', style: AppTheme.serif(28)),
                      const SizedBox(height: 18),
                    ],
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      _Big(formatMoney(vm.totalSpent), 'gastado en libros'),
                      _Big('${withPrice.length}', 'libros con precio'),
                      _Big(
                        withPrice.isEmpty ? '—' : formatMoney(vm.totalSpent / withPrice.length),
                        'precio promedio',
                      ),
                      _Big('${vm.readThisYear}', 'leídos en ${DateTime.now().year}'),
                    ]),
                    const SizedBox(height: 14),
                    ReadingProgressCard(vm: vm),
                    const SizedBox(height: 22),
                    const _Title('Por estado'),
                    for (final s in ReadingStatus.values)
                      _Bar(
                        label: s.label,
                        value: '${vm.countFor(s)}',
                        ratio: vm.allBooks.isEmpty ? 0 : vm.countFor(s) / vm.allBooks.length,
                        color: StatusStyle.of(s).dot,
                      ),
                    const SizedBox(height: 22),
                    const _Title('Libros por tienda'),
                    if (stores.isEmpty)
                      Text('Aún no tienes libros registrados.',
                          style: TextStyle(color: AppColors.muted))
                    else
                      for (final s in stores)
                        _Bar(label: s.name, value: s.booksLabel, ratio: s.books / maxBooks),
                    const SizedBox(height: 22),
                    const _Title('Gastado por tienda'),
                    if (spending.isEmpty)
                      Text('Aún no hay precios registrados. Se llenan al importar facturas.',
                          style: TextStyle(color: AppColors.muted))
                    else
                      for (final s in spending)
                        _Bar(
                          label: s.name,
                          value: formatMoney(s.spent),
                          ratio: s.spent / spending.first.spent,
                        ),
                    const SizedBox(height: 22),
                    const _Title('Libros por colección'),
                    for (final e in byCollection)
                      _Bar(label: e.key, value: '${e.value}', ratio: e.value / maxCollection),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Big extends StatelessWidget {
  const _Big(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        width: 180,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(child: Text(value, style: AppTheme.serif(26))),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
        ]),
      );
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.label, required this.value, required this.ratio, this.color});
  final String label;
  final String value;
  final double ratio;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          SizedBox(
            width: 150,
            child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.0, 1.0),
                minHeight: 10,
                color: color ?? AppColors.accent,
                backgroundColor: AppColors.sand,
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}
