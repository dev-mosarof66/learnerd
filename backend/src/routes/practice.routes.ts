import { Router } from 'express';
import * as practice from '../controllers/practice.controller';
import { authenticate } from '../middlewares/authenticate';
import { polishLimiter } from '../middlewares/rate-limit';

export const practiceRoutes = Router();

practiceRoutes.use(authenticate({ allowGuest: true }));

// After authenticate, so the limit counts per learner, not per IP.
practiceRoutes.post('/polish', polishLimiter, practice.polish);
practiceRoutes.get('/situations', practice.situations);
practiceRoutes.get('/situations/:id', practice.situation);
