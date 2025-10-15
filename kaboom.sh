#!/usr/bin/env bash
set -euo pipefail

echo "=== kaboom.sh: create wedding-invitation project skeleton ==="

# Root files
mkdir -p ./backend/src/routes
mkdir -p ./frontend/src/pages
mkdir -p ./frontend/src/styles
mkdir -p ./frontend/public

echo "Creating root .env and docker-compose.yml..."

cat > .env <<'EOF'
# ---- GLOBAL ENV ----
PROJECT_NAME=wedding-invitation

# ---- BACKEND ----
BACKEND_PORT=5000
BACKEND_RATE_LIMIT=200
BACKEND_CORS_ORIGINS=http://localhost:3000,https://localhost:3000

# ---- FRONTEND ----
FRONTEND_PORT=3000
NEXT_PUBLIC_API_URL=http://backend:5000
SPLINE_SCENE_URL=https://prod.spline.design/REPLACE-ME/scene.splinecode
EOF

cat > docker-compose.yml <<'EOF'
version: "3.9"

name: ${PROJECT_NAME:-wedding-invitation}

services:
  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: backend
    env_file:
      - ./.env
    environment:
      - NODE_ENV=production
      - PORT=${BACKEND_PORT}
      - RATE_LIMIT=${BACKEND_RATE_LIMIT}
      - CORS_ORIGINS=${BACKEND_CORS_ORIGINS}
    ports:
      - "${BACKEND_PORT}:5000"
    healthcheck:
      test: ["CMD", "node", "-e", "fetch('http://localhost:5000/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"]
      interval: 15s
      timeout: 3s
      retries: 5
    restart: unless-stopped

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    container_name: frontend
    env_file:
      - ./.env
    environment:
      - NODE_ENV=production
      - NEXT_PUBLIC_API_URL=${NEXT_PUBLIC_API_URL}
      - SPLINE_SCENE_URL=${SPLINE_SCENE_URL}
    ports:
      - "${FRONTEND_PORT}:3000"
    depends_on:
      backend:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "node", "-e", "fetch('http://localhost:3000').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"]
      interval: 20s
      timeout: 3s
      retries: 5
    restart: unless-stopped
EOF

################################
# Backend files
################################
echo "Creating backend files..."

cat > backend/.dockerignore <<'EOF'
node_modules
npm-debug.log
Dockerfile*
.git
.gitignore
.env
EOF

cat > backend/.env.example <<'EOF'
PORT=5000
RATE_LIMIT=200
CORS_ORIGINS=http://localhost:3000
EOF

cat > backend/package.json <<'EOF'
{
  "name": "wedding-backend",
  "version": "1.0.0",
  "type": "module",
  "main": "src/index.js",
  "scripts": {
    "start": "node src/index.js"
  },
  "dependencies": {
    "cors": "^2.8.5",
    "dotenv": "^16.4.5",
    "express": "^4.19.2",
    "express-rate-limit": "^7.3.1",
    "helmet": "^7.1.0",
    "morgan": "^1.10.0",
    "pino": "^9.4.0",
    "pino-http": "^10.2.0"
  }
}
EOF

cat > backend/Dockerfile <<'EOF'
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
EOF

cat > backend/src/logger.js <<'EOF'
import pino from 'pino';
export const logger = pino({
  level: process.env.NODE_ENV === 'production' ? 'info' : 'debug',
  transport: process.env.NODE_ENV === 'production' ? undefined : { target: 'pino-pretty' }
});
EOF

cat > backend/src/app.js <<'EOF'
import express from 'express';
import helmet from 'helmet';
import cors from 'cors';
import rateLimit from 'express-rate-limit';
import morgan from 'morgan';
import { logger } from './logger.js';
import healthRouter from './routes/health.js';
import rsvpRouter from './routes/rsvp.js';

const app = express();

// security & parsing
app.use(helmet());
app.disable('x-powered-by');
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));

// CORS
const origins = (process.env.CORS_ORIGINS || '').split(',').map(s => s.trim()).filter(Boolean);
app.use(cors({
  origin: (origin, cb) => {
    if (!origin || origins.length === 0 || origins.includes(origin)) return cb(null, true);
    return cb(new Error('Not allowed by CORS'));
  },
  credentials: false
}));

