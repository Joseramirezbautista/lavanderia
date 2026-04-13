enum MetodoPago { efectivo, transferencia, tarjeta }

class Pago {
  final String id;
  final String pedidoId;
  final double monto;
  final DateTime fecha;
  final MetodoPago metodo;
  final String? nota;
  final bool verificado;

  const Pago({
    required this.id,
    required this.pedidoId,
    required this.monto,
    required this.fecha,
    required this.metodo,
    this.nota,
    this.verificado = false,
  });

  String get metodoLabel => switch (metodo) {
        MetodoPago.efectivo => 'Efectivo',
        MetodoPago.transferencia => 'Transferencia',
        MetodoPago.tarjeta => 'Tarjeta',
      };

  factory Pago.fromMap(Map<String, dynamic> map) => Pago(
        id: map['id'] as String,
        pedidoId: map['pedidoId'] as String,
        monto: (map['monto'] as num).toDouble(),
        fecha: DateTime.parse(map['fecha'] as String),
        metodo: MetodoPago.values[map['metodo'] as int],
        nota: map['nota'] as String?,
        verificado: map['verificado'] == true || map['verificado'] == 1,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'pedidoId': pedidoId,
        'monto': monto,
        'fecha': fecha.toIso8601String(),
        'metodo': metodo.index,
        'nota': nota,
        'verificado': verificado ? 1 : 0,
      };
}
