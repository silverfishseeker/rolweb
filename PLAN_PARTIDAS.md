# Plan: sistema de partidas, combates, historial y tiendas

> Documento temporal de diseño. Se elimina al terminar el desarrollo.
> Última actualización: 2026-10-15.

## Objetivo

Herramientas para ayudar a **ejecutar** una partida de rol desde la web:

- **Partidas**, gestionadas por un master, con uno o varios grupos de personajes.
- **Historial en vivo** de la partida: chat y tiradas de dados resueltas en el servidor.
- **Combates** con campo de batalla, orden de turno e integrantes (personajes y mobs).
- **Tiendas** sencillas, propiedad de un master.

Principio rector: **no se automatiza ninguna regla del juego** (efectos de habilidades, interacciones, daño...). La herramienta solo facilita anotar y llevar el estado de forma cómoda. Las únicas "automatizaciones" son contables o de azar: tirar dados, restar oro y añadir ítems al inventario al comprar.

---

## Orden de implementación

| Fase | Contenido | Por qué en este orden |
|---|---|---|
| 1 | Orden genérico (refactor de `Ordenado`) | Lo necesita el combate para el orden de turno y de espacios. Toca una funcionalidad en producción (orden de las fichas), así que conviene hacerla aislada y verificarla antes de construir encima. |
| 2 | Imágenes múltiples + `icono` en Mob y Personaje | También es un refactor de algo existente (uploader + backup). El combate lo necesita para pintar los iconos. Es independiente del resto. |
| 3 | Partida | Base de todo lo demás: historial y combates cuelgan de ella. |
| 4 | Historial: chat, tiradas y constructor de dados | El motor de tiradas (resolución en servidor) lo reutiliza el botón "Iniciar combate". |
| 5 | Combate | La pieza más grande; depende de 1, 2, 3 y 4. |
| 6 | Tiendas | Independiente de todo; se puede adelantar en cualquier momento. |
| — | Futuro (sin diseñar) | Ítems de mob visibles sin desvelar su ficha; espacios de combate no lineales. |

### Espacio de nombres
Todos los modelos nuevos de las fases 3 a 6 (Partida, historial, combate, tiendas) irán dentro de un **espacio de nombres propio**, para organizarlos, igual que `Pj` o `Ritual`. El nombre elegido es **`Mesa`** (`Mesa::Partida`, `Mesa::Combate`, `Mesa::EntradaHistorial`, `Mesa::Tienda`...), con tablas `mesa_*`.
- `Orden` y `Ordenado` se quedan fuera, en el nivel superior, porque son genéricos.
- El campo `icono` de la fase 2 también se queda fuera, porque es de `Mob` y `Personaje`.
- Ojo: `Backup.fix_classify` tiene la lista `SPACE_NAMES = ["Pj", "Ritual"]` para resolver las clases desde el nombre de las tablas. El nuevo espacio habrá que añadirlo ahí.

### Normas de trabajo para todas las fases
- Las migraciones se separan por pasos: primero el esquema, luego el relleno de datos y por último la limpieza.
- Los rellenos de datos, por norma, no van en migraciones; solo cuando se indique expresamente. En ese caso: SQL puro sin modelos, idempotentes, con guarda por si se re-ejecutan cuando ya no existen sus columnas, y con un `down` que no pierda datos.
- Antes de revertir migraciones, comprobar el estado real de `schema_migrations`.
- Sin reglas en la BD (únicos, `NOT NULL`, claves foráneas...). Las reglas van en los modelos de Rails, y solo si el estado inválido es alcanzable por algún flujo y supondría un problema real. Los índices normales para rendimiento sí.
- Preguntar siempre antes de ejecutar cualquier comando de Docker.

---

## Fase 1 — Orden genérico ✅ Terminada (2026-10-15)

Hoy `Pj::Ordenado` está atado a un personaje (`belongs_to :personaje` + `enum :list`). Se generaliza:

