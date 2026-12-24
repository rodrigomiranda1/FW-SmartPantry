// Funciones pequeñas que se repiten en las páginas.
let hayCambios = false;

// Resalta en el menú la sección que se está viendo.
window.addEventListener('DOMContentLoaded', function () {
    let pagina = window.location.pathname.split('/').pop() || 'panel.html';
    document.querySelectorAll('.menu nav a').forEach(function (enlace) {
        enlace.classList.toggle('activo', enlace.getAttribute('href') === pagina);
    });
});

function mostrarMensaje(texto, esError = false) {
    let mensaje = document.getElementById('mensaje');
    mensaje.textContent = texto;
    mensaje.className = esError ? 'mensaje error' : 'mensaje';
    mensaje.hidden = !texto;
}

async function verificarSesion() {
    if (!sessionStorage.getItem('fw_admin_token')) {
        window.location.href = 'index.html';
        return null;
    }
    try {
        let usuario = await consultarApi('me.php');
        if (usuario.rol !== 'ADMIN') {
            try {
                await consultarApi('logout.php', 'POST', {});
            } catch (error) {
                // La cuenta no se conservará en esta web.
            }
            sessionStorage.removeItem('fw_admin_token');
            window.location.href = 'index.html';
            return null;
        }
        document.getElementById('nombre_admin').textContent = usuario.nombre;
        document.getElementById('aplicacion').hidden = false;
        return usuario;
    } catch (error) {
        mostrarMensaje(error.message, true);
        document.getElementById('reintentar').hidden = false;
        return null;
    }
}

async function cerrarSesion() {
    if (hayCambios && !confirm('¿Salir sin guardar los cambios?')) {
        return;
    }
    try {
        await consultarApi('logout.php', 'POST', {});
        hayCambios = false;
        sessionStorage.removeItem('fw_admin_token');
        window.location.href = 'index.html';
    } catch (error) {
        mostrarMensaje(error.message, true);
    }
}

// textContent muestra los datos como texto y evita interpretarlos como HTML.
function agregarCelda(fila, texto) {
    let celda = document.createElement('td');
    celda.textContent = texto;
    fila.appendChild(celda);
    return celda;
}

function agregarEstado(fila, estado) {
    let celda = document.createElement('td');
    let etiqueta = document.createElement('span');
    etiqueta.textContent = Number(estado) === 1 ? 'Activo' : 'Inactivo';
    etiqueta.className = Number(estado) === 1 ? 'estado' : 'estado inactivo-cuenta';
    celda.appendChild(etiqueta);
    fila.appendChild(celda);
}

// Muestra si el usuario aceptó los términos y la fecha de aceptación.
function formatearFecha(fecha) {
    if (!fecha) return '';
    let partes = String(fecha).replace('T', ' ').split(' ');
    let dia = (partes[0] || '').split('-');
    if (dia.length !== 3) return String(fecha);
    let hora = (partes[1] || '').slice(0, 5);
    return dia[2] + '/' + dia[1] + '/' + dia[0] + (hora ? ' · ' + hora : '');
}

function agregarTerminos(fila, registro) {
    let celda = document.createElement('td');
    let grupo = document.createElement('div');
    let acepto = Number(registro.acepto_terminos) === 1;
    let etiqueta = document.createElement('span');
    etiqueta.className = 'estado ' + (acepto ? 'terminos-ok' : 'terminos-no');
    etiqueta.textContent = acepto ? 'Aceptó' : 'No aceptó';
    grupo.className = 'terminos';
    grupo.appendChild(etiqueta);
    if (acepto && registro.fecha_aceptacion_terminos) {
        let fecha = document.createElement('small');
        fecha.textContent = formatearFecha(registro.fecha_aceptacion_terminos);
        grupo.appendChild(fecha);
    }
    celda.appendChild(grupo);
    fila.appendChild(celda);
}

function agregarBoton(fila, texto, accion) {
    let celda = document.createElement('td');
    let boton = document.createElement('button');
    boton.textContent = texto;
    boton.className = 'boton-pequeno';
    boton.type = 'button';
    boton.onclick = accion;
    celda.appendChild(boton);
    fila.appendChild(celda);
}

function agregarOpcion(selector, valor, texto) {
    let opcion = document.createElement('option');
    opcion.value = valor;
    opcion.textContent = texto;
    selector.appendChild(opcion);
}

function porcentaje(numero) {
    return Number(numero || 0).toFixed(1) + '%';
}

window.addEventListener('beforeunload', function (evento) {
    if (hayCambios) {
        evento.preventDefault();
        evento.returnValue = '';
    }
});
