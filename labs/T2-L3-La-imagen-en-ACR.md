*TARDE 2 · LABORATORIO 3*

# La imagen en Azure Container Registry

_Tu imagen deja el Codespace: la subes al registro del curso y compruebas que desde allí se puede descargar y ejecutar._

> **Estado: sin probar en Codespace.** Permisos verificados en el piloto (13 dic) como alumno01: `az acr login` y `docker push` funcionan; `az acr build` no (AcrPush no lo permite). Tiempos pendientes de medir en el ensayo.

- **Objetivo:** iniciar sesión en el registro, subir `v1` y `v2` con nombre completo, distinguir etiqueta y digest, y ejecutar la imagen descargada del registro.
- **Patrón de hoy: Ver → Hacer → Comprobar.** Antes de crear o usar algo, lo miras en el Portal; después lo haces con la CLI; después compruebas en el Portal que existe. Así sabes qué hace cada comando. (Antes de empezar, el formador recorre el registro en el Portal: es solo mirar.)
- **Tiempo:** 75 min en un bloque continuo, con control del formador en los min 15, 30, 45 y 60. Después, 10 min de reflexión.
- **Resultado:** `alumnoNN/api` con las etiquetas `v1`, `v2` y `estable` en el registro, vistas en CLI y en el Portal.
- **Coste:** el registro es compartido (nivel Basic, tarifa diaria). Tus imágenes ocupan unos 60 MB del almacenamiento incluido.

> **Cómo usar esta guía.** Los pasos que repiten lo que ya hiciste muestran primero una **pista**: inténtalo 2-3 minutos. Justo debajo está la **Solución**, siempre visible; úsala si no te sale.

> **Dónde se trabaja.** Todo el laboratorio se hace en **una sola terminal** del Codespace (la llamamos **terminal 1**), salvo los pasos marcados **Portal**, que son en el navegador (ventana privada, usuario del curso). Si al reabrir el Codespace no ves ninguna terminal: menú **Terminal** › **New Terminal**.

> **Mapa del laboratorio.** Vas a llevar tu API del Codespace al registro de Azure (ACR) y a comprobar que se puede descargar desde allí.
>
> | Bloque | Pasos | Qué tienes al terminarlo | Control |
> |---|---|---|---|
> | 1. Preparar | 0 a 4 | Codespace al día y sesión abierta en el registro | min 15 |
> | 2. Subir `v1` | 5 a 9 | `v1` en el registro, visto en la CLI y en el Portal | min 30 |
> | 3. Segunda versión | 10 y 11 | `v1` y `v2` en el registro | min 45 |
> | 4. Etiqueta y digest | 12 a 15 | `estable` = `v1`; `v2` descargada y en marcha | min 60 |
> | 5. Cerrar | Cierre | Contenedor borrado. **Fin del laboratorio** | |

## Prerrequisitos

| Elemento | Estado |
|---|---|
| Laboratorio 2 terminado (`api:v1` en el Codespace) | Si no, `./scripts/recuperar.sh 02` y `docker build -t api:v1 api/` |
| `api/data/items.json` con 6 elementos (paso 14 del L2) | Comprobar con `grep -c '"id"' api/data/items.json` |
| Sesión de Azure | `az account show` |
| Roles | AcrPush y Reader sobre el registro |

## Material de partida

| Archivo | Qué es |
|---|---|
| `api/` | La API y el Dockerfile del laboratorio 2 |
| `curso.env` | `ACR` y `AKS_RG` (grupo del registro) |
| Portal | Ventana privada abierta con tu usuario del curso (como en L1) |

---

## Tu imagen en el registro

> **Para qué.** Ayer tu imagen solo existía en tu Codespace: nadie más podía usarla. Hoy la subes al **registro de contenedores de Azure (ACR)**, el almacén compartido del que la descargará el clúster el miércoles. En el diagrama del curso es la flecha **imagen → ACR**.

### 0. Vuelve a tu Codespace y actualiza el curso

