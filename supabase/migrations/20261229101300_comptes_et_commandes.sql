-- Comptes, carte et commandes. Les prix sont toujours calculés ici, jamais par la page.
create schema if not exists prive;
revoke all on schema prive from public;

create table public.profils(
  id uuid primary key references auth.users(id) on delete cascade,
  nom text not null check(length(nom) between 1 and 60),
  prenom text not null check(length(prenom) between 1 and 60),
  telephone text not null check(length(telephone) between 6 and 20),
  mail text not null,
  role text not null default 'client' check(role in('client','admin')),
  cree_le timestamptz not null default now());

create table public.produits(
  id text primary key, nom text not null, prix_cents int not null check(prix_cents>0), pizza boolean not null default false);
create table public.supplements(
  id text primary key, nom text not null, prix_cents int not null check(prix_cents>=0));

create table public.commandes(
  id uuid primary key default gen_random_uuid(),
  numero int generated always as identity(start with 101),
  client_id uuid references public.profils(id) on delete set null,
  nom text not null, prenom text not null, telephone text not null,
  retrait_jour date not null, retrait_heure text not null check(retrait_heure ~ '^[0-2][0-9]:[0-5][0-9]$'),
  remarque text not null default '' check(length(remarque)<=200),
  lignes jsonb not null, total_cents int not null,
  statut text not null default 'nouvelle' check(statut in('nouvelle','acceptee','prete','remise','annulee')),
  cree_le timestamptz not null default now());
create index on public.commandes(client_id);
create index on public.commandes(cree_le desc);

insert into public.produits values
('marg','Margherita',950,true),('reine','Reine',1150,true),('diav','Diavola',1200,true),('basile','La Tonton Basile',1450,true),
('chevre','Chèvre miel',1250,true),('forest','Forestière',1250,true),('jardin','Du jardin',1200,true),('pays','Paysanne',1300,true),
('focaccia','Focaccia au romarin',500,false),('burr','Burrata et tomates',850,false),('salade','Salade de roquette',600,false),
('tira','Tiramisu',550,false),('panna','Panna cotta',450,false),('nut','Pizza chocolat noisette',750,false),
('eau','Eau plate ou gazeuse',200,false),('limo','Limonade artisanale',350,false),('the','Thé glacé pêche',350,false);
insert into public.supplements values
('basilic','Basilic',50),('olive','Olives',80),('champignon','Champignons',120),('oignon','Oignon rouge',80),('cerise','Tomates cerises',100),
('roquette','Roquette',100),('jambon','Jambon blanc',180),('chorizo','Chorizo',180),('chevre','Chèvre',180),('oeuf','Œuf',120),('burrata','Burrata',350);

create function prive.est_admin() returns boolean language sql stable security definer set search_path='' as
$$ select exists(select 1 from public.profils where id=(select auth.uid()) and role='admin') $$;

-- À l'inscription, la fiche client est créée. Le rôle n'est jamais lu depuis le formulaire.
create function prive.nouveau_compte() returns trigger language plpgsql security definer set search_path='' as $$
begin
  insert into public.profils(id,nom,prenom,telephone,mail) values(new.id,
    trim(coalesce(new.raw_user_meta_data->>'nom','')),trim(coalesce(new.raw_user_meta_data->>'prenom','')),
    trim(coalesce(new.raw_user_meta_data->>'telephone','')),new.email);
  return new;
end $$;
create trigger nouveau_compte after insert on auth.users for each row execute function prive.nouveau_compte();

