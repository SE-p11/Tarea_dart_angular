// ============================================================================
// 1. IMPORTACIÓN DE LIBRERÍAS Y DEPENDENCIAS
// ============================================================================
import 'dart:convert'; // Permite codificar y decodificar datos en formato JSON

import 'package:shelf/shelf.dart'; // Núcleo para manejar peticiones (Request) y respuestas (Response) HTTP
import 'package:shelf/shelf_io.dart'
    as io; // Permite levantar el servidor web en un host y puerto local
import 'package:shelf_cors_headers/shelf_cors_headers.dart'; // Habilita permisos CORS para conectar el Frontend (Angular)
import 'package:sqlite3/sqlite3.dart'; // Driver para crear y gestionar la base de datos local SQLite

// Variable global de inicialización tardía ('late') que mantendrá abierta
// la conexión con el archivo de base de datos durante toda la ejecución.
late final Database _db;

// ============================================================================
// 2. INICIALIZACIÓN DE LA BASE DE DATOS (SQLite)
// ============================================================================
void _initDb() {
  // Abre el archivo 'crud.db' en la raíz del proyecto; si no existe, lo crea automáticamente.
  _db = sqlite3.open('crud.db');

  // Ejecuta la sentencia SQL para crear la tabla 'items' solo si aún no existe.
  // - id: Llave primaria numérica que aumenta automáticamente con cada registro.
  // - title: Campo de texto obligatorio (NOT NULL) para el nombre de la tarea.
  _db.execute('''
    CREATE TABLE IF NOT EXISTS items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL
    );
  ''');

  // Consulta cuántos registros existen actualmente en la tabla.
  final count =
      _db.select('SELECT COUNT(*) AS total FROM items').first['total'] as int;

  // Si la tabla está completamente vacía (primera ejecución), inserta dos registros de ejemplo.
  if (count == 0) {
    _db.execute(
      "INSERT INTO items (title) VALUES ('Configurar proyecto'), ('Conectar SQLite en Dart');",
    );
  }
}

// ============================================================================
// 3. CONSULTA DE DATOS Y FORMATEO DE RESPUESTAS
// ============================================================================

// Obtiene todos los registros de la tabla 'items' ordenados por ID de menor a mayor
// y transforma cada fila de SQLite en un Mapa clave-valor compatible con JSON.
List<Map<String, Object>> _getAllItems() {
  final result = _db.select('SELECT id, title FROM items ORDER BY id ASC');
  return result
      .map((row) => {'id': row['id'] as int, 'title': row['title'] as String})
      .toList();
}

// Función auxiliar que construye una respuesta HTTP estandarizada:
// recibe el código de estado (200, 201, 400, 404, etc.), convierte el cuerpo a texto JSON
// y añade la cabecera 'Content-Type' para que el cliente sepa interpretar los datos.
Response _json(int status, Object body) => Response(
  status,
  body: jsonEncode(body),
  headers: {'Content-Type': 'application/json'},
);

