# ======================================
# 1️⃣ Build dependencies
# ======================================
FROM node:20-alpine AS deps
WORKDIR /app

# Copy package.json dan lock file (kalau ada)
COPY package*.json ./

# Install dependencies (semua, termasuk devDeps seperti Tailwind)
RUN npm install

# ======================================
# 2️⃣ Build stage
# ======================================
FROM node:20-alpine AS builder
WORKDIR /app
ENV NODE_ENV=production

# Copy semua source code dan node_modules
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Jalankan build Next.js
RUN npm run build

# ======================================
# 3️⃣ Runtime stage
# ======================================
FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production

# Salin build output & dependency
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/package.json ./package.json

# Drop privilege
RUN addgroup -S app && adduser -S app -G app
USER app

EXPOSE 3000
CMD ["npm", "start"]
