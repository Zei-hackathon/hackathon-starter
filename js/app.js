// Point de départ : charge un CSV et l'affiche dans un tableau.

const zoneTableau = document.getElementById('tableau');
const statut = document.getElementById('statut');

// Découpe un CSV simple (séparateur ; ou ,) en lignes et colonnes.
function lireCsv(texte) {
  const lignes = texte.trim().split(/\r?\n/);
  const separateur = lignes[0].includes(';') ? ';' : ',';
  return lignes.map((ligne) => ligne.split(separateur).map((cellule) => cellule.trim()));
}

function afficherTableau(donnees) {
  const [entetes, ...lignes] = donnees;
  const table = document.createElement('table');

  const thead = table.createTHead().insertRow();
  entetes.forEach((titre) => {
    const th = document.createElement('th');
    th.textContent = titre;
    thead.appendChild(th);
  });

  const tbody = table.createTBody();
  lignes.forEach((ligne) => {
    const tr = tbody.insertRow();
    ligne.forEach((valeur) => {
      tr.insertCell().textContent = valeur;
    });
  });

  zoneTableau.replaceChildren(table);
}

// Données d'exemple au chargement de la page.
fetch('data/exemple.csv')
  .then((reponse) => reponse.text())
  .then((texte) => afficherTableau(lireCsv(texte)))
  .catch(() => {
    statut.textContent = "Impossible de charger les données d'exemple.";
  });

// Import d'un fichier par l'utilisateur (lu dans le navigateur, rien n'est envoyé).
document.getElementById('fichier').addEventListener('change', (evenement) => {
  const fichier = evenement.target.files[0];
  if (!fichier) return;
  fichier.text().then((texte) => {
    afficherTableau(lireCsv(texte));
    statut.textContent = `Fichier « ${fichier.name} » chargé.`;
  });
});
