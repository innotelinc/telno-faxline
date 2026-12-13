# Faxline: the fax platform. The app is standard library only; ghostscript is
# the one system tool, and it is what turns an uploaded PDF into the page
# images the viewer and the exported fax show.
FROM node:24-bookworm-slim
ENV NODE_ENV=production
WORKDIR /app
RUN apt-get update \
 && apt-get install -y --no-install-recommends ghostscript \
 && rm -rf /var/lib/apt/lists/*
COPY package.json ./
COPY server.js ./
COPY server ./server
COPY web ./web
ENV PORT=9010
EXPOSE 9010
CMD ["node", "--disable-warning=ExperimentalWarning", "server.js"]
