import { Router } from 'express';
import * as assessment from '../controllers/assessment.controller';
import { authenticate, optionalAuth } from '../middlewares/authenticate';
import { assessmentStartLimiter } from '../middlewares/rate-limit';

export const assessmentRoutes = Router();

const signedIn = authenticate({ allowGuest: true });

// Public: the level check runs before login. A check is reached with the
// X-Assessment-Token from its start (or by its signed-in owner).
assessmentRoutes.post('/', assessmentStartLimiter, optionalAuth(), assessment.start);
assessmentRoutes.get('/history', signedIn, assessment.history);
assessmentRoutes.get('/:sessionId', optionalAuth(), assessment.show);
assessmentRoutes.post('/:sessionId/next-item', optionalAuth(), assessment.nextItem);
assessmentRoutes.post('/:sessionId/responses', optionalAuth(), assessment.answer);
assessmentRoutes.post('/:sessionId/pause', optionalAuth(), assessment.pause);
assessmentRoutes.post('/:sessionId/resume', optionalAuth(), assessment.resume);
assessmentRoutes.post('/:sessionId/complete', optionalAuth(), assessment.complete);
assessmentRoutes.get('/:sessionId/results', optionalAuth(), assessment.results);
assessmentRoutes.post('/:sessionId/claim', signedIn, assessment.claim);
