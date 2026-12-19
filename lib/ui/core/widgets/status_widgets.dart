import 'package:flutter/material.dart';

import '../../../domain/models/book.dart';
import '../theme.dart';

/// Colores de cada estado de lectura.
class StatusStyle {
  const StatusStyle(this.bg, this.fg, this.dot);
  final Color bg;
  final Color fg;
  final Color dot;

  static StatusStyle of(ReadingStatus s) => switch (s) {
        ReadingStatus.pending =>
          const StatusStyle(Color(0xFFFBE7DF), Color(0xFF9A3F22), Color(0xFFC2583A)),
        ReadingStatus.reading =>
          const StatusStyle(Color(0xFFFBEFD6), Color(0xFF80520E), Color(0xFFD19A2E)),
        ReadingStatus.read =>
          const StatusStyle(Color(0xFFE3EDDF), Color(0xFF3F6B39), Color(0xFF5E8F55)),
        ReadingStatus.wishlist =>
          const StatusStyle(Color(0xFFEDE4D8), Color(0xFF5E534B), Color(0xFFB8AA9A)),
      };
}

/// Pastilla con el estado: "• Pendiente", "Leyendo · 34%".
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.book, this.onTap, this.small = false});

  final Book book;
  final VoidCallback? onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final st = StatusStyle.of(book.status);
    final chip = Container(
      height: small ? 20 : 30,
      padding: EdgeInsets.symmetric(horizontal: small ? 8 : 12),
      decoration: BoxDecoration(
        color: st.bg,
        borderRadius: BorderRadius.circular(small ? 10 : 15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!small) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: st.dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            book.statusLabel,
            style: TextStyle(
              color: st.fg,
              fontSize: small ? 10.5 : 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (onTap != null && !small) ...[
            const SizedBox(width: 2),
            Icon(Icons.expand_more, size: 16, color: st.fg),
          ],
        ],
      ),
    );
    if (onTap == null) return chip;
    return Semantics(
      button: true,
      label: 'Cambiar estado: ${book.statusLabel}',
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: chip,
      ),
    );
  }
}

/// Elige el estado de lectura (y el progreso si es "Leyendo").
/// Devuelve el libro actualizado o null si se canceló.
Future<Book?> pickStatus(BuildContext context, Book book) async {
  final status = await showModalBottomSheet<ReadingStatus>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.card,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Estado de lectura', style: AppTheme.serif(20)),
          const SizedBox(height: 8),
          for (final s in ReadingStatus.values)
            ListTile(
              leading: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: StatusStyle.of(s).dot,
                  shape: BoxShape.circle,
                ),
              ),
              title: Text(s.label),
              trailing: s == book.status
                  ? const Icon(Icons.check, color: AppColors.accent)
                  : null,
              onTap: () => Navigator.pop(ctx, s),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (status == null || !context.mounted) return null;
  if (status != ReadingStatus.reading) return book.withStatus(status);
  final progress = await pickProgress(context, book.progress);
  if (progress == null) return null;
  return book.withStatus(status, progress: progress);
}

/// Diálogo con un deslizador de 0 a 100 %.
Future<int?> pickProgress(BuildContext context, int initial) => showDialog<int>(
      context: context,
      builder: (_) => _ProgressDialog(initial: initial),
    );

class _ProgressDialog extends StatefulWidget {
  const _ProgressDialog({required this.initial});
  final int initial;

  @override
  State<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<_ProgressDialog> {
  late double _value = widget.initial.toDouble();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text('¿Cuánto llevas?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${_value.round()} %', style: AppTheme.serif(32)),
          Slider(
            value: _value,
            max: 100,
            divisions: 20,
            activeColor: AppColors.accent,
            label: '${_value.round()} %',
            onChanged: (v) => setState(() => _value = v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: AppTheme.filled(),
          onPressed: () => Navigator.pop(context, _value.round()),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
