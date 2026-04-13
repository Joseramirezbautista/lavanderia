import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/cliente.dart';
import '../../data/repositories/clientes_repository.dart';
import 'widgets/cliente_tile.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final _repo = ClientesRepository();
  List<Cliente> _clientes = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final clientes = await _repo.getAll();
    setState(() {
      _clientes = clientes;
      _cargando = false;
    });
  }

  Future<void> _eliminar(Cliente cliente) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: Text('¿Eliminar a ${cliente.nombre}?'),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(false), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => ctx.pop(true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar == true) {
      await _repo.delete(cliente.id);
      _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            context.push('/clientes/nuevo').then((_) => _cargar()),
        child: const Icon(Icons.person_add),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _clientes.isEmpty
              ? const Center(child: Text('No hay clientes registrados'))
              : RefreshIndicator(
                  onRefresh: _cargar,
                  child: ListView.builder(
                    itemCount: _clientes.length,
                    itemBuilder: (context, i) {
                      final cliente = _clientes[i];
                      return ClienteTile(
                        cliente: cliente,
                        onEditar: () => context
                            .push('/clientes/editar', extra: cliente)
                            .then((_) => _cargar()),
                        onEliminar: () => _eliminar(cliente),
                      );
                    },
                  ),
                ),
    );
  }
}
