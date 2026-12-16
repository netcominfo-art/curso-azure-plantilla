*TARDE 3 · LABORATORIO 5*

# Tu app funcionando

_Tu imagen del registro corre en Azure detrás de una URL HTTPS, y tu web de Static Web Apps la consulta y muestra sus datos. La app entera, de punta a punta._

> **Estado: validado el 16 dic** con el usuario de prueba `alumno99` (pasos 1-13, Cierre y retos 1-3). Tiempos de clase pendientes de medir.

- **Objetivo:** desplegar la API en el clúster AKS del curso con tres archivos ya escritos, publicarla en tu ruta HTTPS, conectar tu front publicado a ella y comprobarlo todo en el Portal.
- **Patrón de hoy: Predice → Ejecuta → Comprueba.** Antes de los pasos marcados **Predice**, escribe en `notas-l5.md` qué crees que va a pasar; después compruébalo. Lo importante no es acertar, es pensar antes de ejecutar.
- **Tiempo:** 75 min en un bloque continuo, con control del formador en los min 15, 30, 45 y 60. Empieza con un recorrido de 5 min del formador.
- **Resultado:** tu web `https://<nombre>.azurestaticapps.net` muestra la versión, el pod que responde y la tabla de datos de tu API.
- **Recursos nuevos:** ninguno de pago. El clúster, el registro y la entrada HTTPS son compartidos; tu Static Web App es la de la tarde 2.

> **Cómo usar esta guía.** Cada paso da el **objetivo** y una **pista**. Inténtalo 2-3 minutos con la pista. Justo debajo está la **Solución**, siempre visible: úsala si no te sale.

> **Dónde se trabaja.**
> - Comandos: en la **terminal 1** del Codespace.
> - Tu web: en el navegador habitual.
> - El Portal: en la **ventana privada**, con tu usuario del curso.

> **Mapa del laboratorio.** Tu API pasa del registro a una URL pública y tu front la consulta.
>
> | Bloque | Pasos | Qué tienes al terminarlo | Control |
> |---|---|---|---|
> | 1. Conectar y leer | 1 a 4 | `kubectl` en tu namespace y los manifiestos leídos | min 15 |
> | 2. Desplegar la API | 5 a 8 | Tu pod en Running y la API respondiendo por HTTPS | min 30 |
> | 3. Conectar el front | 9 a 11 | Tu web publicada mostrando los datos de la API | min 45 |
> | 4. Comprobar en el Portal | 12 y 13 | Lo mismo visto en Azure | min 60 |
> | 5. Cerrar | Cierre | Estado final comprobado. **Fin del laboratorio** | |

## Prerrequisitos

| Elemento | Cómo se comprueba |
|---|---|
| `alumnoNN/api:v1` en el registro (laboratorio 3) | `az acr repository show-tags -n $ACR --repository $ALUMNO/api -o table` |
| Tu Static Web App (laboratorio 4) | `az staticwebapp show -n swa-$ALUMNO -g $RG --query defaultHostname -o tsv` |
| Sesión de Azure con tu usuario del curso | `az account show --query user.name -o tsv` |

**Punto de recuperación de la tarde 2:** si no tienes tu imagen en el registro, usa la del curso. En el paso 3, cambia la línea `image:` por `<ACR>.azurecr.io/curso/api:v1`.

## Material de partida

| Archivo | Qué es |
|---|---|
| `k8s/deployment.yaml` | El Deployment: «quiero mi API en marcha, siempre» |
| `k8s/service.yaml` | El Service: un nombre interno estable delante de los pods |
| `k8s/ingress.yaml` | Tu ruta `/alumnoNN` en la entrada HTTPS compartida |
| `k8s/configmap.yaml` | Configuración de la API. **Hoy no se aplica** (lo explica el paso 4) |
| `scripts/preparar-k8s.sh` | Rellena los manifiestos con tus datos |
| `scripts/conectar-cluster.sh` | Conecta `kubectl` al clúster y a tu namespace |

---

## 1. Conectar y leer

> **Para qué.** El clúster es compartido. Conectas `kubectl`, la herramienta de línea de comandos de Kubernetes, a **tu namespace**, que es tu espacio dentro del clúster, y lees lo que vas a desplegar antes de hacerlo. En el diagrama del curso, es la caja **AKS**.

### 1. Actualiza el curso y carga el entorno

**Acción:** en la **terminal 1**:

