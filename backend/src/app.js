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
