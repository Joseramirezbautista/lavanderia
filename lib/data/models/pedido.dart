enum EstadoPedido { recibido, enProceso, listo, entregado }

class ItemPedido {
  final String servicioId;
  final String servicioNombre;
  final double cantidad;
  final double precioUnitario;

  const ItemPedido({
    required this.servicioId,
    required this.servicioNombre,
    required this.cantidad,
    required this.precioUnitario,
  });

  double get subtotal => cantidad * precioUnitario;

  factory ItemPedido.fromMap(Map<String, dynamic> map) => ItemPedido(
        servicioId: map['servicioId'] as String,
        servicioNombre: map['servicioNombre'] as String,
        cantidad: (map['cantidad'] as num).toDouble(),
        precioUnitario: (map['precioUnitario'] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'servicioId': servicioId,
        'servicioNombre': servicioNombre,
        'cantidad': cantidad,
        'precioUnitario': precioUnitario,
      };
}

class Pedido {
  final String id;
  final int numero;
  final String clienteId;
  final String clienteNombre;
  final DateTime fechaIngreso;
  final DateTime? fechaEntrega;
  final EstadoPedido estado;
  final List<ItemPedido> items;
  final String? observaciones;

  const Pedido({
    required this.id,
    required this.numero,
    required this.clienteId,
    required this.clienteNombre,
    required this.fechaIngreso,
    this.fechaEntrega,
    required this.estado,
    required this.items,
    this.observaciones,
  });

  /// Formato corto para mostrar al usuario: #0001
  String get folio => '#${numero.toString().padLeft(4, '0')}';

  double get total => items.fold(0, (sum, item) => sum + item.subtotal);

  String get estadoLabel => switch (estado) {
        EstadoPedido.recibido => 'Recibido',
        EstadoPedido.enProceso => 'En proceso',
        EstadoPedido.listo => 'Listo',
        EstadoPedido.entregado => 'Entregado',
      };

  Pedido copyWith({EstadoPedido? estado, DateTime? fechaEntrega}) => Pedido(
        id: id,
        numero: numero,
        clienteId: clienteId,
        clienteNombre: clienteNombre,
        fechaIngreso: fechaIngreso,
        fechaEntrega: fechaEntrega ?? this.fechaEntrega,
        estado: estado ?? this.estado,
        items: items,
        observaciones: observaciones,
      );
}
