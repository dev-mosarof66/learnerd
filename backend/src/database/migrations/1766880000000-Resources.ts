import type { MigrationInterface, QueryRunner } from 'typeorm';

/** Resources tab: work words and phrases, what learners saved, and their past mistakes. */
export class Resources1766880000000 implements MigrationInterface {
  name = 'Resources1766880000000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`
      CREATE TABLE resource_words (
        id text PRIMARY KEY,
        word text NOT NULL,
        ipa text NOT NULL,
        part_of_speech text NOT NULL,
        meaning text NOT NULL,
        bangla text NOT NULL,
        example text NOT NULL,
        topic text NOT NULL,
        sort integer NOT NULL
      )`);
    await q.query(`
      CREATE TABLE resource_phrases (
        id text PRIMARY KEY,
        phrase text NOT NULL,
        meaning text NOT NULL,
        bangla text NOT NULL,
        example text NOT NULL,
        usage text NOT NULL CHECK (usage IN ('casual', 'work', 'both')),
        kind text NOT NULL CHECK (kind IN ('daily', 'idioms', 'verbs')),
        topic text NOT NULL,
        sort integer NOT NULL
      )`);
    // No foreign key to the content: an id renamed in the seed just stops showing.
    await q.query(`
      CREATE TABLE saved_resources (
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        resource_id text NOT NULL,
        created_at timestamptz NOT NULL DEFAULT now(),
        PRIMARY KEY (user_id, resource_id)
      )`);
    await q.query(`
      CREATE TABLE learner_mistakes (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        source text NOT NULL,
        before text NOT NULL,
        after text NOT NULL,
        why text NOT NULL,
        created_at timestamptz NOT NULL DEFAULT now(),
        UNIQUE (user_id, before, after)
      )`);
    await q.query(`CREATE INDEX learner_mistakes_user_created ON learner_mistakes (user_id, created_at DESC)`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`DROP TABLE learner_mistakes`);
    await q.query(`DROP TABLE saved_resources`);
    await q.query(`DROP TABLE resource_phrases`);
    await q.query(`DROP TABLE resource_words`);
  }
}
