import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/servicio.dart';
import '../../data/repositories/servicios_repository.dart';
import '../../core/utils/formatters.dart';

class ServiciosScreen extends StatefulWidget {
  const ServiciosScreen({super.key});

  @override
  State<ServiciosScreen> createState() => _ServiciosScreenState();
}

class _ServiciosScreenState extends State<ServiciosScreen> {
  final _repo = ServiciosRepository();
  List<Servicio> _servicios = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final servicios = await _repo.getAll();
    setState(() {
      _servicios = servicios;
      _cargando = false;
    });
  }

  void _mostrarFormulario({Servicio? servicio}) {
    final nombreCtrl = TextEditingController(text: servicio?.nombre);
    final precioCtrl =
        TextEditingController(text: servicio?.precio.toString() ?? '');
    var unidad = servicio?.unidad ?? UnidadServicio.kg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                servicio == null ? 'Nuevo servicio' : 'Editar servicio',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: precioCtrl,
                decoration: const InputDecoration(labelText: 'Precio'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<UnidadServicio>(
                value: unidad,
                decoration: const InputDecoration(labelText: 'Unidad'),
                items: UnidadServicio.values
                    .map((u) => DropdownMenuItem(
                          value: u,
                          child: Text(u.name),
                        ))
                    .toList(),
                onChanged: (v) => setModalState(() => unidad = v!),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  final nombre = nombreCtrl.text.trim();
                  final precio = double.tryParse(precioCtrl.text) ?? 0;
                  if (nombre.isEmpty || precio <= 0) return;
                  if (servicio == null) {
                    await _repo.create(
                        nombre: nombre, precio: precio, unidad: unidad);
                  } else {
                    await _repo.update(Servicio(
                      id: servicio.id,
                      nombre: nombre,
                      precio: precio,
                      unidad: unidad,
                    ));
                  }
                  if (ctx.mounted) ctx.pop();
                  _cargar();
                },
                child: const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _eliminar(Servicio servicio) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar servicio'),
        content: Text('¿Eliminar "${servicio.nombre}"?'),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(false), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => ctx.pop(true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar == true) {
      await _repo.delete(servicio.id);
      _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Servicios')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _mostrarFormulario(),
        child: const Icon(Icons.add),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _servicios.length,
              itemBuilder: (context, i) {
                final s = _servicios[i];
                return ListTile(
                  leading: const Icon(Icons.local_laundry_service),
                  title: Text(s.nombre),
                  subtitle:
                      Text('${formatMoneda(s.precio)} / ${s.unidadLabel}'),
                  trailing: PopupMenuButton(
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(
                          value: 'editar', child: Text('Editar')),
                      const PopupMenuItem(
                          value: 'eliminar', child: Text('Eliminar')),
                    ],
                    onSelected: (v) {
                      if (v == 'editar') _mostrarFormulario(servicio: s);
                      if (v == 'eliminar') _eliminar(s);
                    },
                  ),
                );
              },
            ),
    );
  }
}
