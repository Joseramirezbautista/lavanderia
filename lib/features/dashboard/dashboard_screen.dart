import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/session/app_session.dart';
import '../../data/models/pedido.dart';
import '../../data/repositories/pedidos_repository.dart';
import '../../core/utils/formatters.dart';
import 'widgets/resumen_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repo = PedidosRepository();
  List<Pedido> _pedidos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final pedidos = await _repo.getAll();
    setState(() {
      _pedidos = pedidos;
      _cargando = false;
    });
  }

  int _contarEstado(EstadoPedido estado) =>
      _pedidos.where((p) => p.estado == estado).length;

  double get _ingresoHoy {
    final hoy = DateTime.now();
    return _pedidos
        .where((p) =>
            p.estado == EstadoPedido.entregado &&
            p.fechaEntrega != null &&
            p.fechaEntrega!.day == hoy.day &&
            p.fechaEntrega!.month == hoy.month &&
            p.fechaEntrega!.year == hoy.year)
        .fold(0.0, (sum, p) => sum + p.total);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lavanderia'),
        actions: [
          PopupMenuButton(
            icon: CircleAvatar(
              radius: 15,
              child: Text(
                AppSession.instance.usuarioNombre?[0].toUpperCase() ?? 'U',
                style: const TextStyle(fontSize: 13),
              ),
            ),
            itemBuilder: (ctx) => <PopupMenuEntry>[
              PopupMenuItem(
                enabled: false,
                child: Text(AppSession.instance.usuarioNombre ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                  value: 'logout', child: Text('Cerrar sesión')),
            ],
            onSelected: (v) {
              if (v == 'logout') {
                AppSession.instance.logout();
                context.go('/login');
              }
            },
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Resumen',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ResumenCard(
                    titulo: 'Ingresos hoy',
                    valor: formatMoneda(_ingresoHoy),
                    icono: Icons.attach_money,
                    color: Colors.green,
                    centrado: true,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ResumenCard(
                          titulo: 'En proceso',
                          valor: '${_contarEstado(EstadoPedido.enProceso)}',
                          icono: Icons.local_laundry_service,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ResumenCard(
                          titulo: 'Listos',
                          valor: '${_contarEstado(EstadoPedido.listo)}',
                          icono: Icons.check_circle,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ResumenCard(
                    titulo: 'Total pedidos',
                    valor: '${_pedidos.length}',
                    icono: Icons.receipt_long,
                    color: Colors.purple,
                    centrado: true,
                  ),
                  const SizedBox(height: 24),
                  Text('Accesos rapidos',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () =>
                        context.push('/pedidos/nuevo').then((_) => _cargar()),
                    icon: const Icon(Icons.add),
                    label: const Text('Nuevo pedido'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/pedidos'),
                    icon: const Icon(Icons.list),
                    label: const Text('Ver todos los pedidos'),
                  ),
                ],
              ),
            ),
    );
  }
}
