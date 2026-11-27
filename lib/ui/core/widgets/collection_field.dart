import 'package:flutter/material.dart';

/// Campo de texto para la colección, con un menú para elegir una existente.
/// Si escribes un nombre nuevo, la colección se crea al guardar.
class CollectionField extends StatelessWidget {
  const CollectionField({
    super.key,
    required this.controller,
    required this.collections,
    this.onChanged,
  });

  final TextEditingController controller;
  final List<String> collections;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: 'Colección',
        border: const OutlineInputBorder(),
        helperText: 'Elige una o escribe una nueva',
        suffixIcon: PopupMenuButton<String>(
          tooltip: 'Elegir colección',
          icon: const Icon(Icons.arrow_drop_down),
          onSelected: (value) {
            controller.text = value;
            onChanged?.call(value);
          },
          itemBuilder: (context) => [
            for (final c in collections)
              PopupMenuItem(value: c, child: Text(c)),
          ],
        ),
      ),
    );
  }
}