- **`Pj::Ordenado` pasa a ser `Ordenado`**, fuera del espacio `Pj`, porque ya es genérico. Su tabla `pj_ordenados` se renombra a `ordenados`.
  - `belongs_to :personaje` se generaliza a `belongs_to :entidad` (polimórfica): respecto a quién se ordena (hoy un `Personaje`; en el futuro, un `Combate`...).
  - `enum :list` se mantiene. Las listas de combate (`integrantes`, `espacios`) se añadirán al enum más adelante, cuando hagan falta.
  - Queda: qué se ordena (`ordenable`), respecto a quién (`entidad`), en qué lista (`list`) y su `position`.
  - Restricciones en BD:
    - El índice único (`ordenable`, `list`) desaparece sin sustituto. Ningún flujo mete el mismo elemento dos veces en una lista, así que tampoco lleva validación.
    - El *unique constraint* **diferido** (`personaje_id`, `list`, `position`) pasa a ser (`entidad`, `list`, `position`). Es la única regla en BD que se conserva, porque ya existía y hay código que depende de ella: el reintento por `RecordNotUnique` de `Ordenable#after_create` (posiciones en carrera) y el `rescue` de `restore_ordenado_position` en `PersonajesController`. Se mantiene (confirmado).
- **Concern `Ordenable`**: cada modelo solo implementa `ordenado_lists`, que devuelve pares `[entidad, list]`.
  - Un mismo elemento puede estar en varias listas, cada una respecto a su entidad, por ejemplo `[[personaje, :inventario], [personaje, :equipo]]`.
  - Como un elemento solo puede estar una vez en cada lista, `ordenado_for`, `ordenado_position` y `set_orden` buscan solo por la lista (por defecto, la del primer par).
  - `Pj::Calculado` devuelve `[[hasCalculados, :calculados]]` solo si pertenece a un `Personaje`.
  - `Pj::ParteCuerpo` necesita añadir `belongs_to :personaje`, que hoy no tiene.
- **Código que toca `personaje_id`** y hay que adaptar:
  - `Habilidad#after_update` (cambio de lista al cambiar el tipo).
  - `PersonajesController`: búsqueda de hermanos en `broadcast_upsert_item_copy` (`Ordenado.where(entidad: @x, list: ...)`) y la comprobación de propiedad en `reorder` (`entidad == @x`).
  - Las vistas solo usan `ordenado_for` y `ordenado_position`, así que no cambian.

### Migración (un único despliegue)
**`20261015120000_generalize_ordenados`**, solo de esquema y reversible sin pérdida de datos:
- Renombra `pj_ordenados` a `ordenados`.
- Renombra `personaje_id` a `entidad_id`.
- Añade `entidad_type` con valor por defecto `'Personaje'`, que rellena las filas existentes, y luego quita el valor por defecto.
- Quita el índice único (`ordenable`, `list`) y el índice redundante sobre `personaje_id`.
- Sustituye el *unique* diferido por el nuevo sobre (`entidad`, `list`, `position`).

No hace falta migración de datos: `list` no cambia y el resto es renombrar.

**Backups antiguos**: contienen la tabla `pj_ordenados`. Para restaurar uno, hay que hacerlo **antes** de aplicar estas migraciones y aplicarlas después; con el esquema nuevo, la comprobación estricta del restore fallaría.

## Fase 2 — Active Storage e icono

**Paso 1, migrado en desarrollo (2026-10-18; pendiente de producción)**: migrar `SilverImageUploader` a **Active Storage**.
- Servicio `s3` estándar de Rails sin ACL (R2 no las admite) y con checksums `when_required`. Las URLs públicas salen del ayudante `imagen_url`, a partir de `S3_PUBLIC_URL`. `local` usa `Disk`.
- `IMAGE_STORAGE_BACKEND` elige el servicio de `config/storage.yml`.
- `has_one_image(name = :image, mode:)` (concern `HasOneImage`) convierte a WebP antes de adjuntar y define `remove_#{name}!`.
- Las imágenes se sirven directamente desde R2 con `Cache-Control` inmutable; el fallo de carga se resuelve en el cliente con `onerror`.
- Precarga automática de asociaciones con la gema `goldiloader`: no hacen falta `includes` ni `with_attached_image` en controladores y vistas.
- Backup: si falta el archivo de algún blob, el backup completo falla directamente (error `FileNotFoundError`).
- Cada imagen se sube con `Content-Disposition: inline; filename=<nombre original>` (inicializador `active_storage.rb`) y la migración lo aplica a las existentes copiando cada objeto sobre sí mismo; así el navegador propone el nombre original al guardar. La restauración de backups lo conserva.
- Si el bucket no existe se crea al arrancar la aplicación (initializer `active_storage.rb`), como hacía el antiguo uploader, y se intenta darle lectura pública con una política de bucket S3. Si el servicio no la admite (p. ej. Cloudflare R2), solo se avisa en el registro: la lectura pública se activa en su panel. Si el servicio no responde (red caída o 5xx), se registra el error y el arranque sigue; cualquier otro rechazo del servicio (credenciales, nombre inválido...) interrumpe el arranque con un mensaje claro.
- Eliminados: uploaders, cachés de imagen, `Image`, `SilverImage`, `ImagesController` y la tabla `images`.
- **Migración** `MigrateImagesToActiveStorage`, por indicación expresa, sin descargar ni volver a subir nada:
  - Por cada registro con `image`, un `HEAD` al objeto en R2 da `byte_size`, `content_type`, `filename` (metadato `nombre`) y `checksum` (ETag = MD5, en base64).
  - Inserta el blob con la misma `key` y su adjunto; quita las columnas `image` y la tabla `images`.
  - SQL puro e idempotente. El `down` rellena `image` desde los blobs y borra solo filas de Active Storage, nunca objetos de R2.
