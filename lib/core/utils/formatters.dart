import 'package:intl/intl.dart';

final _moneda = NumberFormat.currency(locale: 'es_MX', symbol: 'MX\$');
final _fecha = DateFormat('dd/MM/yyyy', 'es');
final _fechaHora = DateFormat('dd/MM/yyyy HH:mm', 'es');

String formatMoneda(double monto) => _moneda.format(monto);
String formatFecha(DateTime fecha) => _fecha.format(fecha);
String formatFechaHora(DateTime fecha) => _fechaHora.format(fecha);
