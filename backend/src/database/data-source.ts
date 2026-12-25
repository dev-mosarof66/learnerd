import 'reflect-metadata';
import { DataSource } from 'typeorm';
import { env } from '../config/env';
import { models } from '../models';
import { Init1766448000000 } from './migrations/1766448000000-Init';
import { PublicAssessment1766534400000 } from './migrations/1766534400000-PublicAssessment';
import { AiPlans1766620800000 } from './migrations/1766620800000-AiPlans';
import { ProfessionalOnly1766707200000 } from './migrations/1766707200000-ProfessionalOnly';
import { Notifications1766793600000 } from './migrations/1766793600000-Notifications';
import { Resources1766880000000 } from './migrations/1766880000000-Resources';
import { DailyPicks1766966400000 } from './migrations/1766966400000-DailyPicks';
import { NotificationDelete1766966400000 } from './migrations/1766966400000-NotificationDelete';

/** The one Postgres connection pool. Schema changes go through migrations only. */
export const db = new DataSource({
  type: 'postgres',
  url: env.DATABASE_URL,
  entities: models,
  migrations: [
    Init1766448000000,
    PublicAssessment1766534400000,
    AiPlans1766620800000,
    ProfessionalOnly1766707200000,
    Notifications1766793600000,
    Resources1766880000000,
    DailyPicks1766966400000,
    NotificationDelete1766966400000,
  ],
  synchronize: false,
  logging: env.LOG_LEVEL === 'debug' || env.LOG_LEVEL === 'trace' ? ['query', 'error'] : ['error'],
  extra: { max: 10 },
});
