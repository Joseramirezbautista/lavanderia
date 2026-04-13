import 'package:flutter/material.dart';
import '../../../data/models/cliente.dart';

class ClienteTile extends StatelessWidget {
  final Cliente cliente;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  const ClienteTile({
    super.key,
    required this.cliente,
    required this.onEditar,
    required this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        child: Text(cliente.nombre[0].toUpperCase()),
      ),
      title: Text(cliente.nombre),
      subtitle: Text('${cliente.folio} · ${cliente.telefono}'),
      trailing: PopupMenuButton(
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'editar', child: Text('Editar')),
          const PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
        ],
        onSelected: (value) {
          if (value == 'editar') onEditar();
          if (value == 'eliminar') onEliminar();
        },
      ),
    );
  }
}
