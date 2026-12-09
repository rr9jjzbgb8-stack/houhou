// Fonction serveur (Supabase Edge Function) : suppression effective des comptes.
// 1) exécute ops.executer_suppressions() (données, groupes, contenus, profil)
// 2) supprime le compte d'authentification via l'API d'administration.
// La clé service_role vient du coffre de l'environnement serveur : JAMAIS dans l'appli ni dans le dépôt.
import { createClient } from 'npm:@supabase/supabase-js@2';

Deno.serve(async (req) => {
  if (req.headers.get('x-houhou-cron') !== Deno.env.get('CRON_SECRET')) return new Response('interdit', { status: 403 });
  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const { data, error } = await admin.schema('ops').rpc('executer_suppressions');
  if (error) return new Response(JSON.stringify({ erreur: error.message }), { status: 500 });
  const echecs: string[] = [];
  for (const id of (data as string[]) ?? []) {
    const { error: e } = await admin.auth.admin.deleteUser(id);
    if (e) echecs.push(id);
  }
  // Les médias protégés liés aux comptes supprimés sont retirés par la purge du stockage (à brancher en phase 3).
  return new Response(JSON.stringify({ supprimes: (data ?? []).length, echecs: echecs.length }), { status: echecs.length ? 207 : 200 });
});