- **Backup**: las tablas de Active Storage se vuelcan como el resto. Las imágenes van a `images/<key>`; al restaurar se vacía el *bucket* y se suben con la misma `key`. Los backups sin imágenes no tocan el *bucket*.
- **Backups antiguos**: no se admiten; para restaurar uno, hacerlo antes de migrar.
- Pendiente opcional: script para poner `Cache-Control` a los objetos ya existentes en R2.

**Paso 2, probado en desarrollo (2026-10-24)**: campo `icono` (`has_one_image :icono`) en `Mob` y en `Personaje`, con su campo en los formularios. En combate se usa `icono || image`.
- `Mob`: `has_one_image :icono` (Active Storage), con casilla «Eliminar icono» en el formulario.
- `Personaje`: el icono es una `Picture` más (`belongs_to :icono, class_name: "Picture"`, columna `personajes.icono_id`), con su título y etiquetas igual que la imagen. Migración `AddIconoToPersonajes` (solo añade la columna). Ojo: los iconos de personaje, al ser `Picture`, salen también en la galería, como ya pasa con la imagen del personaje.
- Parcial `personajes/_form_picture`: sección de imagen o icono del formulario de Personaje (vista previa, subida, título, etiquetas y, en el icono, «Eliminar»). Se procesa en `process_associations_for` con el mismo código para ambos.
- Parcial `shared/_icono`: icono circular con borde cuyo tamaño (100 px) se define por CSS en `.icono-circular`; usa `icono_o_imagen` (icono, si no la imagen base, si no `FotoPorDefecto`). En el `show` de Personaje, bajo el oro y sobre las alertas. Mob: lo muestra su `show` fuera de la carta.
- Los iconos no aparecen en ninguna carta.

## Fase 3 — Partida

**Implementada en desarrollo (pendiente de revisar y probar).** Módulo `Mesa` (prefijo `mesa_`, añadido a `Backup::SPACE_NAMES`), migración `CreateMesaPartidas` (`mesa_partidas` y la unión `mesa_partidas_personajegroups`), `Mesa::Partida`, `Mesa::PartidasController`, vistas en `app/views/mesa/partidas`, ruta `mesa/partidas` y menú «Partidas» en la barra, solo con sesión: despliega las partidas que posee o en las que participa el usuario (o un aviso si no hay ninguna) y, para master o superior, «Nueva partida». El botón principal lleva al listado, con secciones «Propietario» (master o superior), «Participando» y, para admin, «Todas». «Participando» = tener un personaje en un grupo de la partida; una partida propia no se repite en esa sección. `Personajegroup#partidas` y `User#partidas_propias` (con `dependent: :destroy`) cierran las relaciones; `User#partidas_participando` y `User#partidas` (propias y en las que participa) calculan la visibilidad.

- **`Partida`**: `belongs_to :user` (dueño, rango master o superior) y `nombre`.
- Relación **N:N** con `Personajegroup` mediante una tabla de unión. El master añade y quita grupos de su partida.
- `has_many :combates` y `has_many :entrada_historials`.
- **Permisos**:
  - Crear: rango master o superior; el creador queda como dueño.
  - Editar, borrar y gestionar grupos: el dueño, los administradores y los superadministradores (estos dos últimos, de cualquier partida).
  - Un master solo puede añadir a su partida **grupos de los que es propietario** (`Personajegroup#users`). Los administradores y superadministradores pueden añadir cualquiera.
  - **Ver la partida y participar en el historial**: el dueño, los administradores y superadministradores, y los usuarios con algún personaje en alguno de los grupos de la partida.
    - Ser propietario del grupo (`Personajegroup#users`) no da acceso por sí solo: lo que cuenta es ser el propietario de un personaje que esté en uno de los grupos de la partida.
