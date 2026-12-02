-- Table d'exemple : une liste d'éléments à suivre.
-- L'équipe peut la garder, la transformer (via une nouvelle migration) ou l'ignorer.
CREATE TABLE elements (
	id INTEGER PRIMARY KEY AUTOINCREMENT,
	titre TEXT NOT NULL,
	statut TEXT NOT NULL DEFAULT 'à faire' CHECK (statut IN ('à faire', 'en cours', 'terminé')),
	cree_le TEXT NOT NULL DEFAULT (datetime('now'))
);

INSERT INTO elements (titre, statut) VALUES
	('Décrire à Claude l''outil dont on rêve', 'en cours'),
	('Montrer une première version à l''équipe', 'à faire'),
	('Préparer la démo de fin de journée', 'à faire');
