# CapWebStudio, maquette de restaurant

Démo d'une pizzeria à emporter fictive (« Tonton Basile ») montrée à des restaurateurs. Voir `README.md` pour l'usage. Répondre à Thibault en français.

## Règles à ne pas casser

- **Dépôt public.** Ne jamais y écrire de mot de passe, de clé `sb_secret_` ou `service_role`, ni de donnée de client. La clé `sb_publishable_` de `config.js` est la seule autorisée.
- **`main` est en ligne** (GitHub Pages, racine du dépôt). Tester avant de pousser.
- **Pas d'étape de construction.** HTML, CSS et JS simples dans `index.html`. Garder les chemins relatifs : le site vit dans le sous-dossier `/CapWebStudio_maquette/`.
- **Le site reste une démo.** Garder le bandeau « Site de démonstration » et `noindex`. Ne pas inventer d'avis ni de chiffres.
- **La base fait foi pour les prix.** Un changement de prix ou de produit se fait dans `PZ`, `SD` ou `SUP` (`index.html`) et dans `produits` ou `supplements`, avec les mêmes `id`. Le supplément 33 cm (3,50 €) est écrit en dur dans `index.html` et dans `passer_commande`.
- **Échapper tout texte venant d'un utilisateur** avec `esc()` avant de le mettre dans du HTML.

## Base Supabase (projet `capweb-demo`)

- `profils` : une ligne par compte, créée par le déclencheur `prive.nouveau_compte` à partir des métadonnées d'inscription (`nom`, `prenom`, `telephone`). `role` vaut `client` ou `admin` et ne se change qu'en SQL.
- `commandes` : aucune insertion directe. Tout passe par la fonction `passer_commande`, qui valide le panier et calcule le total. Un admin ne peut modifier que `statut`.
- Statuts : `nouvelle`, `acceptee`, `prete`, `remise`, `annulee`.
- `suivre_commande(id)` renvoie seulement le statut, pour suivre une commande sans compte.
- Ces deux fonctions sont `security definer` et ouvertes à `anon` volontairement : l'avertissement de l'outil de conseil Supabase est attendu.
- Tout changement de schéma est un nouveau fichier dans `supabase/migrations/`. Ne pas modifier une migration déjà appliquée. Toute nouvelle table active RLS.

## Repères dans `index.html`

- Carte : `PZ`, `SD`, `SUP`. Horaires : `HOURS`, `CLOSED`, `PREP`, à garder identiques au pied de page.
- `pizza()` dessine les pizzas en SVG ; `TP` contient les garnitures.
- `S` est le panier et la commande en cours, `P` le profil connecté.
- `cart()` affiche le panier, `acc()` le compte et l'écran admin. Mise à jour toutes les 4 secondes par requête, sans Realtime.
- Connexion : un identifiant sans `@` est complété en `@capweb.invalid`, ce qui permet un compte sans boîte mail.

## Tester

- Page : `python3 -m http.server 8000`. Elle utilise la vraie base : supprimer ses commandes de test.
- Règles d'accès ou schéma : utiliser une copie locale (`npx supabase start`) et une copie de `config.js` non commitée. Vérifier au moins qu'un client ne lit pas les commandes d'un autre, ne devient pas admin et ne fixe pas un prix.
- Regarder le rendu à 390 px et à 1280 px de large.
