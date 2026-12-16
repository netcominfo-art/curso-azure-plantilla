*TARDE 3 · LABORATORIO 6*

# Tus datos en PostgreSQL y Redis

_Los datos de tu app pasan de un archivo a una base de datos gestionada, y una caché en memoria evita repetir consultas. Trabajas dentro de dos servicios compartidos sin poder romperlos._

> **Estado: validado el 16 dic** con el usuario de prueba `alumno99` (pasos 1-15, Cierre y retos 1 y 3). Tiempos de clase pendientes de medir.

- **Objetivo:** ver los dos servicios con la CLI y en el Portal, crear y consultar tu tabla en PostgreSQL, usar Redis con tu prefijo y aplicar el patrón cache-aside entre los dos.
- **Patrón de hoy, en cada servicio:** **CLI** (lo ves y lo usas) → **Portal** (lo ves montado) → **dentro** (trabajas con los datos). Antes de los pasos marcados **Predice**, escribe en `notas-l6.md` lo que crees que pasará.
- **Tiempo:** 75 min en un bloque continuo, con control del formador en los min 15, 30, 45 y 60.
- **Resultado:** tu tabla `items` en `db_alumnoNN`, una consulta escrita por ti, y `cache-aside.sh` mostrando un MISS seguido de HITs.
- **Recursos nuevos:** ninguno tuyo. El servidor PostgreSQL y Redis son del formador. Tú tienes:
  - **Reader** sobre los dos (ver);
  - permiso de **datos** solo sobre lo tuyo (trabajar).

> **Cómo usar esta guía.** Cada paso da el **objetivo** y una **pista**. Inténtalo 2-3 minutos. Justo debajo está la **Solución**, siempre visible.

> **Dónde se trabaja.**
> - Comandos: en la **terminal 1** del Codespace.
> - El Portal: en la **ventana privada**, con tu usuario del curso.
> - psql y redis-cli se ejecutan **en contenedores**, mediante los scripts del curso. No hay que instalar nada.

> **Mapa del laboratorio.**
>
> | Bloque | Pasos | Qué tienes al terminarlo | Control |
> |---|---|---|---|
> | 1. Ver PostgreSQL | 1 a 3 | El servidor y tu base de datos, vistos con la CLI y en el Portal | min 15 |
> | 2. Tus datos en PostgreSQL | 4 a 8 | Tabla `items` cargada y una consulta propia | min 30 |
> | 3. Redis | 9 a 11 | Claves con tu prefijo y caducidad | min 45 |
> | 4. Cache-aside | 12 a 15 | MISS, después HITs, y Metrics en el Portal | min 60 |
> | 5. Cerrar | Cierre | Estado final comprobado. **Fin del laboratorio** | |

## Prerrequisitos

| Elemento | Cómo se comprueba |
|---|---|
| Laboratorio 5 terminado | Tu web muestra la tabla de datos |
| Sesión de Azure con tu usuario del curso | `az account show --query user.name -o tsv` |
| Docker en marcha en el Codespace | `docker ps` no da error |
| Nombres de los servicios publicados | `cat scripts/datos-curso.env` muestra `PG_HOST` y `REDIS_HOST` rellenos |

## Material de partida

| Archivo | Qué es |
|---|---|
| `scripts/datos-curso.env` | Nombres del servidor PostgreSQL y de Redis del curso (sin secretos) |
| `scripts/psql.sh` | Pide tu token de Entra ID y abre psql en **tu** base de datos |
| `scripts/redis.sh` | Pide tu token de Entra ID y abre redis-cli contra Redis (TLS) |
| `scripts/cache-aside.sh` | El patrón cache-aside: Redis primero; si no está, PostgreSQL y guardar en Redis |
| `sql/cargar-items.sql` | Carga `api/data/items.json` en tu tabla `items` |

---

## 1. Ver PostgreSQL

> **Para qué.** Antes de trabajar dentro, ves el recurso desde fuera. Tienes **Reader**: es el **plano de gestión** (ver, no tocar). En el diagrama del curso es la caja nueva **Datos**.

### 1. Carga el entorno y los nombres de los servicios

**Acción:** en la **terminal 1**:

```bash
# Ir a la raíz del repositorio y traer lo último del curso
cd "$(git rev-parse --show-toplevel)" && ./scripts/actualizar-curso.sh
# Cargar tus variables y los nombres de los servicios de datos
source curso.env && source scripts/datos-curso.env
# Ver los nombres
echo $PG_SERVER $REDIS_NAME
```

**Resultado esperado:** dos nombres, del tipo `pg-curso-XXXX redis-curso-XXXX` ◇.

### 2. Mira el servidor y las bases de datos con la CLI

**Objetivo:** ver el estado del servidor PostgreSQL y la lista de bases de datos.
**Pista:** `az postgres flexible-server show` y `az postgres flexible-server db list`, con `-g $DATOS_RG` y el nombre del servidor (`-n` en `show`, `-s` en `db list`).

**Solución:**

```bash
# Ver estado, versión, región y tamaño del servidor
az postgres flexible-server show -g $DATOS_RG -n $PG_SERVER --query "{estado:state, version:version, region:location, sku:sku.name}" -o table
# Listar las bases de datos del servidor
az postgres flexible-server db list -g $DATOS_RG -s $PG_SERVER --query "[].name" -o tsv
```

**Resultado esperado:**
- `Ready`, versión `16`, `northeurope` ◇ y `Standard_B1ms`.
- En la lista aparece tu `db_alumnoNN` junto a la del resto.

**Predice** (en `notas-l6.md`): eres **Reader** del servidor. ¿Qué pasará si intentas pararlo?

```bash
# Intentar parar el servidor compartido (debe fallar)
az postgres flexible-server stop -g $DATOS_RG -n $PG_SERVER
```

**Resultado esperado:** `AuthorizationFailed`. Puedes ver el servidor, pero no puedes cambiarlo.

### 3. Portal: el servidor montado

**Cuenta y ventana:** tu usuario del curso, en la **ventana privada**.
**Acción:**
1. En el buscador de arriba del Portal, escribe el valor de `echo $PG_SERVER` y pulsa el resultado de **Resources**. Si entras por el servicio **Azure Database for PostgreSQL flexible servers**, verás la lista con un solo servidor: pulsa en él.

   ![Lista de servidores PostgreSQL: pg-curso-northeurope-1, Ready, versión 16, North Europe](img/L6-p3-pg-lista.png)
2. **Overview**: comprueba estado, versión, región y **Compute + storage**.
   Fíjate en **Configuration** (`Burstable, B1ms`) y en el aviso naranja: este tamaño es para pruebas, no para producción. Los botones **Stop**, **Restart** y **Delete** se ven, pero con Reader fallarán.

   ![Overview del servidor PostgreSQL: Ready, North Europe, versión 16, Burstable B1ms y endpoint](img/L6-p3-pg-overview.png)
3. Menú de la izquierda: **Settings** › **Databases** ⚠. Localiza tu `db_alumnoNN`.
   Fíjate: un servidor, muchas bases de datos. Las de sistema (`azure_maintenance`, `azure_sys`) las gestiona Azure.

   ![Databases: azure_maintenance y azure_sys de sistema, y una db_alumnoNN por persona](img/L6-p3-pg-databases.png)
4. Menú de la izquierda: **Settings** › **Networking** ⚠. Mira la regla de firewall.
   Fíjate en **Encrypted connections** (TLS obligatorio) y en la regla `AllowAll` de `0.0.0.0` a `255.255.255.255`.

   ![Networking: acceso público activado y regla de firewall AllowAll de 0.0.0.0 a 255.255.255.255](img/L6-p3-pg-networking.png)
5. Menú de la izquierda: **Security** › **Authentication** ⚠.
   Fíjate en **Microsoft Entra authentication only**: no hay contraseñas de PostgreSQL. Abajo, el administrador de Entra ID es el formador; él creó tu usuario dentro de la base.

   ![Authentication: método Microsoft Entra authentication only y un administrador de Entra ID](img/L6-p3-pg-authentication.png)

**Resultado esperado:** lo mismo que en la CLI. En **Networking**, una regla que admite cualquier IP. La pone el formador porque la IP de los Codespaces cambia; en vuestro equipo el acceso sería por red privada. Si intentas cambiar algo, **Save** te dará error de permisos.

> ◆ **Control del formador (min 15):** todo el grupo ha visto `AuthorizationFailed` y su base de datos en el Portal.