// ============================================================================
// 4. MANEJADOR PRINCIPAL DE RUTAS Y OPERACIONES CRUD
// ============================================================================
Future<Response> _handler(Request req) async {
  // Divide la URL en segmentos (ej. '/items/1' se convierte en ['items', '1'])
  final segments = req.url.pathSegments;

  // Validación inicial: si la ruta está vacía o no empieza con 'items', devuelve error 404.
  if (segments.isEmpty || segments.first != 'items') {
    return _json(404, {'error': 'Ruta no encontrada'});
  }

  // --------------------------------------------------------------------------
  // READ (GET /items) -> Devuelve la lista completa de registros almacenados
  // --------------------------------------------------------------------------
  if (segments.length == 1 && req.method == 'GET') {
    return _json(200, _getAllItems());
  }

  // --------------------------------------------------------------------------
  // CREATE (POST /items) -> Crea un nuevo registro en SQLite
  // --------------------------------------------------------------------------
  if (segments.length == 1 && req.method == 'POST') {
    // Lee el cuerpo de la petición enviada por Angular y lo convierte de JSON a Mapa
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final title = (data['title'] ?? '').toString().trim();

    // Valida que el título no llegue vacío o solo con espacios
    if (title.isEmpty) return _json(400, {'error': 'El título es obligatorio'});

    // Usa consultas preparadas ('?') para insertar datos de forma segura y evitar inyección SQL
    final stmt = _db.prepare('INSERT INTO items (title) VALUES (?)');
    stmt.execute([title]);
    final newId = _db.lastInsertRowId; // Recupera el ID autogenerado por SQLite
    stmt.dispose(); // Libera los recursos de memoria de la consulta

    // Devuelve código 201 (Creado) junto con el nuevo objeto guardado
    return _json(201, {'id': newId, 'title': title});
  }

  // --------------------------------------------------------------------------
  // RUTAS CON PARÁMETRO ID (/items/:id) -> Para Actualizar o Eliminar
  // --------------------------------------------------------------------------
  if (segments.length == 2) {
    // Intenta convertir el segundo segmento de la URL (el ID) a número entero
    final id = int.tryParse(segments[1]);
    if (id == null) return _json(400, {'error': 'ID inválido'});

    // ------------------------------------------------------------------------
    // UPDATE (PUT /items/:id) -> Modifica el título de un registro existente
    // ------------------------------------------------------------------------
    if (req.method == 'PUT') {
      final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
      final title = (data['title'] ?? '').toString().trim();
      if (title.isEmpty) {
        return _json(400, {'error': 'El título es obligatorio'});
      }

      // Ejecuta la actualización filtrando por el ID recibido en la URL
      final stmt = _db.prepare('UPDATE items SET title = ? WHERE id = ?');
      stmt.execute([title, id]);
      final changes =
          _db.updatedRows; // Verifica cuántas filas fueron afectadas
      stmt.dispose();

      // Si no se modificó ninguna fila, significa que ese ID no existía en la base de datos
      if (changes == 0) return _json(404, {'error': 'Elemento no encontrado'});
      return _json(200, {'id': id, 'title': title});
    }

    // ------------------------------------------------------------------------
    // DELETE (DELETE /items/:id) -> Elimina un registro de la base de datos
    // ------------------------------------------------------------------------
    if (req.method == 'DELETE') {
      // Primero busca el registro para comprobar que existe y poder devolverlo al borrarlo
      final selectStmt = _db.prepare(
        'SELECT id, title FROM items WHERE id = ?',
      );
      final rows = selectStmt.select([id]);
      selectStmt.dispose();

      if (rows.isEmpty) return _json(404, {'error': 'Elemento no encontrado'});
      final eliminado = {
        'id': rows.first['id'] as int,
        'title': rows.first['title'] as String,
      };

      // Ejecuta el borrado definitivo en SQLite
      final deleteStmt = _db.prepare('DELETE FROM items WHERE id = ?');
      deleteStmt.execute([id]);
      deleteStmt.dispose();

      return _json(200, eliminado);
    }
  }

  // Si la petición usa un método HTTP no soportado (ej. PATCH), devuelve error 405
  return _json(405, {'error': 'Método no permitido'});
}

// ============================================================================
// 5. PUNTO DE ENTRADA Y ARRANQUE DEL SERVIDOR
// ============================================================================
void main() async {
  // Inicializa la conexión y estructura de la base de datos antes de recibir peticiones
  _initDb();

  // Configura el flujo (Pipeline) añadiendo el middleware CORS y conectando nuestro manejador
  final pipeline = const Pipeline()
      .addMiddleware(corsHeaders())
      .addHandler(_handler);

  // Enciende el servidor en 'localhost' escuchando en el puerto 8080
  final server = await io.serve(pipeline, 'localhost', 8080);
  print(
    'API Dart + SQLite escuchando en http://${server.address.host}:${server.port}',
  );
}
