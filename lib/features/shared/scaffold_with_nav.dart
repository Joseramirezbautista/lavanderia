import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ScaffoldWithNav extends StatelessWidget {
  final Widget child;

  const ScaffoldWithNav({super.key, required this.child});

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/pedidos')) return 1;
    if (location.startsWith('/clientes')) return 2;
    if (location.startsWith('/servicios')) return 3;
    if (location.startsWith('/corte')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex(context),
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              context.go('/');
            case 1:
              context.go('/pedidos');
            case 2:
              context.go('/clientes');
            case 3:
              context.go('/servicios');
            case 4:
              context.go('/corte');
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long), label: 'Pedidos'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Clientes'),
          NavigationDestination(
              icon: Icon(Icons.local_laundry_service), label: 'Servicios'),
          NavigationDestination(
              icon: Icon(Icons.point_of_sale), label: 'Corte'),
        ],
      ),
    );
  }
}
