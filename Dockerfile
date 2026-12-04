# Faxline: the fax platform. Standard library only, no install step.
FROM node:24-bookworm-slim
ENV NODE_ENV=production
WORKDIR /app
COPY package.json ./
COPY server.js ./
COPY server ./server
COPY web ./web
ENV PORT=9010
EXPOSE 9010
CMD ["node", "--disable-warning=ExperimentalWarning", "server.js"]
