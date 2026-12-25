import express from 'express';
import { pinoHttp } from 'pino-http';
import { env } from './config/env';
import { logger } from './config/logger';
import { AUDIO_DIR } from './config/paths';
import { audioFromStorage } from './controllers/audio.controller';
import { health } from './controllers/health.controller';
import { compression } from './middlewares/compression';
import { errorHandler } from './middlewares/error-handler';
import { loadShedding } from './middlewares/load-shedding';
import { notFound } from './middlewares/not-found';
import { apiLimiter, healthLimiter } from './middlewares/rate-limit';
import { requestId } from './middlewares/request-id';
import { requestTimeout } from './middlewares/request-timeout';
import { corsPolicy, securityHeaders } from './middlewares/security';
import { apiRoutes } from './routes';

/**
 * The Express app. Order matters: cheap rejections (overload, limits, size)
 * run before anything that parses, queries or allocates much.
 */
export function createApp() {
  const app = express();
  app.disable('x-powered-by');
  app.disable('etag');
  // Only trust X-Forwarded-For from the configured number of proxies.
  app.set('trust proxy', env.TRUST_PROXY);

  app.use(requestId);
  app.use(loadShedding(env.MAX_EVENT_LOOP_LAG_MS));
  app.use(
    pinoHttp({
      logger,
      genReqId: (req) => (req as express.Request).id,
      autoLogging: { ignore: (req) => req.url === '/health' },
    }),
  );
  app.use(securityHeaders());
  app.use(corsPolicy());
  app.use(requestTimeout(env.REQUEST_TIMEOUT_MS));
  app.use(compression());

  app.get('/health', healthLimiter, health);

  // Recorded clips (listening items): from disk, else from the bucket. Files never change under a name, so they cache for a week.
  app.use(
    '/audio',
    apiLimiter,
    express.static(AUDIO_DIR, { index: false, maxAge: '7d', immutable: true, fallthrough: true }),
    audioFromStorage,
  );

  // The per-client limit runs before the body is read, so a flood costs little.
  app.use('/api/v1', apiLimiter, express.json({ limit: env.MAX_BODY_SIZE, strict: true }), apiRoutes);

  app.use(notFound);
  app.use(errorHandler);
  return app;
}
