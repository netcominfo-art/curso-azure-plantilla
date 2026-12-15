*TARDE 2 · LABORATORIO 4*

# El front en Azure Static Web Apps

_El front sale del Codespace a una URL pública con HTTPS. Hoy dirá que no encuentra la API, y es lo esperado: la API llegará por HTTPS el miércoles._

> **Estado: sin probar en Codespace.** Vía A (despliegue con token y SWA CLI) verificada en el piloto (13 dic) como alumno01: front publicado en 62 s. La vía B (GitHub Actions) queda en el anexo. Tiempos pendientes de medir en el ensayo.

- **Objetivo:** crear tu Static Web App, publicar el front, configurar la URL de la API sin tocar el código y comprobar en el Portal qué has publicado.
- **Patrón de hoy: Ver → Hacer → Comprobar.** Primero miras en el Portal qué pide Azure para crear una Static Web App, después la creas con la CLI y después compruebas en el Portal lo que existe. (Antes de empezar, el formador recorre el servicio en el Portal: es solo mirar.)
- **Tiempo:** 75 min en un bloque continuo, con control del formador en los min 15, 30, 45 y 60. Después, 15 min de reflexión y cierre.
- **Resultado:** el front en `https://<nombre>.azurestaticapps.net`, mostrando la `API_URL` que tú has configurado.
- **Coste:** una Static Web App en plan Standard por persona, facturada por tiempo de existencia (unos céntimos al día). Se elimina al terminar el curso.

> **Cómo usar esta guía.** Los pasos que repiten lo que ya hiciste muestran primero una **pista**: inténtalo 2-3 minutos. Justo debajo está la **Solución**, siempre visible; úsala si no te sale.

> **Dónde se trabaja.** Comandos en la **terminal 1** del Codespace; la web, en una pestaña del navegador habitual; el Portal (pasos marcados **Portal**), en la ventana privada con tu usuario del curso.

> **Mapa del laboratorio.** Vas a publicar el front en una URL pública con HTTPS y a configurarlo sin tocar el código.
>
> | Bloque | Pasos | Qué tienes al terminarlo | Control |
> |---|---|---|---|
> | 1. Crear | 1 a 4 | Tu Static Web App creada y el token cargado | min 15 |
> | 2. Publicar | 5 a 7 | El front visible en `azurestaticapps.net` | min 30 |
> | 3. Configurar | 8 a 11 | El front muestra la `API_URL` del miércoles | min 45 |
> | 4. Comprobar | 12 a 14 | Qué es público, cambio guardado en GitHub, visto en el Portal | min 60 |
> | 5. Cerrar | Cierre | Estado final comprobado. **Fin del laboratorio** | |

## Prerrequisitos

| Elemento | Estado |
|---|---|
| Sesión de Azure y `curso.env` cargado | `az account show` |
| Rol Contributor sobre `rg-curso-alumnoNN` | Comprobado en el L1 |
| SWA CLI en el Codespace | `swa --version` |
| `FQDN` en `curso.env` | Dirección HTTPS del clúster (la usarás el miércoles) |

## Material de partida

| Archivo | Qué es |
|---|---|
| `front/index.html`, `front/app.js` | El front. No se modifican |
| `front/config.js` | `API_URL`: dónde está la API |
| `front/staticwebapp.config.json` | Reglas de la web: ruta por defecto y `Cache-Control: no-store` en `config.js` |

---

## Tu web en Azure

> **Para qué.** Hasta ahora el front solo se veía desde tu Codespace. Vas a publicarlo en **Azure Static Web Apps**, un servicio que sirve páginas estáticas (HTML, JavaScript) con HTTPS y una URL pública, sin servidor que mantener. En el diagrama del curso es la caja **SWA**.

### 1. Carga el entorno

**Objetivo:** situarte en la carpeta del curso, cargar las variables y confirmar con qué usuario estás conectado.
**Pista:** igual que al empezar el laboratorio 3: `cd`, `source` y `az account show` (esta vez solo el usuario).

**Solución** (inténtalo antes con la pista):

```bash
# sitúate en la raíz de tu repositorio (funciona con cualquier nombre de repositorio)
cd "$(git rev-parse --show-toplevel)"
# carga tus variables en esta terminal (hay que repetirlo en cada terminal nueva)
source curso.env
az account show --query user.name -o tsv
```