```bash
# Ir a la raíz de tu repositorio
cd "$(git rev-parse --show-toplevel)"
# Guardar en Git tu trabajo de ayer antes de actualizar
git add -A && git commit -m "Antes de la tarde 3" || true
# Traer las guías, scripts y archivos nuevos de hoy (no toca tu código)
./scripts/actualizar-curso.sh
# Cargar tus variables
source curso.env
# Comprobar que la dirección HTTPS del curso está rellenada
echo $FQDN
```

**Resultado esperado:**
- El script termina con `CURSO ACTUALIZADO`.
- `echo $FQDN` muestra una dirección del tipo `curso-azure-XXXX.swedencentral.cloudapp.azure.com` ⚠. Ya no es `api-prueba.example.com`.

Si sale vacía o con `example.com`, avisa al formador.

> **Sintaxis nueva.** `A && B || true` ejecuta B solo si A va bien. `|| true` evita que se vea como error cuando no hay nada que guardar.

### 2. Conecta kubectl a tu namespace

**Objetivo:** dejar `kubectl` hablando con el clúster del curso y con tu namespace.
**Pista:** hay un script para eso en `scripts/`. Después, `kubectl get pods` no debe dar error.

**Solución** (inténtalo antes con la pista):

```bash
# Descargar las credenciales del clúster y fijar tu namespace por defecto
./scripts/conectar-cluster.sh
# Listar los pods de tu namespace (todavía ninguno)
kubectl get pods
```

**Resultado esperado:** `kubectl conectado a aks-curso, namespace por defecto: alumnoNN` y después `No resources found in alumnoNN namespace.` Si pide iniciar sesión, usa el código de dispositivo como en el laboratorio 1 (ventana privada, usuario del curso).

### 3. Rellena los manifiestos

**Acción:** en la **terminal 1**:

```bash
# Poner en k8s/*.yaml tu registro, tu número de alumno y la dirección del curso
./scripts/preparar-k8s.sh
```

**Resultado esperado:**
- Líneas con tus datos: `image: acr….azurecr.io/alumnoNN/api:v1`, `host: <tu FQDN>` y `path: /alumnoNN(/|$)(.*)`.
- Hoy ignora el aviso sobre `SWA_URL` y la línea `CORS_ORIGIN`: son de la tarde 4.

### 4. Lee los tres archivos y predice

**Objetivo:** entender qué vas a pedir al clúster antes de pedirlo.
**Acción:** abre los tres archivos en el editor. Cada línea importante lleva un comentario `#`:

```bash
# Abrir en el editor el Deployment, el Service y el Ingress
code k8s/deployment.yaml k8s/service.yaml k8s/ingress.yaml
```

Localiza:
1. En el Deployment, `replicas`, `image` y `app: api`.
2. En el Service, `selector: app: api`.
3. En el Ingress, `host`, `path` y `service: name: api`.

**Predice** (escríbelo en `notas-l5.md`):
- ¿Qué une el Service con los pods? ¿Qué pasaría si la label del Deployment y el `selector` del Service no coincidieran?
- Una petición a `https://<FQDN>/alumnoNN/api/info`, ¿por qué objetos pasa, y en qué orden, hasta llegar a tu API?

**Por qué hoy no aplicas `configmap.yaml`:** su `CORS_ORIGIN` aún no está relleno. Sin él, la API acepta llamadas desde cualquier web (`*`), y es lo que necesitas hoy. En vuestro equipo, ese valor se restringe a la URL del front.

> ◆ **Control del formador (min 15):** todo el grupo ve `No resources found` y tiene sus predicciones escritas.

> **Lo que acabas de hacer.** Has conectado `kubectl` a tu espacio en **AKS** y has leído tres archivos que describen un **estado deseado**. No has creado nada todavía. Es la misma idea que el IaC de vuestro pipeline: el archivo dice qué debe existir.

---

## 2. Desplegar la API

> **Para qué.** Pedir al clúster que mantenga tu API en marcha y que responda en Internet por HTTPS. Necesitas tres objetos: el Deployment (que exista), el Service (un nombre estable) y el Ingress (la entrada pública).

### 5. Aplica los tres archivos

**Objetivo:** crear el Deployment, el Service y el Ingress en tu namespace.
**Pista:** `kubectl apply -f` admite varios archivos separados por comas. No incluyas el ConfigMap.

**Solución** (inténtalo antes con la pista):

```bash
# Crear el Deployment, el Service y el Ingress descritos en los archivos
kubectl apply -f k8s/deployment.yaml,k8s/service.yaml,k8s/ingress.yaml
```

**Resultado esperado:** tres líneas `created`: `deployment.apps/api`, `service/api` e `ingress.networking.k8s.io/api`.

### 6. Mira arrancar el pod

