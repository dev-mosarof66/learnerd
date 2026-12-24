import compressionMiddleware from 'compression';
import type { Request, Response } from 'express';

/**
 * Gzip/Brotli for responses over 1 KB. Auth responses carry tokens next to
 * caller-supplied input, so they are never compressed (BREACH).
 */
export const compression = () =>
  compressionMiddleware({
    threshold: 1024,
    filter: (req: Request, res: Response) => {
      if (req.originalUrl.startsWith('/api/v1/auth')) return false;
      if (req.headers['x-no-compression']) return false;
      return compressionMiddleware.filter(req, res);
    },
  });
