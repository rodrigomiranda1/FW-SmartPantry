<?php
require __DIR__ . '/bootstrap.php';

method('DELETE');

$administrador = admin();
$recurso = $_GET['recurso'] ?? '';
$datos = body();

if ($recurso !== 'usuarios') {
    respond(null, 'Recurso desconocido.', 404);
}

$id = integer($datos, 'id_usuario');

if ($id === (int) $administrador['id_usuario']) {
    respond(null, 'No puedes eliminar tu propia cuenta.', 422);
}

$conexion->begin_transaction();

try {
    $registro = rows(
        'SELECT id_usuario FROM usuarios WHERE id_usuario = ? FOR UPDATE',
        [$id]
    );

    if (!$registro) {
        $conexion->rollback();
        respond(null, 'Registro no encontrado.', 404);
    }

    query('DELETE FROM sesiones WHERE id_usuario = ?', [$id]);
    query('DELETE FROM mensajes WHERE id_usuario = ?', [$id]);
    query('DELETE FROM usuarios WHERE id_usuario = ?', [$id]);

    $conexion->commit();
} catch (Throwable $error) {
    $conexion->rollback();

    if ($error instanceof mysqli_sql_exception && $error->getCode() === 1451) {
        respond(
            null,
            'Otra relacion de la base de datos impide eliminar este registro.',
            409
        );
    }

    throw $error;
}

respond(['id' => $id], 'Usuario eliminado correctamente.');