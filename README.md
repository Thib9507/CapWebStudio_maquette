# CapWebStudio, maquette de restaurant

Site de démonstration d'une pizzeria à emporter fictive, « Tonton Basile ». Il sert à montrer à un restaurateur ce que CapWebStudio peut lui livrer : une carte, une commande en ligne avec retrait au comptoir, des comptes clients et un écran pour gérer les commandes.

**Site en ligne :** https://thib9507.github.io/CapWebStudio_maquette/

> Le restaurant, l'adresse, le téléphone et les prix sont inventés. Les commandes sont enregistrées, mais jamais préparées ni payées.

## Ce que fait le site

| Qui | Ce qu'il peut faire |
| --- | --- |
| Visiteur | Parcourir la carte, composer sa pizza (le dessin suit les suppléments), commander sans compte et suivre sa commande |
| Client connecté | La même chose, et retrouver ses commandes |
| Admin | Voir toutes les commandes, les accepter, les marquer prêtes ou remises, les annuler |

L'inscription demande le nom, le prénom, le téléphone, le mail et un mot de passe. Le paiement se fait au comptoir.

## Faire une démo en rendez-vous

1. Ouvrez le site sur un téléphone et passez une commande.
2. Sur un ordinateur, connectez-vous en admin avec le bouton « Compte ». La commande apparaît toute seule en quelques secondes.
3. Acceptez-la : le suivi avance sur le téléphone.

## Comment c'est fait

- Une page HTML sans étape de construction, hébergée par GitHub Pages.
- [Supabase](https://supabase.com) pour les comptes et la base des commandes (projet `capweb-demo`, hébergé à Paris, offre gratuite).

| Fichier | Rôle |
| --- | --- |
| `index.html` | Tout le site : textes, styles, dessins et code |
| `config.js` | Adresse et clé publique du projet Supabase |
| `supabase.js` | Bibliothèque officielle `@supabase/supabase-js` 2.120.0, non modifiée |
| `supabase/migrations/` | Tables, fonctions et règles d'accès de la base |
| `CLAUDE.md` | Consignes pour Claude Code |

## Lancer le site sur son ordinateur

```sh
python3 -m http.server 8000
```

Ouvrez ensuite http://localhost:8000. Attention : cette page utilise la même base que le site en ligne, donc les commandes de test y sont enregistrées.

## Modifier le site

Toute modification envoyée sur la branche `main` est mise en ligne automatiquement, en général en une minute ou deux.

- **Textes, horaires, couleurs :** dans `index.html`. Les horaires sont à changer à deux endroits : la constante `HOURS` et le pied de page.
- **Prix ou produit :** dans `index.html` (constantes `PZ`, `SD` et `SUP`) **et** dans les tables `produits` et `supplements` de Supabase. C'est la base qui calcule le montant facturé.

## Mettre en place une nouvelle base

1. Créez un projet Supabase, de préférence en Europe.
2. Exécutez le fichier de `supabase/migrations/` dans l'éditeur SQL.
3. Remplacez l'adresse et la clé dans `config.js` par celles du nouveau projet. Utilisez la clé `sb_publishable_…`, jamais une clé `sb_secret_…`.
4. Pour une démo, désactivez « Confirm email » dans les réglages de connexion.
5. Créez un compte sur le site, puis donnez-lui le rôle admin :

```sql
update public.profils set role = 'admin' where mail = 'adresse@exemple.fr';
```

## Sécurité

- La clé de `config.js` est publique par conception. Ce sont les règles d'accès de la base (RLS) qui protègent les données.
- Un client ne lit que son profil et ses commandes. Le rôle admin ne peut pas être obtenu depuis le site.
- Les prix sont recalculés par la base : modifier la page ne change pas le montant.

## Avant un vrai client

- [ ] Brancher un service d'envoi de mails (SMTP), puis réactiver « Confirm email »
- [ ] Ajouter « mot de passe oublié »
- [ ] Ajouter les mentions légales, la politique de confidentialité et la suppression de compte (RGPD)
- [ ] Prévoir une protection contre les fausses commandes, par exemple un captcha
- [ ] Passer à une offre Supabase payante : l'offre gratuite se met en pause après une semaine peu active et n'a pas de sauvegarde automatique
- [ ] Retirer le bandeau de démonstration et la balise `noindex`
