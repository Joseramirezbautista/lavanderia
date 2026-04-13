class Cliente {
  final String id;
  final int numero;
  final String nombre;
  final String telefono;
  final String? direccion;

  const Cliente({
    required this.id,
    required this.numero,
    required this.nombre,
    required this.telefono,
    this.direccion,
  });

  String get folio => '#${numero.toString().padLeft(4, '0')}';

  factory Cliente.fromMap(Map<String, dynamic> map) => Cliente(
        id: map['id'] as String,
        numero: (map['numero'] as int?) ?? 0,
        nombre: map['nombre'] as String,
        telefono: map['telefono'] as String,
        direccion: map['direccion'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'numero': numero,
        'nombre': nombre,
        'telefono': telefono,
        'direccion': direccion,
      };

  Cliente copyWith({
    String? nombre,
    String? telefono,
    String? direccion,
  }) =>
      Cliente(
        id: id,
        numero: numero,
        nombre: nombre ?? this.nombre,
        telefono: telefono ?? this.telefono,
        direccion: direccion ?? this.direccion,
      );
}
