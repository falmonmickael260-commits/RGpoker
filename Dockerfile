FROM node:24-alpine
WORKDIR /app
COPY server/package*.json server/ws-8.23.4.tgz ./
RUN npm cache add ./ws-8.23.4.tgz --offline && npm ci --offline --omit=dev --no-audit && mkdir /data && chown node /data
COPY --chown=node:node server/engine.js server/server.js ./
COPY --chown=node:node server/web ./web
ENV DATA_DIR=/data PORT=8080
EXPOSE 8080
CMD ["node","server.js"]