> **Lo que acabas de hacer.** Has visto un **Azure Database for PostgreSQL flexible server** desde el plano de gestión. Azure se encarga del servidor: parches, copias de seguridad y disponibilidad. Tú no puedes tocarlo, y aun así vas a trabajar dentro.

---

## 2. Tus datos en PostgreSQL

> **Para qué.** Entrar en **el plano de datos** con tu propio usuario de Entra ID, sin contraseña. Hasta hoy, la API leía los datos de un archivo; ahora los tendrás en una tabla.

### 4. Entra en tu base de datos

**Acción:** en la **terminal 1**:

```bash
# Ver quién eres y en qué base de datos estás (pide un token de Entra ID y lo usa como contraseña)
./scripts/psql.sh -c "select current_user, current_database(), version();"
```

**Resultado esperado:**
- `current_user`: `alumnoNN@<dominio>`.
- `current_database`: `db_alumnoNN`.
- La versión de PostgreSQL.

La primera vez tarda unos segundos, porque descarga la imagen de psql.

> **Sintaxis nueva.** `psql -c "…"` ejecuta una sola instrucción SQL y sale. Sin `-c`, `./scripts/psql.sh` abre una sesión interactiva: escribes SQL terminado en `;` y sales con `\q`.

Abre `scripts/psql.sh` en el editor y localiza:
- la línea que pide el token (`az account get-access-token --resource-type oss-rdbms`);
- la línea que lo pasa como `PGPASSWORD`.

Ese token caduca solo. Si dentro de un rato ves un error de autenticación, vuelve a ejecutar el script.

### 5. Intenta entrar en la base de otra persona

**Predice** (en `notas-l6.md`): tienes un usuario válido en el servidor. ¿Puedes conectarte a `db_alumno01` (o a `db_alumno02` si tú eres alumno01)?

```bash
# Intentar conectar a la base de datos de otra persona (debe fallar)
./scripts/psql.sh -d db_alumno01 -c "select 1;"
```

**Resultado esperado:** `permission denied for database "db_alumno01"` y `User does not have CONNECT privilege`. Es un permiso **dentro de PostgreSQL**, distinto del Reader de Azure.

### 6. Crea tu tabla

**Objetivo:** crear la tabla `items` con las mismas columnas que los datos de la API.
**Pista:** mira `api/data/items.json`. Cada elemento tiene `id`, `nombre`, `equipo` y `estado`, todos texto. `id` es la clave primaria.

**Solución:**

```bash
# Crear la tabla items (id es la clave primaria)
./scripts/psql.sh -c "CREATE TABLE items (id text PRIMARY KEY, nombre text NOT NULL, equipo text, estado text);"
```

**Resultado esperado:** `CREATE TABLE`.

### 7. Carga los datos de la API

**Acción:** en la **terminal 1**:

```bash
# Cargar items.json en tu tabla
./scripts/psql.sh -f sql/cargar-items.sql
```

**Resultado esperado:** `INSERT 0 5` y `filas_en_items 5`. Si lo repites, `INSERT 0 0`: no duplica, por `ON CONFLICT`.

### 8. Escribe tu propia consulta

**Objetivo:** contar cuántos servicios tiene cada equipo, solo con los que están `activo`.
**Pista:** `SELECT equipo, count(*) FROM items WHERE … GROUP BY …;`. Abre una sesión interactiva con `./scripts/psql.sh` y prueba. Sal con `\q`.

**Solución** (inténtalo antes):

```bash
# Contar los servicios activos por equipo
./scripts/psql.sh -c "SELECT equipo, count(*) AS activos FROM items WHERE estado = 'activo' GROUP BY equipo ORDER BY activos DESC;"
```

**Resultado esperado:** `Backend 2` y `Plataforma 1`.

**Portal (Metrics):** en el servidor, menú de la izquierda **Monitoring** › **Metrics** ⚠ › métrica **Active Connections** ⚠. Hay un suelo de unas 7 conexiones internas del servicio aunque nadie consulte; las del grupo se suman encima. Pueden tardar 1-3 min en aparecer ⚠.

![Metrics del servidor PostgreSQL: Active Connections con un suelo de unas 7](img/L6-p8-pg-metrics-active-connections.png)

> ◆ **Control del formador (min 30):** cada persona enseña su consulta y su resultado.

