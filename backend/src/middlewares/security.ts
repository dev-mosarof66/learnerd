import cors from 'cors';
import helmet from 'helmet';
import { env } from '../config/env';

/** Security headers. A JSON API serves no HTML, so the strictest CSP fits. */
export const securityHeaders = () =>
  helmet({
    contentSecurityPolicy: { directives: { defaultSrc: ["'none'"], frameAncestors: ["'none'"] } },
    crossOriginResourcePolicy: { policy: 'same-site' },
  });

/** The mobile app sends no Origin; CORS only opens up for listed web origins. */
export const corsPolicy = () =>
  cors({
    origin: env.CORS_ORIGINS.length ? env.CORS_ORIGINS : false,
    methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE'],
    allowedHeaders: ['Authorization', 'Content-Type', 'X-Request-Id', 'X-Assessment-Token'],
    maxAge: 600,
  });
