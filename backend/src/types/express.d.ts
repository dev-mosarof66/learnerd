import type { AccessClaims } from '../utils/tokens';

declare global {
  namespace Express {
    interface Request {
      /** Set by the request-id middleware. */
      id: string;
      /** Set by `authenticate` when a valid access token is sent. */
      auth?: AccessClaims;
    }
  }
}

export {};
