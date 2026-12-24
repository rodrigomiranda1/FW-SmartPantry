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
bd_smart_pantry.sql     Script SQL de la base de datos.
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