> **Lo que acabas de hacer.**
> - Has trabajado en el **plano de datos**: una tabla en tu base de datos, con tu usuario de Entra ID y sin contraseña.
> - El formador no te ha dado ningún permiso de Azure para escribir: solo **Reader**.
> - Es la separación que verás con DevSecOps: gestionar el recurso y usar sus datos son permisos distintos.

---

## 3. Redis

> **Para qué.** Redis guarda datos **en memoria**, con caducidad. Se usa como caché delante de la base de datos. La instancia es compartida: todas tus claves empiezan por tu prefijo `alumnoNN:`.

### 9. Mira Redis con la CLI y en el Portal

**Objetivo:** ver la instancia de Azure Managed Redis del curso.
**Pista:** `az redisenterprise show` con `-g $DATOS_RG` y `--cluster-name $REDIS_NAME` ⚠.

**Solución:**

```bash
# Permitir que la CLI instale sola la extensión de Redis (es una versión preliminar) sin preguntar
az config set extension.dynamic_install_allow_preview=true extension.use_dynamic_install=yes_without_prompt
# Ver host, estado y tamaño de la instancia de Redis
az redisenterprise show -g $DATOS_RG --cluster-name $REDIS_NAME --query "{host:hostName, estado:provisioningState, sku:sku.name}" -o table
```

**Resultado esperado:** el host (`….redis.azure.net` ⚠), `Succeeded` y el tamaño ◇. La primera vez descarga la extensión `redisenterprise` (unos segundos; es una versión preliminar ⚠).

**Portal:**
1. En el buscador de arriba, escribe el valor de `echo $REDIS_NAME` y pulsa el resultado.
2. **Overview**: host y puerto `10000` ⚠.

![Overview de Azure Managed Redis: endpoint con puerto 10000, Balanced B0, Non-TLS access Disabled](img/L6-p9-redis-overview.png)
3. Menú de la izquierda: **Settings** › **Authentication** ⚠. Verás **Redis Users**: un usuario de Entra ID por persona, cada uno con su política de acceso. Aquí no hay contraseña que repartir.
   Fíjate en la columna **Access policy**: `+@all ~*` significa todos los comandos sobre todas las claves. Por eso el prefijo `alumnoNN:` es una convención y no una barrera. (En la captura solo se deja visible la fila de alumno99.)

   ![Authentication de Redis: Redis Users con el usuario Alumno 99 y la política +@all ~*](img/L6-p9-redis-authentication.png)
4. Menú de la izquierda: **Access control (IAM)** › **View my access**.
   Fíjate: tu rol en Azure es **Reader**. Puedes ver el recurso, no cambiarlo. Lo que te deja escribir claves es tu usuario de Redis del punto anterior, no un rol de Azure.

   ![View my access: una asignación, rol Reader sobre este recurso](img/L6-p9-redis-iam-reader.png)

### 10. Escribe y lee con tu prefijo

**Acción:** en la **terminal 1**:

```bash
# Comprobar la conexión (responde PONG)
./scripts/redis.sh PING
# Guardar una clave con tu prefijo
./scripts/redis.sh SET $ALUMNO:saludo "hola desde $ALUMNO"
# Leerla
./scripts/redis.sh GET $ALUMNO:saludo
```

**Resultado esperado:** `PONG`, `OK` y `"hola desde alumnoNN"`.

### 11. Pon caducidad a una clave

**Objetivo:** guardar una clave que se borre sola a los 30 segundos y ver cuánto le queda.
**Pista:** `SET clave valor EX 30` y después `TTL clave`.

**Predice** (en `notas-l6.md`): ¿qué devuelve `GET` a los 40 segundos?

**Solución:**

```bash
# Guardar una clave que caduca en 30 segundos
./scripts/redis.sh SET $ALUMNO:temporal "me borro sola" EX 30
# Ver cuántos segundos le quedan
./scripts/redis.sh TTL $ALUMNO:temporal
# Esperar 35 segundos y volver a leerla
sleep 35; ./scripts/redis.sh GET $ALUMNO:temporal
```

**Resultado esperado:**
- `OK`.
- Un número menor que 30.
- A los 35 s, `(nil)`: la clave ya no existe.

> ◆ **Control del formador (min 45):** todo el grupo ha visto `(nil)` tras la caducidad.

