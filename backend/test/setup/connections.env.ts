import { testEnv } from '../helpers';

// Imported first by the test file, so the settings exist before the app loads.
testEnv({ HEADERS_TIMEOUT_MS: '1000', REQUEST_TIMEOUT_MS: '300', KEEP_ALIVE_TIMEOUT_MS: '1000' });
