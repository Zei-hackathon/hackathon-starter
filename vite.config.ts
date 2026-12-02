import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
	plugins: [sveltekit()],
	server: {
		port: 5173,
		// La base SQLite change à chaque écriture : on ne recharge pas la page pour autant
		watch: { ignored: ['**/data/**'] }
	}
});
