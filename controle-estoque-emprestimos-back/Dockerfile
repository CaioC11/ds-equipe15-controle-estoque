# ---- Development ----
FROM node:22-alpine AS development

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .

EXPOSE 3000

# ---- Build ----
FROM node:22-alpine AS build

WORKDIR /app
RUN apk add --no-cache openssl

COPY package*.json ./
# O script "prepare" roda o husky (hooks de git), que não existe/não faz sentido na imagem.
RUN npm pkg delete scripts.prepare
RUN npm ci

COPY . .
RUN npx prisma generate --schema prisma/schema.prisma
RUN npm run build

# ---- Production ----
FROM node:22-alpine AS production

WORKDIR /app
RUN apk add --no-cache openssl

COPY package*.json ./
RUN npm pkg delete scripts.prepare
COPY prisma ./prisma
RUN npm ci --omit=dev
RUN npx prisma generate --schema prisma/schema.prisma

COPY --from=build /app/dist ./dist

# Entrypoint: aplica as migrations e sobe a API.
# O sed remove CRLF caso o arquivo tenha sido baixado no Windows.
COPY entrypoint.sh ./entrypoint.sh
RUN sed -i 's/\r$//' entrypoint.sh && chmod +x entrypoint.sh

EXPOSE 3000

ENTRYPOINT ["./entrypoint.sh"]
CMD ["node", "dist/main"]
