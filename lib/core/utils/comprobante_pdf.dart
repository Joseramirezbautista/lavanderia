import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../data/models/pago.dart';
import '../../data/models/pedido.dart';
import 'formatters.dart';

Future<void> imprimirComprobante({
  required Pedido pedido,
  required List<Pago> pagos,
  String nombreNegocio = 'Lavandería',
}) async {
  final pdf = pw.Document();

  final totalPagado = pagos.fold(0.0, (s, p) => s + p.monto);
  final saldo = pedido.total - totalPagado;
  final liquidado = saldo <= 0.001;

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80,
      margin: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Encabezado
          pw.Center(
            child: pw.Text(
              nombreNegocio,
              style: pw.TextStyle(
                  fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Center(child: pw.Text('Comprobante de pedido')),
          pw.SizedBox(height: 6),
          _linea(),

          // Folio y fecha
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Folio: ${pedido.folio}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text(formatFecha(pedido.fechaIngreso)),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text('Cliente: ${pedido.clienteNombre}'),
          if (pedido.observaciones != null)
            pw.Text('Nota: ${pedido.observaciones}',
                style: const pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 6),
          _linea(),

          // Items
          pw.Text('SERVICIOS',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
          pw.SizedBox(height: 4),
          ...pedido.items.map(
            (item) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      '${item.servicioNombre}\n  ${item.cantidad} x ${formatMoneda(item.precioUnitario)}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
                  pw.Text(formatMoneda(item.subtotal),
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                ],
              ),
            ),
          ),
          _linea(),

          // Totales
          _filaPdf('TOTAL', formatMoneda(pedido.total), bold: true),
          _filaPdf('Pagado', formatMoneda(totalPagado)),
          _filaPdf(
            liquidado ? 'Saldo' : 'RESTA PAGAR',
            formatMoneda(saldo.abs()),
            bold: !liquidado,
          ),
          pw.SizedBox(height: 6),

          // Estado de pago
          pw.Center(
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                liquidado ? '✓ PAGADO' : '⚠ PENDIENTE DE PAGO',
                style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, fontSize: 11),
              ),
            ),
          ),

          // Historial de pagos
          if (pagos.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            _linea(),
            pw.Text('ABONOS',
                style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.SizedBox(height: 4),
            ...pagos.map(
              (p) => pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    '${p.metodoLabel} · ${formatFechaHora(p.fecha)}',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                  pw.Text(formatMoneda(p.monto),
                      style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
            ),
          ],

          pw.SizedBox(height: 12),
          _linea(),
          pw.Center(
            child: pw.Text('¡Gracias por su preferencia!',
                style: const pw.TextStyle(fontSize: 9)),
          ),
        ],
      ),
    ),
  );

  await Printing.layoutPdf(
    onLayout: (_) async => pdf.save(),
    name: 'Pedido ${pedido.folio}',
  );
}

pw.Widget _linea() => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Divider(thickness: 0.5),
    );

pw.Widget _filaPdf(String label, String valor, {bool bold = false}) =>
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label,
            style: pw.TextStyle(
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                fontSize: 10)),
        pw.Text(valor,
            style: pw.TextStyle(
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                fontSize: 10)),
      ],
    );
