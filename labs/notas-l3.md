1. **Capas y tamaño.** 
```bash
IMAGE          CREATED        CREATED BY                                      SIZE      COMMENT
c6bc1968fe9e   22 hours ago   CMD ["node" "server.js"]                        0B        buildkit.dockerfile.v0
<missing>      22 hours ago   USER node                                       0B        buildkit.dockerfile.v0
<missing>      22 hours ago   EXPOSE 3000/tcp                                 0B        buildkit.dockerfile.v0
<missing>      22 hours ago   ENV APP_VERSION=v2 PORT=3000                    0B        buildkit.dockerfile.v0
<missing>      22 hours ago   ARG APP_VERSION=v2                              0B        buildkit.dockerfile.v0
<missing>      22 hours ago   COPY data ./data # buildkit                     20.5kB    buildkit.dockerfile.v0
<missing>      23 hours ago   COPY package.json server.js ./ # buildkit       16.4kB    buildkit.dockerfile.v0
<missing>      23 hours ago   ENV NODE_ENV=production                         0B        buildkit.dockerfile.v0
<missing>      23 hours ago   WORKDIR /app                                    8.19kB    buildkit.dockerfile.v0
<missing>      5 days ago     CMD ["node"]                                    0B        buildkit.dockerfile.v0
<missing>      5 days ago     ENTRYPOINT ["docker-entrypoint.sh"]             0B        buildkit.dockerfile.v0
<missing>      5 days ago     COPY docker-entrypoint.sh /usr/local/bin/ # …   20.5kB    buildkit.dockerfile.v0
<missing>      5 days ago     RUN /bin/sh -c apk add --no-cache --virtual …   5.48MB    buildkit.dockerfile.v0
<missing>      5 days ago     ENV YARN_VERSION=1.22.22                        0B        buildkit.dockerfile.v0
<missing>      5 days ago     RUN /bin/sh -c addgroup -g 1000 node     && …   167MB     buildkit.dockerfile.v0
<missing>      5 days ago     ENV NODE_VERSION=24.24.0                        0B        buildkit.dockerfile.v0
<missing>      11 days ago    CMD ["/bin/sh"]                                 0B        buildkit.dockerfile.v0
<missing>      11 days ago    ADD alpine-minirootfs-3.25.0-x86_64.tar.gz /…   9.12MB    buildkit.dockerfile.v0
```
2. **Atributos del repositorio.**
```bash
"changeableAttributes": {
    "deleteEnabled": true,
    "listEnabled": true,
    "readEnabled": true,
    "writeEnabled": true
  }
```
**writeEnabled**

3. **Portal: el detalle de una etiqueta.**
```bash
@netcominfo-art ➜ /workspaces/curso-azure-plantilla (main) $ az acr repository show -n $ACR --image $ALUMNO/api:v2 --query digest -o tsv
sha256:c6bc1968fe9e3eff41205b0f8f26402d63a77680714aebda2a65d61800b435cd
```
**Correcto**

4. **Tu stack.**
    Cambiar Dockerfile
    **Código generado por Claude** ;)
```bash
# ---- Build ----
FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /build
COPY pom.xml .
RUN mvn -B dependency:go-offline
COPY src ./src
RUN mvn -B package -DskipTests

# ---- Runtime ----
FROM eclipse-temurin:25-jre-alpine
WORKDIR /app

RUN addgroup -S app && adduser -S app -G app

ARG APP_VERSION=v1
ENV APP_VERSION=${APP_VERSION} \
    JAVA_OPTS="-XX:MaxRAMPercentage=75"

COPY --from=build /build/target/*.jar app.jar

USER app
EXPOSE 8080
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar app.jar"]
```

