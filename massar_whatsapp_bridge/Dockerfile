# Massar WhatsApp bridge as a container (e.g. a second Railway service).
# Settings come from the service's variables, not a .env file:
#   BRIDGE_API_KEY, SENDER_NUMBER, HOST=:: , PORT, AUTH_DIR (on a volume), QR_PAGE_TOKEN (optional)
FROM node:22-slim

WORKDIR /app
ENV NODE_ENV=production

COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY src ./src

CMD ["node", "src/index.js"]
