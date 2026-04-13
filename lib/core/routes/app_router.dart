import 'package:go_router/go_router.dart';
import '../../core/session/app_session.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/cajon_inicial_screen.dart';
import '../../features/shared/scaffold_with_nav.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/clientes/clientes_screen.dart';
import '../../features/clientes/cliente_form_screen.dart';
import '../../features/pedidos/pedidos_screen.dart';
import '../../features/pedidos/nuevo_pedido_screen.dart';
import '../../features/pedidos/detalle_pedido_screen.dart';
import '../../features/servicios/servicios_screen.dart';
import '../../features/corte/corte_screen.dart';
import '../../data/models/cliente.dart';
import '../../data/models/pedido.dart';

final appRouter = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) {
    final session = AppSession.instance;
    final loc = state.matchedLocation;

    // Si no está logeado, forzar login
    if (!session.isLoggedIn && loc != '/login') return '/login';

    // Si está logeado pero no confirmó cajón, forzar cajón
    if (session.isLoggedIn && !session.cajonConfirmado && loc != '/cajon-inicial') {
      return '/cajon-inicial';
    }

    // Si ya está logeado y quiere ir a login, redirigir a inicio
    if (session.isLoggedIn && session.cajonConfirmado && loc == '/login') {
      return '/';
    }

    return null;
  },
  routes: [
    // ── Sin nav bar ───────────────────────────────────
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/cajon-inicial',
      builder: (context, state) => const CajonInicialScreen(),
    ),

    // ── Con nav bar (shell) ───────────────────────────
    ShellRoute(
      builder: (context, state, child) => ScaffoldWithNav(child: child),
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/pedidos',
          builder: (context, state) => const PedidosScreen(),
          routes: [
            GoRoute(
              path: 'nuevo',
              builder: (context, state) => const NuevoPedidoScreen(),
            ),
            GoRoute(
              path: 'detalle',
              builder: (context, state) =>
                  DetallePedidoScreen(pedido: state.extra as Pedido),
            ),
          ],
        ),
        GoRoute(
          path: '/clientes',
          builder: (context, state) => const ClientesScreen(),
          routes: [
            GoRoute(
              path: 'nuevo',
              builder: (context, state) => const ClienteFormScreen(),
            ),
            GoRoute(
              path: 'editar',
              builder: (context, state) =>
                  ClienteFormScreen(cliente: state.extra as Cliente),
            ),
          ],
        ),
        GoRoute(
          path: '/servicios',
          builder: (context, state) => const ServiciosScreen(),
        ),
        GoRoute(
          path: '/corte',
          builder: (context, state) => const CorteScreen(),
        ),
      ],
    ),
  ],
);
