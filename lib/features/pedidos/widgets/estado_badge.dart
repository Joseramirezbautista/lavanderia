import 'package:flutter/material.dart';
import '../../../data/models/pedido.dart';

class EstadoBadge extends StatelessWidget {
  final EstadoPedido estado;

  const EstadoBadge({super.key, required this.estado});

  Color get _color => switch (estado) {
        EstadoPedido.recibido => Colors.grey,
        EstadoPedido.enProceso => Colors.orange,
        EstadoPedido.listo => Colors.blue,
        EstadoPedido.entregado => Colors.green,
      };

  String get _label => switch (estado) {
        EstadoPedido.recibido => 'Recibido',
        EstadoPedido.enProceso => 'En proceso',
        EstadoPedido.listo => 'Listo',
        EstadoPedido.entregado => 'Entregado',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color),
      ),
      child: Text(
        _label,
        style: TextStyle(color: _color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
