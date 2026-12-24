async function iniciarPagina() {
    let usuario = await verificarSesion();
    if (usuario) await cargarEstadisticas();
}

async function cargarEstadisticas() {
    document.getElementById('actualizar').disabled = true;
    try {
        let datos = await consultarApi('admin.php?recurso=estadisticas');
        let activos = Number(datos.usuarios) || 0;
        let inactivos = Number(datos.inactivos) || 0;
        document.getElementById('total_usuarios').textContent = activos;
        document.getElementById('total_inactivos').textContent = inactivos;
        document.getElementById('total_registros').textContent = activos + inactivos;
        document.getElementById('total_pendientes').textContent = Number(datos.mensajes_pendientes) || 0;
        mostrarMensaje('');
    } catch (error) {
        mostrarMensaje(error.message, true);
    } finally {
        document.getElementById('actualizar').disabled = false;
    }
}

iniciarPagina();
