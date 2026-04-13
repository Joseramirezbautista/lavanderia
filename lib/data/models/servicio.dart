enum UnidadServicio { kg, prenda, par }

class Servicio {
  final String id;
  final String nombre;
  final double precio;
  final UnidadServicio unidad;

  const Servicio({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.unidad,
  });

  factory Servicio.fromMap(Map<String, dynamic> map) => Servicio(
        id: map['id'] as String,
        nombre: map['nombre'] as String,
        precio: (map['precio'] as num).toDouble(),
        unidad: UnidadServicio.values[map['unidad'] as int],
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'nombre': nombre,
        'precio': precio,
        'unidad': unidad.index,
      };

  String get unidadLabel => switch (unidad) {
        UnidadServicio.kg => 'kg',
        UnidadServicio.prenda => 'prenda',
        UnidadServicio.par => 'par',
      };
}
