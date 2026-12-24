# LearNerd: Learn and Speak English Confidently

## What it is

LearNerd is a gamified mobile app for learning English. It adapts to each learner. Learners study with **Sora**, a friendly mint-droplet mascot, through short daily lessons, streaks, XP and quests. A real learning engine underneath decides what each person practises next.

## Who it's for

Learners pick one goal at a time and can switch later:

- **Everyday**: daily conversation and confidence
- **Academic**: study, essays and lectures
- **Professional**: work emails, meetings and interviews
- **IELTS**: exam preparation by band

## How it works

1. **Onboarding**: the learner enters a name, picks a mode, then takes a short level check (grammar, listening, speaking, writing). Sora hosts it like a journey, and the learner gets a CEFR level, or an IELTS band estimate.
2. **Personal path**: a day-by-day plan built from the learner's level, goal and available time.
3. **Daily practice**: short lessons across six skills, with weekly recalibration as the learner improves.
4. **Motivation**: XP, streaks, leagues, quests and badges reward showing up. XP never stands in for proficiency.

## App structure

Five tabs: Home · Path · Resources · Progress · Profile. Light and dark themes follow the phone's setting by default.

## Tech stack

- **Mobile:** Flutter (Riverpod, go_router), on Android and iOS
- **Backend (planned):** Node.js + TypeScript (NestJS/Fastify), PostgreSQL, Redis, S3-compatible storage
- **AI (planned):** writing and speaking evaluation, content generation with human review

## Current status

- ✅ Product and technical architecture written
- ✅ UI/UX designed, with Sora's moods and animations
- ✅ Flutter UI built for all main screens, in light and dark themes, with a custom duotone icon set
- ✅ The level check is gamified with Sora: host stage cards, a journey bar, an honest "Not sure" option, and a level reveal
- 🔜 Finish the remaining UI polish
- 🔜 Backend API, authentication (Google/Apple sign-in and phone), and the adaptive assessment engine
- 🔜 Content bank for each mode, plus AI scoring for writing and speaking

## Out of scope for v1

- LearNerd does not replace an official IELTS test or certificate.
- AI-generated content never goes live without review.