**Objetivo:** ver tu pod pasar a `Running` con `READY 1/1`.
**Pista:** `kubectl get pods` con la opción que se queda mirando los cambios (`-w`; sales con **Ctrl+C**).

**Solución:**

```bash
# Ver los pods y quedarse mirando los cambios (Ctrl+C para salir)
kubectl get pods -w
```

**Resultado esperado:** `api-<letras>-<letras>` pasa por `ContainerCreating` y llega a `Running` con `READY 1/1` en menos de un minuto. Pulsa **Ctrl+C**.

**Si ves `ImagePullBackOff`:** la línea `image:` no coincide con una imagen del registro. Ve a **Si algo falla**.

### 7. Llama a tu API por HTTPS

**Objetivo:** comprobar que tu API responde en tu ruta pública.
**Pista:** la dirección es `https://` + `$FQDN` + `/` + `$ALUMNO` + `/api/info`.

**Solución:**

```bash
# Pedir la información de tu API por la entrada HTTPS compartida
curl -s https://$FQDN/$ALUMNO/api/info
# Pedir los datos que mostrará el front
curl -s https://$FQDN/$ALUMNO/api/items
```

**Resultado esperado:**
- Un JSON con `"version":"v1"` y `"pod":"api-…"`, con el mismo nombre de pod que en el paso 6.
- Una lista de 5 elementos (`SRV-001` … `SRV-005`).

Si responde `404` o `503`, espera 1 minuto y repite: el Ingress tarda un poco en aplicarse.

### 8. Comprueba tu predicción

**Acción:** en la **terminal 1**:

```bash
# Ver juntos el Deployment, el pod, el Service y el Ingress
kubectl get deployment,pods,service,ingress
# Ver a qué IP de pod envía el tráfico el Service
kubectl get endpointslices -l kubernetes.io/service-name=api
```

**Resultado esperado:**
- `deployment.apps/api 1/1`.
- Un pod en Running.
- `service/api` de tipo `ClusterIP`, sin IP externa.
- `ingress` con tu FQDN.
- En el endpointslice, la IP de tu pod con el puerto `3000`.

Compara con lo que escribiste en el paso 4. El orden es Ingress → Service → pod, y la label `app: api` es la que une el Service con el pod.

> ◆ **Control del formador (min 30):** cada persona enseña su `/api/info` respondiendo por HTTPS.

> **Lo que acabas de hacer.**
> - Tu imagen del **ACR** corre en **AKS** y responde en Internet sin IP pública propia: la entrada compartida (Ingress) recibe la petición y la envía a tu Service.
> - En vuestro equipo, **Front Door** hace el papel de entrada pública y vuestro servicio de contenedores el de AKS.

---

## 3. Conectar el front

> **Para qué.** Unir las dos mitades: tu web de la tarde 2 (en **SWA**) llama ahora a una API que existe de verdad. Solo cambias la configuración del front, no su código.

### 9. Apunta el front a tu API

**Predice** (en `notas-l5.md`): el martes tu web daba `Failed to fetch`. Tras este paso y el siguiente, ¿qué mostrará? ¿Por qué el navegador no la bloqueará por CORS?

**Acción:** en la **terminal 1**:

```bash
# Escribir en config.js la URL HTTPS de tu API (sustituye el valor anterior, vacío o el de prueba del martes)
sed -i "s|API_URL: '.*'|API_URL: 'https://$FQDN/$ALUMNO'|" front/config.js
# Comprobar el cambio
cat front/config.js
```

**Resultado esperado:** `API_URL: 'https://<tu FQDN>/alumnoNN'`.

### 10. Publica el front

**Objetivo:** publicar de nuevo tu web con el `config.js` nuevo.
**Pista:** el mismo despliegue que en el laboratorio 4: el token en `SWA_CLI_DEPLOYMENT_TOKEN` y `swa deploy` de la carpeta `front` al entorno `production`.

**Solución:**

```bash
# Guardar el token de despliegue de tu web en una variable, sin mostrarlo
export SWA_CLI_DEPLOYMENT_TOKEN=$(az staticwebapp secrets list -n swa-$ALUMNO -g $RG --query properties.apiKey -o tsv)
# Publicar la carpeta front en producción
swa deploy ./front --env production
# Guardar la URL de tu web y mostrarla
export SWA_URL=https://$(az staticwebapp show -n swa-$ALUMNO -g $RG --query defaultHostname -o tsv)
echo $SWA_URL
```

**Resultado esperado:** `swa deploy` termina con `Project deployed to https://….azurestaticapps.net` en 1-2 min. Puede avisar de que hay una carpeta `api` y no se despliega: es normal, tu API va en AKS.

