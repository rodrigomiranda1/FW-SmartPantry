<?php
require __DIR__ . '/bootstrap.php';

$administrador = admin();
$recurso = $_GET['recurso'] ?? '';
$metodo = $_SERVER['REQUEST_METHOD'];

if ($recurso === 'estadisticas') {
    method('GET');
    $activos = (int) rows('SELECT COUNT(*) AS n FROM usuarios WHERE id_rol = 2 AND estado = 1')[0]['n'];
    $inactivos = (int) rows('SELECT COUNT(*) AS n FROM usuarios WHERE id_rol = 2 AND estado = 0')[0]['n'];
    $pendientes = (int) rows('SELECT COUNT(*) AS n FROM mensajes WHERE leido = 0')[0]['n'];

    respond([
        'usuarios' => $activos,
        'alumnos' => $activos,
        'inactivos' => $inactivos,
        'mensajes_pendientes' => $pendientes
    ]);
}

if ($recurso !== 'usuarios') {
    respond(null, 'Recurso desconocido.', 404);
}

// Listar los registros.
if ($metodo === 'GET') {
    $registros = rows(
        'SELECT id_usuario, id_rol, nombre, apellido, usuario, estado,
                acepto_terminos, fecha_aceptacion_terminos
         FROM usuarios ORDER BY id_usuario'
    );
    respond($registros);
}

if (!in_array($metodo, ['POST', 'PUT', 'DELETE'], true)) {
    respond(null, 'Metodo no permitido.', 405);
}

$datos = body();
$id = 0;

if ($metodo !== 'POST') {
    $id = integer($datos, 'id_usuario');
    $registro = rows('SELECT id_usuario FROM usuarios WHERE id_usuario = ?', [$id]);
    if (!$registro) {
        respond(null, 'Registro no encontrado.', 404);
    }
}

// Esta ruta desactiva el registro para conservar su historial.
if ($metodo === 'DELETE') {
    if ($id === $administrador['id_usuario']) {
        respond(null, 'No puedes desactivar tu propia cuenta.', 422);
    }

    query('UPDATE usuarios SET estado = 0 WHERE id_usuario = ?', [$id]);
    query('DELETE FROM sesiones WHERE id_usuario = ?', [$id]);
    respond(null, 'Registro desactivado. El historial se conserva.');
}

// Validar los datos antes de guardarlos.
$id_rol = integer($datos, 'id_rol');
$nombre = txt($datos, 'nombre', 100);
$apellido = txt($datos, 'apellido', 100);
$usuario = txt($datos, 'usuario', 150);
$estado = integer($datos, 'estado', 0, 1);

if (!in_array($id_rol, [1, 2], true)) {
    respond(null, 'Rol invalido.', 422);
}
if ($id === $administrador['id_usuario'] && ($estado === 0 || $id_rol !== 1)) {
    respond(null, 'No puedes quitarte el acceso de administrador.', 422);
}

$password = $datos['password'] ?? '';
if (!is_string($password)) {
    respond(null, 'Contraseña invalida.', 422);
}
$cambiarPassword = $metodo === 'POST' || $password !== '';
$passwordGuardado = '';

if ($cambiarPassword) {
    if (strlen($password) < 8 || strlen($password) > 72) {
        respond(null, 'La contraseña debe tener entre 8 y 72 bytes.', 422);
    }
    $passwordGuardado = password_hash($password, PASSWORD_DEFAULT);
}

$conexion->begin_transaction();
try {
    if ($metodo === 'POST') {
        query(
            'INSERT INTO usuarios (id_rol, nombre, apellido, usuario, estado, password) VALUES (?, ?, ?, ?, ?, ?)',
            [$id_rol, $nombre, $apellido, $usuario, $estado, $passwordGuardado]
        );
        $id = (int) $conexion->insert_id;
    } elseif ($cambiarPassword) {
        query(
            'UPDATE usuarios SET id_rol = ?, nombre = ?, apellido = ?, usuario = ?, estado = ?, password = ? WHERE id_usuario = ?',
            [$id_rol, $nombre, $apellido, $usuario, $estado, $passwordGuardado, $id]
        );
    } else {
        query(
            'UPDATE usuarios SET id_rol = ?, nombre = ?, apellido = ?, usuario = ?, estado = ? WHERE id_usuario = ?',
            [$id_rol, $nombre, $apellido, $usuario, $estado, $id]
        );
    }

    if ($cambiarPassword || $estado === 0) {
        query('DELETE FROM sesiones WHERE id_usuario = ?', [$id]);
    }
    $conexion->commit();
} catch (Throwable $error) {
    $conexion->rollback();
    throw $error;
}

respond(['id' => $id], 'Registro guardado.', $metodo === 'POST' ? 201 : 200);