import 'reflect-metadata';
import { DataSource } from 'typeorm';
import { env } from '../config/env';
import { models } from '../models';
import { Init1766448000000 } from './migrations/1766448000000-Init';
import { PublicAssessment1766534400000 } from './migrations/1766534400000-PublicAssessment';

/** The one Postgres connection pool. Schema changes go through migrations only. */
export const db = new DataSource({
  type: 'postgres',
  url: env.DATABASE_URL,
  entities: models,
  migrations: [Init1766448000000, PublicAssessment1766534400000],
  synchronize: false,
  logging: env.LOG_LEVEL === 'debug' || env.LOG_LEVEL === 'trace' ? ['query', 'error'] : ['error'],
  extra: { max: 10 },
});