// logging with pino via morgan wrapper
app.use(morgan('combined', {
  stream: { write: (msg) => logger.info(msg.trim()) }
}));

// rate limit
const limiter = rateLimit({
  windowMs: 60 * 1000,
  max: Number(process.env.RATE_LIMIT || 200)
});
app.use(limiter);

// routes
app.use('/health', healthRouter);
app.use('/api/rsvp', rsvpRouter);

// 404
app.use((req, res) => res.status(404).json({ error: 'Not Found' }));

// error handler
// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  logger.error({ err }, 'Unhandled error');
  res.status(500).json({ error: 'Internal Server Error' });
});

export default app;
EOF

cat > backend/src/index.js <<'EOF'
import dotenv from 'dotenv';
dotenv.config();

import app from './app.js';
import { logger } from './logger.js';

const PORT = Number(process.env.PORT || 5000);

app.listen(PORT, () => {
  logger.info(`✅ Backend running on port ${PORT}`);
});
EOF

cat > backend/src/routes/health.js <<'EOF'
import express from 'express';
const router = express.Router();

router.get('/', (req, res) => {
  res.json({ status: 'ok', uptime: process.uptime() });
});

export default router;
EOF

cat > backend/src/routes/rsvp.js <<'EOF'
import express from 'express';
const router = express.Router();

// Simple in-memory store (replace with DB for production)
const rsvps = [];

/**
 * POST /api/rsvp
 * body: { name, attendance, message, guests }
 */
router.post('/', (req, res) => {
  const { name, attendance, message = '', guests = 0 } = req.body || {};
  if (!name || typeof attendance === 'undefined') {
    return res.status(400).json({ error: 'name and attendance are required' });
  }

  const entry = {
    id: rsvps.length + 1,
    name,
    attendance,
    message,
    guests,
    at: new Date().toISOString()
  };
  rsvps.push(entry);
  // TODO: persist to DB or send email
  return res.status(201).json({ success: true, rsvp: entry });
});

router.get('/', (req, res) => {
  res.json({ count: rsvps.length, items: rsvps });
});

export default router;
EOF

################################
# Frontend files (Next.js + Tailwind + Spline)
################################
echo "Creating frontend files..."

cat > frontend/.dockerignore <<'EOF'
node_modules
.next
npm-debug.log
Dockerfile*
.git
.gitignore
.env
EOF

cat > frontend/package.json <<'EOF'
{
  "name": "wedding-frontend",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "dev": "next dev -p 3000",
    "build": "next build",
    "start": "next start -p 3000"
  },
  "dependencies": {
    "@splinetool/react-spline": "^2.0.0",
    "next": "14.2.3",
    "react": "18.3.1",
    "react-dom": "18.3.1"
  },
  "devDependencies": {
    "autoprefixer": "^10.4.14",
    "postcss": "^8.4.24",
    "tailwindcss": "^3.5.1"
  }
}
EOF

cat > frontend/next.config.js <<'EOF'
/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  experimental: {
    runtime: 'nodejs'
  }
}
module.exports = nextConfig;
EOF

cat > frontend/postcss.config.js <<'EOF'
module.exports = {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
};
EOF

cat > frontend/tailwind.config.js <<'EOF'
module.exports = {
  content: [
    "./src/pages/**/*.{js,jsx,ts,tsx}",
    "./src/components/**/*.{js,jsx,ts,tsx}"
  ],
  theme: {
    extend: {},
  },
  plugins: [],
};
EOF

cat > frontend/Dockerfile <<'EOF'
FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json ./
RUN npm install --production

FROM node:20-alpine AS builder
WORKDIR /app
COPY package.json ./
RUN npm install
COPY . .
RUN npm run build

FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/public ./public
COPY --from=builder /app/package.json ./package.json

# Create non-root user
RUN addgroup -S app && adduser -S app -G app
USER app

EXPOSE 3000
CMD ["npm", "start"]
EOF

