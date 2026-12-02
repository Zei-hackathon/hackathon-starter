/**
 * Base de données SQLite de l'outil.
 *
 * - Le fichier est `data/app.db`. Il reste sur cet ordinateur et n'est jamais envoyé sur GitHub.
 * - Pour changer la structure (nouvelle table, nouvelle colonne), on AJOUTE un fichier dans
 *   `src/lib/server/migrations/`, numéroté à la suite (002_..., 003_...). Il s'applique tout seul
 *   au prochain chargement de page. On ne modifie jamais une migration déjà appliquée.
 */
import { DatabaseSync } from 'node:sqlite';
import { mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';

const DB_PATH = resolve(process.env.DATABASE_PATH || 'data/app.db');

// Toutes les migrations, triées par nom (001_, 002_, …)
const migrations = Object.entries(
	import.meta.glob('./migrations/*.sql', { query: '?raw', import: 'default', eager: true }) as Record<string, string>
)
	.map(([path, sql]) => ({ name: path.split('/').pop()!, sql }))
	.sort((a, b) => a.name.localeCompare(b.name));

function open() {
	mkdirSync(dirname(DB_PATH), { recursive: true });
	const db = new DatabaseSync(DB_PATH);
	db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000;');
	db.exec(`CREATE TABLE IF NOT EXISTS _migrations (
		name TEXT PRIMARY KEY,
		applied_at TEXT NOT NULL DEFAULT (datetime('now'))
	)`);
	return db;
}

function migrate(db: DatabaseSync) {
	const done = new Set((db.prepare('SELECT name FROM _migrations').all() as { name: string }[]).map((r) => r.name));
	for (const m of migrations) {
		if (done.has(m.name)) continue;
		db.exec('BEGIN');
		try {
			db.exec(m.sql);
			db.prepare('INSERT INTO _migrations (name) VALUES (?)').run(m.name);
			db.exec('COMMIT');
			console.log(`[base] migration appliquée : ${m.name}`);
		} catch (e) {
			db.exec('ROLLBACK');
			throw new Error(`La migration ${m.name} a échoué : ${(e as Error).message}`);
		}
	}
}

// Une seule connexion, conservée lors des rechargements à chaud du serveur de développement
const g = globalThis as unknown as { __db?: DatabaseSync };
export const db = g.__db ?? (g.__db = open());
migrate(db);

/** Lit plusieurs lignes, typées. */
export function all<T>(sql: string, ...params: (string | number | null)[]): T[] {
	return db.prepare(sql).all(...params) as T[];
}

/** Lit une ligne (ou undefined), typée. */
export function get<T>(sql: string, ...params: (string | number | null)[]): T | undefined {
	return db.prepare(sql).get(...params) as T | undefined;
}

/** Écrit (INSERT, UPDATE, DELETE). Retourne le nombre de lignes touchées et le dernier id créé. */
export function run(sql: string, ...params: (string | number | null)[]) {
	const r = db.prepare(sql).run(...params);
	return { changes: Number(r.changes), lastId: Number(r.lastInsertRowid) };
}
