# Plan: pulido del repo y la web para el portfolio

> Documento temporal. Se elimina al terminar.
> Última actualización: 2026-11-13.

## Objetivo

Que el repo y la web se vean bien para un reclutador o un responsable técnico en una visita de 15 segundos. Es el portfolio de una candidatura junior, no una refactorización.

Este plan es **independiente de `PLAN_PARTIDAS.md`**: no toca el módulo `Mesa` ni sus migraciones y no debe mezclarse con ese desarrollo.

---

## Orden de implementación

| Fase | Contenido | Por qué en este orden |
|---|---|---|
| 1 | Limpieza de git (`notas.txt`, fichero `2`) | Trivial y deja el repo limpio antes de añadir nada más. |
| 2 | Ruta de configuración en el README | Autocontenida; no depende de nada. |
| 3 | Integración continua | Hay que resolver antes el `database.yml` (ver riesgos). El badge se pone en los README de la fase 2. |
| 4 | Open Graph | Toca el layout, que tiene cambios de `PLAN_PARTIDAS` sin commitear. Hace falta la imagen. |
| 5 | Capturas en el README | Lo que más rinde, pero requiere producción actualizada y sesión cerrada. Las capturas sirven también para la imagen OG. |
| 6 | Descartada: se mantiene `master` | — |
| 7 | Perfil de GitHub | Fuera del repo. Independiente; se puede hacer en cualquier momento. |
| — | Opcional | GIF de la búsqueda de ítems; dominio propio. |

Las fases 4 y 5 comparten material: si se hace antes la 5, la imagen OG sale de una de sus capturas.

### Ya hecho, no rehacer
- `README.md` y `README_es.md` existen y están bien escritos (inglés y español). No reescribirlos: solo añadir lo que pide este plan.
- `LICENSE`, y la descripción y los topics del repo en GitHub.
- `public/robots.txt` es el de Rails por defecto y es correcto. No tocarlo.
- La aplicación es **solo en español**. No añadir i18n ni describirla como bilingüe o multiidioma en ningún texto.

### Normas de trabajo para todas las fases
- **Ni commit ni push** sin preguntar antes. Git, solo lectura (`status`, `diff`, `log`, `show`): los comandos que modifican los ejecuta el usuario, o se piden de uno en uno.
- La rama actual es `feature/partida`, con cambios de `PLAN_PARTIDAS` sin commitear. **Preguntar en qué rama va cada fase antes de tocar nada** y no mezclar estos cambios con los de partidas.
- Preguntar siempre antes de ejecutar cualquier comando de Docker.
- Sin datos reales ni secretos en ningún fichero nuevo.

---

## Fase 1 — Limpieza de git

- **`notas.txt`** sigue trackeado, así que es público. Debe quedarse en local:
  - `git rm --cached notas.txt` (lo ejecuta el usuario).
  - Añadir `notas.txt` al `.gitignore`. Ojo: el `.gitignore` ya tiene cambios sin commitear (la entrada `.claude`, de otra cosa); esta línea se suma a esos.
- **Fichero `2`** del raíz (1197 bytes): salida del instalador de Devise capturada por un `2>` mal escrito. Ya está en `.gitignore`. Borrarlo del disco.

## Fase 2 — Configuración en el README

Se descarta el `.env.example` (y su generador): la configuración ya tiene valores por defecto y `config/env_vars.rb` es la referencia. Queda solo arreglar el README.

- **Corregir los README**: la línea 24 de ambos dice *app/lib/env_vars*, pero el fichero está en **`config/env_vars.rb`**.
- Opcional: aclarar que en desarrollo no hace falta configurar nada, y enlazar `Desarrollo.md` (se queda en la raíz).

## Fase 3 — Integración continua

No existe `.github/workflows`.

- Crear `.github/workflows/ci.yml`: Ruby 3.4.7 (`.ruby-version` y `Gemfile`), servicio PostgreSQL, `bundle install`, `bin/rails db:prepare` y `bin/rails test`.
- **Prerrequisito: `config/database.yml` no tiene sección `test`.** Solo hay `default` (con `host: db`, `user/password: postgres`, pensado para Docker Compose), `development` y `production`. Hay que decidir cómo se conecta el CI:
  - Opción A (recomendada): añadir una sección `test` que lea `DATABASE_URL`, o dejar que el CI exporte `DATABASE_URL`, sin tocar `default` ni el flujo de Docker.
  - Opción B: ejecutar el CI con host `db` (alias en el servicio). Más frágil.
  - Comprobar también cómo trabaja `bin/rails test` hoy en local (si alguien lo ejecuta desde Docker, `RAILS_ENV=test` ya tendría que fallar sin sección `test`).
