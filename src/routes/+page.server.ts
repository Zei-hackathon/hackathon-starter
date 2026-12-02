import { fail } from '@sveltejs/kit';
import { all, run } from '$lib/server/db';

export type Element = { id: number; titre: string; statut: string; cree_le: string };

const STATUTS = ['à faire', 'en cours', 'terminé'];

export const load = () => {
	return {
		elements: all<Element>('SELECT * FROM elements ORDER BY id DESC')
	};
};

export const actions = {
	ajouter: async ({ request }) => {
		const titre = String((await request.formData()).get('titre') ?? '').trim();
		if (!titre) return fail(400, { erreur: 'Donnez un titre.' });
		run('INSERT INTO elements (titre) VALUES (?)', titre);
		return { ok: true };
	},

	statut: async ({ request }) => {
		const form = await request.formData();
		const statut = String(form.get('statut'));
		if (!STATUTS.includes(statut)) return fail(400, { erreur: 'Statut inconnu.' });
		run('UPDATE elements SET statut = ? WHERE id = ?', statut, Number(form.get('id')));
		return { ok: true };
	},

	supprimer: async ({ request }) => {
		run('DELETE FROM elements WHERE id = ?', Number((await request.formData()).get('id')));
		return { ok: true };
	}
};
