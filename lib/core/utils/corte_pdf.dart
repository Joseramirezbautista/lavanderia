import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../data/models/pago.dart';
import 'formatters.dart';

Future<void> imprimirCorte({
  required DateTime fecha,
  required double totalGenerado,
  required double cajon,
  required double totalAEntregar,
  required List<Pago> pagosEfectivo,
  required List<Pago> pagosTransferencia,
  required List<Pago> pagosTarjeta,
  required double efectivoFisico,
  required double transferenciaVerificada,
  required double transferenciasPendiente,
  required double totalTarjeta,
  String nombreNegocio = 'Lavandería',
  String? usuarioNombre,
}) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80,
      margin: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // ── Encabezado ──────────────────────────────
          pw.Center(
            child: pw.Text(nombreNegocio,
                style: pw.TextStyle(
                    fontSize: 18, fontWeight: pw.FontWeight.bold)),
          ),
          pw.Center(child: pw.Text('CORTE DEL DÍA')),
          pw.Center(
            child: pw.Text(formatFecha(fecha),
                style: const pw.TextStyle(fontSize: 10)),
          ),
          if (usuarioNombre != null)
            pw.Center(
              child: pw.Text('Cajero: $usuarioNombre',
                  style: const pw.TextStyle(fontSize: 9)),
            ),
          _linea(),

          // ── Total generado ───────────────────────────
          _filaNegrita('TOTAL GENERADO', formatMoneda(totalGenerado)),
          pw.SizedBox(height: 4),
          _fila('  Núm. de pagos',
              '${pagosEfectivo.length + pagosTransferencia.length + pagosTarjeta.length}'),
          _linea(),

          // ── Cajón ────────────────────────────────────
          _filaNegrita('CAJÓN (fondo cambios)', formatMoneda(cajon)),
          _linea(),

          // ── Total a entregar ─────────────────────────
          _filaNegrita('TOTAL A ENTREGAR', formatMoneda(totalAEntregar),
              grande: true),
          _linea(),

          // ── Desglose ─────────────────────────────────
          pw.Text('DESGLOSE POR MÉTODO',
              style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold, fontSize: 10)),
          pw.SizedBox(height: 6),

          // Efectivo
          pw.Text('💵 EFECTIVO (físico)',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
          _fila('  Colectado', formatMoneda(pagosEfectivo.fold(0.0, (s, p) => s + p.monto))),
          _fila('  Cajón', '- ${formatMoneda(cajon)}'),
          _fila('  Libre', formatMoneda(efectivoFisico), bold: true),
          if (pagosEfectivo.isNotEmpty) ...[
            pw.SizedBox(height: 3),
            ...pagosEfectivo.map((p) => _filaPago(p)),
          ],
          pw.SizedBox(height: 6),

          // Transferencia
          pw.Text('🔄 TRANSFERENCIA',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
          _fila('  Verificado', formatMoneda(transferenciaVerificada), bold: true),
          _fila('  Pendiente', formatMoneda(transferenciasPendiente)),
          if (pagosTransferencia.isNotEmpty) ...[
            pw.SizedBox(height: 3),
            ...pagosTransferencia.map((p) => _filaPagoConEstado(p)),
          ],
          pw.SizedBox(height: 6),

          // Tarjeta
          pw.Text('💳 TARJETA (voucher)',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
          _fila('  Total voucher', formatMoneda(totalTarjeta), bold: true),
          if (pagosTarjeta.isNotEmpty) ...[
            pw.SizedBox(height: 3),
            ...pagosTarjeta.map((p) => _filaPago(p)),
          ],

          _linea(),

          // ── Resumen final ────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(border: pw.Border.all()),
            child: pw.Column(
              children: [
                _fila('Efectivo físico', formatMoneda(efectivoFisico)),
                _fila('Transferencia verificada',
                    formatMoneda(transferenciaVerificada)),
                _fila('Tarjeta (voucher)', formatMoneda(totalTarjeta)),
                pw.Divider(thickness: 0.5),
                _filaNegrita(
                    'TOTAL A ENTREGAR', formatMoneda(totalAEntregar),
                    grande: true),
              ],
            ),
          ),

          pw.SizedBox(height: 10),
          _linea(),
          pw.Center(
            child: pw.Text(
              'Corte realizado: ${formatFechaHora(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
        ],
      ),
    ),
  );

  await Printing.layoutPdf(
    onLayout: (_) async => pdf.save(),
    name: 'Corte ${formatFecha(fecha)}',
  );
}

pw.Widget _linea() => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Divider(thickness: 0.5),
    );

pw.Widget _fila(String label, String valor, {bool bold = false}) =>
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label,
            style: pw.TextStyle(
                fontSize: 9,
                fontWeight:
                    bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(valor,
            style: pw.TextStyle(
                fontSize: 9,
                fontWeight:
                    bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ],
    );

pw.Widget _filaNegrita(String label, String valor, {bool grande = false}) =>
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label,
            style: pw.TextStyle(
                fontSize: grande ? 11 : 10,
                fontWeight: pw.FontWeight.bold)),
        pw.Text(valor,
            style: pw.TextStyle(
                fontSize: grande ? 13 : 10,
                fontWeight: pw.FontWeight.bold)),
      ],
    );

pw.Widget _filaPago(Pago p) => pw.Padding(
      padding: const pw.EdgeInsets.only(left: 8, bottom: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(formatFechaHora(p.fecha),
              style: const pw.TextStyle(fontSize: 8)),
          pw.Text(formatMoneda(p.monto),
              style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
    );

pw.Widget _filaPagoConEstado(Pago p) => pw.Padding(
      padding: const pw.EdgeInsets.only(left: 8, bottom: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${formatFechaHora(p.fecha)} ${p.verificado ? "[✓]" : "[?]"}',
            style: const pw.TextStyle(fontSize: 8),
          ),
          pw.Text(formatMoneda(p.monto),
              style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
    );
