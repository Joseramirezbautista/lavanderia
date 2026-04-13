/// Estado de sesión en memoria. Se reinicia al cerrar la app.
class AppSession {
  static final AppSession instance = AppSession._();
  AppSession._();

  String? usuarioId;
  String? usuarioNombre;
  double cajonInicial = 0;
  bool cajonConfirmado = false;

  bool get isLoggedIn => usuarioId != null;

  void login({required String id, required String nombre}) {
    usuarioId = id;
    usuarioNombre = nombre;
    cajonConfirmado = false;
    cajonInicial = 0;
  }

  void confirmarCajon(double monto) {
    cajonInicial = monto;
    cajonConfirmado = true;
  }

  void logout() {
    usuarioId = null;
    usuarioNombre = null;
    cajonInicial = 0;
    cajonConfirmado = false;
  }
}
