FROM node:24-alpine
WORKDIR /app
ENV NODE_ENV=production
COPY package.json server.js ./
COPY data ./data
ARG APP_VERSION=v1
ENV APP_VERSION=${APP_VERSION} \
    PORT=3000
EXPOSE 3000
USER node
CMD ["node", "server.js"]