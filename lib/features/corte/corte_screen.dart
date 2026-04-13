import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/session/app_session.dart';
import '../../core/utils/corte_pdf.dart';
import '../../data/models/pago.dart';
import '../../data/repositories/pagos_repository.dart';
import '../../core/utils/formatters.dart';

class CorteScreen extends StatefulWidget {
  const CorteScreen({super.key});

  @override
  State<CorteScreen> createState() => _CorteScreenState();
}

class _CorteScreenState extends State<CorteScreen> {
  final _repo = PagosRepository();
  late final TextEditingController _cajonCtrl;
  List<Pago> _pagos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cajonCtrl = TextEditingController(
      text: AppSession.instance.cajonInicial.toStringAsFixed(2),
    );
    _cargar();
    _cajonCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cajonCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final pagos = await _repo.getByFecha(DateTime.now());
    setState(() {
      _pagos = pagos;
      _cargando = false;
    });
  }

  Future<void> _verificar(Pago pago) async {
    await _repo.marcarVerificado(pago.id);
    _cargar();
  }

  double get _cajon => double.tryParse(_cajonCtrl.text) ?? 0;

  List<Pago> _porMetodo(MetodoPago m) =>
      _pagos.where((p) => p.metodo == m).toList();

  double _sumaMetodo(MetodoPago m) =>
      _porMetodo(m).fold(0.0, (s, p) => s + p.monto);

  double _sumaVerificado(MetodoPago m) => _porMetodo(m)
      .where((p) => p.verificado)
      .fold(0.0, (s, p) => s + p.monto);

  double get _totalGenerado => _pagos.fold(0.0, (s, p) => s + p.monto);

  double get _efectivoFisico => _sumaMetodo(MetodoPago.efectivo) - _cajon;

  double get _totalAEntregar =>
      (_efectivoFisico < 0 ? 0 : _efectivoFisico) +
      _sumaVerificado(MetodoPago.transferencia) +
      _sumaMetodo(MetodoPago.tarjeta);

  Future<void> _realizarCorte() async {
    // Confirmar antes de imprimir
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.receipt_long, size: 36),
        title: const Text('Realizar corte'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Se generará el ticket de corte con los datos actuales.'),
            const SizedBox(height: 12),
            _filaResumen('Total generado', formatMoneda(_totalGenerado)),
            _filaResumen('Cajón', formatMoneda(_cajon)),
            _filaResumen('Total a entregar', formatMoneda(_totalAEntregar),
                bold: true),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(false), child: const Text('Cancelar')),
          FilledButton.icon(
            onPressed: () => ctx.pop(true),
            icon: const Icon(Icons.print),
            label: const Text('Imprimir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await imprimirCorte(
      fecha: DateTime.now(),
      totalGenerado: _totalGenerado,
      cajon: _cajon,
      totalAEntregar: _totalAEntregar,
      pagosEfectivo: _porMetodo(MetodoPago.efectivo),
      pagosTransferencia: _porMetodo(MetodoPago.transferencia),
      pagosTarjeta: _porMetodo(MetodoPago.tarjeta),
      efectivoFisico: _efectivoFisico < 0 ? 0 : _efectivoFisico,
      transferenciaVerificada: _sumaVerificado(MetodoPago.transferencia),
      transferenciasPendiente: _sumaMetodo(MetodoPago.transferencia) -
          _sumaVerificado(MetodoPago.transferencia),
      totalTarjeta: _sumaMetodo(MetodoPago.tarjeta),
      usuarioNombre: AppSession.instance.usuarioNombre,
    );
  }

  Widget _filaResumen(String label, String valor, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontWeight:
                        bold ? FontWeight.bold : FontWeight.normal)),
            Text(valor,
                style: TextStyle(
                    fontWeight:
                        bold ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final transferencias = _porMetodo(MetodoPago.transferencia);
    final tarjetas = _porMetodo(MetodoPago.tarjeta);
    final efectivos = _porMetodo(MetodoPago.efectivo);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Corte del día'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargar,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _realizarCorte,
        icon: const Icon(Icons.receipt_long),
        label: const Text('Realizar corte'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Fecha
                  Center(
                    child: Text(
                      formatFecha(DateTime.now()),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: Colors.grey[600]),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── TOTAL GENERADO ───────────────────────────
                  _seccionCard(
                    context,
                    color: Colors.blue.shade50,
                    borderColor: Colors.blue,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('TOTAL GENERADO',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5)),
                            Text('${_pagos.length} pago(s) hoy',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[600])),
                          ],
                        ),
                        Text(
                          formatMoneda(_totalGenerado),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue[700]),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── CAJÓN ────────────────────────────────────
                  _seccionCard(
                    context,
                    color: Colors.amber.shade50,
                    borderColor: Colors.amber[700]!,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.point_of_sale,
                                color: Colors.amber, size: 20),
                            const SizedBox(width: 8),
                            const Text('CAJÓN (fondo para cambios)',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _cajonCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Dinero que queda en cajón',
                            prefixIcon: Icon(Icons.lock_outline),
                            isDense: true,
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── TOTAL A ENTREGAR ─────────────────────────
                  _seccionCard(
                    context,
                    color: Colors.green.shade50,
                    borderColor: Colors.green,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('TOTAL A ENTREGAR',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5)),
                            Text('Total − cajón (${formatMoneda(_cajon)})',
                                style: TextStyle(
                                    fontSize: 11, color: Colors.grey[600])),
                          ],
                        ),
                        Text(
                          formatMoneda(_totalAEntregar),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green[700]),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 8),

                  Text('DESGLOSE',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5)),

                  const SizedBox(height: 12),

                  // ── EFECTIVO ─────────────────────────────────
                  _bloqueMetodo(
                    context,
                    icono: Icons.payments,
                    color: Colors.green,
                    titulo: 'EFECTIVO (físico)',
                    subtitulo: 'Colectado: ${formatMoneda(_sumaMetodo(MetodoPago.efectivo))}'
                        '  |  Cajón: ${formatMoneda(_cajon)}'
                        '  |  Libre: ${formatMoneda(_efectivoFisico < 0 ? 0 : _efectivoFisico)}',
                    total: _efectivoFisico < 0 ? 0 : _efectivoFisico,
                    pagos: efectivos,
                    mostrarVerificar: false,
                    onVerificar: (_) {},
                  ),

                  const SizedBox(height: 12),

                  // ── TRANSFERENCIA ─────────────────────────────
                  _bloqueMetodo(
                    context,
                    icono: Icons.swap_horiz,
                    color: Colors.blue,
                    titulo: 'TRANSFERENCIA',
                    subtitulo: 'Verificado: ${formatMoneda(_sumaVerificado(MetodoPago.transferencia))}'
                        '  |  Pendiente: ${formatMoneda(_sumaMetodo(MetodoPago.transferencia) - _sumaVerificado(MetodoPago.transferencia))}',
                    total: _sumaVerificado(MetodoPago.transferencia),
                    pagos: transferencias,
                    mostrarVerificar: true,
                    onVerificar: _verificar,
                  ),

                  const SizedBox(height: 12),

                  // ── TARJETA ───────────────────────────────────
                  _bloqueMetodo(
                    context,
                    icono: Icons.credit_card,
                    color: Colors.purple,
                    titulo: 'TARJETA (voucher)',
                    subtitulo: 'Total con voucher: ${formatMoneda(_sumaMetodo(MetodoPago.tarjeta))}',
                    total: _sumaMetodo(MetodoPago.tarjeta),
                    pagos: tarjetas,
                    mostrarVerificar: false,
                    onVerificar: (_) {},
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _seccionCard(BuildContext context,
      {required Widget child,
      required Color color,
      required Color borderColor}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: child,
    );
  }

  Widget _bloqueMetodo(
    BuildContext context, {
    required IconData icono,
    required Color color,
    required String titulo,
    required String subtitulo,
    required double total,
    required List<Pago> pagos,
    required bool mostrarVerificar,
    required Function(Pago) onVerificar,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Header del método
          Row(
            children: [
              Icon(icono, color: color, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo,
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: color)),
                    Text(subtitulo,
                        style: TextStyle(
                            fontSize: 10, color: Colors.grey[600])),
                  ],
                ),
              ),
              Text(
                formatMoneda(total),
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: color),
              ),
            ],
          ),

          // Lista de pagos del método
          if (pagos.isNotEmpty) ...[
            const Divider(height: 16),
            ...pagos.map((pago) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(formatFechaHora(pago.fecha),
                                style: const TextStyle(fontSize: 11)),
                            if (pago.nota != null)
                              Text(pago.nota!,
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[600],
                                      fontStyle: FontStyle.italic)),
                          ],
                        ),
                      ),
                      Text(formatMoneda(pago.monto),
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(width: 8),
                      if (mostrarVerificar)
                        pago.verificado
                            ? const Icon(Icons.verified,
                                color: Colors.green, size: 20)
                            : TextButton(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(60, 28),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => onVerificar(pago),
                                child: const Text('Verificar',
                                    style: TextStyle(fontSize: 11)),
                              )
                      else
                        const SizedBox(width: 68),
                    ],
                  ),
                )),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Sin movimientos hoy',
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[500],
                      fontStyle: FontStyle.italic)),
            ),
        ],
        ),
      ),
    );
  }
}