- Borrar la partida elimina en cascada sus combates y su historial.

## Fase 4 — Historial, chat y tiradas

### Modelo
- **`EntradaHistorial`**: `belongs_to :partida`, `belongs_to :user`, fecha (`created_at`) y `contenido` polimórfico.
  - **`Mensaje`**: `texto`.
  - **`Tirada`**: `formula` (texto de construcción) y `resultado`.
- La tirada **no guarda personaje**: un jugador puede llevar varios personajes, así que solo se sabe el usuario.
  - Si se usan estadísticas, la fórmula guardada ya lleva el valor resuelto y de quién es, como texto. Por ejemplo: `1d20 + FU Amélie (-3) + 2`.

### Constructor de tiradas (UI)
- Botones de dados: d4, d6, d8, d10, d12, d20 y d100. Se pueden añadir varios, como `2d6`.
- Selector de personaje (de entre los del usuario en la partida) y botones o desplegable con sus estadísticas: FU, IN, DE, CO, RE, PE, Maná...
  - Se pueden añadir varias; cada una se añade en dos clics.
- Modificador numérico libre (+/-).
- Se ve el texto de la tirada que se va formando; un botón **"Lanzar"** la envía.

### Resolución (anti-trampas)
- **Todo se calcula en el servidor**:
  - Los dados se tiran allí.
  - Los modificadores de estadística se resuelven allí, a partir del personaje indicado en la petición. Se comprueba que es del usuario, pero no se guarda.
  - El cliente nunca envía resultados, solo la fórmula.
- Gramática mínima: `termino ((+|-) termino)*`, donde un término es `NdM`, un entero o una sigla de estadística.
- Las siglas vienen de `siglas` de `Pj::MetaTipo`, que `TipoEstadistic` hereda por STI.

### En vivo
- Al crear una entrada se difunde por Turbo Streams al canal de la partida: el dueño y los miembros, con la página protegida por el control de acceso.
- Al recibir una tirada, el cliente reproduce una **animación de dados** y después revela el resultado, que ya viene decidido por el servidor.
- Infraestructura: Turbo Streams ya se usa en las fichas. Adaptador `async`: válido mientras Render ejecute un único proceso web.

## Fase 5 — Combate

### Modelo
- **`Combate`**: `belongs_to :partida`, `nombre`, `ronda_actual` y puntero de turno.
  - No tiene estado de "finalizado"; solo lo borra el master, en cascada.
- **`EspacioCombate`**: `belongs_to :combate`.
  - Lineal por ahora, ordenado con el `Orden` del combate de nombre `espacios`.
  - Entidad propia para poder ampliarla después (coberturas, alturas, terreno...).
- **`Integrante`** (STI, tabla `integrantes`): `combate`, `espacio_combate` (vacío = sin colocar) y su orden en el `Orden` del combate de nombre `integrantes`.
  - **No guarda la iniciativa**, solo el orden resultante y la posición.
  - **`IntegrantePersonaje`**: `personaje`. Lee y edita **directamente la ficha real** (sangre, estabilidad, partes del cuerpo...), sin copias.
  - **`IntegranteMob`**: `mob` (plantilla, nunca se modifica), `nombre` (p. ej. "Goblin 2"), `sangre_actual` y `estabilidad_actual`, copiados del Mob al crearlo.
    - Admite **estados alterados de cualquier ámbito** a través de `Pj::HasEstadoalterado` (polimórfico). Hay que saltar la validación de ámbito cuando `target_type == "IntegranteMob"`.

### Inicio y orden de turno
- Botón **"Iniciar combate"**: tira la iniciativa de todos los integrantes presentes (`1d10 + PE`, según las reglas) y crea el orden inicial.
  - Lo que no tiene una estadística cuenta como 0, así que los mobs (sin Percepción) tiran `1d10` a secas.
  - Las tiradas quedan en el historial.
- El orden **puede cambiar por efectos durante el combate**: el master puede reordenar libremente.

