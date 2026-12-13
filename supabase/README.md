# Supabase schema

Le schéma initial a été appliqué au projet Supabase `ovbdiqoqllmvtacawjed`.

Tables :
- `public.training_sessions`
- `public.registrations`
- `private.admin_users`

Fonctions :
- `private.is_goconnect_admin()`
- `public.is_goconnect_admin()`
- `public.submit_goconnect_registration(...)`

RLS est activé sur les tables. Les inscriptions ne sont accessibles qu'aux administrateurs autorisés. Les visiteurs utilisent la fonction RPC pour soumettre une inscription.

Cette note documente le schéma déjà appliqué; elle ne constitue pas une migration SQL à réexécuter.

## Noms séparés et déclaration MonCash

La migration `migrations/20261213_000002_registration_names_payment.sql` ajoute le prénom, le nom et la déclaration de paiement du participant sans supprimer ni modifier les anciennes inscriptions. Appliquer ce fichier dans le SQL Editor Supabase avant de déployer le nouveau formulaire.

`payment_declared` est une déclaration fournie par le participant; elle ne constitue pas une preuve de paiement et ne déclenche aucune confirmation automatique. Les lignes historiques conservent `NULL` pour ces nouveaux champs jusqu'à leur éventuelle mise à jour par un administrateur.
