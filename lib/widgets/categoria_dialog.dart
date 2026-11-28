import 'package:flutter/material.dart';

import '../theme.dart';

// Ventanita para corregir el nombre de una categoría.
// La usan el inventario del negocio y el catálogo del proveedor, por eso no
// sabe nada de productos: recibe funciones que hacen el trabajo.
//
//  - [existente]: dado el nombre nuevo, dice si ya hay otra categoría igual
//    (devuelve su nombre) o null. Sirve para avisar que se van a fusionar.
//  - [guardar]: hace el cambio. Devuelve un mensaje de error o null si salió bien.
//
// Devuelve el nombre en el que quedó la categoría, o null si se canceló.
Future<String?> renombrarCategoriaDialog(
  BuildContext context, {
  required String actual,
  required int cuantos,
  required String? Function(String nuevo) existente,
  required String? Function(String nuevo) guardar,
}) async {
  String? nombreFinal = await showDialog<String>(
    context: context,
    builder: (_) => _RenombrarCategoria(
      actual: actual,
      cuantos: cuantos,
      existente: existente,
      guardar: guardar,
    ),
  );
  if (nombreFinal != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Categoría cambiada a "$nombreFinal" '
            '($cuantos ${cuantos == 1 ? 'producto' : 'productos'})')));
  }
  return nombreFinal;
}

class _RenombrarCategoria extends StatefulWidget {
  final String actual;
  final int cuantos;
  final String? Function(String nuevo) existente;
  final String? Function(String nuevo) guardar;

  const _RenombrarCategoria({
    required this.actual,
    required this.cuantos,
    required this.existente,
    required this.guardar,
  });

  @override
  State<_RenombrarCategoria> createState() => _RenombrarCategoriaState();
}

class _RenombrarCategoriaState extends State<_RenombrarCategoria> {
  late final TextEditingController _nombre;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.actual);
    // deja el texto seleccionado para escribir encima rápido
    _nombre.selection =
        TextSelection(baseOffset: 0, extentOffset: widget.actual.length);
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _aceptar() {
    String nuevo = _nombre.text.trim();
    if (nuevo.isEmpty) {
      setState(() => _error = 'Escribe el nombre de la categoría.');
      return;
    }
    if (nuevo == widget.actual) {
      // no cambió nada: se cierra sin tocar los productos
      Navigator.pop(context);
      return;
    }
    String? error = widget.guardar(nuevo);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    // si se fusionó con otra, se muestra con el nombre que quedó
    Navigator.pop(context, widget.existente(nuevo) ?? nuevo);
  }

  @override
  Widget build(BuildContext context) {
    String nuevo = _nombre.text.trim();
    String? fusion = nuevo.isEmpty || nuevo == widget.actual
        ? null
        : widget.existente(nuevo);

    return AlertDialog(
      title: const Text('Renombrar categoría'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              'Se cambiará en ${widget.cuantos} '
              '${widget.cuantos == 1 ? 'producto' : 'productos'} '
              'de "${widget.actual}".',
              style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          TextField(
            controller: _nombre,
            autofocus: true,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Nombre correcto',
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _aceptar(),
          ),
          if (fusion != null)
            Text('Ya existe "$fusion": se juntarán en una sola categoría.',
                style: const TextStyle(color: Colors.orange, fontSize: 12)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: kRojo, foregroundColor: Colors.white),
          onPressed: _aceptar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
