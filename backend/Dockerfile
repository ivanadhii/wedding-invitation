FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json ./
# use npm install for compatibility if lockfile absent
RUN npm install --production

FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY ./src ./src
COPY package.json ./

# drop privileges
RUN addgroup -S app && adduser -S app -G app
USER app

EXPOSE 5000
CMD ["node", "src/index.js"]