> **Lo que acabas de hacer.**
> - Has usado **Azure Managed Redis** con tu usuario de Entra ID, por TLS.
> - La caducidad (**TTL**) es lo que convierte Redis en una caché: los datos no se quedan para siempre.
> - El prefijo `alumnoNN:` es una **convención**, no una barrera. Por eso en un equipo se separa por servicio, con ACL o con instancias distintas.

---

## 4. Cache-aside

> **Para qué.** Unir los dos servicios. Cache-aside sigue tres pasos:
> 1. Mira en Redis.
> 2. Si la clave no está (MISS), consulta PostgreSQL y guarda el resultado en Redis con caducidad.
> 3. Las siguientes veces sale de Redis (HIT).
>
> En Spring, `@Cacheable` hace esto mismo por ti ⚠.

### 12. Lee el script antes de ejecutarlo

**Acción:** abre el script:

```bash
# Abrir el script de cache-aside en el editor
code scripts/cache-aside.sh
```

Localiza:
1. La clave que usa.
2. La consulta SQL que hace si no la encuentra.
3. El `EX` con la caducidad.

**Predice** (en `notas-l6.md`): si lo ejecutas 5 veces seguidas, ¿cuántos MISS y cuántos HIT verás?

### 13. Ejecútalo 5 veces

**Acción:** en la **terminal 1**:

```bash
# Ejecutar cache-aside 5 veces seguidas, con caducidad de 60 segundos
for i in 1 2 3 4 5; do ./scripts/cache-aside.sh 60; done
```

**Resultado esperado:**
- La primera línea, `MISS → PostgreSQL`.
- Las cuatro siguientes, `HIT → Redis`, con el TTL bajando.

Los milisegundos incluyen pedir el token y arrancar el contenedor, así que no reflejan la diferencia real entre Redis y PostgreSQL. Con un cliente dentro de la aplicación, un HIT suele quedar por debajo de 1 ms ⚠.

### 14. Cambia un dato y mira la caché

**Predice** (en `notas-l6.md`): cambias en PostgreSQL el estado de `SRV-003` a `activo` y ejecutas otra vez el script antes de que caduque la clave. ¿Qué estado muestra?

> **Ojo con el tiempo:** la clave caduca a los 60 s del primer MISS. Si tardas más, verás `MISS` y `activo` (lo contrario de lo esperado). Si te pasa, repite el paso 13 y vuelve aquí enseguida.

```bash
# Cambiar un dato en PostgreSQL
./scripts/psql.sh -c "UPDATE items SET estado = 'activo' WHERE id = 'SRV-003';"
# Volver a pedir los datos por cache-aside (antes de 60 s)
./scripts/cache-aside.sh 60
```

**Resultado esperado:** `HIT → Redis` y `SRV-003` sigue `en revisión`. Es un **dato obsoleto**: la caché no sabe que PostgreSQL ha cambiado.

**Objetivo:** que el script lea el dato nuevo sin esperar a que caduque.
**Pista:** borra la clave de Redis con `DEL` (la clave es `$ALUMNO:items`).

**Solución:**

```bash
# Invalidar la caché: borrar la clave
./scripts/redis.sh DEL $ALUMNO:items
# Pedir de nuevo: MISS y dato nuevo
./scripts/cache-aside.sh 60
```

**Resultado esperado:** `1`, después `MISS → PostgreSQL` y `SRV-003` en `activo`.

### 15. Portal: Metrics de Redis ◇

**Acción:**
1. En la instancia de Redis, menú de la izquierda: **Monitoring** › **Metrics** ⚠.
2. Elige la métrica **Operations Per Second** ⚠ con la agregación **Max**, e intervalo **Last 30 minutes**.

![Metrics de Redis: Operations Per Second con agregación Max; suelo bajo y picos](img/L6-p15-redis-metrics-ops.png)
3. Repite `./scripts/cache-aside.sh 60` dos o tres veces y pulsa **Refresh**.

**Resultado esperado:** un suelo bajo (unas pocas operaciones por segundo, de la propia instancia) y picos cuando tú y el resto del grupo lanzáis operaciones. Puede tardar 1-3 min en reflejarse ⚠.

> **Opcional:** añade **Cache Hits** y **Cache Misses** (**Add metric**) ⚠. En la prueba del formador salían a 0 aunque había hits y misses, así que no es la comprobación principal.

