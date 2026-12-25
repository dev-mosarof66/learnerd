import { Router } from 'express';
import { isProd } from '../config/env';
import * as inbox from '../controllers/inbox.controller';
import { authenticate } from '../middlewares/authenticate';

/** The notification inbox and the phones push goes to. Signed-in learners only. */
export const inboxRoutes = Router();

inboxRoutes.use(authenticate());

inboxRoutes.get('/', inbox.list);
inboxRoutes.post('/:id/read', inbox.read);
inboxRoutes.delete('/:id', inbox.remove);
inboxRoutes.post('/devices', inbox.registerDevice);
inboxRoutes.post('/devices/remove', inbox.removeDevice);
// TODO(remove): the app's test button.
if (!isProd) inboxRoutes.post('/test', inbox.sendTest);