# simple placeholder favicon (SVG) — better than empty ico
cat > frontend/public/favicon.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
  <rect width="64" height="64" rx="12" fill="#FDE68A"/>
  <text x="50%" y="54%" font-size="28" text-anchor="middle" fill="#7C2D12" font-family="Arial" font-weight="700">❤</text>
</svg>
EOF

cat > frontend/src/pages/index.jsx <<'EOF'
import React, { useState } from 'react';
import dynamic from 'next/dynamic';

const Spline = dynamic(() => import('@splinetool/react-spline'), { ssr: false });

export default function Home() {
  const apiUrl = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:5000';
  const splineUrl = process.env.SPLINE_SCENE_URL || 'https://prod.spline.design/REPLACE-ME/scene.splinecode';

  const [name, setName] = useState('');
  const [attendance, setAttendance] = useState('yes');
  const [message, setMessage] = useState('');
  const [status, setStatus] = useState(null);

  async function submitRSVP(e) {
    e.preventDefault();
    try {
      const res = await fetch(`${apiUrl}/api/rsvp`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name, attendance, message, guests: 0 })
      });
      const j = await res.json();
      if (!res.ok) throw new Error(j.error || 'Failed');
      setStatus('Terima kasih! RSVP terkirim.');
      setName(''); setMessage('');
    } catch (err) {
      console.error(err);
      setStatus('Gagal mengirim RSVP.');
    }
  }

  return (
    <div className="min-h-screen bg-gradient-to-b from-pink-50 to-white">
      <div style={{ height: '70vh' }} className="mx-auto max-w-6xl rounded-xl overflow-hidden shadow-lg">
        <Spline scene={splineUrl} />
      </div>

      <div className="max-w-2xl mx-auto mt-6 p-6 bg-white rounded-xl shadow-md">
        <h1 className="text-2xl font-semibold mb-2">Ivan & Nida Wedding</h1>
        <p className="text-sm text-gray-600 mb-4">Kami berbahagia mengundang Anda.</p>

        <form onSubmit={submitRSVP} className="space-y-3">
          <div>
            <label className="block text-sm">Nama</label>
            <input value={name} onChange={e => setName(e.target.value)} required className="w-full border px-3 py-2 rounded" />
          </div>

          <div>
            <label className="block text-sm">Hadir?</label>
            <select value={attendance} onChange={e => setAttendance(e.target.value)} className="w-full border px-3 py-2 rounded">
              <option value="yes">Hadir</option>
              <option value="no">Tidak bisa</option>
            </select>
          </div>

          <div>
            <label className="block text-sm">Pesan</label>
            <textarea value={message} onChange={e => setMessage(e.target.value)} className="w-full border px-3 py-2 rounded" />
          </div>

          <div>
            <button type="submit" className="px-4 py-2 bg-pink-300 rounded text-white">Kirim RSVP</button>
          </div>

          {status && <div className="text-sm text-gray-700 mt-2">{status}</div>}
        </form>
      </div>

      <style jsx global>{`
        body { margin: 0; font-family: Inter, ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial; }
      `}</style>
    </div>
  );
}
EOF

cat > frontend/src/styles/globals.css <<'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;

/* custom globals */
html, body, #__next {
  height: 100%;
}
body {
  background: linear-gradient(180deg, #fff0f6, #ffffff);
}
EOF

################################
# Done
################################
echo "All files created."

echo ""
echo "Next steps:"
echo "  1) Make sure you are in the project root (where kaboom.sh is)."
echo "  2) If you want to keep this script, it is already here. To run building:"
echo "       chmod +x kaboom.sh"
echo "       ./kaboom.sh    # (if you haven't run it yet)"
echo "  3) Build and run with docker-compose:"
echo "       docker compose up --build -d"
echo ""
echo "After compose is up:"
echo "  - Frontend: http://localhost:3000"
echo "  - Backend:  http://localhost:5000 (health: /health, rsvp: /api/rsvp)"
echo ""
echo "Notes:"
echo "  - This template uses an in-memory RSVP store. Replace with DB for production."
echo "  - Replace SPLINE_SCENE_URL in .env with your Spline scene URL."
echo "  - If you want TypeScript, Postgres, or email notifications integrated, tell me and I'll extend the template."
echo ""
echo "kaboom.sh finished ✅"
