import { testEnv } from '../helpers';

// Imported first by the test file, so the settings exist before the app loads.
testEnv({ RATE_LIMIT_API_PER_MINUTE: '40', RATE_LIMIT_AUTH_PER_15_MINUTES: '5', RATE_LIMIT_HEALTH_PER_MINUTE: '3' });
