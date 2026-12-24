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
