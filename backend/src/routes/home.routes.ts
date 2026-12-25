import { Router } from 'express';
import * as home from '../controllers/home.controller';
import { authenticate } from '../middlewares/authenticate';

export const homeRoutes = Router();

homeRoutes.use(authenticate({ allowGuest: true }));

homeRoutes.get('/recommendations', home.recommendations);
