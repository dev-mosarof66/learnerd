import type { MigrationInterface, QueryRunner } from 'typeorm';

/** First schema: identity, profile, level check and plans. */
export class Init1766448000000 implements MigrationInterface {
  name = 'Init1766448000000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`CREATE EXTENSION IF NOT EXISTS pgcrypto`);

    // Identity
    await q.query(`
      CREATE TABLE users (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        status text NOT NULL DEFAULT 'guest' CHECK (status IN ('guest', 'active', 'disabled')),
        last_seen_at timestamptz,
        created_at timestamptz NOT NULL DEFAULT now(),
        updated_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`
      CREATE TABLE linked_accounts (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        provider text NOT NULL CHECK (provider IN ('google', 'apple', 'phone')),
        subject text NOT NULL,
        email text,
        created_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE UNIQUE INDEX linked_accounts_provider_subject ON linked_accounts (provider, subject)`);
    await q.query(`CREATE INDEX linked_accounts_user ON linked_accounts (user_id)`);

    await q.query(`
      CREATE TABLE user_sessions (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        refresh_hash text NOT NULL,
        family_id uuid NOT NULL,
        expires_at timestamptz NOT NULL,
        revoked_at timestamptz,
        replaced_by uuid,
        user_agent text,
        created_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE UNIQUE INDEX user_sessions_refresh_hash ON user_sessions (refresh_hash)`);
    await q.query(`CREATE INDEX user_sessions_user ON user_sessions (user_id)`);
    await q.query(`CREATE INDEX user_sessions_family ON user_sessions (family_id)`);

    await q.query(`
      CREATE TABLE phone_verifications (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        phone text NOT NULL,
        code_hash text NOT NULL,
        expires_at timestamptz NOT NULL,
        attempts int NOT NULL DEFAULT 0,
        consumed_at timestamptz,
        created_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE INDEX phone_verifications_phone ON phone_verifications (phone)`);

    // Learner profile
    await q.query(`
      CREATE TABLE learner_profiles (
        user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        display_name text,
        timezone text NOT NULL DEFAULT 'UTC',
        explanation_language text NOT NULL DEFAULT 'bn',
        created_at timestamptz NOT NULL DEFAULT now(),
        updated_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`
      CREATE TABLE learner_modes (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        mode text NOT NULL CHECK (mode IN ('everyday', 'academic', 'professional', 'ielts')),
        is_active boolean NOT NULL DEFAULT false,
        level_score int CHECK (level_score BETWEEN 0 AND 100),
        level_label text,
        assessed_at timestamptz,
        created_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE UNIQUE INDEX learner_modes_user_mode ON learner_modes (user_id, mode)`);
    // One active mode per learner.
    await q.query(`CREATE UNIQUE INDEX learner_modes_one_active ON learner_modes (user_id) WHERE is_active`);

    await q.query(`
      CREATE TABLE learning_preferences (
        user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        interests text[] NOT NULL DEFAULT '{}',
        learning_styles text[] NOT NULL DEFAULT '{}',
        days_per_week int NOT NULL DEFAULT 5 CHECK (days_per_week BETWEEN 1 AND 7),
        minutes_per_day int NOT NULL DEFAULT 15 CHECK (minutes_per_day BETWEEN 5 AND 120),
        reminder_time text CHECK (reminder_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
        reminders_enabled boolean NOT NULL DEFAULT true,
        referral_source text,
        updated_at timestamptz NOT NULL DEFAULT now()
      )`);

    // Level check
    await q.query(`
      CREATE TABLE assessment_items (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        section text NOT NULL CHECK (section IN ('grammar', 'listening', 'speaking', 'writing')),
        level int NOT NULL CHECK (level BETWEEN 0 AND 4),
        modes text[] NOT NULL DEFAULT '{}',
        content jsonb NOT NULL,
        answer_key jsonb,
        exposure_count int NOT NULL DEFAULT 0,
        active boolean NOT NULL DEFAULT true,
        created_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE INDEX assessment_items_section_level ON assessment_items (section, level)`);

    await q.query(`
      CREATE TABLE assessment_sessions (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        mode text NOT NULL,
        status text NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'paused', 'completed', 'skipped')),
        section text,
        section_index int NOT NULL DEFAULT 0,
        thetas jsonb NOT NULL DEFAULT '{}',
        current_item_id uuid REFERENCES assessment_items(id),
        speaking_skipped boolean NOT NULL DEFAULT false,
        started_at timestamptz NOT NULL DEFAULT now(),
        completed_at timestamptz
      )`);
    await q.query(`CREATE INDEX assessment_sessions_user ON assessment_sessions (user_id)`);

    await q.query(`
      CREATE TABLE assessment_responses (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        session_id uuid NOT NULL REFERENCES assessment_sessions(id) ON DELETE CASCADE,
        item_id uuid REFERENCES assessment_items(id),
        section text NOT NULL,
        position int NOT NULL,
        answer jsonb NOT NULL,
        correct boolean,
        score int,
        theta_before double precision,
        theta_after double precision,
        created_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE INDEX assessment_responses_session ON assessment_responses (session_id)`);
    await q.query(`CREATE INDEX assessment_responses_item ON assessment_responses (item_id)`);
    // A position is answered once, so a retried request can't double-count.
    await q.query(`CREATE UNIQUE INDEX assessment_responses_once ON assessment_responses (session_id, section, position)`);

    await q.query(`
      CREATE TABLE assessment_results (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        session_id uuid NOT NULL REFERENCES assessment_sessions(id) ON DELETE CASCADE,
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        mode text NOT NULL,
        grammar int,
        listening int,
        speaking int,
        writing int,
        overall int NOT NULL,
        level_label text NOT NULL,
        range_low text NOT NULL,
        range_high text NOT NULL,
        created_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE UNIQUE INDEX assessment_results_session ON assessment_results (session_id)`);
    await q.query(`CREATE INDEX assessment_results_user ON assessment_results (user_id)`);

    // Plans
    await q.query(`
      CREATE TABLE learning_plans (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        mode text NOT NULL,
        version int NOT NULL,
        status text NOT NULL DEFAULT 'building' CHECK (status IN ('building', 'ready', 'active', 'superseded', 'failed')),
        title text,
        inputs jsonb NOT NULL,
        forecast jsonb,
        confirmed_at timestamptz,
        created_at timestamptz NOT NULL DEFAULT now(),
        updated_at timestamptz NOT NULL DEFAULT now()
      )`);
    await q.query(`CREATE UNIQUE INDEX learning_plans_version ON learning_plans (user_id, mode, version)`);

    await q.query(`
      CREATE TABLE plan_activities (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        plan_id uuid NOT NULL REFERENCES learning_plans(id) ON DELETE CASCADE,
        day_index int NOT NULL,
        kind text NOT NULL CHECK (kind IN ('lesson', 'check_in', 'weekly_test')),
        title text NOT NULL,
        skill text,
        minutes int NOT NULL
      )`);
    await q.query(`CREATE INDEX plan_activities_plan ON plan_activities (plan_id)`);
  }

  async down(q: QueryRunner): Promise<void> {
    for (const t of [
      'plan_activities',
      'learning_plans',
      'assessment_results',
      'assessment_responses',
      'assessment_sessions',
      'assessment_items',
      'learning_preferences',
      'learner_modes',
      'learner_profiles',
      'phone_verifications',
      'user_sessions',
      'linked_accounts',
      'users',
    ]) {
      await q.query(`DROP TABLE IF EXISTS ${t}`);
    }
  }
}