### 11. Comprueba la web

**Acción:**
1. Abre `$SWA_URL` en el navegador habitual y recarga con **Ctrl+Shift+R**.
2. Pulsa **Consultar la API**.


![Tu web en SWA: API configurada, versión v1, nombre del pod y la tabla con 5 servicios](img/L5-p11-web-tabla.png)

**Resultado esperado:**
- `API configurada: https://<FQDN>/alumnoNN`.
- **Versión** `v1`.
- **Responde:** el nombre de tu pod.
- La tabla con los 5 servicios.

Compara con tu predicción. No hay error de CORS porque la API responde con `Access-Control-Allow-Origin: *`. Compruébalo:

```bash
# Ver la cabecera CORS que devuelve tu API
curl -sI https://$FQDN/$ALUMNO/api/info | grep -i access-control-allow-origin
```

> ◆ **Control del formador (min 45):** cada persona enseña su web con la tabla de datos.

> **Lo que acabas de hacer.**
> - Recorrido completo: navegador → **SWA** (front) → entrada HTTPS → **AKS** (API) → imagen del **ACR**.
> - Has cambiado de entorno sin tocar código, solo `config.js`. Vuestro pipeline hace lo mismo con una variable por entorno (pre-producción y producción).

---

## 4. Comprobar en el Portal

> **Para qué.** Ver en Azure lo que has creado con comandos. El Portal muestra los mismos objetos de Kubernetes que `kubectl`.

### 12. Portal: tu app en el clúster ◇

