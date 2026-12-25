<div align="center">

# Four Ways SmartPantry

**Despensa inteligente para aprovechar los alimentos antes que venzan: app iOS, recetas generadas por IA, API REST y panel web de administración.**

![Swift](https://img.shields.io/badge/iOS-Swift%205-F05138?logo=swift&logoColor=white)
![Supabase](https://img.shields.io/badge/Auth%20y%20funciones-Supabase-3FCF8E?logo=supabase&logoColor=white)
![PHP](https://img.shields.io/badge/API-PHP%208-777BB4?logo=php&logoColor=white)
![MariaDB](https://img.shields.io/badge/Base%20de%20datos-MariaDB-003545?logo=mariadb&logoColor=white)

</div>

SmartPantry permite registrar los **alimentos de casa** con su cantidad y fecha de vencimiento, avisa cuando están por vencer y propone **recetas** para aprovecharlos según el perfil alimentario de cada persona.
Los administradores gestionan usuarios y responden mensajes desde un panel web.

Es un proyecto académico formado por una app iOS, unas funciones en Supabase, APIs en PHP y un panel web.

## Contenido
-[Funcionalidades](#funcionalidades)
-[Arquitectura](#arquitectura)
-[Estructura del repositorio](#estructura-del-repositorio)
-[Requisitos](#requisitos)
-[Instalación](#instalación)
-[Cuentas de prueba](#cuentas-de-prueba)
-[Configuración de Supabase](#configuración-de-supabase)
-[Referencia de la API](#referencia-de-la-api)
-[Modelo de datos](#modelo-de-datos)
-[Capturas](#capturas)
-[Solución de problemas](#solución-de-problemas)
-[Seguridad](#seguridad)

## Funcionalidades

### App iOS: usuario

- Registro (con aceptación de términos de uso) e inicio de sesión con correo y contraseña mediante Supabase Auth.
- Despensa: alta de alimentos, edición de cantidad y recordatorio, y retiro.
- Búsqueda por nombre, filtro por categoría y orden por fecha de vencimiento.
- **Código de barras:** escaneo con la cámara o ingreso manual; el nombre del producto se consulta en Open Food Facts.
- Avisos de alimentos que vencen hoy o en los próximos 3 días.
- Notificaciones locales, por defecto 3 días antes a las 9:00, con hora editable.
- Perfil alimentario: alergias, intolerancias y preferencias.
- **Recetas con IA:** propuesta a partir de la despensa y el perfil, con una segunda revisión automática.
- **Ayuda:** envío de consultas de soporte y lectura de las respuestas.

### Panel web: administrador

- Resumen de usuarios activos, inactivos y mensajes pendientes.
- Alta, edición y desactivación de usuarios.
- Bandeja de mensajes con filtros, contadores y respuestas.
- Estadísticas y datos de la cuenta.

> **Nota:** las consultas de **Ayuda** de la app se guardan en Supabase (`soporte_consultas`), mientras que la bandeja del panel lee la tabla `mensajes` de MariaDBB. En este repositorio no hay integración entre ambas.

## Arquitectura
 
```mermaid
flowchart LR
    APP[App iOS<br/>Swift + UIKit]
    CD[(Core Data<br/>un archivo por cuenta)]
    OFF[Open Food Facts]
    AUTH[Supabase Auth]
    SUP[(Supabase<br/>soporte_consultas)]
    FN[Edge Function<br/>recetas-perfil]
    IA[DeepSeek API]
    WEB[Panel web<br/>FourWaysSmartPantry]
    API[API PHP<br/>smart_pantry_api]
    DB[(MariaDB<br/>bd_smart_pantry)]
 
    APP --> CD
    APP -- "código de barras" --> OFF
    APP -- "correo y contraseña" --> AUTH
    APP -- "consultas de ayuda" --> SUP
    APP -- "despensa + perfil" --> FN
    FN -. "valida el token" .-> AUTH
    FN --> IA
    WEB -- "JSON + Bearer token" --> API
    API --> DB
    API -. "login_supabase.php" .-> AUTH
```
 
**Flujo de autenticación**
 
1. La app inicia sesión en Supabase Auth y obtiene un *access token*.
2. Abre la despensa local de esa cuenta (`SmartPantry-supabase-<uid>.sqlite`).
3. El token acompaña las consultas de ayuda y la petición de recetas.
 
El panel web entra por `login.php` con un usuario de la tabla `usuarios`. La API emite un **token de sesión propio** (64 caracteres hexadecimales, válido 7 días), guarda solo su hash en `sesiones` y lo recibe en la cabecera `Authorization: Bearer <token>`.
 
La API incluye además `login_supabase.php`, que cambia un token de Supabase por una sesión propia. La app iOS de este repositorio no lo llama.
 
**Generación de una receta**
 
```mermaid
sequenceDiagram
    actor U as Usuario
    participant A as App iOS
    participant F as recetas-perfil
    participant S as Supabase Auth
    participant D as DeepSeek
 
    U->>A: Generar receta
    A->>F: ingredientes + perfil + token
    F->>S: valida el token
    S-->>F: cuenta válida
    F->>D: pide una receta
    D-->>F: propuesta
    F->>F: valida cantidades y restricciones
    F->>D: pide revisar la propuesta
    D-->>F: resultado de la revisión
    alt aceptada o pendiente de etiquetas
        F-->>A: 200 receta
        A-->>U: ingredientes y pasos
    else rechazada
        F-->>A: 422 motivo
        A-->>U: mensaje
    end
```
 
El botón se habilita con alimentos que vencen hoy o en los próximos 3 días. La petición envía todos los alimentos no vencidos y marca cuáles vencen pronto.

## Estructura del repositorio

```
SmartPantry/            App iOS (Swift, Storyboard, Core Data).
SmartPantry.xcodeproj/  Proyecto de Xcode.
supabase/functions/     Edge Functions: recetas-perfil (la que usa la app) y recetas (versión sin perfil).
smart_pantry_api/       API PHP. Se copia a C:\xampp\htdocs\
FourWaysSmartPantry/    Panel web. Se copia a C:\xampp\htdocs\
bd_smart_pantry.sql     Base de datos local (MariaDB).
supabase_soporte.sql    Tabla de ayuda y sus politicas (Supabase).
```

**Tecnologías**
 
| Capa | Stack |
|---|---|
| iOS | Swift 5, UIKit, Storyboard, Core Data, VisionKit, AVFoundation, UserNotifications, supabase-swift 2.55.8 |
| Recetas | Supabase Edge Functions (Deno + TypeScript), DeepSeek API |
| API | PHP 8, MySQLi con consultas preparadas, cURL, Apache |
| Base de datos | MariaDB / MySQL, Supabase (soporte) |
| Panel web | HTML, CSS y JavaScript sin frameworks |
 
## Requisitos
- **macOS con Xcode 26.3** o superior.
- Dispositivo o simulador con **iOS 17** o superior. El escaneo con cámara requiere un dispositivo compatible.
- **XAMPP** con Apache, MariaDB y PHP 8 (extensiones  `curl`, `mysqli` y `mbstring`).
- Un **proyecto de Supabase** y la [CLI de Supabase](https://supabase.com/docs/guides/cli) para desplegar la función.
- Una **API key de DeepSeek**.

## Instalación

### 1. Base de datos

El proyecto usa **dos bases de datos**, y cada persona crea las suyas:
 
| Base | Para qué sirve | Script |
|---|---|---|
| MariaDB local (XAMPP) | Panel web y API PHP. | `bd_smart_pantry.sql` |
| Supabase (tu propio proyecto) | Cuentas y consultas de ayuda de la app. | `supabase_soporte.sql` |

**MariaDB**

1. Inicio **Apache** y **MySQL** desde el panel de XAMPP.
2. Abre `http://localhost/phpmyadmin/` y crea la base **`bd_smart_pantry`**.
3. Selecciónala e importa `bd_smart_pantry.sql`.
4. Si usas otro usuario o contraseña de MariaDB, ajústalos en `smart_pantry_api/config/conexion.php`.

**Supabase**
1. Crea un proyecto en [supabase.com](https://supabase.com) y activa el acceso por correo y contraseña.
2. Abre el **SQL Editor**, pega el contenido de `supabase_soporte.sql` y ejecútalo.

Las consultas de ayuda se responden escribiendo en la columna `respuesta` desde el **Table Editor** de Supabase.

### 2. API

Copia `smart_pantry_api` a `C:\xampp\htdocs\`, crea `config/supabase.php` (ver [Configuración de Supabase](#configuración-de-supabase)) y comprueba que responde:

```
http://localhost/smart_pantry_api/api/health.php
```

### 3. Panel web
 
Copia `FourWaysSmartPantry` a `C:\xampp\htdocs\` y abre `http://localhost/FourWaysSmartPantry/`.
 
El archivo `js/config.js` apunta a `/smart_pantry_api/api/`, así que ambas carpetas deben quedar dentro de `htdocs`.
 
### 4. Función de recetas
 
Desde la raíz del repositorio:
 
```bash
supabase login
supabase link --project-ref TU_PROJECT_REF
supabase secrets set DEEPSEEK_API_KEY=TU_CLAVE
supabase functions deploy recetas-perfil
```

### 5. App iOS
 
1. Abre `SmartPantry.xcodeproj` en Xcode y espera a que se descarguen los paquetes.
2. En `SmartPantry/ServiciosSupabase.swift` coloca la URL y la clave publicable de tu proyecto.
3. En *Signing & Capabilities* elige tu equipo de desarrollo.
4. Ejecuta la app (`⌘R`)

La app no llama a la API PHP, así que no necesita la IP de tu PC.

## Cuentas de prueba

**App iOS (Supabase):** crea una cuenta desde *Crear una cuenta*. Si tu proyecto exige confirmar el correo, confírmalo antes de entrar.

**Panel web:** el script incluye el usuario `admin@despensa.com` sin contraseña. Define la tuya antes de entrar:

```
php -r "echo password_hash('TU_CONTRASEÑA', PASSWORD_DEFAULT);"
```
 
```sql
UPDATE usuarios SET password = 'EL_HASH_GENERADO' WHERE usuario = 'admin@despensa.com';
```

## Configuración de Supabase

| Dónde | Para qué sirve | Cómo obtenerlo |
|---|---|---|
| `SmartPantry/ServiciosSupabase.swift` | Conecta la app (URL y clave publicable). | Panel de Supabase → *Project Settings → API*. |
| `smart_pantry_api/config/supabase.php` | La API valida el token. No se versiona. | Los mismos valores. |
| Secreto `DEEPSEEK_API_KEY` | Permite generar recetas. | Plataforma de DeepSeek. |
 
Contenido de `config/supabase.php`:
 
```php
<?php
return [
    'url' => 'https://TU_PROYECTO.supabase.co',
    'anon_key' => 'TU_CLAVE_PUBLICABLE',
];
```

La URL y la clave que trae `ServiciosSupabase.swift` son del proyecto original: reemplázalas por las tuyas.

## Referencia de la API

Todas las respuestas usan este formato:

```json
{"success": true, "data": {}, "mensaje": ""}
```

**Sesión**
 
| Método | Ruta | Descripción |
|---|---|---|
| POST | `login.php` | Inicia sesión con usuario y contraseña (panel web). |
| POST | `login_supabase.php` | Inicia sesión con un token de Supabase; crea el usuario si no existe. |
| GET | `me.php` | Devuelve el usuario de la sesión. |
| POST | `logout.php` | Cierra la sesión. |
 
**Mensajes**
 
| Método | Ruta | Quién lo usa | Descripción |
|---|---|---|---|
| POST | `mensaje_enviar.php` | Alumno | Envía una consulta. Límite de 10 por hora. |
| GET | `mensajes_alumno.php` | Alumno | Lista sus mensajes con las respuestas. |
| POST | `mensajes_alumno.php` | Alumno | Marca una respuesta como vista. |
| POST | `mensaje_eliminar.php` | Alumno o usuario | Elimina un mensaje propio. |
| GET | `mensajes.php` | Admin | Bandeja con los mensajes. |
| POST | `mensaje_leer.php` | Admin | Marca un mensaje como leído. |
| POST | `mensaje_responder.php` | Admin | Guarda la respuesta. |
 
**Administración**
 
| Método | Ruta | Descripción |
|---|---|---|
| GET, POST, PUT, DELETE | `admin.php?recurso=usuarios` | Consulta, alta, edición y desactivación. |
| GET | `admin.php?recurso=estadisticas` | Totales del panel. |
| DELETE | `admin_eliminar.php?recurso=usuarios` | Borrado definitivo. |
| GET | `health.php` | Comprobación de estado del servicio. |
 
**Edge Function**
 
| Método | Ruta | Descripción |
|---|---|---|
| POST | `functions/v1/recetas-perfil` | Recibe `ingredientes` y `perfil`; devuelve `nombre`, `tiempoMinutos`, `disponibles`, `faltantes` y `pasos`. |

 ## Modelo de datos

 ### Modelo relacional (MariaDB)

 Tablas que crea `bd_smart_pantry.sql`.
 
```mermaid
erDiagram
    ROLES ||--o{ USUARIOS : "asigna"
    USUARIOS ||--o{ SESIONES : "mantiene"
    USUARIOS ||--o{ MENSAJES : "envía"
    USUARIOS |o--o{ MENSAJES : "responde"
 
    ROLES {
        int id_rol PK
        varchar nombre
    }
    USUARIOS {
        int id_usuario PK
        int id_rol FK
        varchar supabase_uid UK "puede ser NULL"
        varchar nombre
        varchar apellido
        varchar usuario UK
        varchar password "puede ser NULL"
        tinyint estado
        tinyint acepto_terminos
        datetime fecha_aceptacion_terminos
    }
    SESIONES {
        char token_hash PK
        int id_usuario FK
        datetime expira
    }
    MENSAJES {
        int id_mensaje PK
        int id_usuario FK
        text pregunta
        tinyint leido
        text respuesta
        int id_admin FK
        datetime fecha_envio
        datetime fecha_respuesta
        tinyint respuesta_vista
    }
    INTENTOS_LOGIN {
        bigint id PK
        varchar ip
        varchar usuario
        datetime fecha
    }
```

### Reglas de integridad
 
| Regla | Dónde se aplica |
|---|---|
| `usuarios.id_rol` → `roles.id_rol` | Clave foránea del script SQL. |
| Al borrar un usuario se borran sus sesiones y mensajes | Claves foráneas del script SQL. |
| Al borrar un administrador, los mensajes que respondió se conservan | `mensajes.id_admin` queda en `NULL`. |
| `usuarios.usuario` y `usuarios.supabase_uid` únicos | Índices del script SQL. |
| Desactivar un usuario cierra sus sesiones y conserva el historial | `admin.php` |
| Borrar un usuario elimina sus sesiones y mensajes | `admin_eliminar.php` |
| Un administrador no puede desactivar ni borrar su propia cuenta | `admin.php`, `admin_eliminar.php` |
 
### Datos locales en iOS (Core Data)
 
Cada cuenta tiene su propio archivo. Estos datos no se sincronizan entre dispositivos.
 
```mermaid
erDiagram
    Alimento {
        string nombre
        string categoria
        int64 cantidad
        date fechaVencimiento
        date fechaRecordatorio
        boolean recordatorioConfigurado
    }
    PerfilAlimentario {
        string alergias
        string intolerancias
        string preferencias
    }
```

## Capturas
<table>
 <tr> <td align="center"><img src="docs/capturas/Login.jpeg" width="220" alt="Inicio de sesión"><br><sub>Inicio de sesión</sub></td><td align="center"><img src="docs/capturas/Principal.jpeg" width="220" alt="Pantalla principal"><br><sub>Pantalla principal</sub></td> <td align="center"><img src="docs/capturas/Despensa.jpeg" width="220" alt="Despensa"><br><sub>Despensa</sub></td></tr> <tr> <td align="center"><img src="docs/capturas/AgregarAlimento.jpeg" width="220" alt="Agregar alimento"><br><sub>Agregar alimento</sub></td> <td align="center"><img src="docs/capturas/SugerenciaIA.jpeg" width="220" alt="Sugerencia con IA"><br><sub>Sugerencia con IA</sub></td> <td align="center"><img src="docs/capturas/Perfil-Alergias.jpeg" width="220" alt="Perfil y alergias"><br><sub>Perfil y alergias</sub></td> </tr> <tr> <td align="center"><img src="docs/capturas/AyudaAdmin.jpeg" width="220" alt="Ayuda y consultas"><br><sub>Ayuda y consultas</sub></td>
 </tr> </table>

 ### Panel web del administrador
 
 ![Inicio de sesión del administrador](docs/capturas/LoginAdmin.jpg)

 ![Respuesta a un mensaje](docs/capturas/RespuestaDeAdmin.jpg)
 
 
## Solución de problemas
 
| Síntoma | Causa probable | Solución |
|---|---|---|
| Falla la importación del SQL. | La base ya tiene tablas. | Importa el script en una base vacía. |
| El panel rechaza la contraseña del administrador. | Aún no la definiste. | Sigue [Cuentas de prueba](#cuentas-de-prueba). |
| "Error del servidor. Revisa el registro de Apache." | MySQL apagado, falta una tabla o `config/supabase.php`. | Revisa el registro de Apache. |
| "No se pudo iniciar sesión" en la app. | Datos incorrectos, correo sin confirmar o proyecto mal configurado. | Revisa la cuenta y `ServiciosSupabase.swift`. |
| "Servicio de recetas no disponible". | Falta `DEEPSEEK_API_KEY` o Supabase no pudo validar la sesión. | Configura el secreto e inténtalo de nuevo. |
| "Restricciones por verificar". | La propuesta fue rechazada. | Revisa el perfil o genera otra receta. |
| No hay opción para escanear. | El dispositivo no es compatible. | Escribe el código o usa un iPhone compatible. |
| No llegan recordatorios. | Notificaciones desactivadas. | Toca *Activar avisos* y revisa Ajustes. |
| "Demasiados intentos. Espera 15 minutos." | 20 intentos fallidos en el panel. | Espera 15 minutos. |
 
## Seguridad
 
- `smart_pantry_api/config/supabase.php` está en `.gitignore`. No lo subas.
- La clave **publicable** de Supabase puede ir en la app; los datos deben protegerse con RLS. Nunca incluyas la clave `service_role`.
- La clave de DeepSeek vive solo como secreto de Supabase.
- Las contraseñas del panel se guardan con `password_hash` y las consultas con parámetros usan sentencias preparadas.
- Las alergias, intolerancias y preferencias se envían a DeepSeek al generar una receta.
- Las recetas son sugerencias de IA: no certifican que un plato esté libre de alérgenos ni sustituyen la orientación médica.
- *Olvidé mi contraseña* abre una página externa cuyo código no está en este repositorio.
- En producción, sirve la API y el panel por HTTPS y usa una cuenta de base de datos con contraseña.
 
---
 
Proyecto académico **Four Ways SmartPantry**.
