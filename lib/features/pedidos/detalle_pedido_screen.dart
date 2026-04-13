import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/pago.dart';
import '../../data/models/pedido.dart';
import '../../data/repositories/pagos_repository.dart';
import '../../data/repositories/pedidos_repository.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/comprobante_pdf.dart';
import 'widgets/estado_badge.dart';

class DetallePedidoScreen extends StatefulWidget {
  final Pedido pedido;

  const DetallePedidoScreen({super.key, required this.pedido});

  @override
  State<DetallePedidoScreen> createState() => _DetallePedidoScreenState();
}

class _DetallePedidoScreenState extends State<DetallePedidoScreen> {
  final _pedidosRepo = PedidosRepository();
  final _pagosRepo = PagosRepository();

  late EstadoPedido _estado;
  List<Pago> _pagos = [];
  bool _actualizando = false;

  @override
  void initState() {
    super.initState();
    _estado = widget.pedido.estado;
    _cargarPagos();
  }

  Future<void> _cargarPagos() async {
    final pagos = await _pagosRepo.getByPedido(widget.pedido.id);
    setState(() => _pagos = pagos);
  }

  double get _totalPagado => _pagos.fold(0, (sum, p) => sum + p.monto);
  double get _saldo => widget.pedido.total - _totalPagado;

