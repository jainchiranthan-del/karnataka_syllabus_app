import { createApp } from './app.js';
import { loadConfig } from './config/env.js';

const config = loadConfig();
const app = createApp({ config });

app.listen(config.port, '0.0.0.0', () => {
  console.log(`KAEdu backend listening on port ${config.port}`);
});
