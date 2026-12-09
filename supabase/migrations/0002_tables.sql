-- HOUHOU · 0002 · Tables
-- Positions stockées en lat/lng (WGS84). Colonnes géographiques PostGIS ajoutées par 0007.

-- ============ CONFIGURATION ============
create table public.categories (
  code text primary key,
  libelle text not null,
  groupe text not null check (groupe in ('rue','route','bonnes','aide','grave')),
  duree_min integer not null check (duree_min between 5 and 10080),
  precision_m integer check (precision_m is null or precision_m between 10 and 2000),
  publication text not null check (publication in
    ('libre','differee','moderation_a_priori','destinataires_seulement','desactivee','demo_seulement')),
  photo boolean not null default false,
  notif smallint not null check (notif between 1 and 3),
  rayon_doublon_m integer not null default 150
);

-- ============ PROFILS ============
create table public.profiles (
  user_id uuid primary key,
  pseudo text not null check (char_length(pseudo) between 2 and 24),
  langue text not null default 'fr' check (langue in ('fr','en')),
  mode_senior boolean not null default false,
  adulte_declare boolean not null default false,
  cree_le timestamptz not null default now()
);
-- Projection publique minimale (lue par les utilisateurs connectés), maintenue par le serveur.
create table public.profile_cards (
  user_id uuid primary key references public.profiles(user_id) on delete cascade,
  pseudo text not null,
  palier smallint not null default 0
);
-- Calculs serveur seulement : niveau ludique, fiabilité (jamais modifiables par le client).
create table private.scores (
  user_id uuid primary key references public.profiles(user_id) on delete cascade,
  points integer not null default 0,
  palier smallint not null default 0,
  fiabilite smallint not null default 80 check (fiabilite between 0 and 100),
  maj_le timestamptz not null default now()
);

-- ============ ÉVÉNEMENTS ============
create table private.events (
  id uuid primary key default gen_random_uuid(),
  categorie text not null references public.categories(code),
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  auteur uuid references public.profiles(user_id) on delete set null,
  source text not null default 'citoyen' check (source in ('citoyen','officiel')),
  -- Machine d'états : nouveau → corrobore/conteste → termine (fini sur le terrain) | expire (validité écoulée)
  -- | retire (modération). termine/expire/retire sont TERMINAUX : plus aucun vote ni recalcul ne les rouvre.
  statut text not null default 'nouveau' check (statut in
    ('nouveau','en_attente','corrobore','confirme_officiel','conteste','termine','expire','retire')),
  debut timestamptz not null default now(),
  expire_le timestamptz not null,
  fin timestamptz,
  note text check (note is null or char_length(note) <= 140)
);
create index on private.events (categorie, expire_le);

-- Projection publique : aucun auteur, position dégradée, champs autorisés seulement.
create table public.event_cards (
  id uuid primary key references private.events(id) on delete cascade,
  categorie text not null references public.categories(code),
  lat_p double precision not null,
  lng_p double precision not null,
  statut text not null,
  observations smallint not null default 1,
  officiel boolean not null default false,
  debut timestamptz not null,
  expire_le timestamptz not null
);

create table private.event_observations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references private.events(id) on delete cascade,
  observateur uuid references public.profiles(user_id) on delete set null,
  lat double precision not null,
  lng double precision not null,
  note text check (note is null or char_length(note) <= 140),
  cree_le timestamptz not null default now()
);
create table private.event_duplicates (
  event_id uuid not null references private.events(id) on delete cascade,
  observation_id uuid not null references private.event_observations(id) on delete cascade,
  methode text not null default 'distance+categorie+temps',
  distance_m integer,
  primary key (event_id, observation_id)
);
create table private.event_votes (
  event_id uuid not null references private.events(id) on delete cascade,
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  vote text not null check (vote in ('toujours_la','termine','faux')),
  cree_le timestamptz not null default now(),
  primary key (event_id, user_id)            -- un seul vote actif par utilisateur et par événement
);
create table private.media (
  id uuid primary key default gen_random_uuid(),
  observation_id uuid references private.event_observations(id) on delete cascade,
  etat text not null default 'quarantaine' check (etat in ('quarantaine','protege','refuse')),
  chemin_protege text,
  zones_masquees jsonb,
  cree_le timestamptz not null default now()
);

-- Informations officielles (collectées par le serveur, avec licence et validité affichées)
create table public.official_items (
  id uuid primary key default gen_random_uuid(),
  source text not null,
  licence text not null,
  titre text not null,
  lat double precision, lng double precision,
  url text,
  valide_de timestamptz not null default now(),
  valide_jusqu timestamptz not null,
  maj_le timestamptz not null default now()
);

-- ============ GROUPES PRIVÉS (immeuble / rue) ============
create table public.groups (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('immeuble','rue')),
  nom text not null check (char_length(nom) between 2 and 40),
  cree_par uuid references public.profiles(user_id) on delete set null,
  cree_le timestamptz not null default now()
);
create table public.group_members (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  role text not null default 'membre' check (role in ('membre','admin')),
  rejoint_le timestamptz not null default now(),
  primary key (group_id, user_id)
);
create table private.group_invitations (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  code_hache text not null unique,           -- jamais le code en clair ; code de 10 caractères (~49 bits)
  cree_par uuid,
  expire_le timestamptz not null,
  usages_restants integer not null default 20,
  revoquee boolean not null default false
);
create table public.group_messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  auteur uuid references public.profiles(user_id) on delete set null,
  type text not null default 'msg' check (type in ('msg','alerte')),
  texte text not null check (char_length(texte) between 1 and 140),
  cree_le timestamptz not null default now(),
  expire_le timestamptz not null default now() + interval '48 hours'
);
create index on public.group_messages (group_id, cree_le);