### 1b. Ver en el Portal: qué pide Azure para crear una Static Web App (Portal)

**Objetivo:** mirar el formulario de creación **sin crear nada**, para entender después cada flag del comando.
**Cuenta y ventana:** Azure, tu usuario del curso, ventana privada.
**Acción:**
1. En [portal.azure.com](https://portal.azure.com), en el buscador de arriba escribe `Static Web Apps` y pulsa el resultado de **Services**.
2. Pulsa **Create**. Se abre la pestaña **Basics**.
3. Lee estos campos de la pestaña **Basics**, sin rellenar nada:
   - **Subscription**
   - **Resource Group** (solo te ofrece el tuyo, `rg-curso-alumnoNN`)
   - **Name**
   - **Hosting plan** (**Free** o **Standard**; en el curso, **Standard**)
   - **Hosting region** (aparece como **Global**)
   - **Deployment details** › **Source** (por defecto **GitHub**)
4. Mira las pestañas de arriba: **Basics**, **Deployment configuration**, **Advanced**, **Tags** y **Review + create**. No avances.
5. Para salir no hay botón **Cancel**: pulsa **Static Web Apps** en la ruta de migas de arriba y, en el aviso «Your unsaved edits will be discarded», pulsa **OK**. **No se crea nada.**

![Pestaña Basics de Create Static Web App, sin rellenar](img/L4-p1b-create-swa-basics.png)

![Aviso «Your unsaved edits will be discarded»: pulsa OK](img/L4-p1b-salir-aviso-ok.png)

**Resultado esperado:** reconoces los campos. Equivalencias con el comando del paso 2:

- **Name** = `-n`
- **Resource Group** = `-g`
- **Hosting plan** = `--sku` (`Standard`)
- **Hosting region** = `Global`: la web se distribuye por todo el mundo. El flag `-l` solo fija dónde se guardan los metadatos del recurso.

**Deployment details** (GitHub u otro origen) es lo que en este curso resuelves con `swa deploy` (paso 6).

> **Lo que acabas de hacer.** Has visto el formulario que rellenaría un equipo. El comando del paso 2 hace lo mismo en una línea.

### 2. Crea tu Static Web App ◇

**Objetivo:** crear tu propia Static Web App en tu grupo de recursos.
**Acción:** en la **terminal 1**:

```bash
# crea tu Static Web App en tu grupo de recursos (plan Standard)
az staticwebapp create -n swa-$ALUMNO -g $RG -l $SWA_LOC --sku Standard
```

**Resultado esperado:** un JSON con `"name": "swa-alumnoNN"` y `"defaultHostname"`. Si responde que ya existe, el formador la creó por ti: sigue al paso 3.
**Si la región no está disponible:** el formador te indicará otra región para este recurso.

### 3. Guarda su URL

**Objetivo:** guardar en una variable la URL pública de tu Static Web App y abrirla.
**Pista:** el mismo patrón que `LOGIN` en el laboratorio 3: `export SWA_URL=https://$(az staticwebapp show … --query defaultHostname -o tsv)`. Completa los `…` con el nombre (`-n swa-$ALUMNO`) y el grupo (`-g $RG`). El texto `https://` va pegado delante de `$(…)`.

**Solución** (inténtalo antes con la pista):

```bash
# guarda la URL pública de tu web en la variable SWA_URL
export SWA_URL=https://$(az staticwebapp show -n swa-$ALUMNO -g $RG --query defaultHostname -o tsv)
# muestra la URL
echo $SWA_URL
```

**Resultado esperado:** `https://<nombre-aleatorio>.azurestaticapps.net`. Ábrela en el navegador: aparece una página de bienvenida de Azure, porque aún no has publicado nada.

### 3b. Comprueba en el Portal: tu Static Web App (Portal)

**Objetivo:** encontrar en el Portal la web que acabas de crear con la CLI.
**Acción:**
1. En el buscador de arriba escribe `swa-alumnoNN` (con tu número) y pulsa el resultado de **Resources**.
2. En **Overview**, localiza estos datos:
   - **URL**
   - **Resource group**
   - el plan (**Standard**); si no lo ves en **Overview**, está en **Settings** › **Hosting plan**
3. Localiza el botón **Manage deployment token** (arriba). **No lo pulses ni lo regeneres**: invalidaría el token que usarás en el paso 4.

![Overview de la Static Web App con URL, Resource group y plan Standard](img/L4-p3b-swa-overview.png)

**Resultado esperado:** la **URL** es igual a `echo $SWA_URL`, el grupo es `rg-curso-alumnoNN` y el plan es **Standard**.

### 4. Obtén el token de despliegue

**Objetivo:** cargar en una variable la credencial que permite publicar en tu web, sin mostrarla.
**Acción:** en la **terminal 1**:

```bash
# guarda el token de despliegue en una variable, sin mostrarlo
export SWA_CLI_DEPLOYMENT_TOKEN=$(az staticwebapp secrets list -n swa-$ALUMNO -g $RG --query properties.apiKey -o tsv)
# muestra solo su longitud, no el token
echo ${#SWA_CLI_DEPLOYMENT_TOKEN}
```

**Resultado esperado:** un número de varias decenas de caracteres: `${#…}` muestra la longitud del token, no el token, para comprobar que la variable no está vacía. No imprimas el token ni lo guardes en ningún archivo del repositorio: quien lo tiene puede publicar en tu web. La SWA CLI lo lee de la variable `SWA_CLI_DEPLOYMENT_TOKEN`, así que no aparece en ningún comando ni en el historial.

> ◆ **Control del formador (min 15):** todo el grupo tiene su Static Web App y la variable `SWA_CLI_DEPLOYMENT_TOKEN` cargada.

> **Lo que acabas de hacer.** Has creado tu primer recurso de Azure **tú mismo**, dentro de tu grupo de recursos: una Static Web App, todavía vacía, con su URL. Y has obtenido su **token de despliegue**, la llave que permite publicar en ella. El token es un secreto: vive solo en una variable de tu terminal, nunca en un archivo del repositorio.

### 5. Revisa lo que vas a publicar

**Objetivo:** comprobar, antes de publicar, a qué API apunta el front y qué cabecera aplica a `config.js`.
**Pista:** son dos archivos de `front/`: `config.js` y `staticwebapp.config.json`. Basta con mostrarlos.

**Solución** (inténtalo antes con la pista):

```bash
# muestra a qué API apunta el front
cat front/config.js
# muestra las reglas de la web
cat front/staticwebapp.config.json
```

**Resultado esperado:** `API_URL: ''` (vacía) y la cabecera `no-store` para `config.js`.

### 6. Publica el front

**Objetivo:** publicar la carpeta front/ en tu Static Web App.
**Acción:** en la **terminal 1**:

```bash
# publica la carpeta front/ en tu Static Web App
swa deploy ./front --env production
```

**Resultado esperado:** la CLI sube los archivos y termina con una línea `Project deployed to https://...azurestaticapps.net`. La primera vez descarga su cliente de despliegue (unos segundos). Si avisa de que ha encontrado una carpeta `api`, es normal: solo publica `./front`; la API irá a Kubernetes.

### 6b. Comprueba en el Portal: el entorno de producción (Portal)

**Objetivo:** ver en el Portal que tu publicación ha llegado.
**Acción:**
1. En el Portal: **Static Web Apps** › `swa-alumnoNN`.
2. En el menú de la izquierda, despliega **Settings** y pulsa **Environments**.

![Environments con la fila Production en estado Ready y tráfico 100%](img/L4-p6b-swa-environments.png)

**Resultado esperado:** una tabla con una fila **Production** con **Branch** = `N/A`, **Last Update Time** de hoy, **Status** = `Ready` y **Traffic** = `100%`. Debajo, **Preview environments: No results**: solo se crean con pull requests o ramas, y aquí publicas con la CLI. También ves un botón **Traffic splitting (preview)**; no lo uses.

### 7. Abre tu web publicada

**Objetivo:** ver tu front funcionando en Azure, con HTTPS.
**Predice antes de recargar:** el front publicado llama a `/api/info` en su mismo origen. ¿Qué crees que mostrará: los datos, un error o una página en blanco? ¿Por qué?

**Respuesta a la predicción** (léela después de anotar la tuya):

Un error de conexión con la API: en Azure la web estática no tiene una API a su lado. Es el resultado correcto de hoy.

**Acción:** en la pestaña del navegador con tu web (la dirección de `echo $SWA_URL`), recarga con F5 y pulsa **Consultar la API**.
**Resultado esperado:** el front carga por HTTPS. `API configurada: (mismo origen)` y el mensaje `No se pudo conectar con la API (mismo origen): /api/info respondió 404`. Es correcto: en Azure, el front ya no tiene una API a su lado.

![Front publicado: API configurada (mismo origen) y error 404](img/L4-p7-mismo-origen-404.png)

> ◆ **Control del formador (min 30):** el front se ve en `azurestaticapps.net`.

> **Lo que acabas de hacer.** Tu front está en Internet, con HTTPS, servido por Azure. Pero falla al pedir datos: en tu Codespace la API estaba al lado (puerto 3000); en Azure, no. Front y API son ahora dos piezas separadas, y el front tiene que saber **dónde** está la API.

## Configurar sin tocar el código

> **Para qué.** Decirle al front dónde estará la API **sin tocar su código**: solo cambiando un archivo de configuración (`config.js`). Es la misma idea del `-e MENSAJE` del laboratorio 2: una aplicación, distinta configuración por entorno.

### 8. Apunta el front a la dirección de la API del miércoles

**Objetivo:** cambiar a qué API apunta el front tocando solo la configuración.
**Acción:** en la **terminal 1**:

```bash
# escribe la dirección de la API en config.js
sed -i "s|API_URL: ''|API_URL: 'https://$FQDN/$ALUMNO'|" front/config.js
# comprueba el cambio
cat front/config.js
```

**Qué hace `sed -i`:** sustituye texto dentro del archivo, con la forma `s|texto actual|texto nuevo|`. Se usa `|` como separador porque la URL contiene `/`.
**Alternativa manual:** abre el archivo con

```bash
# abre el archivo en el editor
code front/config.js
```

escribe la URL entre las comillas de `API_URL` (`https://` + el valor de `echo $FQDN` + `/` + tu `alumnoNN`) y guarda con Ctrl+S. El resultado es el mismo.

**Si `echo $FQDN` sale vacío:** el formador te da la dirección; ejecuta `./scripts/actualizar-curso.sh` y `source curso.env`, y repite este paso.

**Resultado esperado:** `API_URL: 'https://<FQDN>/alumnoNN'`. Solo ha cambiado este archivo; `app.js` sigue igual.

### 9. Vuelve a publicar

**Objetivo:** publicar de nuevo el front con el `config.js` cambiado.
**Pista:** es exactamente el comando del paso 6 (flecha ↑ en la terminal). Al terminar, pasa directamente al paso 10.

**Solución** (inténtalo antes con la pista):

```bash
# vuelve a publicar la carpeta front/
swa deploy ./front --env production
```

### 10. Comprueba el cambio

**Objetivo:** comprobar que la web publicada usa la nueva configuración.
**Acción:** en la pestaña de tu web, recarga con F5 y pulsa **Consultar la API**.
**Resultado esperado:** `API configurada: https://<FQDN>/alumnoNN` y, al pulsar el botón, `No se pudo conectar con la API (…): Failed to fetch`. Hoy el resultado correcto es ver la URL configurada: tu API aún no está publicada en esa dirección. `Failed to fetch` es un mensaje genérico; la causa real está en la consola del navegador (paso 11), no en la página.

![Front con la API_URL configurada y el mensaje Failed to fetch](img/L4-p10-failed-to-fetch.png)

### 11. Mira el error en el navegador

**Objetivo:** ver en el navegador por qué la llamada aún no funciona.
**Acción:** abre las herramientas del navegador (**F12**) › **Console** y pulsa otra vez **Consultar la API**.
**Resultado esperado:** un error en rojo hacia `https://<FQDN>/alumnoNN/api/info`. Con la dirección provisional de hoy (`api-prueba.example.com`) es `Failed to load resource: net::ERR_NAME_NOT_RESOLVED`: el nombre no existe en el DNS, por eso no es un error de CORS. Cuando exista la dirección real y la API esté desplegada, el error, si lo hay, será otro (por ejemplo de CORS). El miércoles desaparecerá.

![Consola del navegador con ERR_NAME_NOT_RESOLVED](img/L4-p11-consola-err-name-not-resolved.png)

> ◆ **Control del formador (min 45):** el front publicado muestra la `API_URL` configurada.

> **Lo que acabas de hacer.** Has cambiado a qué API llama el front tocando solo `config.js` y volviendo a publicar. El error que ves es el esperado: la dirección todavía no existe (hoy es provisional) y tu API aún no está desplegada.
>
> **Esto, en Azure:** el miércoles tu API estará publicada en esa dirección (AKS con Ingress HTTPS) y este mismo front, sin volver a tocarlo, mostrará los datos.

> **Mini-reto (paso 12).** Solo objetivo y pista. Inténtalo 5 minutos antes de mirar la solución.

### 12. Comprueba qué es público

**Objetivo:** demostrar desde la terminal que cualquiera puede leer tu `config.js` publicado y ver qué cabecera de caché lleva.
**Pista:** `curl` sobre `$SWA_URL/config.js`: una vez para el contenido y otra solo con las cabeceras (`-I`), filtrando `cache-control` con `grep -i` (`-I` pide solo las cabeceras; `grep -i` filtra sin distinguir mayúsculas y minúsculas).

**Solución** (inténtalo antes con la pista):

```bash
# lee el config.js publicado, como lo haría cualquiera
curl -s $SWA_URL/config.js
# muestra solo la cabecera de caché
curl -sI $SWA_URL/config.js | grep -i cache-control
```

**Resultado esperado:** cualquiera puede leer `config.js` (por eso nunca lleva secretos) y la cabecera es `cache-control: no-store`.

### 13. Guarda el cambio en tu repositorio

**Objetivo:** guardar el cambio en tu repositorio y comprobar que el token no está en él.
**Acción:** en la **terminal 1**:

```bash
# prepara el archivo cambiado
git add front/config.js
# guarda el cambio con un mensaje
git commit -m "L4: API_URL apuntando al clúster"
# sube los cambios a tu repositorio de GitHub
git push
# comprueba que el token no está en el repositorio
git grep -n "$SWA_CLI_DEPLOYMENT_TOKEN" || echo "Token no está en el repositorio"
```

**Resultado esperado:** el commit sube y la última línea dice `Token no está en el repositorio`. Solo se sube `front/config.js`: se añade ese archivo a mano, no con `git add -A`. Si la SWA CLI creó un archivo `.env` con credenciales en la raíz, está ignorado por Git (`.gitignore`) y no debe subirse nunca; si `git status` lo muestra como pendiente, avisa al formador.

### 14. Comprueba en el Portal: Environment variables y Environments (Portal)

**Objetivo:** ver qué ajustes tiene tu Static Web App y distinguirlos de lo que has publicado.
**Cuenta y ventana:** Azure, tu usuario del curso, en la **ventana privada**.
**Acción:**
1. En `swa-alumnoNN`, menú de la izquierda: **Settings** › **Environments** y comprueba que **Production** sigue publicado.
2. Menú de la izquierda: **Settings** › **Environment variables**. Observa la lista de variables: está vacía. Verás también **Configuration** (reglas generales de la web); no hace falta abrirla.
3. Vuelve a **Overview** y comprueba la **URL** que abriste en el paso 10.

![Settings › Environment variables con la lista vacía](img/L4-p14-swa-configuration.png)

**Resultado esperado:** producción publicada y la lista de variables vacía. La dirección de la API **no** está ahí: está en `config.js`, dentro de lo publicado, y por eso es pública (paso 12). Esa lista sirve para configuración privada de una API de la propia Static Web App, que en este curso no usamos.

> ◆ **Control del formador (min 60):** cada persona enseña su web y su Static Web App en el Portal.

> **Lo que acabas de hacer.** Has comprobado que lo publicado es público (`config.js` lo lee cualquiera: nunca lleva secretos), has guardado el cambio en GitHub sin el token y has visto en el Portal el recurso que creaste. Tu recorrido ya tiene tres piezas en Azure: imagen en el **ACR**, front en **SWA** y, el miércoles, la API en **AKS**.

> **Siguiente:** **Cierre del laboratorio**, justo debajo. Es obligatorio.

## Cierre del laboratorio (obligatorio)

> **Para qué.** Comprobar el estado final de hoy antes de cerrar la tarde.

1. En la **terminal 1**:

   ```bash
   # lista todos los contenedores, también los parados
   docker ps -a
   # muestra la URL de tu web
   echo $SWA_URL
   # muestra si quedan cambios sin guardar en Git
   git status
   ```

   **Resultado esperado:** ningún contenedor en marcha; la URL de tu web; y `nothing to commit, working tree clean` (o archivos pendientes que guardarás en el bloque siguiente).
2. Abre `$SWA_URL` en el navegador: tu web sigue publicada y muestra la `API_URL` configurada.

> **Lo que tienes al acabar:** tu imagen en el **ACR** (laboratorio 3) y tu front en **SWA**, los dos en Azure y listos para el miércoles. Nada que borrar: la web se usa el miércoles. El formador elimina todas las Static Web Apps al terminar el curso.

## Fin del laboratorio 4

**Has terminado.** No quedan pasos obligatorios. Lo de **Al terminar la tarde** se hace cuando lo indique el formador.

**Has aprendido a:**
- crear tú mismo un recurso de Azure en tu grupo de recursos (`az staticwebapp create`);
- tratar el token de despliegue como un secreto: solo en una variable, nunca en el repositorio;
- publicar una web estática con la SWA CLI (`swa deploy`);
- cambiar la configuración del front sin tocar el código (`config.js`) y saber qué parte es pública;
- comprobar en el Portal lo que has publicado (**Overview**, **Environments**).

**Mientras el resto termina:**
1. Elige una de las 3 preguntas de **Reflexión y cierre** (más abajo) y prepara tu respuesta en `notas-l4.md`, por si quieres compartirla en la puesta en común.
2. Si te sobra tiempo, haz los **Retos de ampliación**, justo debajo.

## Retos de ampliación (opcionales, para quien termine antes)

> Sin solución escrita: resuélvelos con lo que has visto hoy y la ayuda de la CLI (`swa deploy --help`). Anota lo que encuentres en `notas-l4.md`.

1. **Cabeceras HTTP.** Compara las cabeceras de la página y de `config.js`:

   ```bash
   # cabeceras de la página principal
   curl -sI $SWA_URL
   # cabeceras de config.js
   curl -sI $SWA_URL/config.js
   ```

   ¿Qué cabecera aplica la regla de `staticwebapp.config.json` y por qué interesa que `config.js` no se guarde en caché?
2. **Un entorno de pruebas.** Publica la misma carpeta en un entorno con nombre:

   ```bash
   # publica front/ en un entorno de pruebas llamado "pruebas", con su propia URL
   swa deploy ./front --env pruebas
   ```

   En el Portal, abre **Environments**: ¿cuántos entornos hay ahora y qué URL tiene cada uno? ¿Para qué lo usaría tu equipo antes de publicar en producción?
3. **Portal: qué cuesta.** En **Settings** › **Hosting plan**, compara Free y Standard. ¿Qué límite del plan Free nos obligó a usar Standard en el curso?
4. **Tu stack.** Sin ejecutar nada: con un front en Angular, ¿qué carpeta publicarías con `swa deploy` (pista: la que genera `ng build`, dentro de `dist/`)? ¿Qué harías con la URL de la API, que aquí va en `config.js`?

---

## Al terminar la tarde

1. **Guarda** los archivos abiertos (**File** › **Save All**).
2. **Guarda tu trabajo en GitHub.** En la terminal:

   ```bash
   # prepara todos tus cambios para guardarlos
   git add -A
   # guarda los cambios con un mensaje
   git commit -m "Fin de la tarde 2"
   # sube los cambios a tu repositorio de GitHub
   git push
   ```

   **Resultado esperado:** la última línea del `push` termina en `main -> main`. Si dice `nothing to commit`, ya lo guardaste en el paso 13: está bien. `curso.env` no se sube (está en `.gitignore`); nunca subas un token ni una contraseña.
3. **Para tu Codespace.** Parado no consume horas de cómputo de tu cuota gratuita de GitHub (el almacenamiento sí cuenta, pero es poco). Dos formas; usa una:
   - **Desde dentro del Codespace:** abajo a la izquierda, pulsa el botón **Codespaces: …** (con el nombre de tu Codespace).

     ![Botón Codespaces abajo a la izquierda](img/AlTerminar-1-boton-codespaces.png)

     En el menú que se abre arriba, pulsa **Stop Current Codespace**.

     ![Stop Current Codespace](img/AlTerminar-2-stop-current-codespace.png)

   - **Desde GitHub:** [github.com/codespaces](https://github.com/codespaces) › **⋯** junto a tu Codespace › **Stop codespace**.
4. **Mañana vuelve al mismo Codespace:** [github.com/codespaces](https://github.com/codespaces) › pulsa su nombre. **No crees uno nuevo**: empezarías sin tus archivos ni tus imágenes.
5. **Al reabrirlo**, en la terminal:

   ```bash
   # carga tus variables en esta terminal (hay que repetirlo en cada terminal nueva)
   source curso.env
   ```

   Si un comando `az` da error de sesión, vuelve a iniciar sesión como en el paso 5 del laboratorio 1.
6. **El clúster del curso** lo para el formador cada tarde y lo arranca antes de la siguiente. No tienes que hacer nada: lo que despliegues en él vuelve a arrancar solo.

Detalle de qué se conserva y qué no: laboratorio 1, sección **Tu Codespace: qué se conserva y cómo volver**.

## Control de cierre

| Control de cierre | Cómo se comprueba | Pasa / No pasa |
|---|---|---|
| Static Web App en tu grupo | `az staticwebapp show -n swa-$ALUMNO -g $RG` responde; en el Portal, plan Standard | ☐ Pasa ☐ No pasa |
| Verificado en el Portal | **Overview** muestra plan Standard y tu URL; **Environments** muestra **Production** | ☐ Pasa ☐ No pasa |
| Front publicado por HTTPS | `$SWA_URL` carga el front | ☐ Pasa ☐ No pasa |
| Configuración sin tocar el código | El front muestra `API configurada: https://<FQDN>/alumnoNN`; `app.js` sin cambios | ☐ Pasa ☐ No pasa |
| Cabecera de configuración | `curl -sI $SWA_URL/config.js` muestra `cache-control: no-store` | ☐ Pasa ☐ No pasa |
| Token fuera del repositorio | `git grep` no encuentra el token | ☐ Pasa ☐ No pasa |

## Reflexión y cierre (15 min, en común)

1. ¿Qué has construido y qué pieza de Azure interviene (Static Web App, entorno, token)?
2. ¿Dónde lo has comprobado en el Portal?
3. En tu equipo real, ¿qué fallaría si el token de despliegue acabara en el repositorio, y cómo lo detectarías?

_Anticipo de la tarde 3: tu imagen del registro corre en el clúster y responde desde fuera._

---

## Si algo falla

### Errores frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `az staticwebapp create` da `LocationNotAvailableForResourceType` | Static Web Apps no está en esa región | Usar la región que indique el formador |
| `az staticwebapp create` da `AuthorizationFailed` | Grupo equivocado o rol no propagado | `echo $RG`; esperar 2 min |
| `swa: command not found` | La SWA CLI no se instaló en el Codespace | `npm install -g @azure/static-web-apps-cli` y avisar al formador |
| `swa deploy` pide confirmar una configuración | La CLI intenta detectar un framework | Responder que no y repetir con `./front` explícito |
| `SWA_CLI_DEPLOYMENT_TOKEN` vacío (`echo ${#SWA_CLI_DEPLOYMENT_TOKEN}` = 0) o `swa deploy` pide token | Terminal nueva o nombre de la app mal escrito | Repetir el paso 4 |
| La web sigue mostrando la `API_URL` anterior | Caché del navegador en `index.html` | Recargar con **Ctrl+Shift+R** |
| `git push` rechazado | El repositorio remoto tiene cambios | `git pull --rebase` y repetir |

### Punto de recuperación

Si no puedes crear la Static Web App, el formador tiene una creada para ti y te da su nombre: sigue desde el paso 3 con ese nombre. Si la publicación falla, el paso 6 se puede repetir tantas veces como haga falta.

---

## Anexo · Vía B: publicar con GitHub Actions ◇

Solo si el piloto elige la vía B. Sustituye los pasos 2 a 6 y el despliegue del paso 9.

1. Crea la Static Web App enlazada a tu repositorio (se abrirá un código de dispositivo de GitHub):

```bash
az staticwebapp create -n swa-$ALUMNO -g $RG -l $SWA_LOC --sku Standard \
  -s https://github.com/<tu-usuario>/curso-azure -b main \
  --app-location front --login-with-github
```

2. Azure añade un workflow en `.github/workflows/` de tu repositorio. Tráelo al Codespace: `git pull`.
3. En GitHub, pestaña **Actions**, espera a que el workflow termine en verde.
4. Cada `git push` a `main` vuelve a publicar. Los pasos 9 y 13 se reducen a `git commit` y `git push`.
5. El token lo guarda Azure como secreto del repositorio (**Settings** › **Secrets and variables** › **Actions**). Tampoco se copia a ningún archivo.
