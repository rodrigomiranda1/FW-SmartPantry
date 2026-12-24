<?php

require __DIR__ . '/bootstrap.php';
method('POST');

$config = require __DIR__ . '/../config/supabase.php';
$datos = body();
$accessToken = txt($datos, 'access_token', 16384);
$nombreForm = txt($datos, 'nombre', 100, true);
$apellidoForm = txt($datos, 'apellido', 100, true);
$aceptoTerminos = !empty($datos['acepto_terminos']) ? 1 : 0;

if (!function_exists('curl_init')) {
    respond(null, 'Falta habilitar cURL en PHP.', 500);
}

$url = rtrim($config['url'], '/') . '/auth/v1/user';
$consulta = curl_init($url);

curl_setopt_array($consulta, [
    CURLOPT_HTTPGET => true,
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_HTTPHEADER => [
        'apikey: ' . $config['anon_key'],
        'Authorization: Bearer ' . $accessToken,
        'Content-Type: application/json'
    ],
    CURLOPT_CONNECTTIMEOUT => 5,
    CURLOPT_TIMEOUT => 10
]);

$respuesta = curl_exec($consulta);
$codigo = curl_getinfo($consulta, CURLINFO_HTTP_CODE);

if ($respuesta === false) {
    error_log('Conexion con Supabase: ' . curl_error($consulta));
    curl_close($consulta);
    respond(null, 'No se pudo conectar con Supabase.', 503);
}

curl_close($consulta);
$cuenta = json_decode($respuesta, true);

if ($codigo !== 200 || !is_array($cuenta) || empty($cuenta['id'])) {
    $estado = in_array($codigo, [400, 401, 403], true) ? 401 : 503;
    respond(null, 'La sesion de Supabase no es valida o expiro.', $estado);
}

$uid = (string) $cuenta['id'];
$email = (string) ($cuenta['email'] ?? '');

$usuarios = rows(
    'SELECT u.id_usuario, u.id_rol, u.nombre, u.apellido,
            u.usuario, u.estado, r.nombre AS rol
     FROM usuarios u
     JOIN roles r ON r.id_rol = u.id_rol
     WHERE u.supabase_uid = ?',
    [$uid]
);

if (!$usuarios) {
    $meta = is_array($cuenta['user_metadata'] ?? null) ? $cuenta['user_metadata'] : [];
    $nombre = $nombreForm !== '' ? $nombreForm : (string) ($meta['nombre'] ?? explode('@', $email)[0]);
    $apellido = $apellidoForm !== '' ? $apellidoForm : (string) ($meta['apellido'] ?? '');

    query(
        'INSERT INTO usuarios (id_rol, supabase_uid, nombre, apellido, usuario, estado, acepto_terminos, fecha_aceptacion_terminos)
         VALUES (2, ?, ?, ?, ?, 1, ?, UTC_TIMESTAMP())',
        [$uid, $nombre, $apellido, $email, $aceptoTerminos]
    );

    $usuarios = rows(
        'SELECT u.id_usuario, u.id_rol, u.nombre, u.apellido,
                u.usuario, u.estado, r.nombre AS rol
         FROM usuarios u
         JOIN roles r ON r.id_rol = u.id_rol
         WHERE u.supabase_uid = ?',
        [$uid]
    );
}

$usuario = $usuarios[0];

if ((int) $usuario['estado'] !== 1) {
    respond(null, 'Tu cuenta esta desactivada. Contacta al administrador.', 403);
}

unset($usuario['estado']);
$usuario['id_usuario'] = (int) $usuario['id_usuario'];
$usuario['id_rol'] = (int) $usuario['id_rol'];

$token = bin2hex(random_bytes(32));

query('DELETE FROM sesiones WHERE expira < UTC_TIMESTAMP()');

query(
    'INSERT INTO sesiones(id_usuario, token_hash, expira)
     VALUES(?, ?, UTC_TIMESTAMP() + INTERVAL 7 DAY)',
    [$usuario['id_usuario'], hash('sha256', $token)]
);

respond([
    'token' => $token,
    'usuario' => $usuario
]);