**Objetivo:** retomar el trabajo de ayer con las guías al día.
**Cuenta y ventana:** GitHub, tu cuenta personal, ventana habitual.
**Acción:**
1. Abre [github.com/codespaces](https://github.com/codespaces) y pulsa el nombre de tu Codespace de `curso-azure` (no crees uno nuevo).
2. En la **terminal 1**:

   ```bash
   # sitúate en la raíz de tu repositorio (funciona con cualquier nombre de repositorio)
   cd "$(git rev-parse --show-toplevel)"
   # prepara todos tus cambios de ayer (notas incluidas) para guardarlos en Git
   git add -A
   # guárdalos en tu historial; si dice "nothing to commit", ya estaba todo guardado
   git commit -m "Mi trabajo de la tarde 1"
   # descarga las guías actualizadas del curso
   ./scripts/actualizar-curso.sh
   # carga tus variables (repítelo en cada terminal nueva)
   source curso.env
   ```

**Resultado esperado:** `CURSO ACTUALIZADO`. Tu código y tu `curso.env` no cambian. Si habías escrito dentro de una guía del curso, el script guarda tu versión junto a la nueva, con `.mio-` en el nombre, y lo indica con una línea `GUARDADO`: no se pierde nada. Tu historial de Git no se toca.

### 0b. Solo si venías de recuperación del L2: deja listas `v1` y `v2`

**Objetivo:** comprobar que tu `items.json` tiene 6 elementos y que tienes `api:v1` y `api:v2`. **Si ya terminaste el L2, el primer comando da `6` y los dos `docker images` muestran `v1` y `v2`: salta al paso 1.**
**Acción:** en la **terminal 1**:

```bash
# cuenta los elementos de tus datos (debe dar 6)
grep -c '"id"' api/data/items.json
# lista tus imágenes locales (deben salir v1 y v2)
docker images api
```

**Si sale 5 o falta alguna imagen** (porque usaste `./scripts/recuperar.sh 02`), copia estos bloques, uno por uno:

```bash
# añade el elemento SRV-006 a tus datos si aún no está
node -e "const fs=require('fs'),f='api/data/items.json',a=JSON.parse(fs.readFileSync(f));if(!a.some(x=>x.id==='SRV-006'))a.push({id:'SRV-006',nombre:'Servicio del alumno',equipo:'Curso Azure',estado:'activo'});fs.writeFileSync(f,JSON.stringify(a,null,2)+'\n')"
# construye la versión 1
docker build -t api:v1 api/
# construye la versión 2
docker build --build-arg APP_VERSION=v2 -t api:v2 api/
# comprueba el resultado
grep -c '"id"' api/data/items.json
docker images api
```

**Resultado esperado:** `6` y las imágenes `api:v1` y `api:v2`.

### 1. Carga el entorno y comprueba la sesión

**Objetivo:** situarte en la carpeta del curso, cargar las variables y confirmar que tu sesión de Azure es la del curso.
**Pista:** lo hiciste al empezar cada laboratorio de ayer: `cd`, `source` y `az account show`.

**Solución** (inténtalo antes con la pista):

```bash
# sitúate en la raíz de tu repositorio (funciona con cualquier nombre de repositorio)
cd "$(git rev-parse --show-toplevel)"
# carga tus variables en esta terminal (repítelo en cada terminal nueva)
source curso.env
# comprueba tu usuario y suscripción
az account show --query "{suscripcion:name, usuario:user.name}" -o table
```

**Resultado esperado:** la suscripción del curso y tu usuario. Si no hay sesión: `az login --use-device-code`.

### 1b. Ver en el Portal: qué hace falta para crear un registro (Portal)

**Objetivo:** mirar qué datos pide Azure para crear un registro de contenedores, **sin crear nada**, para entender después los datos que devuelve la CLI.
**Cuenta y ventana:** Azure, tu usuario del curso, ventana privada.
**Acción:**
1. En [portal.azure.com](https://portal.azure.com), en el buscador de arriba escribe `Container registries` y pulsa el resultado de **Services**.
2. Pulsa **Create** (arriba a la izquierda). Se abre la pestaña **Basics**.
3. Lee estos campos, sin rellenar nada:
   - **Subscription**
   - **Resource group**
   - **Registry name**
   - **Location**
   - **Pricing plan**
4. Pulsa **Cancel** o cierra la página: **no se crea nada** (el registro ya lo creó el formador y es compartido).

![Pestaña Basics de Create container registry, sin rellenar](img/L3-p1b-create-registry-basics.png)

**Resultado esperado:** reconoces cada campo. Cada uno corresponde a un dato de la CLI:

- **Registry name** = `name`
- **Resource group** = `-g`
- **Location** = `location`
- **Pricing plan** = `sku` (`Basic`)

El formador lo creó con el equivalente de `az acr create --name … --resource-group … --sku Basic`, que **tú no ejecutas**.

> **Lo que acabas de hacer.** Has visto el formulario que usaría un equipo para crear su registro. Un comando de la CLI es el mismo formulario escrito en una línea.

### 2. Localiza el registro

**Objetivo:** saber cómo se llama el registro, su dirección, su nivel y su región (los mismos campos que acabas de ver en **Basics**).
**Acción:** en la **terminal 1**:

```bash
# muestra nombre, dirección, nivel y región del registro del curso
az acr show -g $AKS_RG -n $ACR --query "{nombre:name, servidor:loginServer, nivel:sku.name, region:location}" -o table
```

**Resultado esperado:** el nombre del registro, su servidor `<ACR>.azurecr.io`, el nivel `Basic` y la región.

### 3. Guarda la dirección del registro

**Objetivo:** guardar la dirección del registro para no escribirla en cada comando.
**Acción:** en la **terminal 1**:

```bash
# guarda la dirección del registro en la variable LOGIN
export LOGIN=$(az acr show -g $AKS_RG -n $ACR --query loginServer -o tsv)
# comprueba que se ha guardado
echo $LOGIN
```

**Resultado esperado:** `<ACR>.azurecr.io`.

> **Sintaxis nueva.** `$(…)` ejecuta el comando de dentro y guarda su salida en la variable. `--query loginServer -o tsv` extrae de la respuesta un solo campo, como texto plano.

### 3b. Comprueba en el Portal: el Overview del registro (Portal)

**Objetivo:** encontrar en el Portal los mismos datos que acaba de darte la CLI.
**Acción:**
1. En la ventana privada, abre el enlace del paso 8b del L2 (o repite en la terminal el `echo "https://portal.azure.com/#@/resource$(az acr show -n $ACR --query id -o tsv)/overview"` del L2).
2. En el menú de la izquierda pulsa **Overview**.
3. Localiza estos tres datos:
   - **Login server**
   - **Pricing plan**
   - **Location**

![Overview del registro con Login server, Provisioning state, Pricing plan y Location](img/L3-p3b-acr-overview.png)

**Resultado esperado:** **Login server** es igual al valor de `echo $LOGIN`; **Pricing plan** es `Basic`.

### 4. Inicia sesión en el registro

**Objetivo:** que Docker pueda hablar con el registro usando tu sesión de Azure.
**Acción:** en la **terminal 1**:

```bash
# abre sesión de Docker en el registro usando tu sesión de Azure
az acr login -n $ACR
```

**Resultado esperado:** `Login Succeeded`. No has escrito ninguna contraseña: el registro usa tu sesión de Azure.

> ◆ **Control del formador (min 15):** todo el grupo tiene `Login Succeeded`.

> **Lo que acabas de hacer.** Has localizado el registro del curso y has abierto sesión en él **sin contraseña**: `az acr login` usa tu sesión de Azure y tu rol (AcrPush) para dar a Docker permiso temporal. Es lo mismo que comprobaste ayer en el Portal (paso 8b del L2), ahora desde la terminal.

### 5. Comprueba tus imágenes locales

**Objetivo:** confirmar que tienes en el Codespace las dos imágenes del laboratorio 2.
**Pista:** el subcomando es `docker images`; si le añades el nombre del repositorio local (`api`), lista solo sus etiquetas.

**Solución** (inténtalo antes con la pista):

```bash
# lista las imágenes locales llamadas api
docker images api
```

**Resultado esperado:** `api:v1` y `api:v2`. Si no están, usa el punto de recuperación de los prerrequisitos.

### 5b. Ver en el Portal: tu repositorio todavía no existe (Portal)

**Objetivo:** ver el registro **antes** de subir, para poder comparar después.
**Acción:**
1. En el Portal: **Container registries** › `acrcursoazure7413` (se abre el registro). En el menú de la izquierda, **Services** (viene plegado: despliégalo con la flecha) › **Repositories**.
2. Busca `alumnoNN/api` (tu número).

**Resultado esperado:** puedes ver carpetas de otras personas o ninguna, pero **no la tuya**. Vuelve aquí en el paso 9.

![Repositories con el menú Services desplegado](img/L3-p5b-repositories.png)

### 6. Etiqueta la imagen con su nombre completo

**Objetivo:** dar a tu imagen el nombre completo que la lleva a tu repositorio del registro.
**Acción:** en la **terminal 1**:

```bash
# da a la imagen su nombre completo: registro/alumno/api:v1
docker tag api:v1 $LOGIN/$ALUMNO/api:v1
# comprueba que el nombre nuevo apunta a la misma imagen
docker images | grep $ALUMNO
```

> **Sintaxis nueva.** `|` pasa la salida de `docker images` a `grep`, que deja solo las líneas que contienen tu `alumnoNN`.

**Resultado esperado:** `<ACR>.azurecr.io/alumnoNN/api` con etiqueta `v1` y el mismo `IMAGE ID` que `api:v1`. Es la misma imagen con un segundo nombre.

### 7. Sube la imagen

**Objetivo:** subir v1 al registro y anotar su huella (digest).
**Acción:** en la **terminal 1**:

```bash
# sube la imagen al registro
docker push $LOGIN/$ALUMNO/api:v1
```

**Resultado esperado:** una línea por capa, que puede ser `Pushed`, `Layer already exists` o `Mounted from curso/api` (el registro ya tiene esas capas porque otras personas o el formador subieron imágenes con las mismas: es normal), y al final `v1: digest: sha256:... size: ...`. Anota los primeros 12 caracteres del digest en `notas-l3.md` (créalo con **File** › **New File** si no existe).

### 8. Lista las etiquetas en el registro

**Objetivo:** comprobar desde la CLI qué hay en tu repositorio.
**Acción:** en la **terminal 1**:

```bash
# lista las etiquetas de tu repositorio en el registro
az acr repository show-tags -n $ACR --repository $ALUMNO/api -o table
```

**Resultado esperado:** `v1`.

### 9. Comprueba en el Portal: tu repositorio y tu permiso (Portal)

**Objetivo:** ver en el Portal lo mismo que ves en la CLI y entender por qué has podido subir.
**Cuenta y ventana:** Azure, tu usuario del curso, en la **ventana privada**.
**Acción:**
1. Vuelve al registro (**Container registries** › `acrcursoazure7413`). En el menú de la izquierda: **Services** (despliégalo con la flecha si está plegado) › **Repositories** › `alumnoNN/api` › `v1`.
2. Compara el digest con el que anotaste en el paso 7.
3. Menú de la izquierda: **Access control (IAM)** › pestaña **Role assignments**.
4. En el buscador de la lista escribe tu nombre visible: `Alumno NN` (con espacio y con cero a la izquierda; por ejemplo `Alumno 07`). El buscador filtra por el nombre visible y no por `alumnoNN@…`, por eso `alumno07` no da resultados.

![Repositorio alumno99/api con la etiqueta v1, su digest y el Docker pull command](img/L3-p9-repositories-v1.png)
![Access control (IAM) › Role assignments con las filas Reader y AcrPush de Alumno 99](img/L3-p9-iam-role-assignments.png)

**Resultado esperado:** `v1` con el mismo digest que anotaste, y **dos filas** a tu nombre: **Reader** y **AcrPush**. Antes de subir, este repositorio no existía (paso 5b). **AcrPush** es lo que permitió `az acr login` y `docker push`.

> ◆ **Control del formador (min 30):** `v1` visible en CLI y en el Portal.

> **Lo que acabas de hacer.** Tu imagen ha salido del Codespace. Para eso le has dado un **nombre completo** (`registro/alumnoNN/api:v1`: dónde vive, de quién es, qué versión) y la has subido con `docker push`. Ahora cualquiera con permiso puede descargarla, y el **digest** que anotaste demuestra que es exactamente la misma.
>
> **Esto, en Azure:** el miércoles el clúster (AKS) la descargará de aquí usando ese mismo nombre completo.

## Subir la segunda versión y comparar

> **Para qué.** En un equipo real conviven varias versiones de la misma aplicación. Vas a subir la `v2` y a comprobar cómo distingue el registro una versión de otra: por **etiqueta** (un nombre) y por **digest** (la huella del contenido).

### 10. Sube la versión 2

**Objetivo:** subir v2 al registro con los mismos dos pasos que usaste para v1 (pasos 6 y 7).
**Acción:** en la **terminal 1**:

```bash
# da a la v2 su nombre completo
docker tag api:v2 $LOGIN/$ALUMNO/api:v2
# sube la v2 (solo viajan las capas nuevas)
docker push $LOGIN/$ALUMNO/api:v2
```

**Resultado esperado:** algunas capas salen como `Layer already exists` (las comparte con v1) y solo se suben las nuevas; al final, `v2: digest: sha256:...`.
**Concepto:** en un equipo real, la imagen suele construirse en Azure con `az acr build` o en una canalización de CI, sin Docker local. Se ve en la explicación; en este curso tu rol (AcrPush) no permite construir en el registro.

### 11. Comprueba las dos versiones

**Objetivo:** comprobar que ahora tu repositorio tiene las dos versiones.
**Pista:** es el mismo comando del paso 8. Recupéralo con la flecha ↑ de la terminal; no hace falta mirar la solución.

**Solución** (inténtalo antes con la pista):

```bash
# lista las etiquetas de tu repositorio
az acr repository show-tags -n $ACR --repository $ALUMNO/api -o table
```

**Resultado esperado:** `v1` y `v2`.

> ◆ **Control del formador (min 45):** `v1` y `v2` en el registro.

> **Lo que acabas de hacer.** Has subido la segunda versión y solo han viajado las capas nuevas (`Layer already exists` en las demás): el registro reutiliza lo que ya tiene. Tu repositorio guarda ahora dos versiones de la misma API.

> **Mini-reto (pasos 12 y 13).** Ahora tienes solo el objetivo y una pista. Inténtalo 5 minutos antes de mirar la solución: es el concepto central de hoy (etiqueta frente a digest).

### 12. Consulta el digest de cada versión

**Concepto:** el digest (`sha256:…`) es la huella única del contenido de una imagen: los mismos bytes dan siempre el mismo digest, y cualquier cambio da otro. La etiqueta, en cambio, es solo un nombre que apunta a un digest.
**Objetivo:** obtener el digest de v1 y de v2 en el registro y comprobar que el de v1 es el que anotaste en el paso 7.
**Pista:** `az acr repository show` con `--image` y `--query digest`. Una consulta por etiqueta.

**Solución** (inténtalo antes con la pista):

```bash
# digest de v1
az acr repository show -n $ACR --image $ALUMNO/api:v1 --query digest -o tsv
# digest de v2
az acr repository show -n $ACR --image $ALUMNO/api:v2 --query digest -o tsv
```

**Resultado esperado:** dos digests distintos. El de `v1` coincide con el que anotaste en el paso 7.

### 13. Pon una segunda etiqueta a la misma imagen

**Objetivo:** poner a v1 una segunda etiqueta, estable, subirla y consultar su digest.
**Pista:** primero `docker tag` (como en el paso 6) y `docker push`; después, la consulta del paso 12 con `estable`.
**Predice antes de ejecutar:** ¿el digest de `estable` será igual al de `v1`, al de `v2` o uno nuevo? ¿Qué dirá el `push` de cada capa? Apúntalo en `notas-l3.md` antes de ejecutar.

**Solución** (inténtalo antes con la pista):

**Respuesta a la predicción:** igual al de `v1`, y todas las capas `Layer already exists`: una etiqueta es solo un nombre más para los mismos bytes.

```bash
# segundo nombre para la misma imagen
docker tag $LOGIN/$ALUMNO/api:v1 $LOGIN/$ALUMNO/api:estable
# súbela (no viaja ninguna capa nueva)
docker push $LOGIN/$ALUMNO/api:estable
# digest de estable: igual al de v1
az acr repository show -n $ACR --image $ALUMNO/api:estable --query digest -o tsv
```

**Resultado esperado:** el `push` dice `Layer already exists` en todas las capas y el digest de `estable` es el mismo que el de `v1`. Dos etiquetas, una sola imagen.

### 14. Ejecuta la imagen descargada del registro

**Objetivo:** borrar tu copia local de `v2`, ejecutar la imagen que descargas del registro y comprobar que responde `v2` con 6 elementos.
**Pista:** el mismo `docker run` y los mismos `curl` del laboratorio 2, pero con el nombre completo `$LOGIN/$ALUMNO/api:v2`. Antes, `docker rm -f api` borra el contenedor y `docker rmi <nombre completo>` borra la imagen **local** (no la del registro), para obligar a Docker a descargarla.

**Solución** (inténtalo antes con la pista):

```bash
# borra el contenedor anterior, si existe
docker rm -f api 2>/dev/null
# borra la copia local de la v2 para obligar a descargarla
docker rmi $LOGIN/$ALUMNO/api:v2 2>/dev/null
# arranca la imagen descargada del registro
docker run -d --name api -p 3000:3000 $LOGIN/$ALUMNO/api:v2
# pregunta la versión
curl -s localhost:3000/api/info; echo
# cuenta los elementos
curl -s localhost:3000/api/items | grep -o '"id"' | wc -l
```

**Resultado esperado:** `docker run` descarga la imagen (`Pulling from alumnoNN/api`), `/api/info` devuelve `"version":"v2"` y hay 6 elementos. Es exactamente lo que hará el clúster mañana.

> ◆ **Control del formador (min 60):** la imagen `v2` descargada del registro responde con `v2` y 6 elementos.

> **Lo que acabas de hacer.** Has comprobado que una etiqueta es solo un nombre (`estable` y `v1` comparten digest) y que la imagen **viaja**: la has borrado de tu Codespace, Docker la ha descargado del registro y ha funcionado igual.
>
> **Esto, en Azure:** es exactamente lo que hará el clúster el miércoles: descargar `alumnoNN/api:v2` del ACR y ejecutarla. Por eso en producción se despliega por versión (`v2`) o por digest, nunca con una etiqueta que pueda cambiar de imagen.

### 15. Comprueba en el Portal: las tres etiquetas (Portal)

**Objetivo:** ver en el Portal el resultado final del laboratorio.
**Acción:** vuelve al registro (**Container registries** › `acrcursoazure7413`) y abre **Services** (despliégalo con la flecha si está plegado) › **Repositories** › `alumnoNN/api`. Pulsa `v1` y después `v2`.

![Repositorio con las etiquetas estable, v1 y v2 y sus digests](img/L3-p15-repositories-tres-tags.png)

**Resultado esperado:** `estable`, `v1` y `v2`. `estable` y `v1` muestran el mismo digest; `v2`, otro.

> **Siguiente:** **Cierre del laboratorio**, justo debajo. Es obligatorio.

## Cierre del laboratorio (obligatorio)

> **Para qué.** Dejar el Codespace sin contenedores en marcha y comprobar que tus imágenes están donde deben: en el registro.

1. **Borra el contenedor.** En la **terminal 1**:

   ```bash
   # borra el contenedor
   docker rm -f api
   # lista todos los contenedores: no debe aparecer `api`
   docker ps -a
   ```

   **Resultado esperado:** `api` y, después, la tabla de `docker ps -a` **sin ninguna fila `api`** (en tu Codespace saldrá vacía).
2. **Comprueba el registro:**

   ```bash
   # lista las etiquetas de tu repositorio
   az acr repository show-tags -n $ACR --repository $ALUMNO/api -o table
   ```

   **Resultado esperado:** `estable`, `v1` y `v2`.

> **Lo que tienes al acabar:** ningún contenedor en marcha; tu API en el registro con tres etiquetas (dos versiones). Las imágenes del registro **no se borran**: las desplegarás el miércoles. El registro se elimina al terminar el curso.

## Fin del laboratorio 3

**Has terminado.** No quedan pasos obligatorios.

**Has aprendido a:**
- abrir sesión en un registro de Azure sin contraseña (`az acr login`, gracias a tu rol **AcrPush**);
- dar a una imagen su nombre completo y subirla (`docker tag`, `docker push`);
- distinguir **etiqueta** (un nombre que se puede mover) y **digest** (la huella del contenido, que no cambia);
- comprobar en el Portal lo que has hecho con la CLI (**Repositories**, **Access control (IAM)**).

**Mientras el resto termina:**
1. Elige una de las 3 preguntas de **Reflexión** (más abajo) y prepara tu respuesta en `notas-l3.md`, por si quieres compartirla en la puesta en común.
2. Si te sobra tiempo, haz los **Retos de ampliación**, justo debajo.

## Retos de ampliación (opcionales, para quien termine antes)

> Sin solución escrita: resuélvelos con lo que has visto hoy y la ayuda de la CLI (`az acr repository --help`). Anota lo que encuentres en `notas-l3.md`.

1. **Capas y tamaño.** Muestra las capas de tu imagen y el tamaño de cada una:

   ```bash
   # lista las capas de la imagen v2, de la más reciente a la más antigua
   docker history $LOGIN/$ALUMNO/api:v2
   ```

   ¿Qué línea del `Dockerfile` crea la capa más grande? ¿Cuál cambió entre `v1` y `v2`?
2. **Atributos del repositorio.** Consulta qué se puede cambiar de tu repositorio (borrar, sobrescribir etiquetas, listar):

   ```bash
   # muestra los atributos de tu repositorio en el registro
   az acr repository show -n $ACR --repository $ALUMNO/api -o jsonc
   ```

   Localiza `changeableAttributes`. ¿Qué atributo impediría que alguien sobrescribiera la etiqueta `estable`?
3. **Portal: el detalle de una etiqueta.** En **Repositories** › `alumnoNN/api` › `v2`, localiza el **digest** y el tamaño del manifiesto. Comprueba que el digest coincide con el del paso 12.
4. **Tu stack.** Sin ejecutar nada: con una API en Spring Boot, ¿qué cambiaría en el `Dockerfile` y qué seguiría igual en los pasos 6 y 7 (etiquetar y subir)?

## Control de cierre

| Control de cierre | Cómo se comprueba | Pasa / No pasa |
|---|---|---|
| Sesión en el registro sin contraseña | `az acr login -n $ACR` = `Login Succeeded` | ☐ Pasa ☐ No pasa |
| Versiones en el registro | `show-tags` lista `v1`, `v2` y `estable` en `alumnoNN/api` | ☐ Pasa ☐ No pasa |
| Verificado en el Portal | **Repositories** › `alumnoNN/api` muestra las etiquetas; **Access control (IAM)** muestra tu rol **AcrPush** | ☐ Pasa ☐ No pasa |
| Etiqueta frente a digest | `estable` y `v1` tienen el mismo digest; `v2`, otro distinto | ☐ Pasa ☐ No pasa |
| La imagen viaja | El contenedor creado desde `$LOGIN/$ALUMNO/api:v2` responde `v2` con 6 elementos | ☐ Pasa ☐ No pasa |

## Reflexión (10 min, en común)

1. ¿Qué has construido y qué pieza de Azure interviene (registro, repositorio, rol)?
2. ¿Dónde lo has comprobado en el Portal?
3. En tu equipo real, ¿qué fallaría si alguien subiera una imagen a la carpeta de otro (por ejemplo `alumno05/api`)? ¿Qué lo impide hoy en el curso y cómo lo diagnosticarías? _(Pista: tu rol `AcrPush` está asignado sobre todo el registro, no sobre tu carpeta; mira **Access control (IAM)** en el menú del registro.)_

_Enlace con la explicación siguiente: la API ya está en Azure; ahora el front tiene que salir del Codespace._

---

## Si algo falla

### Errores frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| Tras actualizar el curso, tus notas de ayer no están en la guía | Las escribiste dentro de una guía del curso | Están guardadas: búscalas en `labs/` (archivo con `.mio-`) o recupéralas del commit del paso 0 con `git show HEAD:labs/<guía>.md > labs/mis-notas.md` |
| `az acr show` da `ResourceNotFound` | Falta `-g $AKS_RG` o la variable está vacía | `source curso.env`; repetir con `-g` |
| `az acr login` da `unauthorized` | Sesión de otra cuenta o rol aún no propagado | `az account show`; esperar 2 min |
| `docker push` da `denied: requested access to the resource is denied` | Falta `az acr login` o el nombre no empieza por `$LOGIN` | Paso 4; revisar el nombre con `docker images` |
| `docker push` da `unauthorized: authentication required` | El token de `az acr login` caducó (unas 3 h) | Repetir el paso 4 |
| `az acr build` da `AuthorizationFailed` | Tu rol (AcrPush) no permite construir en el registro; en este curso no se usa | Paso 10 con `docker tag` + `docker push` |
| `/api/info` dice `v1` en la imagen `v2` | `api:v2` se construyó sin `--build-arg APP_VERSION=v2` | `docker build --build-arg APP_VERSION=v2 -t api:v2 api/` y repetir el paso 10 |
| `/api/items` devuelve 5 elementos | `items.json` sin el cambio del L2 | Añadir `SRV-006` (L2, paso 14), reconstruir `api:v2` y repetir el paso 10 |

### Punto de recuperación

Si no consigues subir imágenes, el formador ha subido la imagen del curso a `curso/api:v1` y `curso/api:v2` en el mismo registro. Mañana podrás desplegar desde ahí cambiando una línea del manifiesto. Avisa al formador para revisar tu rol.

