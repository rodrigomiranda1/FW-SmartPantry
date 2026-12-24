// Muestra las etiquetas de estado de cada mensaje en el panel.
function agregarEstadoMensaje(fila, mensaje) {
    let celda = document.createElement('td');
    let etiqueta = document.createElement('span');
    if (mensaje.respuesta) {
        etiqueta.textContent = 'Contestado';
        etiqueta.className = 'estado';
    } else if (Number(mensaje.leido) === 1) {
        etiqueta.textContent = 'Leído';
        etiqueta.className = 'estado inactivo';
    } else {
        etiqueta.textContent = 'Pendiente';
        etiqueta.className = 'estado pendiente';
    }
    celda.appendChild(etiqueta);
    fila.appendChild(celda);
}

// Recorta los mensajes largos para que la tabla no se desborde.
function recortar(texto, limite) {
    let limpio = String(texto || '').replace(/\s+/g, ' ').trim();
    return limpio.length > limite ? limpio.slice(0, limite).trim() + '…' : limpio;
}

async function cargarPanel() {
    let usuario = await verificarSesion();
    if (!usuario) return;
    document.getElementById('saludo').textContent = usuario.nombre;

    try {
        let resumen = await consultarApi('admin.php?recurso=estadisticas');
        let mensajes = await consultarApi('mensajes.php');

        let activos = Number(resumen.usuarios) || 0;
        let inactivos = Number(resumen.inactivos) || 0;
        document.getElementById('total_usuarios').textContent = activos;
        document.getElementById('total_inactivos').textContent = inactivos;
        document.getElementById('total_registros').textContent = activos + inactivos;
        document.getElementById('total_pendientes').textContent = Number(resumen.mensajes_pendientes) || 0;

        let tabla = document.getElementById('ultimos_mensajes');
        tabla.innerHTML = '';
        let recientes = mensajes.slice(0, 5);
        recientes.forEach(function (mensaje) {
            let fila = document.createElement('tr');
            let nombre = (mensaje.nombre + ' ' + mensaje.apellido).trim() || mensaje.usuario;
            agregarCelda(fila, nombre);
            agregarCelda(fila, recortar(mensaje.pregunta, 70));
            agregarEstadoMensaje(fila, mensaje);
            tabla.appendChild(fila);
        });
        if (recientes.length === 0) {
            let fila = document.createElement('tr');
            let celda = agregarCelda(fila, 'Aún no hay mensajes.');
            celda.colSpan = 3;
            tabla.appendChild(fila);
        }
    } catch (error) {
        mostrarMensaje(error.message, true);
        document.getElementById('reintentar').hidden = false;
    }
}

cargarPanel();
