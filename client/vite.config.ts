/// <reference types="node" />
import { execSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import react from '@vitejs/plugin-react';
import { defineConfig, type Plugin } from 'vitest/config';

// Publica /version.json com a versão do package.json raiz e o commit; o deploy-alpha confere os dois.
function versionJson(): Plugin {
  return {
    name: 'version-json',
    apply: 'build',
    generateBundle() {
      const { version } = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8')) as { version?: string };
      let commit: string | undefined;
      try { commit = execSync('git rev-parse HEAD', { stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim(); } catch { /* sem git: conferir-versao checa só a versão */ }
      this.emitFile({ type: 'asset', fileName: 'version.json', source: JSON.stringify({ version, commit }) });
    },
  };
}

export default defineConfig({
  plugins: [react(), versionJson()],
  server: { proxy: { '/api': 'http://localhost:10061' } },
  test: { environment: 'node' },
});
