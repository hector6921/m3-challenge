FROM node:20-alpine AS deps
WORKDIR /app
COPY package*.json .
RUN npm ci
COPY tsconfig.json .
COPY src ./src
RUN npm run build

FROM node:20-alpine
WORKDIR /app
ENV NODE_ENV=production
COPY --from=deps /app/package*.json ./
RUN npm ci --omit=dev
COPY --from=deps /app/dist ./dist
CMD ["node", "dist/index.js"]
