// The sample PDFs have one home (docs/samples); the site serves a copy.
import { cpSync, mkdirSync } from 'node:fs';
const to = new URL('../public/samples/', import.meta.url);
mkdirSync(to, { recursive: true });
cpSync(new URL('../../docs/samples/', import.meta.url), to, { recursive: true, filter: (f) => !f.endsWith('.csv') });