**Cuenta y ventana:** tu usuario del curso, en la **ventana privada**.
**Acción:**
1. Abre [portal.azure.com](https://portal.azure.com).
2. En el buscador de arriba escribe `aks-curso` y pulsa el resultado de **Resources**.
3. En el menú de la izquierda: **Kubernetes resources** › **Workloads** ⚠.
4. Verás un error rojo `Forbidden (403)` al cargar los namespaces. Es normal: solo tienes acceso a tu namespace. Pulsa **Enter namespace** ⚠ y escribe tu **alumnoNN**.

![Workloads con el error Forbidden (403) y el botón Enter namespace](img/L5-p12-workloads-403.png)

![Workloads con el namespace alumno99: Deployment api en 1/1](img/L5-p12-workloads-enter-namespace.png)

5. Pestaña **Deployments**: tu `api` con `1/1`. Pulsa en él y mira **Events** ⚠.
6. En el menú de la izquierda: **Kubernetes resources** › **Services, gateways and ingresses** ⚠, y **Enter namespace** con tu **alumnoNN**: tu Service `api` y, en la pestaña **Ingresses**, tu Ingress.

![Pestaña Services: Service api de tipo ClusterIP, puerto 80/TCP](img/L5-p12-services.png)

![Pestaña Ingresses: Ingress api con clase nginx-curso y el host del curso](img/L5-p12-ingresses.png)

**Resultado esperado:** los mismos objetos que en el paso 8.

### 13. Portal: tu web y su entorno

**Acción:**
1. En el buscador de arriba escribe `swa-alumnoNN` (tu número) y pulsa el resultado.
2. **Overview**: la **URL** es la de `echo $SWA_URL`.
3. En el menú de la izquierda: **Settings** › **Environments** ⚠: **Production** con la fecha del despliegue de hoy.

![Environments de la Static Web App: Production en estado Ready con la fecha de hoy](img/L5-p13-swa-environments.png)

**Resultado esperado:** la fecha y hora del último despliegue son las del paso 10.

> ◆ **Control del formador (min 60):** todo el grupo ha visto su Deployment en **Workloads** y su entorno en **Environments**.

---

## Cierre del laboratorio (obligatorio)

1. En la **terminal 1**:

   ```bash
   # Estado final: el Deployment, el pod, el Service y el Ingress
   kubectl get deployment,pods,service,ingress
   # Guardar en Git el config.js nuevo
   git add -A && git commit -m "L5: front conectado a la API en AKS" && git push
   ```

2. Deja tu web abierta: la usarás en el laboratorio 6.

> **Lo que tienes al acabar:** la app completa en Azure. **Nada que borrar:** el formador detiene el clúster esta noche y tu Deployment vuelve a arrancar solo mañana.

## Fin del laboratorio 5

**Has terminado.**

**Has aprendido a:**
- desplegar un contenedor en AKS con tres archivos que describen el estado deseado (`kubectl apply`);
- seguir el camino de una petición: entrada HTTPS → Service → pod;
- cambiar la configuración del front por entorno sin tocar el código;
- comprobar lo mismo con la CLI y en el Portal.

**Mientras el resto termina:**
1. Prepara tu respuesta a una de las preguntas de **Reflexión** en `notas-l5.md`.
2. Si te sobra tiempo, haz los **Retos de ampliación**.

## Retos de ampliación (opcionales)

> Sin solución escrita. Anota lo que encuentres en `notas-l5.md`.

1. **Tres réplicas.** Cambia `replicas` a 3 en `k8s/deployment.yaml` y aplícalo. Pulsa varias veces **Consultar la API** en tu web: ¿cambia **Responde**? ¿Por qué?
2. **Versión nueva: ¿sin corte?** Cambia la imagen a `:v2` y aplica. Mientras tanto, deja en otra terminal un bucle de `curl` contra `/api/info`. ¿Hay errores mientras cambia? (En la prueba hubo algunas peticiones sin respuesta: el cambio no es instantáneo.) Busca **rolling update** y **readinessProbe** en el Deployment.
3. **Autocuración.** Borra tu pod con `kubectl delete pod <nombre>`. ¿Qué hace el Deployment? ¿Lo ves en **Events** del Portal?
4. **Vuestro stack.** Sin ejecutar nada: ¿qué cuatro cosas de la explicación A le pedirías a vuestro servicio de contenedores detrás de Front Door? ¿Dónde vive cada una en vuestro pipeline?

Si hiciste el reto 1 o el 2, vuelve a dejarlo como estaba (`replicas: 1`, `:v1`) y aplica de nuevo, para no consumir la cuota de tu namespace en el laboratorio 6.

---

## Control de cierre

| Control de cierre | Cómo se comprueba | Pasa / No pasa |
|---|---|---|
| API en el clúster | `kubectl get deployment api` = `1/1` | ☐ Pasa ☐ No pasa |
| API por HTTPS | `curl -s https://$FQDN/$ALUMNO/api/info` devuelve tu pod ◇ | ☐ Pasa ☐ No pasa |
| Front conectado | Tu web muestra **Versión**, **Responde** y la tabla de 5 filas | ☐ Pasa ☐ No pasa |
| Portal: clúster | Deployment `api` visto en **Workloads** con tu namespace | ☐ Pasa ☐ No pasa |
| Portal: web | **Environments** con el despliegue de hoy | ☐ Pasa ☐ No pasa |
| Predicciones | `notas-l5.md` con las predicciones de los pasos 4 y 9 | ☐ Pasa ☐ No pasa |

## Reflexión (10 min, en común)

1. ¿Qué has construido y qué pieza de Azure interviene (ACR, AKS, entrada HTTPS, SWA)?
2. ¿Dónde lo has comprobado en el Portal?
3. En vuestro equipo, si la web carga pero no muestra datos, ¿qué miraríais primero: Front Door, la API o CORS? ¿Con qué herramienta?

---

## Si algo falla

### Errores frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `Forbidden` en `kubectl` | `kubectl` apunta a otro namespace o sin sesión | `source curso.env` y `./scripts/conectar-cluster.sh` |
| Pod en `ImagePullBackOff` o `ErrImagePull` | La línea `image:` no coincide con tu imagen | `grep image: k8s/deployment.yaml`; comprueba con `az acr repository show-tags`; corrige y repite el paso 5 |
| `curl` a tu ruta da `404` | Ingress sin aplicar o con otra ruta | `kubectl get ingress`; espera 1 min; revisa `path` |
| `curl` da `503` | El Service no encuentra pods (selector) o el pod no está listo | `kubectl get endpointslices -l kubernetes.io/service-name=api` |
| La web sigue con `Failed to fetch` | `config.js` antiguo en caché o despliegue sin hacer | Recarga con **Ctrl+Shift+R**; `cat front/config.js`; repite el paso 10 |
| `kubectl get pods` da `no such host` o `Unable to connect to the server` | El clúster está parado (aunque `conectar-cluster.sh` diga «conectado») | Avisa al formador: el clúster se arranca con `az aks start` y tarda unos 5 min |
| Error de CORS en la consola (F12) | Aplicaste también `configmap.yaml` | `kubectl delete configmap api-config` y `kubectl rollout restart deployment api` |
| `echo $FQDN` vacío | `curso.env` sin actualizar | Paso 1 de nuevo y `source curso.env` |

### Punto de recuperación

```bash
# Recuperar los manifiestos limpios de este laboratorio
./scripts/recuperar.sh 05
# Volver a rellenarlos con tus datos
./scripts/preparar-k8s.sh
```

Después, repite desde el paso 5.
