[También tienes este README en inglés](README.md).

# Varacia

Una aplicación web en Ruby on Rails para gestionar el contenido de Varacia, un sistema de rol de mesa propio.

**Demo pública:** [rol.varacia.work.gd](https://rol.varacia.work.gd)

![Listado público de personajes](docs/screenshots/personajes-publicos.png)

## Características

- **Fichas de personaje** — clases, habilidades, estadísticas, partes del cuerpo/salud, estados alterados, inventario y equipo, todo editable en vivo desde la propia ficha (autoguardado vía Turbo Streams).
- **Enciclopedia** — ítems, clases, habilidades, mobs, hechizos y rituales, organizados por categoría, con buscador en vivo (del lado del cliente) en los listados.
- **Galería** — arte e ilustraciones de personajes, filtrable por etiquetas.
- **Cuentos/lore** para contenido narrativo del mundo.
- **Herramientas de administración** — panel de admin dentro de la propia web, backup y restauración de base de datos/imágenes, y gestión de caché, todo protegido por un sistema de permisos por rol (superadmin/admin/game master/jugador/sin registrar).
- Interfaz solo en español (`config.i18n.default_locale = :es`, y casi todos los textos de la app están en español directamente en las vistas, no pasados por `I18n.t`); el framework de i18n de Rails está montado pero en la práctica solo cubre los textos propios de Devise, no el contenido de esta app.
- **Autenticación con Devise**, con propiedad por personaje y permisos por grupo (mesa de juego).

## Pila tecnológica

- Ruby 3.4.7 / Rails 8.0.3
- PostgreSQL 16
- Hotwire (Turbo) + importmap, con JS vanilla para la parte interactiva (la gema `stimulus-rails` está instalada pero no se usa realmente más allá de un controlador de ejemplo)
- Puma
- Devise (autenticación) + Kaminari (paginación)
- MiniMagick / image_processing (variantes de imagen) + SassC (hojas de estilo)
- HTTParty + Mailgun (correo transaccional)
- Minitar (backup/restauración)
- Docker y Docker Compose (las imágenes de desarrollo y producción comparten el mismo código, configurado íntegramente por variables de entorno)

## Aspectos destacados de la arquitectura

- **Almacenamiento de imágenes intercambiable** — `app/uploaders/` define una interfaz común de uploader con tres implementaciones intercambiables (disco local, base de datos, S3-compatible), seleccionable en tiempo de ejecución vía `IMAGE_STORAGE_BACKEND`. En desarrollo apunta a un contenedor MinIO local; en producción, a Cloudflare R2.
- **Capa de caché conectable** — `app/lib/` implementa una interfaz de caché propia con backends `memory`, `disk`, `hybrid`, `unlimited` y `none`, de modo que la estrategia de caché se puede ajustar por entorno sin tocar el código de la aplicación.
- **Configuración de entorno tipada y validada** — `config/env_vars.rb` centraliza cada variable de entorno con su tipo, valor por defecto y (cuando aplica) valores permitidos, y falla rápido al arrancar si falta alguna variable obligatoria en producción.

## Despliegue

En producción esta app se ejecuta repartida entre varios servicios gestionados, todos apuntados por la misma imagen Docker vía variables de entorno: [Render](https://render.com) (web), [Aiven](https://aiven.io) (PostgreSQL), [Cloudflare R2](https://developers.cloudflare.com/r2/) (imágenes) y [Mailgun](https://www.mailgun.com) (correo).

## Instalación

Esta aplicación puede ejecutarse como contenedores de Docker (modo desarrollo) o como una aplicación normal de Ruby on Rails (modo producción). Para probarla se recomienda usar Docker, donde todo ya está configurado y es la opción más cómoda.

### Modo Desarrollo

Para ejecutarla en Docker, sigue estos pasos:

1. Instala Docker (:p).

2. Ejecuta `docker compose up` en la carpeta raíz.

3. Puedes acceder a la web en `localhost:80`. También puedes acceder a la base de datos en el puerto `5555`.

Existe un sistema de admin dentro de la página web para modificar los datos. Debes de establecer `admin_password` en los credenciales de rails para poder acceder a él y luego navegar a /adminsession/new.

### Modo Producción de Docker
Puedes ejecutar esta aplicación en modo de producción simplemente usando `docker-compose.production.yml` en vez de `docker-compose.yml`. Puedes usar el comando `docker compose -f docker-compose.production.yml up` para ello. Recuerda añadir `--build` si cambies de un modo a otro para reconstruir la imagen del servidor web correspondientemente.

### Modo Producción de Verdad
Para ejecutar esta aplicación correctamente en tu entorno personalizado, es necesario configurarla adecuadamente a través de variables de entorno. Debes revisar **VARS** y **PRODUCTION_REQUIRED_VARS** en *app/lib/env_vars*. Se usa dotenv, por lo que puedes usar el archivo `.env` para configurarlas.