> ◆ **Control del formador (min 60):** cada persona enseña un MISS seguido de HITs; en común, el gráfico de **Operations Per Second** del grupo.

> **Lo que acabas de hacer.**
> - Has aplicado **cache-aside** entre **PostgreSQL** (la fuente de verdad) y **Redis** (la caché).
> - Has visto su problema típico: el dato obsoleto, y sus dos soluciones, la **caducidad** y la **invalidación** (`DEL`).
> - Es la pregunta que hay que hacerse en cada `@Cacheable`: ¿cuánto tiempo puede estar mal este dato?

---

## Cierre del laboratorio (obligatorio)

1. En la **terminal 1**:

   ```bash
   # Ver tus filas en PostgreSQL
   ./scripts/psql.sh -c "SELECT id, estado FROM items ORDER BY id;"
   # Ver tus claves en Redis (solo las tuyas, por prefijo)
   ./scripts/redis.sh --scan --pattern "$ALUMNO:*"
   # Guardar tus notas en Git
   git add -A && git commit -m "L6: datos en PostgreSQL y Redis" && git push
   ```

2. No hay contenedores que parar: los scripts usan `docker run --rm` y se borran solos.

> **Lo que tienes al acabar:**
> - Tu tabla en `db_alumnoNN`, que se conserva hasta el final del curso.
> - Tus claves de Redis. Las del cache-aside caducan solas; `alumnoNN:saludo` no, porque la creaste sin `EX`.
>
> **Nada que borrar:** el formador elimina el servidor y la instancia al terminar el curso.

## Fin del laboratorio 6

**Has terminado.**

**Has aprendido a:**
- distinguir el plano de gestión (Reader: ver el recurso) del plano de datos (trabajar dentro);
- conectarte a PostgreSQL y a Redis con tu usuario de Entra ID, sin contraseñas;
- crear, cargar y consultar una tabla en Azure Database for PostgreSQL;
- usar Redis con prefijo y caducidad, y aplicar cache-aside con su invalidación;
- comprobarlo en el Portal: **Databases**, **Networking**, **Authentication** y **Metrics**.

**Mientras el resto termina:** prepara tu respuesta a una pregunta de **Reflexión** en `notas-l6.md` y, si te sobra tiempo, haz los **Retos**.

## Retos de ampliación (opcionales)

> Sin solución escrita. Anota lo que encuentres en `notas-l6.md`.

1. **Índice y plan.** Ejecuta `EXPLAIN SELECT * FROM items WHERE equipo = 'Backend';`. Crea un índice sobre `equipo` y repite. ¿Cambia el plan con 5 filas? ¿Por qué?
2. **Interfaz gráfica para PostgreSQL.** Probado el 16 dic con alumno99.
   1. Instala en el Codespace la extensión **PostgreSQL** de **Microsoft** (identificador `ms-ossdata.vscode-pgsql`) ⚠. Si no ves el icono del elefante, recarga con **Ctrl+Shift+P** › `Reload Window`.
   2. **Ctrl+Shift+P** › `PGSQL: Add New Connection`.
   3. Rellena: **Server name** `$PG_HOST` (míralo con `echo $PG_HOST`); **Authentication type** **Password**; **User name** tu correo del curso (`az ad signed-in-user show --query userPrincipalName -o tsv`); **Database name** `db_alumnoNN`. Desmarca **Save password**.
   4. **Password:** el token de Entra ID. Sácalo con `az account get-access-token --resource-type oss-rdbms --query accessToken -o tsv` y cópialo entero: haz **triple clic** sobre la línea del token en la terminal para seleccionarla ⚠. Caduca en unos 60 min.
   5. Pulsa **Test Connection** y después **Connect**. Explora `items` y ejecuta tu consulta del paso 8.

   No uses **Entra Auth** → **Add Entra Id**: el inicio de sesión vuelve a un puerto del Codespace y da un 404.

   **Performance Dashboard** (en la pestaña de la conexión) mostrará avisos de **Dashboard Readiness**: *Azure Monitor data unavailable*, `track_io_timing`, `pg_read_all_stats`. Son ajustes del administrador del servidor: no los apliques. Las métricas del servidor ya las viste en el Portal (paso 8).