### Campo de batalla (UI)
- Fila de espacios. En cada espacio se ven **siempre** el icono y el nombre de sus integrantes.
- **Flotando bajo el icono, siempre públicos**: estados alterados y alertas del personaje (sangre baja, parte grave...).
- **Pop-up al pasar el ratón** con lo importante: sangre, estabilidad, penetración, armadura, etc. El contenido exacto se concretará al llegar a esta fase.
  - **Master**: ve siempre todos los pop-ups.
  - **Personajes**: nueva configuración en `Personaje` para que su pop-up sea público o no (p. ej. `stats_combate_publicas`, por defecto sí).
  - **Mobs**: nombre e icono siempre visibles; su pop-up, **oculto para los jugadores**.

### Permisos dentro del combate
- **Master**: crea y borra combates, añade y quita integrantes, gestiona espacios y orden, y puede tocarlo todo.
- **Jugador**: solo modifica lo de **sus propios personajes**; nunca otros personajes ni mobs.

### En vivo
- Los cambios del combate (posiciones, orden, estados, sangre...) se difunden a todos los que lo están viendo.

## Fase 6 — Tiendas

- **`Tienda`**: `belongs_to :user` (master dueño) y `nombre`. Independiente de las partidas y reutilizable.
- **`TiendaItem`**: `tienda`, `item` y `precio` propio de esa tienda.
- **Comprar**: resta `precio × cantidad` del oro del personaje (puede quedar en negativo) y crea o incrementa su `Pj::PersonajeHasItem`.
- **No hay venta** en esta versión.
- La gestiona solo su dueño.

---

## Pendiente de concretar

1. **Empates de iniciativa**: las reglas dicen repetir entre los empatados. ¿Lo hace el botón de inicio automáticamente?
2. **`Tirada.resultado`**: ¿solo el total, o el total con el desglose por dado (p. ej. `[14] + (-3) + 2 = 13`)? Propuesta: el desglose en texto, para que se vea también al recargar.
3. **Alertas de mobs**: los mobs no tienen ficha; ¿se calculan con sus valores actuales (sangre 0, estabilidad 0...)?
4. **Tiendas**: ¿quién puede verlas y comprar en ellas? ¿Los jugadores de las partidas del master, o el master registra la compra por ellos?
5. **Nombre de `EntradaHistorial`**: se mantiene el que propusiste; si se prefiere uno más corto, `Suceso`.
6. **¿Qué personajes pueden ser integrantes?**: propuesta, solo los de los grupos de la partida.

---

## Riesgos al desplegar en producción

No se despliega hasta completar el plan de partidas entero. Aquí se apuntan, por fase, las cosas que podrían fallar al actualizar producción y que puede que haya que arreglar; se revisan antes de desplegar.

### Fase 2 — Active Storage

Cosas del paso 1 que podrían fallar al actualizar y que habría que revisar antes:

- **Backup completo antes de migrar.** La migración borra la tabla `images` y las columnas `image`. El `down` las recupera desde los blobs, pero el backup es el seguro real.
- **`CopyObject` con `REPLACE` en R2, sin comprobar.** La migración copia cada objeto sobre sí mismo para fijar `Content-Disposition` y `Cache-Control`. Funciona en MinIO, pero no se ha probado en R2, que tiene compatibilidad S3 parcial. Si lo rechaza, la migración falla con un error claro y se puede relanzar, pero las imágenes quedarían sin el nombre original al descargarlas. Probar antes con un solo objeto.
- **`S3_PUBLIC_URL` debe definirse a mano.** Tiene un valor por defecto de desarrollo (`http://localhost:9000/cubo`), así que la comprobación de variables obligatorias de producción no la detecta si falta. Sin ella, las URLs de las imágenes apuntarían a localhost.
- **Lectura pública del bucket en R2.** El initializer no puede activarla (R2 no admite políticas de bucket): se activa en el panel de Cloudflare, con el dominio público (`r2.dev` o propio) que se use en `S3_PUBLIC_URL`. Si el bucket no existe, el initializer lo crea y deja un aviso en el registro.

### Limpieza del esquema (2026-10-24)

- **`DropPersonajesUsers` borra la tabla `personajes_users`** (la relación `viewUsers`/`viewPersonajes` no la usaba nada). Antes de migrar en producción, comprobar que esté vacía; el `down` solo recrea la tabla, no sus filas.
- **`personajes.oro` pasa de `integer` a `decimal`.** Los valores existentes se conservan, pero los decimales que ya se truncaron al guardar no se pueden recuperar.
