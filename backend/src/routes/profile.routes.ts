import { Router } from 'express';
import * as profile from '../controllers/profile.controller';
import { authenticate } from '../middlewares/authenticate';

export const profileRoutes = Router();

// Onboarding fills these in before sign-in, so guests may use them.
profileRoutes.use(authenticate({ allowGuest: true }));

profileRoutes.get('/', profile.show);
profileRoutes.patch('/', profile.update);
profileRoutes.get('/preferences', profile.showPreferences);
profileRoutes.patch('/preferences', profile.updatePreferences);
profileRoutes.get('/modes', profile.listModes);
profileRoutes.get('/mode', profile.showMode);
profileRoutes.put('/mode', profile.switchMode);
