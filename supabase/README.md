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
