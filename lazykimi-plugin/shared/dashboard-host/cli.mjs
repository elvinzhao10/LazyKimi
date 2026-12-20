#!/usr/bin/env node
import { realpathSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { capabilities } from './capabilities.mjs';
import { main as service } from './service.mjs';
import { ServiceError } from './service-files.mjs';

const browserRoutes = {
  desktop: {
    surface: 'desktop-browser',
    open: 'In Kimi Code Desktop, when the user asks to open the page and the main Agent has available, permitted built-in browser control, use it to open the returned URL. Otherwise, choose New tab → Browser in the right panel or File → New Browser Tab, then enter the returned URL. Leave access-key entry to the user and keep browser permission settings unchanged.',
  },
  cli: {
    surface: 'system-browser',
    open: 'Open the returned URL in a browser on the machine running the dashboard.',
  },
};

export async function main(argv) {
  const [action, ...args] = argv;
  if (!['start', 'status', 'open', 'stop'].includes(action)) throw new ServiceError('INVALID_ARGV');
  const result = await service([action === 'open' ? 'start' : action, ...args]);
  return { ...result, entry: 'browser', capabilities, ...(action === 'open' ? { browser_routes: browserRoutes } : {}) };
}

if (import.meta.main ?? (process.argv[1] && (
  pathToFileURL(process.argv[1]).href === import.meta.url
  || pathToFileURL(realpathSync(process.argv[1])).href === import.meta.url
))) {
  main(process.argv.slice(2)).then(value => process.stdout.write(`${JSON.stringify(value)}\n`))
    .catch(error => {
      process.stderr.write(`${JSON.stringify({ status: 'rejected', code: error instanceof ServiceError ? error.code : 'SERVICE_FAILURE' })}\n`);
      process.exitCode = 65;
    });
}
