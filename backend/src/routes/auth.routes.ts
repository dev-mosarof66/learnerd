import { Router } from 'express';
import * as auth from '../controllers/auth.controller';
import { authenticate } from '../middlewares/authenticate';
import { authLimiter, otpLimiter } from '../middlewares/rate-limit';

export const authRoutes = Router();

authRoutes.use(authLimiter);

authRoutes.post('/guest', auth.guest);
authRoutes.post('/sso/google', auth.google);
authRoutes.post('/sso/apple', auth.apple);
authRoutes.post('/phone/start', otpLimiter, auth.phoneStart);
authRoutes.post('/phone/verify', auth.phoneVerify);
authRoutes.post('/refresh', auth.refresh);
authRoutes.post('/logout', auth.logout);
authRoutes.get('/me', authenticate({ allowGuest: true }), auth.me);
