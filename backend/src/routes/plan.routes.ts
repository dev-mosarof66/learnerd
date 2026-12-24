import { Router } from 'express';
import * as plans from '../controllers/plan.controller';
import { authenticate } from '../middlewares/authenticate';

export const planRoutes = Router();

// The first plan is built before sign-in.
planRoutes.use(authenticate({ allowGuest: true }));

planRoutes.post('/initial', plans.createInitial);
planRoutes.get('/current', plans.current);
planRoutes.get('/history', plans.history);
planRoutes.get('/:planId', plans.show);
planRoutes.get('/:planId/activities', plans.activities);
planRoutes.post('/:planId/recalculate', plans.recalculate);
planRoutes.post('/:planId/confirm', plans.confirm);