- Variables de entorno del CI: `RAILS_ENV=test`, y las que necesite `EnvVars` en `test` (S3 y correo). `S3_*` tienen valores de desarrollo por defecto (`http://minio:9000`): ojo con el initializer de Active Storage, que **crea el bucket al arrancar** y falla ante credenciales rechazadas; si no responde el servicio, solo registra el error. Verificar que el arranque en test no queda colgado o roto y, si hace falta, usar `IMAGE_STORAGE_BACKEND=local`.
- Hay 25 ficheros de test. `test/system/` usa Capybara con Selenium y necesita navegador: **job aparte**, o fuera del CI si complica. Lo prioritario es que `rails test` pase en verde.
- Puede haber tests rotos de antes: arreglarlos solo si es trivial; si no, avisar antes de desactivarlos u omitirlos.
- Cachear gemas (`ruby/setup-ruby` con `bundler-cache: true`).
- **Badge** del workflow arriba en `README.md` y `README_es.md`. La URL lleva el nombre de la rama (`master`).

## Fase 4 — Etiquetas Open Graph

Comprobado el 12/11/2026 contra producción: el `<head>` solo tenía `title`, `viewport`, `google-site-verification`, csrf y csp. No había etiquetas Open Graph ni `meta description`, así que al pegar https://rol.varacia.work.gd en LinkedIn, WhatsApp, Discord, Slack o Twitter no se generaba tarjeta (en LinkedIn fallaba al intentar cargarla).

**Primera versión, mínima (2026-11-15, sin verificar en producción).** Bloque de etiquetas en el `<head>` de `app/views/layouts/application.html.erb`, con una descripción y una imagen fijas para todo el sitio:
- `meta description`, `og:site_name`, `og:type`, `og:locale` (`es_ES`), `og:title`, `og:description`, `og:url`, `og:image` (con `width`, `height` y `alt`) y las `twitter:*` equivalentes (`summary_large_image`).
- El título de cada página reutiliza el `content_for :title` que ya existía.
- `og-default.png` (1200x630, en `app/assets/images/`): fondo de ilustración atenuado, personaje y título, sin cifras que envejezcan. La URL sale de `image_url` (absoluta).
- `theme-color` dinámico (`app/javascript/themeColor.js`, lee `--c_base` de la paleta), comprobado en móvil.

**Al desplegar:** comprobar que `og:url` y `og:image` salen con `https://rol.varacia.work.gd` y no con `http` ni `localhost` (proxy de Render, `APP_HOST`), y pasar el enlace por el Post Inspector de LinkedIn y el Sharing Debugger de Facebook, que además refrescan la caché del enlace.

**Futuro (sin fecha):**
- Descripción e imagen sobrescribibles por página con `content_for` (`:description`, `:og_image`). Si se sobrescribe la imagen, dejar de emitir el ancho, alto y `alt` de la de por defecto.
- Descripción propia en los `show` (clase, ítem, mob, habilidad): ayudante `meta_description(texto)` (texto plano de ActionText cortado a ~160; en ítems, `full_efecto`) y un `content_for :description` por vista. Los personajes se dejan fuera.
- Imagen por entidad: las URLs actuales son `download_image_path` (relativas); `feature/partida` las cambia a Active Storage. Si hay conflicto en el merge, se deja al otro desarrollo.
- Herramienta propia de renderizado HTML a imagen, para tarjetas por entidad (MiniMagick y ruby-vips ya están en el Gemfile; Satori y wkhtmltoimage descartados).
- Texto: «miles de opciones» frente a «más de mil» (hay 59 clases + 776 habilidades + 357 ítems = 1192).

Descartado: descripción por sección y ampliar el título de la home.

## Fase 5 — Capturas en el README

`README.md` y `README_es.md` tienen **cero imágenes**.

- Crear `docs/screenshots/`.
- Capturar de https://rol.varacia.work.gd:
  1. Ficha de personaje.
  2. Lista de ítems, con algo escrito en la búsqueda en vivo.
  3. Lista de clases.
  4. Galería con los filtros por etiqueta.
  5. Lista de mobs.
- **Con la sesión cerrada.** Las anteriores llevaban el correo visible arriba a la derecha y no se pueden publicar.
- **Antes de capturar los mobs**, arreglar o filtrar el placeholder «AYUDITA CON LA FOTO». No aparece en el código ni en las migraciones: es contenido en la BD (probablemente un mob o su título de imagen). Localizarlo y decidir con el usuario si se corrige en producción, se oculta o se filtra.
- Insertarlas en los dos README con texto alternativo, en el idioma de cada uno.
- Reutilizar una para la imagen OG (fase 4) a 1200x630.

No se puede capturar sin un navegador: si no hay herramienta de navegador disponible, lo hace el usuario y yo preparo la estructura y el texto de los README.

## Fase 6 — Descartada

Se mantiene `master` como rama principal (decisión del usuario): no se renombra a `main`.

## Fase 7 — Perfil de GitHub (fuera del repo)

- Descripción en `tdi` y en el repo de la FFT en C++.
- Fijar los repos destacados, con `rolweb` primero.
- Archivar o borrar `rolweb-minio-production` si sigue vacío (comprobar antes).