3. **SCAN frente a KEYS.** ¿Por qué el cierre usa `--scan --pattern` y no `KEYS *`? Piensa en una instancia compartida con millones de claves.
4. **Vuestro stack.** En una API Spring con `@Cacheable("items")`, ¿dónde se define la caducidad, y qué anotación invalida la caché al actualizar un item? ⚠

---

## Control de cierre

| Control de cierre | Cómo se comprueba | Pasa / No pasa |
|---|---|---|
| Plano de gestión | `stop` del servidor da `AuthorizationFailed` | ☐ Pasa ☐ No pasa |
| Tu tabla con datos | `SELECT count(*) FROM items` = 5 | ☐ Pasa ☐ No pasa |
| Consulta propia | La consulta del paso 8 devolvió `Backend 2`, `Plataforma 1` (antes del cambio del paso 14) | ☐ Pasa ☐ No pasa |
| Redis con prefijo y TTL | `GET` devuelve `(nil)` tras la caducidad | ☐ Pasa ☐ No pasa |
| Cache-aside | 1 MISS y 4 HIT; dato obsoleto resuelto con `DEL` | ☐ Pasa ☐ No pasa |
| Portal | Tu base en **Databases** y gráfico en **Metrics** de Redis | ☐ Pasa ☐ No pasa |

## Reflexión y cierre (15 min, en común)

1. ¿Qué has construido y qué pieza de Azure interviene (servidor Flexible, Azure Managed Redis, Entra ID)?
2. ¿Dónde lo has comprobado en el Portal?
3. En vuestro equipo, si la API va lenta solo a ciertas horas, ¿qué métricas de PostgreSQL y de Redis miraríais, y en qué orden?

_Anticipo de la tarde 4: Storage Account para documentos y los servicios que habéis pedido, con el mismo patrón CLI → Portal → dentro._

---

## Al terminar la tarde

Igual que en la tarde 2:
1. Guarda los archivos y haz `git push`.
2. Para tu Codespace desde el botón **Codespaces** de abajo a la izquierda › **Stop Current Codespace**.
3. Mañana vuelve al **mismo** Codespace.

## Si algo falla

### Errores frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `ERROR: PG_HOST vacío` o `REDIS_HOST vacío` | Plantilla sin los nombres publicados | `./scripts/actualizar-curso.sh`; si sigue vacío, avisar al formador |
| `relation "items" already exists` | Repetiste el paso 6 con la tabla ya creada | Sigue al paso 7: la tabla ya está. Para empezar de cero, usa el punto de recuperación |
| `Cannot connect to the Docker daemon` | Docker del Codespace sin arrancar | Esperar 30 s y repetir; si no, **Rebuild Container** con el formador |
| psql: `password authentication failed` o `FATAL: … token` | Token caducado o de otra cuenta | Repetir el comando (pide uno nuevo); `az account show` debe mostrar tu usuario del curso |
| psql: `role "alumnoNN@…" does not exist` | El formador no te ha dado de alta en PostgreSQL | Avisar al formador (piloto D7) |
| psql: `timeout` o `could not connect` | Firewall del servidor o servidor parado | Avisar al formador (piloto D3 y D11) |
| psql: `relation "items" does not exist` | Tabla sin crear o en otra base | Paso 6; comprobar `current_database()` |
| `cargar-items.sql` da `duplicate key` | Tabla creada sin `PRIMARY KEY` | `DROP TABLE items;` y repetir el paso 6 |
| redis: `WRONGPASS` o `NOAUTH` | Sin permiso de datos en Redis, o token caducado | Repetir; si sigue, avisar al formador (piloto D8) |
| redis: error de TLS o `Connection reset` | Puerto o certificado ⚠ | Avisar al formador; anotar el mensaje exacto |
| `az redisenterprise` avisa de que la extensión es preliminar y no continúa | Falta el `az config set` del paso 9 | Ejecutar el primer comando del paso 9 y repetir |

### Punto de recuperación

- **Si no puedes crear la tabla:** el paso 6 y el 7 se repiten sin riesgo.
- **Para empezar de cero en tu base de datos:**

  ```bash
  # Borrar tu tabla y volver a crearla y cargarla
  ./scripts/psql.sh -c "DROP TABLE IF EXISTS items;"
  ```

  Después, repite los pasos 6 y 7.
- **Si Redis no responde:** sigue con los pasos 12-14 en modo observación, en la pantalla del formador, y completa el control con PostgreSQL.
