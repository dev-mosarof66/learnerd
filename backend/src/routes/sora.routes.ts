import { Router } from 'express';
import * as sora from '../controllers/sora.controller';
import { soraVoiceLimiter } from '../middlewares/rate-limit';

export const soraRoutes = Router();

/** Public: guests hear it at the end of the level check, before signing in. */
soraRoutes.post('/greeting', soraVoiceLimiter, sora.greeting);
