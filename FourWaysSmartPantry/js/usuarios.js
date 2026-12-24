// Administración de usuarios. El HTML contiene el formulario y la tabla.
let usuarios = [];
let guardando = false;
let idAdministrador = 0;
// El formulario no muestra el rol: al crear se usa administrador y al
// editar se conserva el rol original del usuario seleccionado.
let rolActual = 1;
// Estado que tenía la cuenta al abrir el editor, para confirmar la baja.
let estadoOriginal = 1;

async function iniciarPagina() {
    let usuario = await verificarSesion();
    if (!usuario) return;
    idAdministrador = usuario.id_usuario;
    try {
        await listarUsuarios();
        document.getElementById('nuevo').disabled = false;
    } catch (error) {
        mostrarMensaje(error.message, true);
        document.getElementById('reintentar').hidden = false;
    }
}

async function listarUsuarios() {
    usuarios = await consultarApi('admin.php?recurso=usuarios');
    filtrarUsuarios();
}

function filtrarUsuarios() {
    let texto = document.getElementById('buscar').value.toLowerCase();
    let estado = document.getElementById('filtro_estado').value;
    let filtrados = usuarios.filter(function (registro) {
        let contenido = registro.usuario + ' ' + (Number(registro.id_rol) === 1 ? 'Administrador' : 'Usuario') + ' · ' + registro.nombre + ' ' + registro.apellido;
        let coincideTexto = contenido.toLowerCase().includes(texto);
        let coincideEstado = estado === 'todos' || Number(registro.estado) === Number(estado);
        return coincideTexto && coincideEstado;
    });
    mostrarUsuarios(filtrados);
}

function mostrarUsuarios(registros) {
    let tabla = document.getElementById('tabla_registros');
    tabla.innerHTML = '';
    registros.forEach(function (registro) {
        let fila = document.createElement('tr');
        agregarCelda(fila, registro.usuario);
        agregarCelda(fila, (Number(registro.id_rol) === 1 ? 'Administrador' : 'Usuario') + ' · ' + registro.nombre + ' ' + registro.apellido);
        agregarEstado(fila, registro.estado);
        agregarTerminos(fila, registro);
        agregarBoton(fila, 'Editar', function () { editarUsuario(registro.id_usuario); });
        tabla.appendChild(fila);
    });
    document.getElementById('contador').textContent = registros.length + ' de ' + usuarios.length + ' registros';
}

function nuevoUsuario() {
    document.getElementById('formulario').reset();
    document.getElementById('id_registro').value = 0;
    rolActual = 1;
    estadoOriginal = 1;
    document.getElementById('password').required = true;
    document.getElementById('titulo_editor').textContent = 'Crear usuario';
    document.getElementById('lista').hidden = true;
    document.getElementById('editor').hidden = false;
    document.getElementById('nuevo').hidden = true;
    mostrarMensaje('');
    hayCambios = false;
}

function editarUsuario(id) {
    let registro = usuarios.find(function (registro) { return Number(registro.id_usuario) === Number(id); });
    if (!registro) return;
    nuevoUsuario();
    document.getElementById('id_registro').value = registro.id_usuario;
    document.getElementById('nombre').value = registro.nombre;
    document.getElementById('apellido').value = registro.apellido;
    document.getElementById('usuario').value = registro.usuario;
    document.getElementById('password').value = '';
    rolActual = Number(registro.id_rol);
    estadoOriginal = Number(registro.estado);
    document.getElementById('password').required = false;
    document.getElementById('estado').checked = Number(registro.estado) === 1;
    document.getElementById('titulo_editor').textContent = 'Editar usuario';
}

function cancelarEdicion() {
    if (guardando) return;
    if (hayCambios && !confirm('¿Descartar los cambios sin guardar?')) return;
    hayCambios = false;
    document.getElementById('lista').hidden = false;
    document.getElementById('editor').hidden = true;
    document.getElementById('nuevo').hidden = false;
}

async function guardarUsuario(evento) {
    evento.preventDefault();
    if (guardando) return;
    let id = Number(document.getElementById('id_registro').value);
    let datos = {
        nombre: document.getElementById('nombre').value.trim(),
        apellido: document.getElementById('apellido').value.trim(),
        usuario: document.getElementById('usuario').value.trim(),
        password: document.getElementById('password').value,
        id_rol: id > 0 ? rolActual : 1,
        estado: document.getElementById('estado').checked ? 1 : 0
    };
    let cantidadBytes = new TextEncoder().encode(datos.password).length;
    if ((id === 0 || datos.password !== '') && (cantidadBytes < 8 || cantidadBytes > 72)) {
        mostrarMensaje('La contraseña debe tener entre 8 y 72 bytes.', true);
        return;
    }
    if (id > 0 && estadoOriginal === 1 && datos.estado === 0) {
        if (!confirm('¿Estás seguro de que deseas desactivar esta cuenta? El usuario perderá el acceso a la aplicación.')) {
            return;
        }
    }
    let metodo = 'POST';
    if (id > 0) {
        metodo = 'PUT';
        datos.id_usuario = id;
    }
    cambiarBotones(true);
    try {
        await consultarApi('admin.php?recurso=usuarios', metodo, datos);
        hayCambios = false;
        if (id === Number(idAdministrador)) {
            document.getElementById('nombre_admin').textContent = datos.nombre;
            if (datos.password !== '') {
                sessionStorage.removeItem('fw_admin_token');
                window.location.href = 'index.html';
                return;
            }
        }
        document.getElementById('lista').hidden = false;
        document.getElementById('editor').hidden = true;
        document.getElementById('nuevo').hidden = false;
        mostrarMensaje('Registro guardado.');
        await listarUsuarios();
    } catch (error) {
        mostrarMensaje(error.message, true);
    } finally {
        cambiarBotones(false);
    }
}

function cambiarBotones(ocupado) {
    guardando = ocupado;
    document.getElementById('guardar').disabled = ocupado;
    document.getElementById('cancelar').disabled = ocupado;
}

iniciarPagina();
