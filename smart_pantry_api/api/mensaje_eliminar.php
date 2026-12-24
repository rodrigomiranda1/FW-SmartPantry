<?php
require __DIR__ . '/bootstrap.php';

$usuario = user();
if (!in_array($usuario['rol'], ['ALUMNO', 'USUARIO'], true)) {
    respond(null, 'Solo los usuarios pueden eliminar sus mensajes.', 403);
}
method('POST');

$datos = body();
$idMensaje = integer($datos, 'id_mensaje');

$existe = rows(
    'SELECT id_mensaje FROM mensajes WHERE id_mensaje = ? AND id_usuario = ?',
    [$idMensaje, $usuario['id_usuario']]
);

if (!$existe) {
    respond(null, 'Mensaje no encontrado.', 404);
}

query(
    'DELETE FROM mensajes WHERE id_mensaje = ? AND id_usuario = ?',
    [$idMensaje, $usuario['id_usuario']]
);

respond(null, 'Mensaje eliminado correctamente.');