import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  DatabaseHelper._();

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'lavanderia.db');
    return openDatabase(
      path,
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _crearTablaPagos(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pagos (
        id TEXT PRIMARY KEY,
        pedidoId TEXT NOT NULL,
        monto REAL NOT NULL,
        fecha TEXT NOT NULL,
        metodo INTEGER NOT NULL,
        nota TEXT,
        verificado INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (pedidoId) REFERENCES pedidos(id)
      )
    ''');
  }

  Future<void> _crearTablaUsuarios(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS usuarios (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        usuario TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL
      )
    ''');
    // Usuario por defecto
    await db.insert('usuarios', {
      'id': '1',
      'nombre': 'Administrador',
      'usuario': 'admin',
      'password': '1234',
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _crearTablaPagos(db);
    }
    if (oldVersion < 3) {
      await db.execute(
          'ALTER TABLE pedidos ADD COLUMN numero INTEGER NOT NULL DEFAULT 0');
      final pedidos = await db.query('pedidos', orderBy: 'fechaIngreso ASC');
      for (int i = 0; i < pedidos.length; i++) {
        await db.update('pedidos', {'numero': i + 1},
            where: 'id = ?', whereArgs: [pedidos[i]['id']]);
      }
    }
    if (oldVersion < 4) {
      await db.execute(
          'ALTER TABLE clientes ADD COLUMN numero INTEGER NOT NULL DEFAULT 0');
      final clientes = await db.query('clientes', orderBy: 'rowid ASC');
      for (int i = 0; i < clientes.length; i++) {
        await db.update('clientes', {'numero': i + 1},
            where: 'id = ?', whereArgs: [clientes[i]['id']]);
      }
    }
    if (oldVersion < 5) {
      await db.execute(
          'ALTER TABLE pagos ADD COLUMN verificado INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 6) {
      await _crearTablaUsuarios(db);
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE clientes (
        id TEXT PRIMARY KEY,
        numero INTEGER NOT NULL DEFAULT 0,
        nombre TEXT NOT NULL,
        telefono TEXT NOT NULL,
        direccion TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE servicios (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        precio REAL NOT NULL,
        unidad INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE pedidos (
        id TEXT PRIMARY KEY,
        numero INTEGER NOT NULL DEFAULT 0,
        clienteId TEXT NOT NULL,
        clienteNombre TEXT NOT NULL,
        fechaIngreso TEXT NOT NULL,
        fechaEntrega TEXT,
        estado INTEGER NOT NULL,
        observaciones TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE items_pedido (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pedidoId TEXT NOT NULL,
        servicioId TEXT NOT NULL,
        servicioNombre TEXT NOT NULL,
        cantidad REAL NOT NULL,
        precioUnitario REAL NOT NULL,
        FOREIGN KEY (pedidoId) REFERENCES pedidos(id)
      )
    ''');

    await _crearTablaPagos(db);
    await _crearTablaUsuarios(db);

    await db.insert('servicios', {
      'id': '1',
      'nombre': 'Lavado y secado',
      'precio': 5.0,
      'unidad': 0,
    });
    await db.insert('servicios', {
      'id': '2',
      'nombre': 'Planchado',
      'precio': 3.0,
      'unidad': 1,
    });
    await db.insert('servicios', {
      'id': '3',
      'nombre': 'Lavado en seco',
      'precio': 8.0,
      'unidad': 1,
    });
  }
}