  Future<void> _cambiarEstado(EstadoPedido nuevoEstado) async {
    // Bloquear entrega si no está liquidado
    if (nuevoEstado == EstadoPedido.entregado && _saldo > 0.001) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.lock, color: Colors.red, size: 36),
          title: const Text('Pago incompleto'),
          content: Text(
            'El pedido tiene un saldo pendiente de ${formatMoneda(_saldo)}.\n\nDebe liquidarse antes de marcarlo como entregado.',
          ),
          actions: [
            TextButton(
                onPressed: () => ctx.pop(), child: const Text('Cerrar')),
            FilledButton(
              onPressed: () {
                ctx.pop();
                _registrarPago();
              },
              child: const Text('Pagar ahora'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => _actualizando = true);
    await _pedidosRepo.updateEstado(widget.pedido.id, nuevoEstado);
    setState(() {
      _estado = nuevoEstado;
      _actualizando = false;
    });
  }

  List<EstadoPedido> get _estadosSiguientes {
    final todos = EstadoPedido.values;
    final idx = todos.indexOf(_estado);
    if (idx < todos.length - 1) return [todos[idx + 1]];
    return [];
  }

  Future<void> _pagarRestante() async {
    var metodo = MetodoPago.efectivo;
    final confirmar = await showDialog<MetodoPago>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Pagar saldo restante'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Monto a cobrar: ${formatMoneda(_saldo)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              DropdownButtonFormField<MetodoPago>(
                value: metodo,
                decoration: const InputDecoration(labelText: 'Método de pago'),
                items: MetodoPago.values
                    .map((m) => DropdownMenuItem(
                          value: m,
                          child: Text(_metodoLabel(m)),
                        ))
                    .toList(),
                onChanged: (v) => setDialog(() => metodo = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => ctx.pop(), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () => ctx.pop(metodo),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );

    if (confirmar != null) {
      await _pagosRepo.registrar(
        pedidoId: widget.pedido.id,
        monto: _saldo,
        metodo: confirmar,
      );
      await _cargarPagos();
    }
  }

  Future<void> _registrarPago() async {
    final montoCtrl = TextEditingController();
    final notaCtrl = TextEditingController();
    var metodo = MetodoPago.efectivo;
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Registrar pago',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Saldo pendiente: ${formatMoneda(_saldo)}',
                  style: TextStyle(
                    color: _saldo <= 0 ? Colors.green : Colors.orange[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: montoCtrl,
                  decoration: const InputDecoration(labelText: 'Monto a abonar'),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  autofocus: true,
                  validator: (v) {
                    final monto = double.tryParse(v ?? '');
                    if (monto == null || monto <= 0) return 'Ingrese un monto válido';
                    if (monto > _saldo + 0.001) return 'Supera el saldo pendiente';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MetodoPago>(
                  value: metodo,
                  decoration: const InputDecoration(labelText: 'Método de pago'),
                  items: MetodoPago.values
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(_metodoLabel(m)),
                          ))
                      .toList(),
                  onChanged: (v) => setModal(() => metodo = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notaCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nota (opcional)'),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => ctx.pop(),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          await _pagosRepo.registrar(
                            pedidoId: widget.pedido.id,
                            monto: double.parse(montoCtrl.text),
                            metodo: metodo,
                            nota: notaCtrl.text.trim().isEmpty
                                ? null
                                : notaCtrl.text.trim(),
                          );
                          if (ctx.mounted) ctx.pop();
                        },
                        child: const Text('Registrar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await _cargarPagos();
  }

  Future<void> _eliminarPago(Pago pago) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar pago'),
        content: Text('¿Eliminar el abono de ${formatMoneda(pago.monto)}?'),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(false), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => ctx.pop(true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar == true) {
      await _pagosRepo.eliminar(pago.id);
      _cargarPagos();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedido = widget.pedido;
    final pagado = _totalPagado;
    final saldo = _saldo;
    final liquidado = saldo <= 0;

    return Scaffold(
      appBar: AppBar(
        title: Text('Pedido ${pedido.folio}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Imprimir comprobante',
            onPressed: () => imprimirComprobante(
              pedido: pedido,
              pagos: _pagos,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info del pedido
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pedido.clienteNombre,
                          style: Theme.of(context).textTheme.titleLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      EstadoBadge(estado: _estado),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Ingreso: ${formatFechaHora(pedido.fechaIngreso)}',
                      style: Theme.of(context).textTheme.bodySmall),
                  if (pedido.fechaEntrega != null)
                    Text(
                        'Entregado: ${formatFechaHora(pedido.fechaEntrega!)}',
                        style: Theme.of(context).textTheme.bodySmall),
                  if (pedido.observaciones != null) ...[
                    const SizedBox(height: 8),
                    Text('Nota: ${pedido.observaciones}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(fontStyle: FontStyle.italic)),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Items
          Text('Items', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...pedido.items.map((item) => ListTile(
                dense: true,
                title: Text(item.servicioNombre),
                subtitle: Text(
                    '${item.cantidad} x ${formatMoneda(item.precioUnitario)}'),
                trailing: Text(formatMoneda(item.subtotal),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              )),
          const Divider(),
          ListTile(
            title: const Text('Total',
                style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: Text(formatMoneda(pedido.total),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ),

          const SizedBox(height: 20),

          // Pagos
          Text('Pagos', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),

          // Resumen de pago
          Card(
            color: liquidado ? Colors.green.shade50 : Colors.orange.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _filaPago('Total del pedido', pedido.total, bold: true),
                  const SizedBox(height: 8),
                  _filaPago('Pagado', pagado, color: Colors.green[700]),
                  const Divider(height: 20),
                  _filaPago(
                    liquidado ? 'Saldo' : 'Resta pagar',
                    saldo.abs(),
                    color: liquidado ? Colors.green[700] : Colors.red[700],
                    bold: true,
                  ),
                  const SizedBox(height: 12),
                  if (liquidado)
                    // Estado: PAGADO
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.green[700],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle, color: Colors.white, size: 18),
                          SizedBox(width: 6),
                          Text('PAGADO',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2)),
                        ],
                      ),
                    )
                  else
                    // Botones: abono parcial o pagar todo
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _registrarPago,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Abonar'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _pagarRestante(),
                            icon: const Icon(Icons.payments, size: 16),
                            label: const Text('Pagar resto'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          // Historial de abonos
          if (_pagos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Historial de abonos',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600, color: Colors.grey[600])),
            const SizedBox(height: 4),
            ..._pagos.map((pago) => ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(_metodoIcono(pago.metodo),
                        size: 16,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  title: Text(formatMoneda(pago.monto),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      '${pago.metodoLabel} · ${formatFechaHora(pago.fecha)}'
                      '${pago.nota != null ? '\n${pago.nota}' : ''}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (pago.metodo == MetodoPago.transferencia)
                        pago.verificado
                            ? const Tooltip(
                                message: 'Verificado',
                                child: Icon(Icons.verified,
                                    color: Colors.green, size: 20))
                            : TextButton(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(60, 28),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () async {
                                  await _pagosRepo
                                      .marcarVerificado(pago.id);
                                  _cargarPagos();
                                },
                                child: const Text('Verificar',
                                    style: TextStyle(fontSize: 11)),
                              ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            size: 20, color: Colors.red),
                        onPressed: () => _eliminarPago(pago),
                      ),
                    ],
                  ),
                )),
          ],

          // Cambio de estado
          if (_estadosSiguientes.isNotEmpty) ...[
            const SizedBox(height: 24),
            ..._estadosSiguientes.map((estado) => FilledButton.icon(
                  onPressed:
                      _actualizando ? null : () => _cambiarEstado(estado),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text('Marcar como: ${_estadoLabel(estado)}'),
                )),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _filaPago(String label, double monto,
      {Color? color, bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      color: color,
      fontSize: bold ? 15 : 14,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(formatMoneda(monto), style: style),
      ],
    );
  }

  String _estadoLabel(EstadoPedido estado) => switch (estado) {
        EstadoPedido.recibido => 'Recibido',
        EstadoPedido.enProceso => 'En proceso',
        EstadoPedido.listo => 'Listo',
        EstadoPedido.entregado => 'Entregado',
      };

  String _metodoLabel(MetodoPago metodo) => switch (metodo) {
        MetodoPago.efectivo => 'Efectivo',
        MetodoPago.transferencia => 'Transferencia',
        MetodoPago.tarjeta => 'Tarjeta',
      };

  IconData _metodoIcono(MetodoPago metodo) => switch (metodo) {
        MetodoPago.efectivo => Icons.payments,
        MetodoPago.transferencia => Icons.swap_horiz,
        MetodoPago.tarjeta => Icons.credit_card,
      };
}