create function public.passer_commande(p_lignes jsonb,p_jour date,p_heure text,p_remarque text default '',p_prenom text default '',p_nom text default '',p_telephone text default '')
returns table(id uuid,numero int,total_cents int) language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); f public.profils; l jsonb; p public.produits; q int; g boolean; s jsonb; ns text[]; ps int; pu int; t int:=0; r jsonb:='[]';
begin
  if jsonb_typeof(p_lignes) is distinct from 'array' or jsonb_array_length(p_lignes) not between 1 and 30 then raise exception 'Panier invalide'; end if;
  if p_jour is null or p_jour<current_date-1 or p_jour>current_date+7 then raise exception 'Jour de retrait invalide'; end if;
  if u is not null then
    select * into f from public.profils x where x.id=u;
    if f.id is null then raise exception 'Compte introuvable'; end if;
    p_prenom:=f.prenom; p_nom:=f.nom; p_telephone:=f.telephone;
  end if;
  p_prenom:=trim(coalesce(p_prenom,'')); p_nom:=trim(coalesce(p_nom,'')); p_telephone:=trim(coalesce(p_telephone,''));
  if length(p_prenom) not between 1 and 60 or length(p_nom)>60 or length(p_telephone) not between 6 and 20 then raise exception 'Prénom ou téléphone invalide'; end if;
  if (select count(*) from public.commandes c where c.client_id is not distinct from u and c.cree_le>now()-interval '1 hour')>=(case when u is null then 60 else 15 end)
    then raise exception 'Trop de commandes en peu de temps, réessayez plus tard'; end if;
  for l in select * from jsonb_array_elements(p_lignes) loop
    select * into p from public.produits x where x.id=l->>'id';
    if p.id is null then raise exception 'Produit inconnu'; end if;
    if coalesce(l->>'q','') !~ '^[0-9]{1,2}$' or (l->>'q')::int<1 then raise exception 'Quantité invalide'; end if;
    q:=(l->>'q')::int; g:=p.pizza and coalesce(l->'big','false')='true'::jsonb;
    s:=case when p.pizza and jsonb_typeof(l->'sup')='array' then l->'sup' else '[]'::jsonb end;
    select coalesce(array_agg(x.nom order by x.nom),'{}'),coalesce(sum(x.prix_cents),0) into ns,ps from public.supplements x where s ? x.id;
    pu:=p.prix_cents+ps+case when g then 350 else 0 end; t:=t+pu*q;
    r:=r||jsonb_build_object('nom',p.nom,'q',q,'taille',case when p.pizza then case when g then '33 cm' else '26 cm' end end,'sup',ns,'prix_cents',pu);
  end loop;
  return query insert into public.commandes as c(client_id,nom,prenom,telephone,retrait_jour,retrait_heure,remarque,lignes,total_cents)
    values(u,p_nom,p_prenom,p_telephone,p_jour,p_heure,left(coalesce(p_remarque,''),200),r,t) returning c.id,c.numero,c.total_cents;
end $$;

-- Suivi d'une commande par son identifiant secret : seul le statut sort.
create function public.suivre_commande(p_id uuid) returns text language sql stable security definer set search_path='' as
$$ select statut from public.commandes where id=p_id $$;

alter table public.profils enable row level security;
alter table public.produits enable row level security;
alter table public.supplements enable row level security;
alter table public.commandes enable row level security;
create policy lire_profil on public.profils for select to authenticated using(id=(select auth.uid()) or (select prive.est_admin()));
create policy lire_produits on public.produits for select to anon,authenticated using(true);
create policy lire_supplements on public.supplements for select to anon,authenticated using(true);
create policy lire_commandes on public.commandes for select to authenticated using(client_id=(select auth.uid()) or (select prive.est_admin()));
create policy statut_commandes on public.commandes for update to authenticated using((select prive.est_admin())) with check((select prive.est_admin()));

revoke all on public.profils,public.produits,public.supplements,public.commandes from anon,authenticated;
grant select on public.produits,public.supplements to anon,authenticated;
grant select on public.profils,public.commandes to authenticated;
grant update(statut) on public.commandes to authenticated;
revoke execute on all functions in schema prive from public,anon,authenticated;
grant usage on schema prive to authenticated;
grant execute on function prive.est_admin() to authenticated;
revoke execute on function public.passer_commande,public.suivre_commande from public;
grant execute on function public.passer_commande,public.suivre_commande to anon,authenticated;
