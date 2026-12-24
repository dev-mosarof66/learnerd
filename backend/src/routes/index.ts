import { Router } from 'express';
import { assessmentRoutes } from './assessment.routes';
import { authRoutes } from './auth.routes';
import { notificationRoutes } from './notification.routes';
import { planRoutes } from './plan.routes';
import { profileRoutes } from './profile.routes';
import { soraRoutes } from './sora.routes';

/** Everything under /api/v1. */
export const apiRoutes = Router();

apiRoutes.use('/auth', authRoutes);
apiRoutes.use('/profile', profileRoutes);
apiRoutes.use('/assessments', assessmentRoutes);
apiRoutes.use('/learning-plans', planRoutes);
apiRoutes.use('/notification-preferences', notificationRoutes);
apiRoutes.use('/sora', soraRoutes);