## Fase 8 — Pruebas: hacerlas reales y visibles

Estado comprobado el 16/11/2026 sobre el working tree.

**Lo que hay.** 25 ficheros de test repartidos así: 12 en `controllers/`, 10 en `models/`, 2 en `system/` y 1 en `channels/`. Unas 47 aserciones en total. La pila es la estándar de Rails: **Minitest** como marco, **Capybara** para describir la interacción de usuario y **Selenium** para ejecutarla en un Chrome real. `capybara`, `selenium-webdriver` y `webdrivers` ya están en el `Gemfile`.

**El problema.** Los dos ficheros de `test/system/` son `contextoloots_test.rb` y `cuentos_test.rb`, y sus pruebas son las que genera el scaffold: «visiting the index», «should create», «should update», «should destroy». Cubren dos modelos secundarios y no tocan ningún flujo representativo de la aplicación.

Esto importa porque la existencia de pruebas de sistema se está usando como argumento en el CV y en los perfiles de empleo. La infraestructura es real, pero el contenido no respalda la afirmación. Un revisor que abra `test/system/` ve código generado.

**Qué hacer.** No hace falta cobertura amplia: bastan tres o cuatro pruebas de sistema sobre flujos que solo existen en este proyecto. Candidatos, por orden de valor:

1. **Búsqueda en vivo de ítems.** Visitar la lista, escribir en el buscador y comprobar que los resultados cambian sin recargar. Es la funcionalidad que mejor se enseña y la que irá en el GIF del README.
2. **Galería con filtros por etiqueta.** Aplicar un filtro y comprobar el subconjunto resultante.
3. **Alta y acceso de usuario** (Devise), hasta llegar a una página que requiera sesión.
4. **Ficha de personaje con actualización en tiempo real.** La más valiosa y la más delicada: valida Turbo Streams sobre ActionCable, las acciones de stream propias y el gestor de secuencia. Dejarla para el final y solo si las anteriores salen limpias.

**Documentarlo.** Ahora mismo ningún README menciona que el proyecto tiene pruebas. Añadir a `README.md` y `README_es.md` una sección corta con: la pila (Minitest, Capybara, Selenium), qué cubre cada capa, y cómo se ejecutan (`bin/rails test` y `bin/rails test:system`). Va junto al badge de la fase 3.

**Relación con otras fases.**
- Depende de la **fase 3**: el CI deja los tests de sistema en un job aparte o fuera. Las pruebas nuevas tienen que poder ejecutarse en local aunque el CI solo corra `bin/rails test`.
- Alimenta la **fase 5**: los flujos elegidos son los mismos que hay que capturar para el README.
- Antes de añadir nada, **comprobar que lo que ya existe pasa en verde**. Si hay tests rotos de antes, eso va primero (ya está anotado en Riesgos).

**Pendiente de concretar.**
- ¿Cuántas pruebas nuevas? Propuesta: las tres primeras de la lista, y la cuarta solo si el tiempo y la estabilidad lo permiten.
- ¿Se ejecutan los tests de sistema en el CI o se quedan en local? Depende de cómo quede el job de navegador en la fase 3.
- ¿Hay tests rotos actualmente? Hay que ejecutar la suite antes de decidir nada.

**Riesgo.** Las pruebas de sistema con WebSockets son las más frágiles de escribir y las que más falsos negativos dan en CI. Si la número 4 se complica, se descarta sin drama: con las tres primeras la afirmación del CV ya es cierta.

## Opcional

- GIF corto de la búsqueda en vivo de ítems para el README.
- Sustituir `rol.varacia.work.gd` por un dominio propio. Si se hace, hay que actualizar: README (x2), `og:url`/`og:image`, `APP_HOST` y la verificación de Google.

---

## Pendiente de concretar

1. **Ramas**: ¿en qué rama va cada fase? Propuesta: fases 1 a 4 en una rama nueva desde `master`, para no mezclarlas con `feature/partida`.
2. **`database.yml`**: ¿sección `test` con `DATABASE_URL` (opción A) o configuración solo en el CI?
3. **«AYUDITA CON LA FOTO»**: ¿se corrige en la BD de producción o se filtra en la vista?
4. **Capturas**: ¿las hace el usuario o hay navegador disponible para hacerlas?
5. **Orden de la 4 y la 5**: ¿OG primero con una imagen provisional o esperar a las capturas?

---

## Riesgos

- **CI sin sección `test`** en `database.yml`: si no se resuelve, `db:prepare` falla. Cualquier cambio en ese fichero afecta también al entorno de Docker local, así que no debe tocar `default`.
- **Initializer de Active Storage** en el arranque del CI: crea el bucket y puede fallar o dejar el arranque esperando si apunta a un MinIO inexistente.
- **Tests rotos** de antes que impidan el verde del CI: decidir caso a caso.
- **Caché de redes sociales** con la tarjeta antigua: tras desplegar, hay que forzar la actualización desde las herramientas de LinkedIn y Facebook.
