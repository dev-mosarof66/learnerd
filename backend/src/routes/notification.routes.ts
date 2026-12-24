import { Router } from 'express';
import * as notifications from '../controllers/notification.controller';
import { authenticate } from '../middlewares/authenticate';

export const notificationRoutes = Router();

notificationRoutes.use(authenticate({ allowGuest: true }));

notificationRoutes.get('/', notifications.show);
notificationRoutes.patch('/', notifications.update);
