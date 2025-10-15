import dotenv from 'dotenv';
dotenv.config();

import app from './app.js';
import { logger } from './logger.js';

const PORT = Number(process.env.PORT || 5000);

app.listen(PORT, () => {
  logger.info(`✅ Backend running on port ${PORT}`);
});
