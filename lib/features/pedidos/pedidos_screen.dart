import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/pedido.dart';
import '../../data/repositories/pedidos_repository.dart';
import 'widgets/estado_badge.dart';
import '../../core/utils/formatters.dart';

class PedidosScreen extends StatefulWidget {
  const PedidosScreen({super.key});

  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> {
  final _repo = PedidosRepository();
  List<Pedido> _pedidos = [];
  bool _cargando = true;
  EstadoPedido? _filtro;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final pedidos = _filtro != null
        ? await _repo.getByEstado(_filtro!)
        : await _repo.getAll();
    setState(() {
      _pedidos = pedidos;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedidos'),
        actions: [
          PopupMenuButton<EstadoPedido?>(
            icon: const Icon(Icons.filter_list),
            initialValue: _filtro,
            onSelected: (v) {
              setState(() {
                _filtro = v;
                _cargando = true;
              });
              _cargar();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: null, child: Text('Todos')),
              const PopupMenuItem(
                  value: EstadoPedido.recibido, child: Text('Recibidos')),
              const PopupMenuItem(
                  value: EstadoPedido.enProceso, child: Text('En proceso')),
              const PopupMenuItem(
                  value: EstadoPedido.listo, child: Text('Listos')),
              const PopupMenuItem(
                  value: EstadoPedido.entregado, child: Text('Entregados')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            context.push('/pedidos/nuevo').then((_) => _cargar()),
        child: const Icon(Icons.add),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _pedidos.isEmpty
              ? const Center(child: Text('No hay pedidos'))
              : RefreshIndicator(
                  onRefresh: _cargar,
                  child: ListView.builder(
                    itemCount: _pedidos.length,
                    itemBuilder: (context, i) {
                      final pedido = _pedidos[i];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        child: ListTile(
                          title: Text(pedido.clienteNombre),
                          subtitle: Text('${pedido.folio} · ${formatFecha(pedido.fechaIngreso)}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              EstadoBadge(estado: pedido.estado),
                              const SizedBox(height: 4),
                              Text(
                                formatMoneda(pedido.total),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          onTap: () => context
                              .push('/pedidos/detalle', extra: pedido)
                              .then((_) => _cargar()),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
