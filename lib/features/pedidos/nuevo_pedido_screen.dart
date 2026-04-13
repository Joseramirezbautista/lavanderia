import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/cliente.dart';
import '../../data/models/pago.dart';
import '../../data/models/pedido.dart';
import '../../data/models/servicio.dart';
import '../../data/repositories/clientes_repository.dart';
import '../../data/repositories/servicios_repository.dart';
import '../../data/repositories/pedidos_repository.dart';
import '../../data/repositories/pagos_repository.dart';
import '../../core/utils/formatters.dart';

class NuevoPedidoScreen extends StatefulWidget {
  const NuevoPedidoScreen({super.key});

  @override
  State<NuevoPedidoScreen> createState() => _NuevoPedidoScreenState();
}

class _NuevoPedidoScreenState extends State<NuevoPedidoScreen> {
  final _clientesRepo = ClientesRepository();
  final _serviciosRepo = ServiciosRepository();
  final _pedidosRepo = PedidosRepository();
  final _pagosRepo = PagosRepository();
  final _obsCtrl = TextEditingController();
  final _abonoCtrl = TextEditingController();
  final _buscarCtrl = TextEditingController();

  List<Servicio> _servicios = [];
  List<Cliente> _resultadosBusqueda = [];
  Cliente? _clienteSeleccionado;
  final List<ItemPedido> _items = [];
  MetodoPago _metodoPago = MetodoPago.efectivo;
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _obsCtrl.dispose();
    _abonoCtrl.dispose();
    _buscarCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final servicios = await _serviciosRepo.getAll();
    setState(() {
      _servicios = servicios;
      _cargando = false;
    });
  }

  Future<void> _buscarCliente(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _resultadosBusqueda = []);
      return;
    }
    final resultados = await _clientesRepo.buscar(query.trim());
    setState(() => _resultadosBusqueda = resultados);
  }

  void _seleccionarCliente(Cliente cliente) {
    setState(() {
      _clienteSeleccionado = cliente;
      _resultadosBusqueda = [];
      _buscarCtrl.clear();
    });
  }

  void _limpiarCliente() {
    setState(() {
      _clienteSeleccionado = null;
      _buscarCtrl.clear();
      _resultadosBusqueda = [];
    });
  }

  double get _total => _items.fold(0, (sum, item) => sum + item.subtotal);

  double get _abono {
    final v = double.tryParse(_abonoCtrl.text) ?? 0;
    return v.clamp(0, _total);
  }

  double get _saldo => _total - _abono;

  Future<void> _nuevoClienteRapido() async {
    final nombreCtrl = TextEditingController();
    final telefonoCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final cliente = await showDialog<Cliente>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo cliente'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
                autofocus: true,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Ingrese el nombre' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: telefonoCtrl,
                decoration: const InputDecoration(labelText: 'Teléfono'),
                keyboardType: TextInputType.phone,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Ingrese el teléfono' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final nuevo = await _clientesRepo.create(
                nombre: nombreCtrl.text.trim(),
                telefono: telefonoCtrl.text.trim(),
              );
              if (ctx.mounted) ctx.pop(nuevo);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (cliente != null) {
      setState(() => _clienteSeleccionado = cliente);
    }
  }

  void _agregarServicio(Servicio servicio) {
    showDialog(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController(text: '1');
        return AlertDialog(
          title: Text(servicio.nombre),
          content: TextFormField(
            controller: ctrl,
            decoration: InputDecoration(
              labelText: 'Cantidad (${servicio.unidadLabel})',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
          ),
          actions: [
            TextButton(
                onPressed: () => ctx.pop(), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final cantidad = double.tryParse(ctrl.text) ?? 0;
                if (cantidad > 0) {
                  setState(() {
                    _items.add(ItemPedido(
                      servicioId: servicio.id,
                      servicioNombre: servicio.nombre,
                      cantidad: cantidad,
                      precioUnitario: servicio.precio,
                    ));
                  });
                }
                ctx.pop();
              },
              child: const Text('Agregar'),
            ),
          ],
        );
      },
    );
  }

  void _pagarTotal() {
    setState(() => _abonoCtrl.text = _total.toStringAsFixed(2));
  }

  Future<void> _guardar() async {
    if (_clienteSeleccionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seleccione un cliente')));
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Agregue al menos un servicio')));
      return;
    }
    setState(() => _guardando = true);

    final pedido = await _pedidosRepo.create(
      clienteId: _clienteSeleccionado!.id,
      clienteNombre: _clienteSeleccionado!.nombre,
      items: _items,
      observaciones:
          _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
    );

    // Registrar abono si el cliente dejó algo
    if (_abono > 0) {
      await _pagosRepo.registrar(
        pedidoId: pedido.id,
        monto: _abono,
        metodo: _metodoPago,
      );
    }

    if (mounted) {
      context.pop();
      context.push('/pedidos/detalle', extra: pedido);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hayItems = _items.isNotEmpty;
    final liquidado = hayItems && _saldo <= 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo pedido')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ── Cliente ──────────────────────────────────────
                Row(
                  children: [
                    Text('Cliente',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _nuevoClienteRapido,
                      icon: const Icon(Icons.person_add, size: 18),
                      label: const Text('Nuevo cliente'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Cliente seleccionado
                if (_clienteSeleccionado != null)
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(
                            _clienteSeleccionado!.nombre[0].toUpperCase()),
                      ),
                      title: Text(_clienteSeleccionado!.nombre,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${_clienteSeleccionado!.folio} · ${_clienteSeleccionado!.telefono}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _limpiarCliente,
                      ),
                    ),
                  )
                else ...[
                  // Buscador
                  TextField(
                    controller: _buscarCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Buscar por ID, nombre o teléfono',
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Ej: 1, 0001, Juan...',
                    ),
                    onChanged: _buscarCliente,
                  ),
                  if (_resultadosBusqueda.isNotEmpty)
                    Card(
                      margin: const EdgeInsets.only(top: 4),
                      child: Column(
                        children: _resultadosBusqueda
                            .map((c) => ListTile(
                                  leading: CircleAvatar(
                                    child: Text(c.nombre[0].toUpperCase()),
                                  ),
                                  title: Text(c.nombre),
                                  subtitle: Text(
                                      '${c.folio} · ${c.telefono}'),
                                  onTap: () => _seleccionarCliente(c),
                                ))
                            .toList(),
                      ),
                    ),
                  if (_resultadosBusqueda.isEmpty &&
                      _buscarCtrl.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('No se encontraron clientes',
                          style: TextStyle(color: Colors.grey[600])),
                    ),
                ],

                const SizedBox(height: 20),

                // ── Servicios ────────────────────────────────────
                Text('Servicios',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: _servicios
                      .map((s) => ActionChip(
                            label: Text(
                                '${s.nombre} (${formatMoneda(s.precio)}/${s.unidadLabel})'),
                            avatar: const Icon(Icons.add, size: 16),
                            onPressed: () => _agregarServicio(s),
                          ))
                      .toList(),
                ),

                if (hayItems) ...[
                  const SizedBox(height: 20),
                  Text('Items agregados',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  ..._items.asMap().entries.map((e) {
                    final item = e.value;
                    return ListTile(
                      dense: true,
                      title: Text(item.servicioNombre),
                      subtitle: Text(
                          '${item.cantidad} x ${formatMoneda(item.precioUnitario)}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(formatMoneda(item.subtotal),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () =>
                                setState(() => _items.removeAt(e.key)),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(),
                  ListTile(
                    title: const Text('Total',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    trailing: Text(formatMoneda(_total),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],

                const SizedBox(height: 20),

                // ── Pago inicial ─────────────────────────────────
                Text('Pago inicial',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _abonoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Abono del cliente',
                          prefixIcon: Icon(Icons.payments),
                          hintText: '0.00',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: hayItems ? _pagarTotal : null,
                      child: const Text('Total'),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                DropdownButtonFormField<MetodoPago>(
                  value: _metodoPago,
                  decoration: const InputDecoration(
                    labelText: 'Método de pago',
                    prefixIcon: Icon(Icons.credit_card),
                  ),
                  items: MetodoPago.values
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(_metodoLabel(m)),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _metodoPago = v!),
                ),

                if (hayItems && _abono > 0) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: liquidado
                        ? Colors.green.shade50
                        : Colors.orange.shade50,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Column(
                        children: [
                          _fila('Total', formatMoneda(_total)),
                          _fila('Abono', formatMoneda(_abono),
                              color: Colors.green[700]),
                          const Divider(height: 16),
                          _fila(
                            liquidado ? 'Liquidado' : 'Resta',
                            formatMoneda(_saldo),
                            color: liquidado
                                ? Colors.green[700]
                                : Colors.red[700],
                            bold: true,
                          ),
                          if (liquidado) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle,
                                    color: Colors.green[700], size: 16),
                                const SizedBox(width: 4),
                                Text('Pedido liquidado',
                                    style: TextStyle(
                                        color: Colors.green[700],
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // ── Observaciones ────────────────────────────────
                TextFormField(
                  controller: _obsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones (opcional)',
                    prefixIcon: Icon(Icons.note),
                  ),
                  maxLines: 2,
                ),

                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const CircularProgressIndicator()
                      : const Text('Crear pedido'),
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }

  Widget _fila(String label, String valor,
      {Color? color, bool bold = false}) {
    final style = TextStyle(
      color: color,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      fontSize: bold ? 15 : 14,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label, style: style), Text(valor, style: style)],
    );
  }

  String _metodoLabel(MetodoPago m) => switch (m) {
        MetodoPago.efectivo => 'Efectivo',
        MetodoPago.transferencia => 'Transferencia',
        MetodoPago.tarjeta => 'Tarjeta',
      };
}
