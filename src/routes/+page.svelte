<script lang="ts">
	import { enhance } from '$app/forms';

	let { data, form } = $props();
	const STATUTS = ['à faire', 'en cours', 'terminé'];
</script>

<svelte:head><title>Notre outil · Hackathon Zei</title></svelte:head>

<section class="hero">
	<span class="eyebrow">Hackathon Zei</span>
	<h1>Notre outil, <em>en construction</em></h1>
	<p>
		Cette page est un point de départ. Décrivez à Claude ce que vous voulez, avec vos mots :
		il transforme l'outil et la page se met à jour toute seule.
	</p>
</section>

<section class="card stack">
	<h2>Exemple : une liste à suivre</h2>
	<p class="muted">Les éléments sont enregistrés dans la base de données de l'outil.</p>

	<form method="POST" action="?/ajouter" class="row" use:enhance>
		<input class="input" name="titre" placeholder="Nouvel élément" required />
		<button class="btn btn-primary">Ajouter</button>
	</form>
	{#if form?.erreur}<p class="erreur">{form.erreur}</p>{/if}

	<table class="table">
		<thead>
			<tr><th>Élément</th><th>Statut</th><th></th></tr>
		</thead>
		<tbody>
			{#each data.elements as el (el.id)}
				<tr>
					<td>{el.titre}</td>
					<td>
						<form method="POST" action="?/statut" use:enhance>
							<input type="hidden" name="id" value={el.id} />
							<select class="input" name="statut" onchange={(e) => e.currentTarget.form?.requestSubmit()}>
								{#each STATUTS as s (s)}<option value={s} selected={el.statut === s}>{s}</option>{/each}
							</select>
						</form>
					</td>
					<td class="droite">
						<form method="POST" action="?/supprimer" use:enhance>
							<input type="hidden" name="id" value={el.id} />
							<button class="btn btn-ghost" title="Supprimer">Supprimer</button>
						</form>
					</td>
				</tr>
			{:else}
				<tr><td colspan="3" class="muted">Aucun élément pour l'instant.</td></tr>
			{/each}
		</tbody>
	</table>
</section>
