# GOCONNECT IA ACADÉMIE

Site HTML/CSS/JavaScript pour l'inscription à la formation IA + CASHFLOW, connecté à Supabase.

## Démarrer en local

1. Ouvrir ce dossier dans VS Code.
2. Dans le terminal PowerShell, exécuter : `python -m http.server 5500`.
3. Ouvrir `http://localhost:5500`.
4. Ne pas ouvrir le fichier directement en `file://`.

La page indépendante `inscription.html` est accessible depuis les boutons d'inscription de la page d'accueil.

## Configuration Supabase Auth

Dans Supabase → Authentication → URL Configuration, ajouter les redirections autorisées :

- `http://localhost:5500/**`
- `http://127.0.0.1:5500/**`

Activer le fournisseur Email.

## Créer le premier administrateur

1. Dans Supabase → Authentication → Users, créer l'utilisateur administrateur avec son email et son mot de passe.
2. Copier son UUID depuis la liste des utilisateurs.
3. Dans Supabase → SQL Editor, exécuter la requête suivante en remplaçant `UUID_ADMIN` par l'UUID réel :

```sql
insert into private.admin_users (user_id)
values ('UUID_ADMIN')
on conflict (user_id) do nothing;
```

L'accès au tableau de bord utilise Supabase Auth et la vérification du rôle administrateur côté base de données. Ne pas créer de mot de passe administrateur dans le HTML.

## Base de données

- `public.training_sessions` : sessions, dates, lieux et tarifs.
- `public.registrations` : données d'inscription et suivi administratif.
- `private.admin_users` : comptes autorisés à administrer les inscriptions.

Les visiteurs peuvent soumettre une demande via la fonction RPC `submit_goconnect_registration`. Les inscriptions sont lisibles et modifiables uniquement par les administrateurs autorisés via les politiques RLS.

## Sécurité

La clé Supabase `publishable` utilisée dans `supabase-config.js` est publique par conception. Ne jamais exposer de clé `secret` ou `service_role` dans le navigateur ou dans GitHub.
