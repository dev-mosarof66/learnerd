import { Router } from 'express';
import * as resources from '../controllers/resource.controller';
import { authenticate } from '../middlewares/authenticate';

export const resourceRoutes = Router();

resourceRoutes.use(authenticate({ allowGuest: true }));

resourceRoutes.get('/', resources.overview);
resourceRoutes.get('/words', resources.words);
resourceRoutes.get('/phrases', resources.phrases);
resourceRoutes.put('/saved/:id', resources.save);
resourceRoutes.delete('/saved/:id', resources.unsave);
resourceRoutes.get('/mistakes', resources.mistakes);
