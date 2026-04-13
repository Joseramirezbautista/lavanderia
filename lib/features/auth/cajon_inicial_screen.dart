import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/session/app_session.dart';
import '../../core/utils/formatters.dart';

class CajonInicialScreen extends StatefulWidget {
  const CajonInicialScreen({super.key});

  @override
  State<CajonInicialScreen> createState() => _CajonInicialScreenState();
}

class _CajonInicialScreenState extends State<CajonInicialScreen> {
  final _montoCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _montoCtrl.dispose();
    super.dispose();
  }

  double get _monto => double.tryParse(_montoCtrl.text) ?? 0;

  void _continuar() {
    AppSession.instance.confirmarCajon(_monto);
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSession.instance;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Saludo
                CircleAvatar(
                  radius: 36,
                  child: Text(
                    session.usuarioNombre?[0].toUpperCase() ?? 'U',
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '¡Hola, ${session.usuarioNombre}!',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Antes de comenzar, ingresa el dinero\nque tienes en el cajón para cambios.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600]),
                ),

                const SizedBox(height: 40),

                // Ícono cajón
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 2),
                  ),
                  child: const Icon(Icons.point_of_sale,
                      size: 48, color: Colors.amber),
                ),

                const SizedBox(height: 24),

                Text(
                  'Dinero en cajón',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _montoCtrl,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.attach_money),
                    labelText: 'Monto inicial en cajón',
                    hintText: '0.00',
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                  onChanged: (_) => setState(() {}),
                  autofocus: true,
                ),

                const SizedBox(height: 16),

                // Preview
                if (_monto > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle,
                            color: Colors.green, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Cajón inicial: ${formatMoneda(_monto)}',
                          style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 32),

                FilledButton.icon(
                  onPressed: _continuar,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Comenzar el día'),
                ),

                const SizedBox(height: 12),

                TextButton(
                  onPressed: () {
                    AppSession.instance.logout();
                    context.go('/login');
                  },
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