-- ============ PROCHES, PARTAGE, ABONNEMENTS, APPAREILS ============
create table public.trusted_contacts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  nom text not null check (char_length(nom) <= 40),
  lien text not null check (lien in ('famille','ami','voisin')),
  telephone_chiffre bytea not null            -- chiffré côté serveur (clé dans le coffre), jamais en clair
);
create table private.share_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  destinataires uuid[] not null,
  fin_prevue timestamptz not null,
  derniere_lat double precision, derniere_lng double precision,
  cree_le timestamptz not null default now()
);
create table public.zone_subscriptions (
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  cellule text not null,                     -- géohash ~300-600 m, jamais un point exact
  rayon_m integer not null default 1000 check (rayon_m in (500,1000,3000,10000)),
  categories text[] not null default '{}',
  calme_de time, calme_a time,
  primary key (user_id, cellule)
);
create table public.devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  plateforme text not null check (plateforme in ('ios','android','web')),
  jeton text not null,
  derniere_activite timestamptz not null default now()
);
create table public.user_blocks (
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  bloque uuid not null references public.profiles(user_id) on delete cascade,
  cree_le timestamptz not null default now(),
  primary key (user_id, bloque),
  check (user_id <> bloque)
);
create table public.consent_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  type text not null check (type in ('cgu','confidentialite','localisation','notifications','regles_communaute')),
  version text not null,
  accepte_le timestamptz not null default now()
);
create table private.deletion_requests (
  user_id uuid primary key,
  demande_le timestamptz not null default now(),
  execute_le timestamptz
);

-- ============ MODÉRATION ============
create table moderation.moderators (
  user_id uuid primary key references public.profiles(user_id) on delete cascade,
  role text not null check (role in ('moderateur','administrateur'))
);
create table moderation.reports (
  id uuid primary key default gen_random_uuid(),
  cible_type text not null check (cible_type in ('evenement','media','message','profil')),
  cible_id uuid not null,
  auteur uuid references public.profiles(user_id) on delete set null,
  motif text not null check (char_length(motif) <= 280),
  etat text not null default 'ouvert' check (etat in ('ouvert','traite','rejete')),
  cree_le timestamptz not null default now(),
  clos_le timestamptz
);
create table moderation.actions (           -- journal en ajout seul (pas d'update/delete)
  id bigint generated always as identity primary key,
  cible_type text not null,
  cible_id uuid not null,
  action text not null,
  motif text not null,                       -- décision motivée (DSA)
  moderateur uuid,
  cree_le timestamptz not null default now()
);
create table moderation.sanctions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  niveau smallint not null check (niveau between 0 and 4),   -- 0 avertissement … 4 définitif
  motif text not null,
  debut timestamptz not null default now(),
  fin timestamptz,                                            -- null = définitif (niveau 4)
  cree_par uuid
);
create table moderation.appeals (
  id uuid primary key default gen_random_uuid(),
  sanction_id uuid not null references moderation.sanctions(id) on delete cascade,
  texte text not null check (char_length(texte) <= 1000),
  decision text check (decision in ('maintenue','annulee','reduite')),
  cree_le timestamptz not null default now()
);

-- ============ OPÉRATIONS ============
create table ops.feature_flags (           -- POUR COUPER, jamais pour ouvrir une fonction non validée
  fonction text not null,
  zone text not null default '*',
  actif boolean not null default true,
  motif text not null,
  auteur uuid,
  maj_le timestamptz not null default now(),
  primary key (fonction, zone)
);
create table ops.notification_outbox (
  id bigint generated always as identity primary key,
  destinataire uuid not null,
  event_id uuid,
  niveau smallint not null check (niveau between 1 and 3),
  etat text not null default 'a_envoyer' check (etat in ('a_envoyer','envoye','echec','annule')),
  tentatives smallint not null default 0,
  cle_unique text not null unique,           -- anti-doublon (destinataire + événement + niveau)
  cree_le timestamptz not null default now()
);
create table ops.rate_limits (
  user_id uuid not null,
  action text not null,
  fenetre timestamptz not null,
  compte integer not null default 0,
  primary key (user_id, action, fenetre)
);
-- Zones géographiques coupées (rectangle) : publication suspendue dans la zone
create table ops.zones_coupees (
  nom text primary key,
  lat_min double precision not null, lat_max double precision not null,
  lng_min double precision not null, lng_max double precision not null,
  motif text not null,
  actif boolean not null default true,
  maj_le timestamptz not null default now()
);
-- Statistiques agrégées (sans personne ni position) conservées après suppression des événements
create table ops.stats_quotidiennes (
  jour date not null,
  categorie text not null,
  evenements integer not null default 0,
  primary key (jour, categorie)
);
create table ops.data_retention_rules (
  objet text primary key,
  regle text not null,
  duree interval not null
);
