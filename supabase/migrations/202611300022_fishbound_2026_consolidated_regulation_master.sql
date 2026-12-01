-- ============================================================================
-- FISHBOUND 2026 CONSOLIDATED REGULATION MASTER
-- Created: 2026-11-30
-- Repository: CC993311/fishbound
--
-- This file consolidates the existing regulation schema, read grants, the
-- 50-state / 116-species master, Alaska and California rule batches, additional
-- state freshwater rules, Florida regional saltwater rules, federal source and
-- coverage framework, and final validation report.
--
-- Species count verified against guides.html on 2026-11-30: 116 species.
-- Coverage matrix: 50 states x 116 species x 2 water types = 11,600 checklist
-- rows. Checklist rows are NOT regulations and do not invent fishing limits.
--
-- IMPORTANT:
-- * This is a consolidated rerunnable install/refresh file, not a claim that
--   every species has verified rules in every state or federal area.
-- * Rules not supported by a current official publication remain needs_review.
-- * Statewide rules may be overridden by waterbody, county, region, drainage,
--   zone, emergency order, residency, gear, or federal management-area rules.
-- * Existing catch, profile, journal, trip, and other non-regulation tables are
--   not modified by the regulation schema section.
-- * Do not run the individual component batches separately if you run this file.
-- * The prior file 202611300021 is a validation-only report; its contents are
--   included at the end of this consolidated file.
--
-- RUN:
-- Supabase Dashboard -> SQL Editor -> New query -> paste this complete file
-- -> Run. Review the final audit result sets. If your project already contains
-- the regulation data, this script is designed to reuse sources and avoid
-- duplicate rule rows where the component migrations provide duplicate guards.
-- ============================================================================


-- ============================================================================
-- INCLUDED COMPONENT: 202611260001_fishbound_regulations.sql
-- ============================================================================

-- FishBound Regulations Database v1
-- Run this in Supabase SQL Editor for project ubnmhqxitiigsctbsmqy.
-- This creates separate regulation tables and does NOT modify catches, profiles, journal, or other app tables.

create extension if not exists pgcrypto;

create table if not exists public.regulation_states (
  state_code text primary key check (length(state_code) = 2),
  state_name text not null unique,
  agency_name text not null,
  agency_url text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.regulation_sources (
  id uuid primary key default gen_random_uuid(),
  state_code text not null references public.regulation_states(state_code) on delete cascade,
  agency_name text not null,
  source_title text not null,
  source_url text not null,
  regulation_year integer,
  publication_date date,
  effective_from date,
  effective_to date,
  checked_at timestamptz,
  source_type text not null default 'official',
  verification_status text not null default 'needs_review'
    check (verification_status in ('needs_review','verified','superseded','unavailable')),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.regulation_rules (
  id uuid primary key default gen_random_uuid(),
  state_code text not null references public.regulation_states(state_code) on delete cascade,
  species_name text not null,
  species_key text not null,
  waterbody_name text,
  waterbody_key text,
  waterbody_type text,
  rule_scope text not null default 'statewide'
    check (rule_scope in ('statewide','waterbody','region','county','special')),
  season_open text,
  season_close text,
  daily_bag_limit text,
  possession_limit text,
  minimum_length text,
  maximum_length text,
  slot_limit text,
  gear_restrictions text,
  special_restrictions text,
  rule_details jsonb not null default '{}'::jsonb,
  official_reference text,
  source_id uuid not null references public.regulation_sources(id) on delete restrict,
  effective_from date,
  effective_to date,
  verification_status text not null default 'needs_review'
    check (verification_status in ('needs_review','verified','superseded')),
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint regulation_rules_verified_has_verified_source check (
    verification_status <> 'verified' or verified_at is not null
  )
);

create index if not exists regulation_rules_lookup_idx
  on public.regulation_rules (state_code, species_key);
create index if not exists regulation_rules_waterbody_idx
  on public.regulation_rules (state_code, waterbody_key);
create index if not exists regulation_rules_status_idx
  on public.regulation_rules (verification_status);
create index if not exists regulation_sources_state_year_idx
  on public.regulation_sources (state_code, regulation_year desc);

alter table public.regulation_states enable row level security;
alter table public.regulation_sources enable row level security;
alter table public.regulation_rules enable row level security;

drop policy if exists "Public can read regulation states" on public.regulation_states;
create policy "Public can read regulation states"
  on public.regulation_states for select to anon, authenticated using (true);

drop policy if exists "Public can read regulation sources" on public.regulation_sources;
create policy "Public can read regulation sources"
  on public.regulation_sources for select to anon, authenticated using (true);

drop policy if exists "Public can read verified regulation rules" on public.regulation_rules;
create policy "Public can read verified regulation rules"
  on public.regulation_rules for select to anon, authenticated
  using (verification_status = 'verified');

-- Official agency directory for all 50 states.
insert into public.regulation_states (state_code, state_name, agency_name, agency_url) values
('AL','Alabama','Alabama Department of Conservation and Natural Resources','https://www.outdooralabama.com/fishing'),
('AK','Alaska','Alaska Department of Fish and Game','https://www.adfg.alaska.gov/index.cfm?adfg=fishregulations.main'),
('AZ','Arizona','Arizona Game and Fish Department','https://www.azgfd.com/fishing/'),
('AR','Arkansas','Arkansas Game and Fish Commission','https://www.agfc.com/fishing/'),
('CA','California','California Department of Fish and Wildlife','https://wildlife.ca.gov/Regulations'),
('CO','Colorado','Colorado Parks and Wildlife','https://cpw.state.co.us/thingstodo/Pages/Fishing.aspx'),
('CT','Connecticut','Connecticut Department of Energy and Environmental Protection','https://portal.ct.gov/deep/fishing'),
('DE','Delaware','Delaware Department of Natural Resources and Environmental Control','https://dnrec.delaware.gov/fish-wildlife/'),
('FL','Florida','Florida Fish and Wildlife Conservation Commission','https://myfwc.com/fishing/'),
('GA','Georgia','Georgia Department of Natural Resources','https://georgiawildlife.com/fishing'),
('HI','Hawaii','Hawaii Department of Land and Natural Resources','https://dlnr.hawaii.gov/dar/'),
('ID','Idaho','Idaho Department of Fish and Game','https://idfg.idaho.gov/rules/fish'),
('IL','Illinois','Illinois Department of Natural Resources','https://www.ifishillinois.org/regulations/'),
('IN','Indiana','Indiana Department of Natural Resources','https://www.in.gov/dnr/fish-and-wildlife/'),
('IA','Iowa','Iowa Department of Natural Resources','https://www.iowadnr.gov/fishing'),
('KS','Kansas','Kansas Department of Wildlife and Parks','https://ksoutdoors.gov/Fishing'),
('KY','Kentucky','Kentucky Department of Fish and Wildlife Resources','https://fw.ky.gov/Fish/Pages/default.aspx'),
('LA','Louisiana','Louisiana Department of Wildlife and Fisheries','https://www.wlf.louisiana.gov/page/fishing'),
('ME','Maine','Maine Department of Inland Fisheries and Wildlife','https://www.maine.gov/ifw/fishing-boating/fishing/index.html'),
('MD','Maryland','Maryland Department of Natural Resources','https://dnr.maryland.gov/fisheries/Pages/default.aspx'),
('MA','Massachusetts','Massachusetts Division of Fisheries and Wildlife','https://www.mass.gov/freshwater-fishing'),
('MI','Michigan','Michigan Department of Natural Resources','https://www.michigan.gov/dnr/things-to-do/fishing'),
('MN','Minnesota','Minnesota Department of Natural Resources','https://www.dnr.state.mn.us/fishing/index.html'),
('MS','Mississippi','Mississippi Department of Wildlife, Fisheries, and Parks','https://www.mdwfp.com/fishing-boating'),
('MO','Missouri','Missouri Department of Conservation','https://mdc.mo.gov/fishing'),
('MT','Montana','Montana Fish, Wildlife and Parks','https://fwp.mt.gov/fish'),
('NE','Nebraska','Nebraska Game and Parks Commission','https://outdoornebraska.gov/fishing/'),
('NV','Nevada','Nevada Department of Wildlife','https://www.ndow.org/get-outside/fishing/'),
('NH','New Hampshire','New Hampshire Fish and Game Department','https://www.wildlife.nh.gov/fishing'),
('NJ','New Jersey','New Jersey Division of Fish and Wildlife','https://dep.nj.gov/njfw/fishing/'),
('NM','New Mexico','New Mexico Department of Game and Fish','https://wildlife.dgf.nm.gov/fishing/'),
('NY','New York','New York State Department of Environmental Conservation','https://dec.ny.gov/things-to-do/freshwater-fishing'),
('NC','North Carolina','North Carolina Wildlife Resources Commission','https://www.ncwildlife.gov/fishing'),
('ND','North Dakota','North Dakota Game and Fish Department','https://gf.nd.gov/fishing'),
('OH','Ohio','Ohio Department of Natural Resources, Division of Wildlife','https://ohiodnr.gov/discover-and-learn/safety-conservation/about-ODNR/wildlife/fishing'),
('OK','Oklahoma','Oklahoma Department of Wildlife Conservation','https://www.wildlifedepartment.com/fishing'),
('OR','Oregon','Oregon Department of Fish and Wildlife','https://myodfw.com/recreation-report/fishing-report'),
('PA','Pennsylvania','Pennsylvania Fish and Boat Commission','https://www.pa.gov/agencies/fishandboat/fishing.html'),
('RI','Rhode Island','Rhode Island Department of Environmental Management','https://dem.ri.gov/natural-resources-bureau/fish-wildlife'),
('SC','South Carolina','South Carolina Department of Natural Resources','https://www.dnr.sc.gov/fishing.html'),
('SD','South Dakota','South Dakota Game, Fish and Parks','https://gfp.sd.gov/fishing/'),
('TN','Tennessee','Tennessee Wildlife Resources Agency','https://www.tn.gov/twra/fishing.html'),
('TX','Texas','Texas Parks and Wildlife Department','https://tpwd.texas.gov/regulations/outdoor-annual/fishing'),
('UT','Utah','Utah Division of Wildlife Resources','https://wildlife.utah.gov/fishing.html'),
('VT','Vermont','Vermont Fish and Wildlife Department','https://vtfishandwildlife.com/fish'),
('VA','Virginia','Virginia Department of Wildlife Resources','https://dwr.virginia.gov/fishing/regulations/'),
('WA','Washington','Washington Department of Fish and Wildlife','https://wdfw.wa.gov/fishing/regulations'),
('WV','West Virginia','West Virginia Division of Natural Resources','https://wvdnr.gov/fishing/'),
('WI','Wisconsin','Wisconsin Department of Natural Resources','https://dnr.wisconsin.gov/topic/Fishing'),
('WY','Wyoming','Wyoming Game and Fish Department','https://wgfd.wyo.gov/fishing-boating')
on conflict (state_code) do update set
  state_name = excluded.state_name,
  agency_name = excluded.agency_name,
  agency_url = excluded.agency_url;

-- No fishing limits are seeded here: verified rule records must be transcribed
-- from current official publications and linked to a source record.


-- ============================================================================
-- INCLUDED COMPONENT: 202611260002_regulations_read_permissions.sql
-- ============================================================================

-- FishBound regulations read permissions
-- Run in Supabase SQL Editor for project ubnmhqxitiigsctbsmqy.
-- RLS policies still control which rows are visible.
grant usage on schema public to anon, authenticated;
grant select on table public.regulation_states to anon, authenticated;
grant select on table public.regulation_sources to anon, authenticated;
grant select on table public.regulation_rules to anon, authenticated;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300008_all_50_states_all_116_species_master.sql
-- ============================================================================

-- FishBound all-states / all-species consolidated master SQL
-- Run once in Supabase SQL Editor after the regulation schema and read-permission migrations.
-- Includes current verified rule batches already assembled in FishBound, the separate
-- freshwater and saltwater official-source catalogs, and an 11,600-row species coverage
-- checklist (50 states x 116 guide species x freshwater/saltwater).
--
-- IMPORTANT:
-- The checklist is NOT a substitute for actual regulations. It does not invent seasons,
-- daily bag limits, possession limits, minimum sizes, or applicability. Rows remain
-- needs_review until supported by current official state/federal publications.
-- Some states publish separate freshwater and marine guides; federal ocean rules,
-- emergency orders, and named-water/region exceptions may also apply.
--
-- Consolidated components:
-- 202611300004_all_50_states_regular_rules_master.sql
-- 202611300005_all_50_states_special_region_rules_master.sql
-- 202611300006_freshwater_50_state_master.sql
-- 202611300007_saltwater_50_state_master.sql
--
-- This file is intentionally rerunnable. Do not separately run the four component
-- masters if you are using this consolidated file.

-- FishBound 2026 MASTER: VERIFIED REGULAR / STATEWIDE RULES
-- One consolidated SQL file. Run AFTER the FishBound regulations schema migrations.
-- This file preserves and consolidates the existing verified California, Alabama,
-- Arizona, and Michigan statewide/general rule batches. It does NOT claim that
-- all 50 states or all 116 guide species have complete rule coverage.
-- Other states remain without verified rule rows until their current official
-- publications are transcribed and checked. Do not infer missing limits.
-- Alaska's rules are region/water-specific and are in the separate special/region master.
-- Safe to rerun: included batches use source reuse and/or duplicate checks.
--
-- Existing starter migration 202611300002 is included below; do not run it separately
-- if you run this master file.
--
-- Official publication years: California 2026, Alabama 2026, Arizona 2025-2026
-- (January 2026 amendment), Michigan 2026-2027.
--
-- IMPORTANT: Emergency orders and named-water exceptions can override these baselines.

do $$
declare
  v_state_count integer;
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulations schema migrations first.';
  end if;
  select count(*) into v_state_count from public.regulation_states;
  if v_state_count <> 50 then
    raise exception 'Expected 50 states in regulation_states; found %.', v_state_count;
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260003_california_largemouth_baseline.sql
-- ============================================================================

-- FishBound: California largemouth bass statewide baseline
-- Source: CDFW 2026 Freshwater Sport Fishing Regulations booklet.
-- This inserts only the statewide baseline. Water-specific exceptions still need
-- their own verified records and must be checked in the official booklet.
-- Run once in Supabase SQL Editor.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = '2026 Freshwater Sport Fishing Regulations'
    and regulation_year = 2026
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      '2026 Freshwater Sport Fishing Regulations',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW 2026 freshwater regulations booklet. This source record supports the general statewide black bass baseline only; special-water exceptions must be checked separately.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code = 'CA'
      and species_key = 'largemouth-bass'
      and rule_scope = 'statewide'
      and source_id = v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, season_close, daily_bag_limit,
      minimum_length, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Largemouth Bass',
      'largemouth-bass',
      'statewide',
      'Open all year',
      null,
      '5 fish per day',
      '12 inches total length in lakes, reservoirs and the Sacramento–San Joaquin Delta; no general minimum in rivers, streams, canals and private ponds.',
      'Special regulations, closures, county/district rules and water-specific exceptions may override the statewide baseline. Check the exact water in the current CDFW booklet before keeping fish.',
      jsonb_build_object(
        'applies_under', 'California black bass regulations (includes largemouth bass)',
        'lakes_reservoirs_delta', jsonb_build_object(
          'season', 'Open all year unless a special closure applies',
          'daily_bag_limit', '5 fish',
          'minimum_length', '12 inches total length'
        ),
        'rivers_streams_canals_private_ponds', jsonb_build_object(
          'season', 'Open all year unless a special closure applies',
          'daily_bag_limit', '5 fish',
          'minimum_length', 'No general minimum size'
        ),
        'important', 'This is the statewide baseline only. Special waters and local exceptions can have different seasons, bag limits or size limits.'
      ),
      'California Code of Regulations, Title 14, Section 5.00; CDFW 2026 Freshwater Sport Fishing Regulations booklet.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260004_california_rainbow_trout.sql
-- ============================================================================

-- FishBound: California rainbow trout statewide guidance baseline
-- Source: official CDFW 2026 trout-season announcement.
-- This is general guidance only; seasons, size limits and exceptions vary by water.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW: Get Hooked — Trout Season 2026'
    and regulation_year = 2026
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW: Get Hooked — Trout Season 2026',
      'https://wildlife.ca.gov/News/Archive/get-hooked-trout-season-2026',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW announcement says most lakes, rivers and streams have a 5-trout daily limit and 10-trout possession limit. It explicitly warns that seasons, size limits, bag limits and gear restrictions differ by water and anglers should check the 2026 Freshwater Sport Fishing Regulations.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1
    from public.regulation_rules
    where state_code = 'CA'
      and species_key = 'rainbow-trout'
      and rule_scope = 'statewide'
      and source_id = v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      minimum_length, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Rainbow Trout',
      'rainbow-trout',
      'statewide',
      'Varies by waterbody; check local regulations',
      'Most lakes, rivers and streams: 5 trout per day; exceptions apply',
      'Most lakes, rivers and streams: 10 trout; exceptions apply',
      'Varies by waterbody',
      'CDFW states that seasons, daily bag limits, possession limits, minimum and maximum size limits, and gear restrictions can differ by water. Check the exact waterbody in the current CDFW Freshwater Sport Fishing Regulations before fishing.',
      jsonb_build_object(
        'coverage_note', 'General trout guidance for most California lakes, rivers and streams; not a guarantee for every water.',
        'daily_bag_limit_note', '5 trout per day on most waters; exceptions apply.',
        'possession_limit_note', '10 trout on most waters; exceptions apply.',
        'season_note', 'Opening and closing dates vary by waterbody.',
        'size_note', 'Minimum and maximum size limits vary by waterbody.'
      ),
      'CDFW 2026 trout-season announcement; see the current Freshwater Sport Fishing Regulations for water-specific rules.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260005_california_species_batch_1.sql
-- ============================================================================

-- FishBound: California freshwater species batch 1
-- Source: CDFW 2026 Freshwater Sport Fishing Regulations, updated 2026-07-10.
-- Covers statewide baselines only. Water/district exceptions are called out in each record.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = '2026 Freshwater Sport Fishing Regulations'
    and regulation_year = 2026
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      '2026 Freshwater Sport Fishing Regulations',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW 2026 freshwater regulations booklet, updated July 10, 2026. This batch contains statewide species baselines and notes known district/water exceptions.'
    )
    returning id into v_source_id;
  end if;

  -- Smallmouth and spotted bass are included in California's black bass rules.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='smallmouth-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Smallmouth Bass','smallmouth-bass','statewide','Open all year','5 fish per day',
      '12 inches total length in lakes, reservoirs and the Sacramento–San Joaquin Delta; no general minimum in rivers, streams, canals and private ponds.',
      'California black bass rules include smallmouth bass. Special waters may have different size limits, catch-and-release rules, or closures.',
      jsonb_build_object(
        'lakes_reservoirs_delta',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','12 inches total length'),
        'rivers_streams_canals_private_ponds',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','No general minimum size'),
        'important','Special black bass regulations and water-specific exceptions may override this statewide baseline. Check the exact water in the current CDFW booklet.'
      ),
      'California Code of Regulations, Title 14, Section 5.00; 2026 CDFW Freshwater Sport Fishing Regulations, page 26.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='spotted-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Spotted Bass','spotted-bass','statewide','Open all year','5 fish per day',
      '12 inches total length in lakes, reservoirs and the Sacramento–San Joaquin Delta; no general minimum in rivers, streams, canals and private ponds.',
      'California black bass rules include spotted bass. Special waters may have different size limits, catch-and-release rules, or closures.',
      jsonb_build_object(
        'lakes_reservoirs_delta',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','12 inches total length'),
        'rivers_streams_canals_private_ponds',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','No general minimum size'),
        'important','Special black bass regulations and water-specific exceptions may override this statewide baseline. Check the exact water in the current CDFW booklet.'
      ),
      'California Code of Regulations, Title 14, Section 5.00; 2026 CDFW Freshwater Sport Fishing Regulations, page 26.',
      v_source_id,'verified',now()
    );
  end if;

  -- Channel and blue catfish are covered by the same Catfish and Bullheads rule.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='channel-catfish' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      special_restrictions,rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Channel Catfish','channel-catfish','statewide','Open all year except special closures',
      'No statewide numeric limit; district and water exceptions apply',
      'Some districts and named waters have specific limits. Examples include a 10-fish limit in the Colorado River District and Southern District, with lower limits on certain named lakes.',
      jsonb_build_object(
        'general_rule','Open all year except closures; no general numeric limit for catfish.',
        'regional_exceptions','The Colorado River District and Southern District have 10-fish limits in specified waters. Multiple named lakes and counties have different limits.',
        'important','The exact waterbody and district must be checked before relying on a limit.'
      ),
      'California Code of Regulations, Title 14, Section 5.15; 2026 CDFW Freshwater Sport Fishing Regulations, pages 27–28.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='blue-catfish' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      special_restrictions,rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Blue Catfish','blue-catfish','statewide','Open all year except special closures',
      'No statewide numeric limit; district and water exceptions apply',
      'Blue catfish are included in California''s Catfish and Bullheads rule. Some districts and named waters have specific limits.',
      jsonb_build_object(
        'general_rule','Open all year except closures; no general numeric limit for catfish.',
        'regional_exceptions','The Colorado River District and Southern District have 10-fish limits in specified waters. Multiple named lakes and counties have different limits.',
        'important','The exact waterbody and district must be checked before relying on a limit.'
      ),
      'California Code of Regulations, Title 14, Section 5.15; 2026 CDFW Freshwater Sport Fishing Regulations, pages 27–28.',
      v_source_id,'verified',now()
    );
  end if;

  -- Crappie and bluegill share one combined bag limit with all sunfish and crappie.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='black-crappie' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Black Crappie','black-crappie','statewide','Open all year except district or special closures',
      '25 sunfish and crappie combined per day',
      'No general size limit',
      'The 25-fish limit is shared across all sunfish and crappie species, not 25 of each species. Barrett and Upper Otay Lakes have a zero bag limit; Hodges and El Capitan Lakes have a 10-inch minimum for crappie.',
      jsonb_build_object('combined_limit','25 sunfish and crappie of all species combined','size_limit','No general size limit','exceptions','Barrett and Upper Otay Lakes: zero bag limit for all species. Hodges and El Capitan Lakes: crappie minimum 10 inches total length.','season','All year except district or special closures.'),
      'California Code of Regulations, Title 14, Section 5.82; 2026 CDFW Freshwater Sport Fishing Regulations, page 33.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='white-crappie' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','White Crappie','white-crappie','statewide','Open all year except district or special closures',
      '25 sunfish and crappie combined per day',
      'No general size limit',
      'The 25-fish limit is shared across all sunfish and crappie species, not 25 of each species. Barrett and Upper Otay Lakes have a zero bag limit; Hodges and El Capitan Lakes have a 10-inch minimum for crappie.',
      jsonb_build_object('combined_limit','25 sunfish and crappie of all species combined','size_limit','No general size limit','exceptions','Barrett and Upper Otay Lakes: zero bag limit for all species. Hodges and El Capitan Lakes: crappie minimum 10 inches total length.','season','All year except district or special closures.'),
      'California Code of Regulations, Title 14, Section 5.82; 2026 CDFW Freshwater Sport Fishing Regulations, page 33.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='bluegill' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Bluegill','bluegill','statewide','Open all year except district or special closures',
      '25 sunfish and crappie combined per day',
      'No general size limit',
      'Bluegill share the combined 25-fish limit with all sunfish and crappie species. Barrett and Upper Otay Lakes have a zero bag limit.',
      jsonb_build_object('combined_limit','25 sunfish and crappie of all species combined','size_limit','No general size limit','exceptions','Barrett and Upper Otay Lakes: zero bag limit for all species.','season','All year except district or special closures.'),
      'California Code of Regulations, Title 14, Section 5.82; 2026 CDFW Freshwater Sport Fishing Regulations, page 33.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='striped-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Striped Bass','striped-bass','statewide','Open all year except special closures',
      '2 fish per day',
      '18 inches total length',
      'The Colorado River District, Southern District, and New Hogan, San Antonio, and Santa Margarita Lakes have a 10-fish limit with no minimum size. Striped bass hybrids with white bass are treated as striped bass.',
      jsonb_build_object('general_rule','2 fish per day; 18-inch minimum total length.','exceptions','Colorado River District, Southern District, New Hogan Lake, San Antonio Lake, and Santa Margarita Lake: 10 fish per day with no size limit.','hybrids','Striped bass hybrids with white bass are regulated as striped bass.'),
      'California Code of Regulations, Title 14, Section 5.75; 2026 CDFW Freshwater Sport Fishing Regulations, page 31.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='hybrid-striped-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Hybrid Striped Bass','hybrid-striped-bass','statewide','Open all year except special closures',
      '2 fish per day',
      '18 inches total length',
      'California treats striped bass hybrids with white bass as striped bass. The Colorado River District, Southern District, and New Hogan, San Antonio, and Santa Margarita Lakes have a 10-fish limit with no minimum size.',
      jsonb_build_object('general_rule','2 fish per day; 18-inch minimum total length.','exceptions','Colorado River District, Southern District, New Hogan Lake, San Antonio Lake, and Santa Margarita Lake: 10 fish per day with no size limit.','classification','Striped bass hybrids with white bass are regulated as striped bass.'),
      'California Code of Regulations, Title 14, Section 5.75; 2026 CDFW Freshwater Sport Fishing Regulations, page 31.',
      v_source_id,'verified',now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260006_california_species_batch_2.sql
-- ============================================================================

-- FishBound: California freshwater species batch 2
-- Based on current California Code of Regulations, Title 14, §§ 1.77, 5.15, 5.65, 5.82 and 5.90.
-- Rules below are statewide category rules; named-water and district exceptions are called out.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
  v_species text;
  v_key text;
  v_names text[] := array[
    'Pumpkinseed','pumpkinseed',
    'Redear Sunfish','redear-sunfish',
    'Green Sunfish','green-sunfish',
    'Warmouth','warmouth',
    'Black Bullhead','black-bullhead',
    'Brown Bullhead','brown-bullhead',
    'Flathead Catfish','flathead-catfish',
    'Yellow Bullhead','yellow-bullhead',
    'American Shad','american-shad',
    'White Bass','white-bass'
  ];
  i integer;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'California Code of Regulations, Title 14 — Inland Species Rules (2026)'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Fish and Game Commission / California Department of Fish and Wildlife',
      'California Code of Regulations, Title 14 — Inland Species Rules (2026)',
      'https://wildlife.ca.gov/Regulations/Fishing',
      2026,
      now(),
      'official',
      'verified',
      'Current California inland species provisions: §§ 1.77, 5.15, 5.65, 5.82 and 5.90. Rules are statewide baselines and do not replace district or water-specific exceptions.'
    )
    returning id into v_source_id;
  end if;

  -- Sunfish are expressly defined to include pumpkinseed, redear sunfish,
  -- green sunfish and warmouth; § 5.82 gives one combined limit for sunfish
  -- and crappie of all species.
  for i in 1..4 loop
    v_species := v_names[(i * 2) - 1];
    v_key := v_names[i * 2];
    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA' and species_key=v_key
        and rule_scope='statewide' and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,minimum_length,special_restrictions,
        rule_details,official_reference,source_id,verification_status,verified_at
      ) values (
        'CA',v_species,v_key,'statewide',
        'Open all year except closures listed under district or special regulations',
        '25 sunfish and crappie combined per day',
        'No general size limit',
        'The 25-fish limit is combined across all sunfish and crappie species, not 25 of each species. Barrett and Upper Otay Lakes in San Diego County have a zero bag limit for all species. Hodges and El Capitan Lakes have a 10-inch total-length minimum for crappie.',
        jsonb_build_object(
          'combined_daily_limit','25 sunfish and crappie of all species combined',
          'general_size_limit','No size limit',
          'water_exceptions','Barrett and Upper Otay Lakes (San Diego County): zero bag limit for all species. Hodges and El Capitan Lakes (San Diego County): crappie minimum 10 inches total length.',
          'season','Open all year except closures listed under district or special regulations.',
          'classification','California defines sunfish to include bluegill, green sunfish, redear sunfish, pumpkinseed, warmouth and Sacramento perch.'
        ),
        'California Code of Regulations, Title 14, §§ 1.77 and 5.82.',
        v_source_id,'verified',now()
      );
    end if;
  end loop;

  -- Catfish and bullheads: statewide open season with no general numeric
  -- limit, subject to the extensive exceptions listed in § 5.15.
  for i in 5..8 loop
    v_species := v_names[(i * 2) - 1];
    v_key := v_names[i * 2];
    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA' and species_key=v_key
        and rule_scope='statewide' and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,special_restrictions,rule_details,
        official_reference,source_id,verification_status,verified_at
      ) values (
        'CA',v_species,v_key,'statewide',
        'Open all year except closures listed under special regulations',
        'No statewide numeric limit; district and water exceptions apply',
        'California § 5.15 sets no general numeric limit for bullheads or other catfish, but lists many district and named-water exceptions. Check the exact waterbody before keeping fish.',
        jsonb_build_object(
          'general_rule','Bullheads: no limit. Other catfish: no limit except the waters and bag limits listed in § 5.15.',
          'water_exceptions','The regulation lists district-wide and named-water limits, including 10-fish and 5-fish limits in specified waters. This statewide entry does not replace those exceptions.',
          'season','Open all year except closures listed under special regulations.',
          'important','Check the complete current § 5.15 table for the exact waterbody.'
        ),
        'California Code of Regulations, Title 14, § 5.15.',
        v_source_id,'verified',now()
      );
    end if;
  end loop;

  -- American shad.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='american-shad'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,
      daily_bag_limit,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','American Shad','american-shad','statewide',
      'Open all year except closures listed under special regulations',
      '25 fish per day',
      'Shad may be taken only by angling, except that a dip net may be used in the Valley District.',
      jsonb_build_object(
        'daily_limit','25 fish',
        'methods_of_take','Angling only, except a dip net may be used in the Valley District.',
        'season','Open all year except closures listed under special regulations.'
      ),
      'California Code of Regulations, Title 14, § 5.65.',
      v_source_id,'verified',now()
    );
  end if;

  -- White bass.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='white-bass'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,
      daily_bag_limit,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','White Bass','white-bass','statewide',
      'Open all year',
      'No limit',
      'Live white bass may not be possessed or transported. Except at Lake Nacimiento, any white bass taken must immediately be killed by removing the head or cutting through the gills. At Lake Nacimiento, fish must immediately be released into the water or killed in that manner.',
      jsonb_build_object(
        'daily_limit','No limit',
        'live_fish_rule','No live white bass may be possessed or transported.',
        'general_handling_rule','Any white bass taken must immediately be killed by removing the head or cutting through the gills.',
        'lake_nacimiento_exception','At Lake Nacimiento (San Luis Obispo County), any white bass taken must immediately be released into the water or killed by removing the head or cutting through the gills.',
        'season','Open all year.'
      ),
      'California Code of Regulations, Title 14, § 5.90.',
      v_source_id,'verified',now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260007_california_sturgeon_rules.sql
-- ============================================================================

-- FishBound: California sturgeon regulations batch
-- Source: California Department of Fish and Wildlife, Sturgeon Report Card and Regulations.
-- White Sturgeon is catch-and-release only. Green Sturgeon take is prohibited.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW Sturgeon Report Card and Regulations (2026)'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW Sturgeon Report Card and Regulations (2026)',
      'https://wildlife.ca.gov/Conservation/Fishes/Sturgeon/Report-Card',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW sturgeon rules: White Sturgeon catch-and-release only; Green Sturgeon take prohibited. Check current area closures and report-card requirements before fishing.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='white-sturgeon'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      gear_restrictions, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'White Sturgeon',
      'white-sturgeon',
      'statewide',
      'Catch-and-release only; subject to area closures and other restrictions',
      'No harvest — all White Sturgeon must be released',
      'No sturgeon may be kept',
      'Only one single-point, single-shank, barbless hook may be used. No trolling, snagging, gaffing, or snaring. Hook-gap restrictions apply in some inland waters.',
      'A Sturgeon Fishing Report Card is required. White Sturgeon larger than 60 inches fork length must not be removed from the water. White Sturgeon must voluntarily take bait or lure inside the mouth. Area closures apply.',
      jsonb_build_object(
        'harvest','Catch-and-release only. No White Sturgeon may be kept.',
        'report_card','A Sturgeon Fishing Report Card is required for anyone fishing for White Sturgeon in California waters.',
        'handling','White Sturgeon larger than 60 inches fork length must not be removed from the water.',
        'hook_rule','Only one single-point, single-shank, barbless hook may be used.',
        'other_gear_rules','No trolling, snagging, gaffing, or snaring. Hook-gap restrictions apply in some inland waters.',
        'area_restrictions','Area closures apply. Consult current CDFW sturgeon regulations and maps before fishing.'
      ),
      'California Department of Fish and Wildlife, Sturgeon Report Card — Regulations at a glance.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='green-sturgeon'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Green Sturgeon',
      'green-sturgeon',
      'statewide',
      'Take is prohibited year-round',
      'Zero — take is prohibited',
      'Zero — possession is prohibited',
      'Green Sturgeon are federally listed as threatened. Any Green Sturgeon caught must remain in the water and be released immediately. It is illegal to fish for Green Sturgeon in California.',
      jsonb_build_object(
        'take','Take is prohibited. It is illegal to fish for Green Sturgeon in California.',
        'handling','Any Green Sturgeon caught must be kept in the water and released immediately.',
        'daily_limit','Zero. No Green Sturgeon may be kept.',
        'possession','Possession is prohibited.'
      ),
      'California Department of Fish and Wildlife, Sturgeon Report Card — Species Restrictions.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260008_california_species_batch_3.sql
-- ============================================================================

-- FishBound: California freshwater species batch 3
-- Source: CDFW 2026 Freshwater Sport Fishing Regulations, updated July 10, 2026.
-- Sections 5.37, 5.50 and 5.51. Water-specific and district exceptions remain applicable.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026,
      now(),
      'official',
      'verified',
      'Official 2026 California Freshwater Sport Fishing Regulations booklet, updated July 10, 2026. Species provisions in Title 14 CCR §§ 5.37, 5.50 and 5.51.'
    )
    returning id into v_source_id;
  end if;

  -- Grass Carp: prohibited from take and possession except for the
  -- specifically described Sacramento River drainage exception.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='grass-carp'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Grass Carp',
      'grass-carp',
      'statewide',
      'No take or possession at any time, except for the specific Siskiyou and Shasta County exception',
      'Zero, except under the specific Siskiyou and Shasta County exception',
      'Possession prohibited except under the specific Siskiyou and Shasta County exception',
      'In any waters within the Sacramento River drainage above and including Lake Shasta in Siskiyou and Shasta Counties, any grass carp taken must be killed immediately by removing the head and retained by the angler. The angler must notify CDFW as soon as possible and no later than 24 hours after taking the fish.',
      jsonb_build_object(
        'general_rule','No grass carp may be taken or possessed at any time. Any grass carp inadvertently taken must be immediately returned unharmed to the water.',
        'specific_exception','In Siskiyou and Shasta Counties, in any waters within the Sacramento River drainage above and including Lake Shasta, all grass carp taken must be killed immediately by removing the head and retained by the angler.',
        'notification','For the stated Siskiyou and Shasta County exception, notify CDFW at 1-530-225-2278 as soon as possible and no later than 24 hours after taking and possessing a grass carp.',
        'scope_note','This is a narrow geographic exception. Confirm the exact waterbody and current CDFW instructions before relying on it.'
      ),
      'California Code of Regulations, Title 14, § 5.37(a)-(b), 2026 Freshwater Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  -- Mountain Whitefish: only open when trout may be taken in that water;
  -- five-fish limit.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='mountain-whitefish'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Mountain Whitefish',
      'mountain-whitefish',
      'statewide',
      'May be taken only in waters and during periods when trout may be taken',
      '5 fish',
      '5 fish',
      'Mountain whitefish may not be taken in any water except when trout may be taken in that water. Check the exact waterbody for trout season and special restrictions.',
      jsonb_build_object(
        'season','No mountain whitefish may be taken in any water except when trout may be taken in that water.',
        'daily_limit','5 fish',
        'possession_limit','5 fish',
        'water_specific_rules','The applicable trout season and any special waterbody restrictions determine when mountain whitefish may be taken.'
      ),
      'California Code of Regulations, Title 14, § 5.50, 2026 Freshwater Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  -- Northern Pike: all fish taken must be killed, retained and reported.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='northern-pike'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Northern Pike',
      'northern-pike',
      'statewide',
      'Any northern pike taken is subject to mandatory removal and reporting requirements',
      'No numeric bag limit stated in § 5.51; mandatory kill, retain and report rules apply',
      'No numeric possession limit stated in § 5.51; fish taken must be retained for CDFW',
      'No northern pike, dead or alive, may be released into any water. All northern pike taken must be killed immediately by removing the head and retained by the angler. Notify CDFW as soon as possible and no later than 24 hours after taking the fish. Maintain the head and body refrigerated or frozen whenever possible until CDFW collects it.',
      jsonb_build_object(
        'release_rule','No northern pike, dead or alive, may be released into any water at any time.',
        'required_action','All northern pike taken must be killed immediately by removing the head and retained by the angler.',
        'notification','Notify CDFW through CalTIP at 1-888-DFW-CALTIP as soon as possible and no later than 24 hours after taking and possessing a northern pike.',
        'storage','Keep the head and body refrigerated or frozen whenever possible until CDFW collects the fish.',
        'limit_note','Section 5.51 states mandatory handling, retention and reporting requirements; it does not state a numeric daily bag or possession limit.'
      ),
      'California Code of Regulations, Title 14, § 5.51, 2026 Freshwater Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;

-- ============================================================================
-- Consolidated from 202611260009_california_ocean_species_batch_1.sql
-- ============================================================================

-- FishBound: California ocean species batch 1
-- Source: CDFW 2026 Ocean Sport Fishing Regulations, updated July 17, 2026.
-- Safe to run more than once. Regional seasons and limits are stated explicitly.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 1'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 1',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=239985',
      2026,
      now(),
      'official',
      'verified',
      'Official 2026 California Ocean Sport Fishing Regulations booklet, last updated July 17, 2026. California Halibut and Pacific Halibut rules include regional season or bag-limit differences.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='california-halibut'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit, minimum_length,
      special_restrictions, rule_details, official_reference,
      source_id, verification_status, verified_at
    ) values (
      'CA',
      'California Halibut',
      'california-halibut',
      'statewide',
      'Open year-round',
      'North of Point Sur: 2 fish. South of Point Sur: 5 fish.',
      'North of Point Sur: 2 fish. South of Point Sur: 5 fish.',
      '22 inches total length',
      'Bag and possession limits differ at Point Sur, Monterey County. Check current local closures and marine protected area restrictions.',
      jsonb_build_object(
        'season','Open year-round.',
        'daily_bag_limit','North of Point Sur, Monterey County: 2 fish. South of Point Sur: 5 fish.',
        'possession_limit','North of Point Sur: 2 fish. South of Point Sur: 5 fish.',
        'minimum_size','22 inches total length.',
        'regional_note','Point Sur is the boundary between the northern and southern bag-limit areas. Marine protected area and local restrictions still apply.'
      ),
      'CDFW 2026 Ocean Sport Fishing Regulations; current regional ocean regulation summaries.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='pacific-halibut'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit, minimum_length,
      gear_restrictions, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Pacific Halibut',
      'pacific-halibut',
      'statewide',
      '2026 season: April 1-November 15 north of Point Arena; April 1-December 31 south of Point Arena, or until the quota is reached, whichever occurs first.',
      '1 fish',
      '1 fish',
      'No minimum size limit',
      'When angling, no more than one line with two hooks attached may be used. A harpoon, gaff, or net may assist with a fish legally caught by angling, subject to additional restrictions.',
      'Season dates differ north and south of Point Arena, Mendocino County. The southern season may close earlier if the quota is reached. Check CDFW for in-season closure notices before fishing.',
      jsonb_build_object(
        'season','North of Point Arena: April 1 through November 15, 2026. South of Point Arena: April 1 through December 31, 2026, or until the quota is reached, whichever occurs first.',
        'daily_bag_limit','1 fish.',
        'possession_limit','1 fish.',
        'minimum_size','No minimum size limit.',
        'gear','When angling, no more than one line with two hooks attached may be used.',
        'regional_note','Point Arena, Mendocino County, separates the northern and southern season areas. Check current CDFW in-season closure notices.'
      ),
      'CDFW Pacific Halibut Regulations and 2026 Ocean Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;

-- ============================================================================
-- Consolidated from 202611260010_california_ocean_species_batch_2.sql
-- ============================================================================

-- FishBound: California ocean species batch 2
-- Official sources: CDFW 2026 Ocean Sport Fishing Regulations and current groundfish/regional summaries.
-- Groundfish rules are subject to in-season changes, management-area seasons, depth restrictions,
-- marine protected areas, and species-specific exceptions. Check the current CDFW map before fishing.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 2'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 2',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=239985',
      2026,
      now(),
      'official',
      'verified',
      'Official 2026 Ocean Sport Fishing Regulations, last updated July 17, 2026, supplemented by CDFW groundfish and regional summaries current in November 2026. Groundfish seasons and depth restrictions vary by management area and may change in-season.'
    )
    returning id into v_source_id;
  end if;

  -- Lingcod: statewide bag and size limits; season/depth rules vary by area.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='lingcod' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Lingcod','lingcod','statewide',
      'Season and depth restrictions vary by Groundfish Management Area. In 2026, many areas are closed January 1-March 31; the Southern Management Area has additional quarterly depth restrictions.',
      '2 fish',
      '2 fish',
      '22 inches total length',
      'When lingcod are aboard or in possession, only one line with no more than two hooks may be used. Vessel anglers must have a descending device when taking or possessing federal groundfish.',
      'Groundfish Management Area seasons, depth boundaries, and marine protected area closures apply. Check the current CDFW groundfish summary and interactive map for the exact fishing location. Lingcod fillets must retain the entire skin and be at least 14 inches long.',
      jsonb_build_object(
        'daily_bag_limit','2 fish',
        'possession_limit','2 fish',
        'minimum_size','22 inches total length',
        'season_and_depth','Varies by Groundfish Management Area. In 2026 many areas are closed January 1-March 31. Southern Management Area has additional seasonal depth restrictions.',
        'gear','Only one line with no more than two hooks when lingcod are aboard or in possession. Descending device required for federal groundfish from a vessel.',
        'fillet_rule','Fillets must be at least 14 inches long and retain the entire skin.',
        'check_before_fishing','Consult current CDFW groundfish area summary and interactive map for in-season changes, depth boundaries and MPAs.'
      ),
      'Title 14 CCR §§ 27.20, 27.25-27.50, 27.65, 28.27; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- Rockfish: combined RCG complex daily limit and species exceptions.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='rockfish' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Rockfish','rockfish','statewide',
      'Season and depth restrictions vary by Groundfish Management Area and species group; closures and in-season changes apply.',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      'No general minimum size limit',
      'Only one line with no more than two hooks when rockfish are aboard or in possession. A descending device is required when taking or possessing federal groundfish from a vessel.',
      'RCG means rockfish, cabezon and greenlings combined. Copper rockfish: 1 fish. Vermilion/sunset rockfish: 4 combined in the Northern Management Area and 2 combined elsewhere. Canary rockfish: 2. Bronzespotted, cowcod, quillback and yelloweye rockfish may not be retained. Groundfish seasons, depth boundaries and MPAs apply.',
      jsonb_build_object(
        'combined_daily_limit','10 rockfish, cabezon and greenlings combined, subject to species exceptions',
        'special_limits','Copper rockfish: 1. Vermilion/sunset rockfish: 4 combined in Northern Management Area; 2 combined in all other areas. Canary rockfish: 2.',
        'prohibited_species','Bronzespotted rockfish, cowcod, quillback rockfish and yelloweye rockfish: zero retention; may not be taken or possessed.',
        'minimum_size','No general minimum size for rockfish.',
        'season_and_depth','Varies by Groundfish Management Area, species group, depth and in-season changes.',
        'gear','Only one line with no more than two hooks when rockfish are aboard or in possession. Descending device required from a vessel.',
        'important','RCG limit is shared with cabezon and greenlings; it is not a separate 10-fish allowance for each group.'
      ),
      'Title 14 CCR §§ 1.91, 27.20, 27.25-27.50, 28.55; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- Cabezon: included in RCG combined limit.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='cabezon' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Cabezon','cabezon','statewide',
      'Season and depth restrictions vary by Groundfish Management Area; shore-based anglers and divers have specified exemptions.',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      'No general minimum size limit',
      'Only one line with no more than two hooks when cabezon are aboard or in possession. Descending device requirements apply to vessel fishing for federal groundfish.',
      'Cabezon shares the RCG limit with all rockfish and greenlings. Regional season/depth rules and MPAs apply. Fillets must retain the entire skin.',
      jsonb_build_object(
        'combined_daily_limit','10 rockfish, cabezon and greenlings combined, subject to species exceptions',
        'minimum_size','No general minimum size limit.',
        'season_and_depth','Varies by Groundfish Management Area; check current CDFW summary and interactive map.',
        'gear','Only one line with no more than two hooks when cabezon are aboard or in possession.',
        'fillet_rule','Fillets must retain the entire skin.',
        'important','The RCG limit is shared with rockfish and greenlings.'
      ),
      'Title 14 CCR §§ 27.20, 27.25-27.50, 28.28; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- Kelp Greenling: included in RCG combined limit.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='kelp-greenling' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Kelp Greenling','kelp-greenling','statewide',
      'Season and depth restrictions vary by Groundfish Management Area; check current CDFW area rules.',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      'No general minimum size limit',
      'Only one line with no more than two hooks when greenlings of genus Hexagrammos are aboard or in possession. Descending device requirements apply to vessel fishing for federal groundfish.',
      'Kelp greenling shares the RCG limit with rockfish and cabezon. Regional season/depth rules and MPAs apply. Fillets must retain the entire skin.',
      jsonb_build_object(
        'combined_daily_limit','10 rockfish, cabezon and greenlings combined, subject to species exceptions',
        'minimum_size','No general minimum size limit.',
        'season_and_depth','Varies by Groundfish Management Area; check current CDFW summary and interactive map.',
        'gear','Only one line with no more than two hooks when greenlings of genus Hexagrammos are aboard or in possession.',
        'fillet_rule','Fillets must retain the entire skin.',
        'important','The RCG limit is shared with rockfish and cabezon.'
      ),
      'Title 14 CCR §§ 27.20, 27.25-27.50, 28.29; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- White Seabass.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='white-seabass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','White Seabass','white-seabass','statewide',
      'Open year-round',
      '3 fish; only 1 fish south of Point Conception from March 15 through June 15',
      '3 fish; only 1 fish south of Point Conception from March 15 through June 15',
      '28 inches total length or 20.5 inches alternate length',
      'The reduced one-fish limit applies south of Point Conception between March 15 and June 15. Fillets must be at least 19 inches long and retain a one-inch square patch of silver skin.',
      jsonb_build_object(
        'season','Open year-round.',
        'daily_bag_limit','3 fish, except only 1 fish may be taken south of Point Conception from March 15 through June 15.',
        'possession_limit','Same as daily bag limit.',
        'minimum_size','28 inches total length or 20.5 inches alternate length.',
        'fillet_rule','Fillets at least 19 inches long with a one-inch square patch of silver skin.'
      ),
      'Title 14 CCR § 28.35 and § 27.65; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- California Sheephead.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='california-sheephead' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','California Sheephead','california-sheephead','statewide',
      '2026: Open year-round for divers and shore-based anglers. Boat-based fishery open March 1 through December 31.',
      '2 fish',
      '2 fish',
      '12 inches total length',
      'Boat-based fishing is closed January 1 through February 28, 2026. Divers and shore-based anglers may fish year-round. Fillets must be at least 6.75 inches long and retain the entire skin.',
      jsonb_build_object(
        'season','2026: Divers and shore-based anglers: year-round. Boat-based anglers: March 1 through December 31.',
        'daily_bag_limit','2 fish.',
        'possession_limit','2 fish.',
        'minimum_size','12 inches total length.',
        'fillet_rule','Fillets at least 6.75 inches long with the entire skin attached.',
        'important','The season differs by fishing method. Confirm current CDFW updates before fishing.'
      ),
      'Title 14 CCR § 28.29 and § 27.65; CDFW 2026 Central and Southern Region summaries.',
      v_source_id,'verified',now()
    );
  end if;

  -- Pacific Sanddab: no individual daily bag limit; no limit species exception.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='pacific-sanddab' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Pacific Sanddab','pacific-sanddab','statewide',
      'Open year-round at all depths, subject to area closures and marine protected areas.',
      'No species-specific daily bag limit',
      'No species-specific possession limit',
      'No minimum size limit stated',
      'Pacific sanddab is listed among species with no individual daily bag limit. Marine protected areas and other location closures still apply.',
      jsonb_build_object(
        'season','Open year-round at all depths, subject to area closures and MPAs.',
        'daily_bag_limit','No species-specific daily bag limit.',
        'possession_limit','No species-specific possession limit.',
        'minimum_size','No minimum size limit stated.',
        'general_note','Species with no daily bag limit are not counted toward the general boat limit.'
      ),
      'Title 14 CCR §§ 27.56 and 27.60(b); CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- English Sole: default ocean finfish limits apply; no special species limit shown.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='english-sole' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','English Sole','english-sole','statewide',
      'No species-specific closed season listed; groundfish area restrictions and closures apply.',
      'Included in the general limit of 20 finfish combined, with no more than 10 of any one species',
      'Included in the general limit of 20 finfish combined, with no more than 10 of any one species',
      'No species-specific minimum size limit listed',
      'English sole is a groundfish species. Check current groundfish management area seasons, depth restrictions, marine protected areas and any in-season changes.',
      jsonb_build_object(
        'daily_bag_limit','General ocean finfish limit: 20 finfish combined, with no more than 10 of any one species.',
        'possession_limit','General ocean finfish limit: 20 finfish combined, with no more than 10 of any one species.',
        'minimum_size','No species-specific minimum size limit listed in the CDFW summary.',
        'season_and_depth','Groundfish management area seasons and depth restrictions apply; check current CDFW map.',
        'classification','English sole is included in the federally managed groundfish complex.'
      ),
      'Title 14 CCR §§ 27.20, 27.60 and 27.65; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- California Barracuda.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='california-barracuda' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','California Barracuda','california-barracuda','statewide',
      'Open year-round',
      '10 fish, included within the general 20-finfish combined limit',
      '10 fish, included within the general 20-finfish combined limit',
      '28 inches total length',
      'Barracuda fillets must be at least 17 inches long and retain a one-inch square patch of silver skin.',
      jsonb_build_object(
        'season','Open year-round.',
        'daily_bag_limit','10 fish as part of the 20-finfish general bag limit.',
        'possession_limit','10 fish as part of the 20-finfish general bag limit.',
        'minimum_size','28 inches total length.',
        'fillet_rule','Fillets at least 17 inches long with a one-inch square patch of silver skin.'
      ),
      'Title 14 CCR §§ 27.60 and 28.25; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- Leopard Shark.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='leopard-shark' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Leopard Shark','leopard-shark','statewide',
      'Open year-round at all depths, except Groundfish Exclusion Areas where take and possession are prohibited.',
      '3 fish',
      '3 fish',
      '36 inches total length',
      'Take and possession are prohibited in Groundfish Exclusion Areas. In-season changes may occur. Check the current CDFW interactive map.',
      jsonb_build_object(
        'season','Open year-round at all depths except Groundfish Exclusion Areas.',
        'daily_bag_limit','3 fish.',
        'possession_limit','3 fish.',
        'minimum_size','36 inches total length.',
        'area_restrictions','No take or possession in Groundfish Exclusion Areas.',
        'in_season_changes','CDFW may change these rules in-season; check current regulations before fishing.'
      ),
      'Title 14 CCR § 28.56; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;
end $$;

-- ============================================================================
-- Consolidated from 202611260011_california_ocean_species_batch_3.sql
-- ============================================================================

-- FishBound: California ocean species batch 3 (30 species)
-- Source: CDFW 2026 Ocean Sport Fishing Regulations, Title 14 CCR §§27.56 and 27.60.
-- General ocean rules apply only in California's Ocean/San Francisco Bay District.
-- Species with specific exceptions, in-season changes, or special regional rules must be checked
-- against the linked CDFW regulations before fishing. This batch intentionally does not invent
-- species-specific size limits or seasons.
do $$
declare
  v_source_id uuid;
  r record;
  v_unlimited text[] := array[
    'jacksmelt','northern-anchovy','pacific-mackerel','pacific-sardine',
    'queenfish','pacific-staghorn-sculpin'
  ];
  v_species jsonb := '[
    ["Jacksmelt","jacksmelt"],
    ["Northern Anchovy","northern-anchovy"],
    ["Pacific Mackerel","pacific-mackerel"],
    ["Pacific Sardine","pacific-sardine"],
    ["Queenfish","queenfish"],
    ["Pacific Staghorn Sculpin","pacific-staghorn-sculpin"],
    ["Opaleye","opaleye"],
    ["Black Perch","black-perch"],
    ["California Corbina","california-corbina"],
    ["Spotfin Croaker","spotfin-croaker"],
    ["Bluefish","bluefish"],
    ["Atlantic Mackerel","atlantic-mackerel"],
    ["Atlantic Cod","atlantic-cod"],
    ["Haddock","haddock"],
    ["Pollock","pollock"],
    ["Wahoo","wahoo"],
    ["Mahi-Mahi","mahi-mahi"],
    ["Pacific Tomcod","pacific-tomcod"],
    ["Albacore Tuna","albacore-tuna"],
    ["Yellowfin Tuna","yellowfin-tuna"],
    ["Atlantic Bluefin Tuna","atlantic-bluefin-tuna"],
    ["Pacific Bonito","pacific-bonito"],
    ["Yellowtail Amberjack","yellowtail-amberjack"],
    ["Swordfish","swordfish"],
    ["Blue Marlin","blue-marlin"],
    ["Striped Marlin","striped-marlin"],
    ["Sailfish","sailfish"],
    ["Pacific Herring","pacific-herring"],
    ["Sablefish","sablefish"],
    ["Pacific Cod","pacific-cod"]
  ]'::jsonb;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3'
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'CA','California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3',
      'https://wildlife.ca.gov/Fishing/Ocean/Regulations/Sport-Fishing/General-Ocean-Fishing-Regs',
      2026,now(),'official','verified',
      'General ocean finfish provisions, Title 14 CCR §§27.56 and 27.60, checked November 26, 2026. Species-specific regulations and in-season changes override these general provisions. Confirm exact species and location on the current CDFW regulations page.'
    ) returning id into v_source_id;
  end if;

  for r in select value->>0 as species_name, value->>1 as species_key from jsonb_array_elements(v_species)
  loop
    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA' and species_key=r.species_key
        and rule_scope='statewide' and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,possession_limit,minimum_length,
        special_restrictions,rule_details,official_reference,
        source_id,verification_status,verified_at
      ) values (
        'CA',r.species_name,r.species_key,'statewide',
        'General ocean rule: open year-round unless a species-specific season, area closure, or in-season restriction applies.',
        case when r.species_key = any(v_unlimited)
          then 'No daily bag limit under Title 14 CCR §27.60(b).'
          else 'General limit: 20 finfish combined across all species, with no more than 10 of this species per person, unless a species-specific rule applies.'
        end,
        case when r.species_key = any(v_unlimited)
          then 'No daily bag limit under Title 14 CCR §27.60(b).'
          else 'General limit: 20 finfish combined across all species, with no more than 10 of this species per person, unless a species-specific rule applies.'
        end,
        'No general minimum size under §27.56; species-specific size limits may override.',
        'These are general ocean-district rules, not freshwater rules. Some species in this batch have additional federal, species-specific, seasonal, or regional restrictions. Check the current CDFW species page and location-based rules before fishing.',
        jsonb_build_object(
          'regulation_basis','California Title 14 CCR §§27.56 and 27.60.',
          'daily_bag_limit',case when r.species_key = any(v_unlimited)
            then 'No daily bag limit under §27.60(b).'
            else '20 finfish combined; no more than 10 of any one species, unless a specific rule applies.'
          end,
          'season_and_size','General rule: no closed season or minimum size unless a specific regulation provides otherwise.',
          'important','This record summarizes the general ocean rule only. Species-specific regulations, federal rules, marine protected areas, and in-season changes take precedence. Confirm the exact species and fishing location with CDFW.',
          'official_check','https://wildlife.ca.gov/Fishing/Ocean/Regulations/Sport-Fishing/General-Ocean-Fishing-Regs'
        ),
        'Title 14 CCR §§27.56 and 27.60; CDFW 2026 Ocean Sport Fishing Regulations.',
        v_source_id,'verified',now()
      );
    end if;
  end loop;
end $$;

-- ============================================================================
-- Consolidated from 202611260011_california_species_batch_3.sql
-- ============================================================================

-- FishBound: California species batch 3 (30 species)
-- Official sources: CDFW 2026 Freshwater Sport Fishing Regulations (updated July 10, 2026)
-- and 2026 Ocean Sport Fishing Regulations (updated July 17, 2026).
-- Water-specific exceptions and in-season changes still apply.
-- Safe to run more than once.

do $$
declare
  v_fresh_source_id uuid;
  v_ocean_source_id uuid;
  r record;
  v_source_id uuid;
begin
  select id into v_fresh_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3'
  order by created_at desc limit 1;

  if v_fresh_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026, now(), 'official', 'verified',
      'Official 2026 Freshwater Sport Fishing Regulations, updated July 10, 2026. Water-specific regulations in Sections 7.40 and 7.50 and later in-season changes can override statewide summaries.'
    ) returning id into v_fresh_source_id;
  end if;

  select id into v_ocean_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3'
  order by created_at desc limit 1;

  if v_ocean_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=239985',
      2026, now(), 'official', 'verified',
      'Official 2026 Ocean Sport Fishing Regulations, last updated July 17, 2026. Ocean rules may change in-season; groundfish management areas, marine protected areas and regional exceptions apply.'
    ) returning id into v_ocean_source_id;
  end if;

  for r in
    select * from (values
      ('fresh','Brown Trout','brown-trout','Open all year in inland lakes, reservoirs and ponds. Streams and rivers generally open from the last Saturday in April through November 15; November 16 through the Friday before opening has a zero-trout limit.','5 trout daily in lakes/reservoirs; 5 trout daily during the general stream season','10 trout in possession','No statewide minimum size in the general trout rule','Check Sections 7.40 and 7.50 for water-specific seasons, limits, size and gear rules. Brown trout count toward the combined trout limit with rainbow, golden and cutthroat trout.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily in lakes, reservoirs and ponds; 5 during the general stream season","possession_limit":"10 trout","season":"Lakes/reservoirs/ponds: year-round. General streams/rivers: last Saturday in April-November 15; zero-trout limit during the closed period.","minimum_size":"No general statewide minimum size in §5.85.","combined_limit":"Brown trout count toward the combined trout limit with other trout species.","waterbody_exceptions":"Sections 7.40 and 7.50 may set different rules for individual waters."}'::jsonb),
      ('fresh','Walleye','walleye','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific limit under §5.95.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Yellow Perch','yellow-perch','All year, except for closures listed under district or special regulations.','No limit','No limit','No size limit listed','Check district and water-specific closures.','T14 CCR §5.91.',
       '{"daily_bag_limit":"No limit.","possession_limit":"No limit specified.","season":"All year except district or special-regulation closures.","minimum_size":"No size limit listed."}'::jsonb),
      ('fresh','Kokanee Salmon','kokanee-salmon','All year.','5 fish daily; 10 fish in possession','10 fish','No size limit','Bucks Lake, New Bullards Bar Reservoir, Pardee Lake and Trinity Lake: 10 daily and 20 in possession.','T14 CCR §5.41.',
       '{"daily_bag_limit":"5 fish daily.","possession_limit":"10 fish.","minimum_size":"No size limit.","season":"All year.","waterbody_exceptions":"Bucks Lake, New Bullards Bar Reservoir, Pardee Lake and Trinity Lake: 10 daily and 20 in possession."}'::jsonb),
      ('fresh','Lake Trout','lake-trout','General trout seasons apply; lakes, reservoirs and ponds are generally open year-round.','Included in the general trout limit: 5 daily','10 trout in possession','No general statewide minimum size in the general trout rule','Lake trout are treated under the general trout rules; water-specific exceptions in Sections 7.40 and 7.50 may override.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily under the general lake/reservoir trout rule.","possession_limit":"10 trout.","season":"Inland lakes/reservoirs/ponds generally year-round; stream rules differ.","minimum_size":"No general statewide minimum size in §5.85.","waterbody_exceptions":"Check Sections 7.40 and 7.50 for the exact water."}'::jsonb),
      ('fresh','Shoal Bass','shoal-bass','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific limit under §5.95.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Redeye Bass','redeye-bass','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Common Carp','common-carp','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Bighead Carp','bighead-carp','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Freshwater Drum','freshwater-drum','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Bowfin','bowfin','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Longnose Gar','longnose-gar','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Alewife','alewife','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Blueback Herring','blueback-herring','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','American Eel','american-eel','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Brook Trout','brook-trout','All year, except Red Lake (Alpine County) and waters listed in Section 7.50 have exceptions.','10 brook trout under 10 inches, in addition to the statewide trout daily limit','10 brook trout under 10 inches, in addition to the statewide trout possession limit','Brook trout retained under the special allowance must be less than 10 inches total length','Brook trout limits are cumulative with the statewide trout limit; special-water exceptions apply.','T14 CCR §5.84 and §5.85; Section 7.50.',
       '{"daily_bag_limit":"10 brook trout less than 10 inches, in addition to the statewide trout daily bag limit.","possession_limit":"10 brook trout less than 10 inches, in addition to the statewide trout possession limit.","minimum_size":"The special brook trout allowance is for fish less than 10 inches total length.","season":"All year, subject to listed exceptions.","exceptions":"Red Lake (Alpine County) and all waters listed in Section 7.50 are exceptions.","combined_limit":"Brook trout limits are cumulative with statewide trout limits."}'::jsonb),
      ('fresh','Cutthroat Trout','cutthroat-trout','Open all year in inland lakes, reservoirs and ponds. General streams and rivers open from the last Saturday in April through November 15; zero-trout limit during the closed period.','5 trout daily under the general statewide trout rule','10 trout in possession','No general statewide minimum size in §5.85','Cutthroat trout count toward the combined trout limit. Water-specific rules can set different limits, minimum sizes or catch-and-release requirements.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily under the general statewide trout rule.","possession_limit":"10 trout.","season":"Lakes/reservoirs/ponds: year-round. General streams/rivers: last Saturday in April-November 15; zero-trout limit during the closed period.","minimum_size":"No general statewide minimum size in §5.85.","combined_limit":"Cutthroat trout count toward the combined trout limit.","waterbody_exceptions":"Sections 7.40 and 7.50 may set different limits, size rules or catch-and-release rules."}'::jsonb),
      ('fresh','Golden Trout','golden-trout','Open all year in inland lakes, reservoirs and ponds. General streams and rivers open from the last Saturday in April through November 15; zero-trout limit during the closed period.','5 trout daily under the general statewide trout rule','10 trout in possession','No general statewide minimum size in §5.85','Golden trout count toward the combined trout limit. Water-specific rules can set different limits, minimum sizes or catch-and-release requirements.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily under the general statewide trout rule.","possession_limit":"10 trout.","season":"Lakes/reservoirs/ponds: year-round. General streams/rivers: last Saturday in April-November 15; zero-trout limit during the closed period.","minimum_size":"No general statewide minimum size in §5.85.","combined_limit":"Golden trout count toward the combined trout limit.","waterbody_exceptions":"Sections 7.40 and 7.50 may set different limits, size rules or catch-and-release rules."}'::jsonb),
      ('fresh','Sockeye Salmon','sockeye-salmon','Salmon seasons and retention rules are waterbody-specific; consult the current Section 7.40 regulations for the exact river or lake.','Varies by waterbody and season; no single statewide daily limit','Varies by waterbody and season','Varies by waterbody and season','Do not rely on a statewide number for salmon. Check the exact waterbody in Section 7.40 and any in-season CDFW updates before fishing.','T14 CCR §§1.73, 5.89 and 7.40; CDFW 2026 Freshwater Sport Fishing Regulations.',
       '{"daily_bag_limit":"Varies by waterbody and season; no single statewide daily limit.","possession_limit":"Varies by waterbody and season.","season":"Waterbody-specific under Section 7.40 and district regulations.","minimum_size":"Waterbody-specific.","important":"Select the exact river or lake and check current CDFW in-season updates. Salmon rules must not be guessed from a statewide summary."}'::jsonb),
      ('fresh','Coho Salmon','coho-salmon','Inland salmon seasons and retention rules are waterbody-specific. Take of coho salmon is prohibited in ocean waters.','Varies by inland waterbody; prohibited in ocean waters','Varies by inland waterbody; prohibited in ocean waters','Varies by inland waterbody','Check the exact inland waterbody under Section 7.40 and current in-season updates. Coho salmon may not be taken or possessed in ocean waters.','T14 CCR §§1.73, 5.89 and 7.40; CDFW 2026 Ocean Sport Fishing Regulations.',
       '{"daily_bag_limit":"Inland: varies by waterbody and season. Ocean: zero; take prohibited.","possession_limit":"Inland: varies by waterbody and season. Ocean: zero; possession prohibited.","season":"Inland seasons are waterbody-specific. Coho salmon are prohibited in ocean waters.","important":"Check exact inland waterbody and current CDFW in-season updates."}'::jsonb),
      ('fresh','Chum Salmon','chum-salmon','Salmon seasons and retention rules are waterbody-specific; consult the current Section 7.40 regulations for the exact river or lake.','Varies by waterbody and season; no single statewide daily limit','Varies by waterbody and season','Varies by waterbody and season','Do not rely on a statewide number for salmon. Check the exact waterbody in Section 7.40 and any in-season CDFW updates before fishing.','T14 CCR §§1.73, 5.89 and 7.40.',
       '{"daily_bag_limit":"Varies by waterbody and season; no single statewide daily limit.","possession_limit":"Varies by waterbody and season.","season":"Waterbody-specific under Section 7.40 and district regulations.","minimum_size":"Waterbody-specific.","important":"Select the exact river or lake and check current CDFW in-season updates."}'::jsonb),
      ('fresh','Pink Salmon','pink-salmon','Salmon seasons and retention rules are waterbody-specific; consult the current Section 7.40 regulations for the exact river or lake.','Varies by waterbody and season; no single statewide daily limit','Varies by waterbody and season','Varies by waterbody and season','Do not rely on a statewide number for salmon. Check the exact waterbody in Section 7.40 and any in-season CDFW updates before fishing.','T14 CCR §§1.73, 5.89 and 7.40.',
       '{"daily_bag_limit":"Varies by waterbody and season; no single statewide daily limit.","possession_limit":"Varies by waterbody and season.","season":"Waterbody-specific under Section 7.40 and district regulations.","minimum_size":"Waterbody-specific.","important":"Select the exact river or lake and check current CDFW in-season updates."}'::jsonb),
      ('fresh','Steelhead','steelhead','Inland steelhead retention is controlled by water-specific regulations. Wild steelhead must be released unless a specific regulation allows retention of a hatchery fish.','Varies by waterbody; wild steelhead generally must be released','Varies by waterbody','Varies by waterbody','A Steelhead Fishing Report and Restoration Card is required while fishing for or taking steelhead in anadromous inland waters. In ocean waters, steelhead take is prohibited.','T14 CCR §§5.85, 5.88 and 7.40; CDFW 2026 Ocean Sport Fishing Regulations.',
       '{"daily_bag_limit":"Waterbody-specific; wild steelhead must be released unless a specific rule authorizes retention.","possession_limit":"Waterbody-specific.","season":"Waterbody-specific inland seasons. Steelhead take is prohibited in ocean waters.","report_card":"Steelhead Fishing Report and Restoration Card required in anadromous inland waters.","important":"Check the exact river and current Section 7.40 rules. Hatchery fish are identified by a healed adipose-fin clip."}'::jsonb),
      ('ocean','Pacific Cod','pacific-cod','Open year-round in all depths except Groundfish Exclusion Areas, where take and possession are prohibited. In-season changes may apply.','General ocean finfish limit: 20 fish combined, no more than 10 of any one species','General ocean finfish limit: 20 fish combined, no more than 10 of any one species','No species-specific minimum size listed','When angling, no more than two hooks and one line. Descending device must be available when taking or possessing federal groundfish from a vessel.','T14 CCR §§27.20, 27.60 and 28.49.',
       '{"daily_bag_limit":"20 finfish combined, with no more than 10 of any one species.","possession_limit":"20 finfish combined, with no more than 10 of any one species.","season":"Year-round in all depths except Groundfish Exclusion Areas.","minimum_size":"No species-specific minimum size listed.","gear":"No more than two hooks and one line when angling. Descending device required aboard vessels when taking or possessing federal groundfish.","important":"CDFW may change groundfish rules in-season; check current groundfish summaries and map."}'::jsonb),
      ('ocean','Yellowtail Amberjack','yellowtail-amberjack','Open year-round.','10 fish','10 fish','24 inches fork length; up to 5 fish under 24 inches may be retained','The allowance for undersized fish is limited to five fish. General ocean rules and area closures still apply.','T14 CCR §28.37.',
       '{"daily_bag_limit":"10 fish.","possession_limit":"10 fish.","minimum_size":"24 inches fork length; up to 5 fish under 24 inches may be retained.","season":"Year-round."}'::jsonb),
      ('ocean','Jacksmelt','jacksmelt','Open year-round.','No limit','No limit','No minimum size listed','Jacksmelt is specifically listed among ocean finfish species with no limit under the general limit provision.','T14 CCR §27.60(b).',
       '{"daily_bag_limit":"No limit.","possession_limit":"No limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb),
      ('ocean','Surfperch','surfperch','Open year-round except surfperch may not be taken or possessed in San Francisco Bay and San Pablo Bay from April 1 through July 31. Shiner perch are exempt from that closure.','20 surfperch combined outside San Francisco/San Pablo bays; 5 combined in those bays. No more than 10 of any one species. Shiner perch limit is 20.','Same as daily bag limit','Redtail surfperch: 10.5 inches total length. Other surfperch: no minimum size.','Surfperch limits are combined across species. Shiner perch have a separate limit of 20.','T14 CCR §28.59.',
       '{"daily_bag_limit":"20 surfperch combined outside San Francisco and San Pablo bays; 5 combined inside those bays. No more than 10 of any one species. Shiner perch limit: 20.","possession_limit":"Same as daily bag limit.","season":"Year-round except San Francisco Bay and San Pablo Bay closure April 1-July 31; shiner perch exempt.","minimum_size":"Redtail surfperch: 10.5 inches total length. All other surfperch: no minimum size.","important":"Surfperch bag limit is shared across species."}'::jsonb),
      ('ocean','Albacore Tuna','albacore-tuna','Open year-round.','South of Point Conception: 10 fish. North of Point Conception: 25 fish. These limits are in addition to the general 20-finfish limit.','Same as daily bag limit','No minimum size listed','Point Conception is the boundary for the two albacore limits.','T14 CCR §28.38(a).',
       '{"daily_bag_limit":"South of Point Conception: 10. North of Point Conception: 25. Albacore limits are in addition to the general 20-finfish limit.","possession_limit":"Same as daily bag limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb),
      ('ocean','Yellowfin Tuna','yellowfin-tuna','Open year-round.','10 fish; counts toward the general 20-finfish combined limit','10 fish; counts toward the general 20-finfish combined limit','No minimum size listed','Yellowfin tuna limit is included within, not added to, the general 20-finfish combined limit.','T14 CCR §§27.60 and 28.38(d).',
       '{"daily_bag_limit":"10 fish, included within the general 20-finfish combined limit.","possession_limit":"10 fish, included within the general 20-finfish combined limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb),
      ('ocean','Pacific Mackerel','pacific-mackerel','Open year-round.','No limit','No limit','No minimum size listed','Pacific mackerel is specifically listed among ocean finfish species with no limit under the general limit provision.','T14 CCR §27.60(b).',
       '{"daily_bag_limit":"No limit.","possession_limit":"No limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb)
    ) as species(source_group,species_name,species_key,season_open,daily_bag_limit,possession_limit,minimum_length,special_restrictions,official_reference,rule_details)
  loop
    v_source_id := case when r.source_group='ocean' then v_ocean_source_id else v_fresh_source_id end;

    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA'
        and species_key=r.species_key
        and rule_scope='statewide'
        and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,possession_limit,minimum_length,
        special_restrictions,rule_details,official_reference,
        source_id,verification_status,verified_at
      ) values (
        'CA',r.species_name,r.species_key,'statewide',r.season_open,
        r.daily_bag_limit,r.possession_limit,r.minimum_length,
        r.special_restrictions,r.rule_details,r.official_reference,
        v_source_id,'verified',now()
      );
    end if;
  end loop;
end $$;


-- ============================================================================
-- Consolidated from 202611260012_alabama_species_batch_1.sql
-- ============================================================================

-- FishBound Alabama regulations — Batch 1
-- Covers the species currently listed in guides.html (116 species).
-- Only species with an explicit rule in the linked Alabama agency sources are inserted as verified.
-- Species not represented below remain without a verified rule; no limits are inferred.
-- Sources checked November 26, 2026:
-- Freshwater: https://www.outdooralabama.com/fishing/freshwater-fishing-creel-and-size-limits
-- Saltwater: https://www.outdooralabama.com/fishing/saltwater-recreational-size-creel-limits
-- Official regulation index: https://www.outdooralabama.com/hunting/alabama-hunting-and-fishing-regulations

do $$
declare
  v_fresh_source uuid;
  v_salt_source uuid;
begin
  if exists (select 1 from public.regulation_rules where state_code = 'AL') then
    raise notice 'Alabama rules already exist; skipping to avoid duplicate source and rule rows.';
  else
  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AL',
    'Alabama Department of Conservation and Natural Resources',
    'Outdoor Alabama — Freshwater Fishing Creel and Size Limits',
    'https://www.outdooralabama.com/fishing/freshwater-fishing-creel-and-size-limits',
    2026, now(), 'official', 'verified',
    'Official agency page linking the Alabama Hunting and Fishing Digest and listing statewide freshwater creel and size rules plus named-water exceptions. Checked November 26, 2026. Confirm the latest digest and water-specific exceptions before fishing.'
  )
  returning id into v_fresh_source;

  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AL',
    'Alabama Department of Conservation and Natural Resources — Marine Resources Division',
    'Outdoor Alabama — Saltwater Recreational Size and Creel Limits',
    'https://www.outdooralabama.com/fishing/saltwater-recreational-size-creel-limits',
    2026, now(), 'official', 'verified',
    'Official agency page for Alabama state-water saltwater size and daily creel limits. Species with federal season or area controls must also be checked against current federal notices. Checked November 26, 2026.'
  )
  returning id into v_salt_source;

  -- Freshwater black bass aggregate: 10 black bass per day; no more than 5 smallmouth.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_type,
    daily_bag_limit, possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select 'AL', x.species_name, x.species_key, 'statewide', 'freshwater',
    '10 black bass combined per day',
    '10 black bass combined',
    x.special_restrictions,
    jsonb_build_object(
      'rule_group','Black Bass aggregate',
      'daily_limit','10 black bass combined per day.',
      'smallmouth_limit','No more than 5 of the 10 may be smallmouth bass.',
      'waterbody_exceptions','Special rules apply on named waters, including Guntersville, Harris, Lake Jackson, Lewis Smith, Pickwick, and Walter F. George (Lake Eufaula). Shoal bass possession is prohibited in Little Uchee, Uchee, Osanippa, Halawakee, and Wacoochee creeks.',
      'important','This is an aggregate limit shared with other black bass species, not a separate limit for each species.'
    ),
    'Alabama freshwater creel and size limits; Black Bass entry and Size Limits section.',
    v_fresh_source, 'verified', now()
  from (values
    ('Largemouth Bass','largemouth-bass','Check named-water slot and minimum-size exceptions.'),
    ('Smallmouth Bass','smallmouth-bass','No more than 5 smallmouth bass may be included in the 10-fish black bass aggregate; named-water size exceptions apply.'),
    ('Spotted Bass','spotted-bass','Check named-water size exceptions; Alabama bass/spotted bass naming varies by drainage.'),
    ('Shoal Bass','shoal-bass','Possession is prohibited in Little Uchee, Uchee, Osanippa, Halawakee, and Wacoochee creeks.'),
    ('Redeye Bass','redeye-bass','Alabama black bass aggregate includes the regional redeye bass group; identify the drainage-specific species correctly.')
  ) as x(species_name,species_key,special_restrictions)
  where not exists (
    select 1 from public.regulation_rules rr
    where rr.state_code='AL' and rr.species_key=x.species_key
      and rr.source_id=v_fresh_source and rr.rule_scope='statewide'
  );

  -- Other freshwater species with explicit entries in the agency table.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_type,
    daily_bag_limit, possession_limit, minimum_length, special_restrictions,
    rule_details, official_reference, source_id, verification_status, verified_at
  )
  select 'AL', x.species_name, x.species_key, 'statewide', 'freshwater',
    x.daily_bag_limit, x.possession_limit, x.minimum_length, x.special_restrictions,
    x.rule_details, x.official_reference, v_fresh_source, 'verified', now()
  from (values
    (
      'Walleye','walleye','2 per day','2',
      null::text,
      'Take or attempted take is prohibited in several named waters; any walleye caught there must be released immediately with least possible harm.',
      jsonb_build_object('daily_limit','2 per day.','closed_waters','Sweetwater Lake; White Plains Lake and upstream Shoal Creek; Lake Mitchell and listed tributaries; Walnut Creek; Hatchet Creek; Weogufka Creek; Mulberry Fork and Sipsey Fork and listed tributaries.','release_rule','Immediately release any walleye taken in those closed waters with least possible harm.'),
      'Alabama freshwater creel and size limits; Walleye entry.'
    ),
    (
      'White Bass','white-bass','15 per day','15',
      null::text,
      'Special aggregate rules apply on the Chattahoochee River, its impoundments, and tributaries.',
      jsonb_build_object('daily_limit','15 per day.','special_waters','Chattahoochee River and its impoundments and tributaries have a combined limit with striped bass and hybrids; see reciprocal-water rules.'),
      'Alabama freshwater creel and size limits; White Bass entry and Size Limits section.'
    ),
    (
      'Striped Bass','striped-bass','15 combined per day with hybrids and combinations','15 combined',
      null::text,
      'No more than 5 of the 15 combined fish may exceed 22 inches total length. Water-specific exceptions apply, including Chattahoochee River waters, Lewis Smith, Yates, Thurlow, and Lake Martin. Saltwater state-water rules are listed separately.',
      jsonb_build_object('daily_limit','15 striped bass, hybrids, and combinations combined.','over_22_inches','No more than 5 of the 15 may exceed 22 inches total length.','waterbody_exceptions','Chattahoochee River and its impoundments and tributaries; Lewis Smith, Yates, and Thurlow reservoirs; Lake Martin. Additional water-specific restrictions apply.'),
      'Alabama freshwater creel and size limits; Striped Bass and Hybrids entry.'
    ),
    (
      'Hybrid Striped Bass','hybrid-striped-bass','15 combined per day with striped bass and combinations','15 combined',
      null::text,
      'No more than 5 of the 15 combined fish may exceed 22 inches total length. Water-specific exceptions apply.',
      jsonb_build_object('daily_limit','15 striped bass, hybrids, and combinations combined.','over_22_inches','No more than 5 of the 15 may exceed 22 inches total length.','waterbody_exceptions','Chattahoochee River and its impoundments and tributaries; Lewis Smith, Yates, and Thurlow reservoirs; Lake Martin.'),
      'Alabama freshwater creel and size limits; Striped Bass and Hybrids entry.'
    ),
    (
      'Black Crappie','black-crappie','30 combined crappie per day','30 combined',
      '9 inches total length generally',
      'Nine-inch minimum has named-water and small-impoundment exceptions.',
      jsonb_build_object('daily_limit','30 crappie combined per day.','minimum_size','9 inches total length generally.','exceptions','Impoundments under 500 surface acres; reciprocal Chattahoochee waters; Bear Creek Reservoir; Lake Jackson at Florala; Weiss Reservoir (special exception applies).'),
      'Alabama freshwater creel and size limits; Crappie entry.'
    ),
    (
      'White Crappie','white-crappie','30 combined crappie per day','30 combined',
      '9 inches total length generally',
      'Nine-inch minimum has named-water and small-impoundment exceptions.',
      jsonb_build_object('daily_limit','30 crappie combined per day.','minimum_size','9 inches total length generally.','exceptions','Impoundments under 500 surface acres; reciprocal Chattahoochee waters; Bear Creek Reservoir; Lake Jackson at Florala; Weiss Reservoir (special exception applies).'),
      'Alabama freshwater creel and size limits; Crappie entry.'
    ),
    (
      'Yellow Perch','yellow-perch','No limit listed','No limit listed',
      null::text,
      'The statewide agency table lists no daily creel limit.',
      jsonb_build_object('daily_limit','No limit listed in the statewide freshwater table.','important','Water-specific rules may still apply.'),
      'Alabama freshwater creel and size limits; Yellow Perch entry.'
    ),
    (
      'Channel Catfish','channel-catfish','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Blue Catfish','blue-catfish','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Flathead Catfish','flathead-catfish','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Black Bullhead','black-bullhead','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Brown Bullhead','brown-bullhead','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Yellow Bullhead','yellow-bullhead','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Rainbow Trout','rainbow-trout','5 per day','5',
      null::text,
      'On Sipsey Fork from Lewis Smith Dam downstream to the Mulberry Fork confluence, no more than two rods may be used and trout may not be culled from the creel.',
      jsonb_build_object('daily_limit','5 per day.','Sipsey_Fork','Maximum two rods; no culling from the creel on the specified Sipsey Fork reach.'),
      'Alabama freshwater creel and size limits; Rainbow Trout entry.'
    ),
    (
      'White Sturgeon','white-sturgeon','Catch and release only','0 retained',
      null::text,
      'All sturgeon must be immediately returned to the water with the least possible harm.',
      jsonb_build_object('retention','Prohibited; immediately return all sturgeon to the water with least possible harm.'),
      'Alabama freshwater creel and size limits; Sturgeon entry.'
    ),
    (
      'Green Sturgeon','green-sturgeon','Catch and release only','0 retained',
      null::text,
      'All sturgeon must be immediately returned to the water with the least possible harm.',
      jsonb_build_object('retention','Prohibited; immediately return all sturgeon to the water with least possible harm.'),
      'Alabama freshwater creel and size limits; Sturgeon entry.'
    ),
    (
      'Paddlefish','paddlefish','Catch and release only','0 retained',
      null::text,
      'All paddlefish must be immediately returned to the water with the least possible harm.',
      jsonb_build_object('retention','Prohibited; immediately return all paddlefish to the water with least possible harm.'),
      'Alabama freshwater creel and size limits; Paddlefish entry.'
    )
  ) as x(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1 from public.regulation_rules rr
    where rr.state_code='AL' and rr.species_key=x.species_key
      and rr.source_id=v_fresh_source and rr.rule_scope='statewide'
  );

  -- Saltwater state-water rules. These are separate from freshwater records.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, daily_bag_limit, possession_limit,
    minimum_length, maximum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select 'AL', x.species_name, x.species_key, 'region',
    'Alabama state saltwater waters', 'alabama-state-saltwater-waters', 'saltwater',
    x.daily_bag_limit, x.possession_limit, x.minimum_length, x.maximum_length,
    x.special_restrictions, x.rule_details, x.official_reference,
    v_salt_source, 'verified', now()
  from (values
    (
      'Red Drum','red-drum','3 per person per day','3 per person',
      '16 inches total length','26 inches total length',
      'Slot limit: fish must be 16–26 inches total length.',
      jsonb_build_object('daily_limit','3 per person.','slot_limit','16–26 inches total length.'),
      'Outdoor Alabama Saltwater Recreational Size and Creel Limits; Red Drum entry.'
    ),
    (
      'Yellowfin Tuna','yellowfin-tuna','3 per person per day','3 per person',
      '27 inches curved fork length','No maximum listed',
      'Federal and in-season requirements may apply; check current NOAA notices and federal rules.',
      jsonb_build_object('daily_limit','3 per person.','minimum_size','27 inches curved fork length.','federal_rules','Federal and in-season requirements may apply.'),
      'Outdoor Alabama Saltwater Recreational Size and Creel Limits; Yellowfin Tuna entry.'
    ),
    (
      'Striped Bass','striped-bass','2 per person per day in the listed saltwater state-water fishery','2 per person',
      '16 inches total length',null::text,
      'This saltwater entry is distinct from the freshwater striped bass and hybrid aggregate rule. The agency page notes that only two striped bass are allowed within Marine Resources Division jurisdiction.',
      jsonb_build_object('daily_limit','2 per person.','minimum_size','16 inches total length.','jurisdiction_note','Only two striped bass are allowed within Marine Resources Division jurisdiction.'),
      'Outdoor Alabama Saltwater Recreational Size and Creel Limits; Striped Bass entry and jurisdiction note.'
    )
  ) as x(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,maximum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1 from public.regulation_rules rr
    where rr.state_code='AL' and rr.species_key=x.species_key
      and rr.source_id=v_salt_source and rr.rule_scope='region'
      and rr.waterbody_key='alabama-state-saltwater-waters'
  );

  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611300002_regular_statewide_rules_batch_1.sql
-- ============================================================================

-- FishBound 2026 regular statewide rules: verified starter coverage
-- Official 2026 publications transcribed for Arizona and Michigan only.
-- This is NOT yet complete coverage of all 50 states or all 116 guide species.
-- Existing California, Alabama, and Alaska migrations are left untouched.
-- Safe to rerun: source records are reused and rule rows are checked before insert.
-- Sources:
-- Arizona: https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf
-- Michigan: https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf

do $$
declare
  v_source_id uuid;
begin
  -- ARIZONA: 2025-2026 statewide general regulations, amended January 2026.
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'AZ'
    and source_url = 'https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf'
    and regulation_year = 2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      effective_from, effective_to, checked_at, source_type, verification_status, notes
    ) values (
      'AZ','Arizona Game and Fish Department','2025 & 2026 Fishing Regulations (January 2026 amendment)',
      'https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf',
      2026,'2025-01-01','2026-12-31',now(),'official','verified',
      'Official AZGFD 2025-2026 regulations booklet amended January 2026. Statewide daily bag limits apply unless a listed special-water regulation overrides them.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
    possession_limit,minimum_length,special_restrictions,rule_details,official_reference,
    source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'AZ',r.species_name,r.species_key,'statewide','Open statewide Jan. 1, 2025 through Dec. 31, 2026',
    r.daily_bag_limit,'Twice the daily bag limit unless a water-specific rule says otherwise',
    r.minimum_length,r.special_restrictions,r.rule_details,r.reference,
    v_source_id,'2025-01-01','2026-12-31','verified',now()
  from (values
    ('Rainbow Trout','rainbow-trout','4 trout per day in any combination',null::text,'Special-water rules may reduce the limit or require catch-and-release.',
      jsonb_build_object('combined_group','Trout including rainbow, cutthroat, brown, brook, tiger, Gila and Apache trout, and grayling','daily_limit','4 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Brown Trout','brown-trout','4 trout per day in any combination',null::text,'Shares the statewide trout limit with other trout species; special-water rules may override.',
      jsonb_build_object('combined_group','Trout including rainbow, cutthroat, brown, brook, tiger, Gila and Apache trout, and grayling','daily_limit','4 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Brook Trout','brook-trout','4 trout per day in any combination',null::text,'Shares the statewide trout limit with other trout species; special-water rules may override.',
      jsonb_build_object('combined_group','Trout including rainbow, cutthroat, brown, brook, tiger, Gila and Apache trout, and grayling','daily_limit','4 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Largemouth Bass','largemouth-bass','6 bass per day in any combination',null::text,'Shares the statewide bass limit with smallmouth bass; check special-water rules.',
      jsonb_build_object('combined_group','Bass including largemouth and smallmouth','daily_limit','6 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Smallmouth Bass','smallmouth-bass','6 bass per day in any combination',null::text,'Shares the statewide bass limit with largemouth bass; check special-water rules.',
      jsonb_build_object('combined_group','Bass including largemouth and smallmouth','daily_limit','6 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Striped Bass','striped-bass','10 per day',null::text,'Special-water regulations may set different limits.',
      jsonb_build_object('daily_limit','10','possession_limit','20 unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Walleye','walleye','6 per day',null::text,'Special-water regulations may set different limits.',
      jsonb_build_object('daily_limit','6','possession_limit','12 unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Northern Pike','northern-pike','Unlimited; fish must be immediately killed or released',null::text,'Immediate kill or release is required; check any special-water rules.',
      jsonb_build_object('daily_limit','Unlimited','handling_rule','Immediate kill or release'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Channel Catfish','channel-catfish','10 catfish per day in any combination',null::text,'Shares the statewide catfish limit with flathead catfish; special-water rules may reduce it.',
      jsonb_build_object('combined_group','Catfish including channel and flathead','daily_limit','10 in any combination','possession_limit','20 unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Black Crappie','black-crappie','Unlimited',null::text,'Shares the statewide crappie category with white crappie; special-water rules may reduce it.',
      jsonb_build_object('combined_group','Crappie, white and black','daily_limit','Unlimited'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Bluegill','bluegill','Unlimited',null::text,'Included in the statewide sunfish group; special-water rules may reduce it.',
      jsonb_build_object('combined_group','Sunfishes including bluegill, redear, green and hybrid sunfish','daily_limit','Unlimited'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4')
  ) as r(species_name,species_key,daily_bag_limit,minimum_length,special_restrictions,rule_details,reference)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='AZ' and x.species_key=r.species_key
      and x.rule_scope='statewide' and x.source_id=v_source_id
  );

  -- MICHIGAN: 2026 digest applies April 1, 2026 through March 31, 2027.
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'MI'
    and source_url = 'https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf'
    and regulation_year = 2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      effective_from,effective_to,checked_at,source_type,verification_status,notes
    ) values (
      'MI','Michigan Department of Natural Resources','2026 Michigan Fishing Regulations',
      'https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf',
      2026,'2026-04-01','2027-03-31',now(),'official','verified',
      'Official 2026 Michigan DNR fishing regulations digest. General table is for statewide warmwater species; inland trout and salmon use separate regulations.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,season_open,season_close,
    daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,
    source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'MI',r.species_name,r.species_key,'statewide',r.season_open,null,
    r.daily_bag_limit,r.minimum_length,r.special_restrictions,r.rule_details,r.reference,
    v_source_id,'2026-04-01','2027-03-31','verified',now()
  from (values
    ('Largemouth Bass','largemouth-bass','Saturday before Memorial Day','December 31','5 bass per day in combination with smallmouth bass','14 inches',
      'Catch-and-immediate-release fishing is allowed year-round unless the water is closed. Special waters may differ.',
      jsonb_build_object('combined_group','Largemouth and smallmouth bass','possession_season','Saturday before Memorial Day through Dec. 31 on most waters; special dates apply to Lake St. Clair and connecting waters','daily_limit','5 in any combination','minimum_length','14 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 2, pp. 12-13'),
    ('Smallmouth Bass','smallmouth-bass','Saturday before Memorial Day','December 31','5 bass per day in combination with largemouth bass','14 inches',
      'Catch-and-immediate-release fishing is allowed year-round unless the water is closed. Special waters may differ.',
      jsonb_build_object('combined_group','Largemouth and smallmouth bass','possession_season','Saturday before Memorial Day through Dec. 31 on most waters; special dates apply to Lake St. Clair and connecting waters','daily_limit','5 in any combination','minimum_length','14 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 2, pp. 12-13'),
    ('Walleye','walleye','See regional season dates','See regional season dates','5 per day','15 inches',
      'Season dates and special possession limits vary by water. Saginaw Bay and lower Saginaw River have a separate special rule.',
      jsonb_build_object('daily_limit','5','minimum_length','15 inches','seasons','Upper Peninsula Great Lakes and inland waters and St. Marys River: May 15–March 15; Lower Peninsula inland waters: last Saturday in April–March 15; Lower Peninsula Great Lakes, Lake St. Clair, St. Clair River and Detroit River: open all year'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Northern Pike','northern-pike','See regional season dates','See regional season dates','2 per day','24 inches',
      'Special waters have protected-slot or different size regulations.',
      jsonb_build_object('daily_limit','2','minimum_length','24 inches','seasons','Upper Peninsula Great Lakes and inland waters and St. Marys River: May 15–March 15; Lower Peninsula inland waters: last Saturday in April–March 15; Lower Peninsula Great Lakes, Lake St. Clair, St. Clair River and Detroit River: open all year'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Flathead Catfish','flathead-catfish','Open all year',null,'5 per day','15 inches',
      'Special waters may differ.',
      jsonb_build_object('daily_limit','5','minimum_length','15 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Channel Catfish','channel-catfish','Open all year',null,'10 per day','12 inches',
      'Special waters may differ.',
      jsonb_build_object('daily_limit','10','minimum_length','12 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Yellow Perch','yellow-perch','Open all year',null,'25 per day','No size limit',
      'Lake Erie has a separate 50-fish daily possession limit; Lake Gogebic has a 25-fish limit with a 5-fish sublimit at 12 inches or greater.',
      jsonb_build_object('daily_limit','25','minimum_length','No size limit','exceptions','Lake Erie: 50 daily. Lake Gogebic: 25 daily, no more than 5 at least 12 inches.'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 5, pp. 12-14'),
    ('Bluegill','bluegill','Open all year',null,'25 sunfish in any combination','No size limit',
      'Shares the sunfish limit with black and white crappie, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth.',
      jsonb_build_object('combined_group','Sunfishes including black and white crappie, bluegill, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth','daily_limit','25 in any combination','minimum_length','No size limit'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 6, pp. 12-14'),
    ('Black Crappie','black-crappie','Open all year',null,'25 sunfish in any combination','No size limit',
      'Included in the shared sunfish and crappie limit.',
      jsonb_build_object('combined_group','Sunfishes including black and white crappie, bluegill, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth','daily_limit','25 in any combination','minimum_length','No size limit'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 6, pp. 12-14'),
    ('White Crappie','white-crappie','Open all year',null,'25 sunfish in any combination','No size limit',
      'Included in the shared sunfish and crappie limit.',
      jsonb_build_object('combined_group','Sunfishes including black and white crappie, bluegill, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth','daily_limit','25 in any combination','minimum_length','No size limit'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 6, pp. 12-14')
  ) as r(species_name,species_key,season_open,season_close,daily_bag_limit,minimum_length,special_restrictions,rule_details,reference)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='MI' and x.species_key=r.species_key
      and x.rule_scope='statewide' and x.source_id=v_source_id
  );
end $$;


-- FishBound 2026 MASTER: VERIFIED SPECIAL-WATER / REGIONAL RULES
-- One consolidated SQL file. Run AFTER the FishBound regulations schema migrations.
-- Consolidates verified Alaska regional/water rules plus Arizona and Michigan
-- special-water exceptions already transcribed from official agency publications.
-- This does NOT mean every special water in every state has been catalogued.
-- Coverage is incomplete; emergency orders and exact-water rules may override.
-- Alaska records are region/water-specific, NOT statewide rules.
-- Existing starter migration 202611300003 is included below; do not run separately
-- if you run this master file.
-- The two early Alaska batches have batch-level duplicate guards for safe reruns.

do $$
declare v_state_count integer;
begin
  if to_regclass('public.regulation_states') is null or to_regclass('public.regulation_sources') is null or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulations schema migrations first.';
  end if;
  select count(*) into v_state_count from public.regulation_states;
  if v_state_count <> 50 then raise exception 'Expected 50 states in regulation_states; found %.', v_state_count; end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260013_alaska_species_batch_2.sql
-- ============================================================================
-- FishBound Alaska regulations — Batch 2
-- 2026 Southeast Alaska regional rules only.
-- Alaska regulations are region-, water-, residency-, and sometimes emergency-order-specific.
-- These records are explicitly scoped to Southeast Alaska and must not be treated as statewide Alaska rules.
-- Species without a directly supported entry in this source are intentionally not assigned guessed limits.
-- Official source: Alaska Department of Fish and Game, 2026 Southeast Sport Fishing Regulations Summary Book.
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf
-- Emergency Orders: https://www.adfg.alaska.gov/sf/EONR

do $$
declare
  v_source_id uuid;
  r record;
  v_salmon jsonb := '[
    ["Chinook Salmon","chinook-salmon"],
    ["Coho Salmon","coho-salmon"],
    ["Chum Salmon","chum-salmon"],
    ["Pink Salmon","pink-salmon"],
    ["Sockeye Salmon","sockeye-salmon"]
  ]'::jsonb;
begin
  if exists (
    select 1 from public.regulation_rules rr
    join public.regulation_sources ss on ss.id = rr.source_id
    where ss.state_code = 'AK'
      and ss.source_url = 'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf'
      and rr.rule_scope = 'region'
  ) then
    raise notice 'Alaska Southeast batch already exists; skipping to avoid duplicate rows.';
  else
  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AK',
    'Alaska Department of Fish and Game',
    '2026 Southeast Alaska Sport Fishing Regulations Summary Book',
    'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf',
    2026, now(), 'official', 'verified',
    'Regional summary only. Rules differ by management area, water type, residency, and emergency order. Check current ADF&G emergency orders and the exact drainage or marine management area. Checked November 26, 2026.'
  ) returning id into v_source_id;

  -- Freshwater salmon: region-wide rules, with king salmon closed outside named exceptions.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, minimum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  values (
    'AK','Chinook Salmon','chinook-salmon','region','Southeast Alaska freshwater (outside Yakutat)',
    'southeast-alaska-freshwater','freshwater',
    'Closed unless a listed management-area exception or emergency order opens the fishery.',
    'No general retention limit while closed.',
    'No general retention limit while closed.',
    null,
    'Closed to king salmon fishing in Southeast Alaska freshwater outside the Yakutat Area, except listed Juneau/Glacier Bay, Sitka, Petersburg/Wrangell, and Ketchikan management-area exceptions. Yakutat has separate resident/nonresident limits.',
    jsonb_build_object(
      'region','Southeast Alaska freshwater outside Yakutat.',
      'season','Closed to king salmon fishing except management-area exceptions.',
      'exceptions','Juneau/Glacier Bay, Sitka, Petersburg/Wrangell, and Ketchikan Management Areas have separate rules.',
      'yakutat','Yakutat Area has separate rules: residents 1 per day/1 in possession at 20 inches or longer; under 20 inches 10 per day/10 in possession. Nonresidents have annual limit of 1 fish at 20 inches or longer; under 20 inches 10 per day/10 in possession.',
      'important','Check the exact management area and current emergency orders.'
    ),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, King Salmon.',
    v_source_id,'verified',now()
  );

  for r in
    select value->>0 as species_name, value->>1 as species_key
    from jsonb_array_elements(v_salmon)
    where value->>1 <> 'chinook-salmon'
  loop
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,waterbody_name,
      waterbody_key,waterbody_type,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'AK',r.species_name,r.species_key,'region',
      'Southeast Alaska freshwater outside Yakutat','southeast-alaska-freshwater','freshwater',
      'Open year-round unless a special regulation or emergency order applies.',
      case when r.species_key='coho-salmon'
        then '6 per day in Southeast Alaska at 16 inches or longer; fish under 16 inches are included in a 10-per-day combined limit with chum, coho, pink, and sockeye.'
        else '6 per day of this species at 16 inches or longer; fish under 16 inches are included in a 10-per-day combined limit with chum, coho, pink, and sockeye.'
      end,
      case when r.species_key='coho-salmon'
        then '12 in possession at 16 inches or longer; under-16-inch salmon are included in a 10-fish combined possession limit.'
        else '12 in possession of this species at 16 inches or longer; under-16-inch salmon are included in a 10-fish combined possession limit.'
      end,
      '16 inches for the species-specific limit; under-16-inch fish have a separate combined limit.',
      'Area-specific exceptions and emergency orders may change these limits.',
      jsonb_build_object(
        'region','Southeast Alaska freshwater outside Yakutat.',
        'size_16_inches_or_longer','6 of each species per day and 12 of each species in possession.',
        'under_16_inches','10 per day and 10 in possession combined for chum, coho, pink, and sockeye salmon, including kokanee.',
        'important','Special management-area rules and emergency orders override this general summary.'
      ),
      '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Salmon.',
      v_source_id,'verified',now()
    );
  end loop;

  -- Kokanee is expressly included with sockeye in the under-16-inch combination and the 16-inch sockeye group.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,season_open,daily_bag_limit,
    possession_limit,special_restrictions,rule_details,official_reference,
    source_id,verification_status,verified_at
  ) values (
    'AK','Kokanee Salmon','kokanee-salmon','region',
    'Southeast Alaska freshwater','southeast-alaska-freshwater','freshwater',
    'Open year-round unless a special regulation or emergency order applies.',
    'Included with sockeye salmon: 6 per day at 16 inches or longer; under-16-inch fish are part of the 10-per-day combined salmon limit.',
    '12 in possession at 16 inches or longer; under-16-inch fish are part of the 10-fish combined possession limit.',
    'Kokanee is expressly included in the sockeye salmon group for these summary limits.',
    jsonb_build_object('16_inches_or_longer','Included with sockeye salmon: 6 per day and 12 in possession.','under_16_inches','Included in the 10 per day / 10 in possession combined limit for chum, coho, pink, and sockeye salmon, including kokanee.','important','Check special area rules and emergency orders.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Salmon.',
    v_source_id,'verified',now()
  );

  -- Trout and char rules in freshwater.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,daily_bag_limit,possession_limit,
    minimum_length,maximum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Rainbow Trout','rainbow-trout','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '2 per day combined with cutthroat trout','2 combined',
    '11 inches minimum','22 inches maximum',
    'Rainbow and cutthroat trout share one combined limit.',
    jsonb_build_object('combined_species','Rainbow Trout and Cutthroat Trout.','daily_limit','2 per day combined.','possession_limit','2 combined.','size_limit','11-inch minimum and 22-inch maximum.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Cutthroat and Rainbow Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Steelhead','steelhead','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '1 per day at 36 inches or longer','2 in possession',
    '36 inches minimum',null,
    'Annual limit of 2 fish; harvest record required.',
    jsonb_build_object('daily_limit','1 per day at 36 inches or longer.','possession_limit','2.','annual_limit','2 fish.','harvest_record','Required.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Steelhead Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Dolly Varden','dolly-varden','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '10 per day','10 in possession',null,null,
    'No size limit stated in the regional general rule; special waters may differ.',
    jsonb_build_object('daily_limit','10 per day.','possession_limit','10.','size_limit','No size limit in the regional general rule.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Dolly Varden.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Brook Trout','brook-trout','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '10 per day','10 in possession',null,null,
    'No size limit stated in the regional general rule; special waters may differ.',
    jsonb_build_object('daily_limit','10 per day.','possession_limit','10.','size_limit','No size limit in the regional general rule.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Brook Trout.',
    v_source_id,'verified',now()
  );

  -- Saltwater salmon and steelhead rules. King salmon limits are emergency-order driven.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,season_open,daily_bag_limit,
    possession_limit,minimum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Chinook Salmon','chinook-salmon','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'Limits for 2026 are established by emergency order under the Southeast Alaska King Salmon Management Plan.',
    'Check current emergency order; no fixed general number in the summary.',
    'Check current emergency order.',
    '28 inches minimum; fish under 28 inches may not be retained.',
    'Nonresidents require a harvest record. Charter operators and crew may not keep king salmon while clients are aboard.',
    jsonb_build_object('minimum_size','28 inches.','under_28_inches','Retention prohibited.','bag_and_possession','Established annually by emergency order.','nonresident','Harvest record required.','charter_crew','Charter operators and crew may not retain king salmon while clients are aboard.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, King Salmon.',
    v_source_id,'verified',now()
  );

  for r in
    select value->>0 as species_name, value->>1 as species_key
    from jsonb_array_elements(v_salmon)
    where value->>1 <> 'chinook-salmon'
  loop
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,waterbody_name,
      waterbody_key,waterbody_type,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'AK',r.species_name,r.species_key,'region',
      'Southeast Alaska saltwater','southeast-alaska-saltwater','saltwater',
      'Open year-round unless a special regulation or emergency order applies.',
      '6 per day of each species at 16 inches or longer; under-16-inch salmon are included in a 10-per-day combined limit.',
      '12 in possession of each species at 16 inches or longer; under-16-inch salmon are included in a 10-fish combined possession limit.',
      '16 inches for the species-specific limit; under-16-inch fish have a separate combined limit.',
      'Management-area rules and emergency orders may modify these limits.',
      jsonb_build_object('16_inches_or_longer','6 of each species per day and 12 of each species in possession.','under_16_inches','10 per day and 10 in possession combined for chum, coho, pink, and sockeye salmon.','important','Check the current management-area rules and emergency orders.'),
      '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Salmon.',
      v_source_id,'verified',now()
    );
  end loop;

  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,daily_bag_limit,possession_limit,
    minimum_length,maximum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Steelhead','steelhead','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    '1 per day at 36 inches or longer','2 in possession',
    '36 inches minimum',null,
    'Annual limit of 2 fish; harvest record required.',
    jsonb_build_object('daily_limit','1 per day at 36 inches or longer.','possession_limit','2.','annual_limit','2 fish.','harvest_record','Required.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Steelhead Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Rainbow Trout','rainbow-trout','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    '2 per day combined with cutthroat trout','2 combined',
    '11 inches minimum','22 inches maximum',
    'Rainbow and cutthroat trout share one combined limit.',
    jsonb_build_object('combined_species','Rainbow Trout and Cutthroat Trout.','daily_limit','2 per day combined.','possession_limit','2 combined.','size_limit','11-inch minimum and 22-inch maximum.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Cutthroat and Rainbow Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Dolly Varden','dolly-varden','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    '10 per day','10 in possession',null,null,
    'No size limit stated in the regional general rule; special waters may differ.',
    jsonb_build_object('daily_limit','10 per day.','possession_limit','10.','size_limit','No size limit in the regional general rule.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Dolly Varden.',
    v_source_id,'verified',now()
  );

  -- Marine species with species-specific general regional provisions.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,season_open,daily_bag_limit,
    possession_limit,minimum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Lingcod','lingcod','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'May 16-November 30 for Alaska residents; area-specific seasonal openings apply.',
    'Residents: 1 per day. Nonresidents: 1 per day.',
    'Residents: 2. Nonresidents: 1.',
    null,
    'Nonresidents outside Yakutat have an annual limit of 2: one fish of any size and one fish 55 inches or longer. Yakutat has a separate nonresident annual rule. Charter operators and crew may not retain lingcod while clients are aboard.',
    jsonb_build_object('resident_season','May 16-November 30.','resident_limit','1 per day, 2 in possession, no size limit.','nonresident_limit','1 per day, 1 in possession.','nonresident_annual','Outside Yakutat: 2 annually, one of any size and one 55 inches or longer; harvest record required.','area_seasons','Northern Southeast May 16-June 14 and September 1-November 30; Central Southeast Outside May 16-June 30 and September 1-November 30; Southern Southeast Outer Coast May 16-July 31 and September 1-November 30; Southern Southeast Inside Waters May 16-November 30; Yakutat May 16-November 30.','charter_crew','Charter operators and crew may not retain lingcod while clients are aboard.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Lingcod.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Pacific Halibut','pacific-halibut','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'February 1-December 31; closed January 1-31.',
    'Unguided anglers: 2 per day.',
    'Unguided anglers: 4.',
    null,
    'Federal rules govern halibut. Guided/charter bag, possession, size, landing, and in-season rules must be checked with NOAA. Proxy fishing is prohibited. Special onboard filleting requirements apply.',
    jsonb_build_object('season','February 1-December 31; closed January 1-31.','unguided_limit','2 per day, 4 in possession, no size limit in this state summary.','federal_management','Pacific halibut is federally managed under international treaty.','guided_anglers','Consult current federal rules for guided anglers.','proxy_fishing','Not allowed.','filleting','Federal/state onboard filleting and skin-identification requirements apply.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Halibut.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Sablefish','sablefish','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'Open year-round unless a special regulation or emergency order applies.',
    'Residents: 6 per day. Nonresidents: 4 per day.',
    'Residents: 6. Nonresidents: 4.',
    null,
    'Nonresidents have an 8-fish annual limit and must keep a harvest record.',
    jsonb_build_object('resident_limit','6 per day, 6 in possession, no size limit.','nonresident_limit','4 per day, 4 in possession, no size limit.','nonresident_annual','8 fish; harvest record required.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Sablefish.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Rockfish','rockfish','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'Open year-round unless a species-group or management-area closure applies.',
    'Pelagic: 3 per day. Slope: 1 per day. Demersal shelf: residents 1 per day; nonresidents 1 annually during July 1-August 25.',
    'Pelagic: 6. Slope: 2. Demersal shelf: residents 2; nonresidents 1.',
    null,
    'All sport fishing vessels must carry a functional deepwater release device. Released rockfish must be returned to depth of capture or 100 feet, whichever is shallower. Species-group definitions and area exceptions apply.',
    jsonb_build_object('pelagic_group','3 per day, 6 in possession; no size limit, except Sitka Area (CSEO).','slope_group','1 per day, 2 in possession; no size limit.','demersal_shelf_residents','1 per day, 2 in possession; no size limit.','demersal_shelf_nonresidents','July 1-August 25: 1 per day, 1 in possession, annual limit 1; harvest record required.','release_device','All vessels must carry a functional deepwater release device. Non-retained rockfish must be released at depth caught or 100 feet, whichever is shallower.','species_groups','Pelagic, slope, and demersal shelf groups have different species membership.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, All Rockfish.',
    v_source_id,'verified',now()
  );

  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260014_alaska_southcentral_west_cook_inlet.sql
-- ============================================================================
-- FishBound Alaska regulations — Batch 3
-- 2026 Southcentral Alaska: West Cook Inlet only.
-- These records are NOT statewide Alaska rules and do not cover the rest of Southcentral.
-- Exact drainage-specific exceptions and current emergency orders must be checked before relying on a rule.
-- Official source: Alaska Department of Fish and Game, 2026 Southcentral Sport Fishing Regulations Summary,
-- West Cook Inlet, pages 11-13.
-- https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf
-- Emergency Orders: https://www.adfg.alaska.gov/sf/EONR

do $$
declare
  v_source_id uuid;
begin
  if exists (
    select 1 from public.regulation_rules rr
    join public.regulation_sources ss on ss.id = rr.source_id
    where ss.state_code = 'AK'
      and ss.source_url = 'https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf'
      and rr.waterbody_key = 'southcentral-west-cook-inlet'
  ) then
    raise notice 'Alaska West Cook Inlet batch already exists; skipping to avoid duplicate rows.';
  else
  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AK',
    'Alaska Department of Fish and Game',
    '2026 Southcentral Alaska Sport Fishing Regulations Summary — West Cook Inlet',
    'https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf',
    2026, now(), 'official', 'verified',
    'West Cook Inlet general regulations only, 2026 summary pages 11-13. Not statewide and not a complete Southcentral rule set. Special drainage regulations and emergency orders override these general rules. Checked November 26, 2026.'
  ) returning id into v_source_id;

  -- Salmon species share one combined limit in West Cook Inlet.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, minimum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select
    'AK', s.species_name, s.species_key, 'region',
    'Southcentral Alaska — West Cook Inlet',
    'southcentral-west-cook-inlet', 'freshwater',
    'January 1-September 30 open; October 1-December 31 closed to all salmon fishing.',
    '16 inches or longer: 3 per day combined for chum, coho, pink, and sockeye salmon. Under 16 inches: 10 per day combined.',
    '16 inches or longer: 6 in possession combined for chum, coho, pink, and sockeye salmon. Under 16 inches: 10 in possession combined.',
    '16 inches separates the large-fish limit from the under-16-inch combined limit.',
    'These four species share the stated combined limit; special drainage rules and emergency orders may be stricter. A coho 16 inches or longer that is removed from the water must be retained and counts toward the angler’s bag limit. After taking a daily bag limit of coho 16 inches or longer from a West Cook Inlet drainage, fishing may not continue in West Cook Inlet waters that day.',
    jsonb_build_object(
      'combined_species','Chum Salmon, Coho Salmon, Pink Salmon, and Sockeye Salmon.',
      'season','January 1-September 30 open; October 1-December 31 closed to all salmon fishing.',
      '16_inches_or_longer','3 per day and 6 in possession combined for the four listed species.',
      'under_16_inches','10 per day and 10 in possession combined for the four listed species.',
      'coho_handling','A coho 16 inches or longer removed from the water must be retained and counts toward the bag limit of the angler who hooked it.',
      'coho_after_limit','After taking a daily bag limit of coho 16 inches or longer from a West Cook Inlet drainage, fishing may not continue in West Cook Inlet waters that day.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id, 'verified', now()
  from (values
    ('Chum Salmon','chum-salmon'),
    ('Coho Salmon','coho-salmon'),
    ('Pink Salmon','pink-salmon'),
    ('Sockeye Salmon','sockeye-salmon')
  ) as s(species_name,species_key);

  -- 2026 emergency-order closure for king salmon in West Cook Inlet.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  ) values (
    'AK','Chinook Salmon','chinook-salmon','region',
    'Southcentral Alaska — West Cook Inlet','southcentral-west-cook-inlet','freshwater',
    'Closed to king salmon fishing in 2026 by emergency order.',
    'No retention; fishing is closed.',
    'No retention while the fishery is closed.',
    'The 2026 West Cook Inlet summary identifies a closure by emergency order. This is a 2026 emergency-order status, not a permanent statewide rule; check current ADF&G emergency orders for later changes.',
    jsonb_build_object(
      '2026_status','King salmon fishing is closed in West Cook Inlet by emergency order.',
      'scope','West Cook Inlet only.',
      'important','Emergency orders can change during the season. Confirm current orders.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  );

  -- Rainbow trout and steelhead share one combined rule.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, maximum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select
    'AK', s.species_name, s.species_key, 'region',
    'Southcentral Alaska — West Cook Inlet',
    'southcentral-west-cook-inlet','freshwater',
    'Flowing waters: April 15-June 14 catch-and-release only; June 15-April 14 open. Lakes: open year-round.',
    '2 per day combined for rainbow/steelhead trout.',
    '2 in possession combined for rainbow/steelhead trout.',
    null,
    'Annual limit of 2 rainbow/steelhead trout 20 inches or longer taken north of the latitude of Point Adam from the listed Southcentral areas; harvest must be recorded immediately. Special drainage rules and emergency orders may differ.',
    jsonb_build_object(
      'combined_species','Rainbow Trout and Steelhead.',
      'flowing_waters_season','April 15-June 14: catch-and-release only; June 15-April 14: open.',
      'lake_season','Open year-round.',
      'daily_limit','2 per day combined.',
      'possession_limit','2 in possession combined.',
      'large_fish_limit','Only 1 fish may be 20 inches or longer.',
      'annual_limit','2 rainbow/steelhead trout 20 inches or longer taken north of the latitude of Point Adam from West Cook Inlet, Susitna River Drainage, Knik Arm, Anchorage Bowl, Kenai Lake drainages, Kenai River tributaries, and Kenai Peninsula.',
      'harvest_record','Immediately record any retained rainbow/steelhead trout 20 inches or longer.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  from (values
    ('Rainbow Trout','rainbow-trout'),
    ('Steelhead','steelhead')
  ) as s(species_name,species_key);

  -- Arctic char and Dolly Varden share a combined rule.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, maximum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select
    'AK', s.species_name, s.species_key, 'region',
    'Southcentral Alaska — West Cook Inlet',
    'southcentral-west-cook-inlet','freshwater',
    'Open year-round unless special regulations or an emergency order apply.',
    '5 per day combined for Arctic Char and Dolly Varden.',
    '5 in possession combined for Arctic Char and Dolly Varden.',
    'Only 1 of the 5 may be 12 inches or longer.',
    'Arctic Char and Dolly Varden share one combined limit.',
    jsonb_build_object(
      'combined_species','Arctic Char and Dolly Varden.',
      'season','Open year-round unless special regulations or an emergency order apply.',
      'daily_limit','5 per day combined.',
      'possession_limit','5 in possession combined.',
      'size_restriction','Only 1 fish may be 12 inches or longer.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  from (values
    ('Arctic Char','arctic-char'),
    ('Dolly Varden','dolly-varden')
  ) as s(species_name,species_key);

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  ) values (
    'AK','Lake Trout','lake-trout','region',
    'Southcentral Alaska — West Cook Inlet','southcentral-west-cook-inlet','freshwater',
    'Open year-round unless special regulations or an emergency order apply.',
    '2 per day.',
    '2 in possession.',
    'No size limit is listed in the West Cook Inlet general species table. Special drainage regulations and emergency orders may differ.',
    jsonb_build_object(
      'season','Open year-round unless special regulations or an emergency order apply.',
      'daily_limit','2 per day.',
      'possession_limit','2 in possession.',
      'size_limit','No size limit listed in the West Cook Inlet general species table.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  );

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  ) values (
    'AK','Northern Pike','northern-pike','region',
    'Southcentral Alaska — West Cook Inlet','southcentral-west-cook-inlet','freshwater',
    'Open year-round unless special regulations or an emergency order apply.',
    'No limit.',
    'No limit.',
    'Live release is prohibited. Any northern pike caught may not be released alive back into the water. Special ice-fishing line allowances apply only in named waters.',
    jsonb_build_object(
      'season','Open year-round unless special regulations or an emergency order apply.',
      'daily_limit','No limit.',
      'possession_limit','No limit.',
      'live_release','Prohibited. Northern pike may not be released alive.',
      'special_gear_note','Special ice-fishing line allowances are limited to named waters in the official booklet.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 13.',
    v_source_id,'verified',now()
  );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260015_alaska_all_regions_master.sql
-- ============================================================================
-- FishBound Alaska master regional coverage — 2026
-- One-time add-on for the four ADF&G sport-fishing regions.
-- Existing Alaska records from migrations 013 and 014 are retained; this script adds
-- verified general rules for additional Northern, Southcentral, and Southwest subregions.
-- Southeast records already exist from migration 013.
--
-- IMPORTANT:
-- Alaska rules vary by drainage, lake, marine management area, residency, and emergency order.
-- This file records only the exact general rules identified in the cited 2026 official summaries.
-- It does NOT replace checking the exact named water and current emergency orders.
-- Do not interpret a regional/subregional record as statewide.
--
-- Official sources:
-- Northern 2026 booklet:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/northern/2026northern_sfregs_complete.pdf
-- Southcentral 2026 booklet:
-- https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf
-- Southwest 2026 booklet:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/Southwest/2026sw_sfregs_complete.pdf
-- Southeast 2026 general freshwater/saltwater rules already inserted in migration 013:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf
-- Emergency Orders (override published summaries):
-- https://www.adfg.alaska.gov/sf/EONR

do $$
declare
  v_north_id uuid;
  v_sc_id uuid;
  v_sw_id uuid;
begin
  -- Reuse existing source rows if this script is run more than once.
  select id into v_north_id from public.regulation_sources
  where state_code='AK' and source_title='2026 Northern Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;
  if v_north_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'AK','Alaska Department of Fish and Game',
      '2026 Northern Alaska Sport Fishing Regulations Summary Book',
      'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/northern/2026northern_sfregs_complete.pdf',
      2026,now(),'official','verified',
      'Northern drainage-specific general rules transcribed from the 2026 ADF&G booklet. Special waters and emergency orders override these records.'
    ) returning id into v_north_id;
  end if;

  select id into v_sc_id from public.regulation_sources
  where state_code='AK' and source_title='2026 Southcentral Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;
  if v_sc_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'AK','Alaska Department of Fish and Game',
      '2026 Southcentral Alaska Sport Fishing Regulations Summary Book',
      'https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf',
      2026,now(),'official','verified',
      'Susitna River Drainage Unit 1 general rules from the 2026 ADF&G booklet. Other Southcentral areas have separate rules.'
    ) returning id into v_sc_id;
  end if;

  select id into v_sw_id from public.regulation_sources
  where state_code='AK' and source_title='2026 Southwest Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;
  if v_sw_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'AK','Alaska Department of Fish and Game',
      '2026 Southwest Alaska Sport Fishing Regulations Summary Book',
      'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/Southwest/2026sw_sfregs_complete.pdf',
      2026,now(),'official','verified',
      'Alaska Peninsula and Aleutian Islands freshwater general rules from the 2026 ADF&G booklet. Bristol Bay and Kodiak have distinct rules.'
    ) returning id into v_sw_id;
  end if;

  -- NORTHERN: Northwestern drainages (not all Northern Alaska waters).
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Northern Alaska — Northwestern Drainages','northern-northwestern-drainages',
    x.water_type,x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Northern Alaska Sport Fishing Regulations Summary, Northwestern Drainages, General Regulations.',
    v_north_id,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','20 inches or longer: 1 per day. Under 20 inches: 10 per day.','20 inches or longer: 1 in possession. Under 20 inches: 10 in possession.','20 inches separates the two limit groups.','A king salmon removed from the water must be retained and counts toward the angler’s limit. Check special waters and emergency orders.','{"20_inches_or_longer":"1 per day, 1 in possession.","under_20_inches":"10 per day, 10 in possession.","exceptions":"Special drainage rules and emergency orders may override."}'::jsonb),
    ('Chum Salmon','chum-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with coho, pink, and sockeye salmon.','10 in possession combined with coho, pink, and sockeye salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Coho Salmon','coho-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with chum, pink, and sockeye salmon.','10 in possession combined with chum, pink, and sockeye salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Pink Salmon','pink-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with chum, coho, and sockeye salmon.','10 in possession combined with chum, coho, and sockeye salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with chum, coho, and pink salmon.','10 in possession combined with chum, coho, and pink salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Arctic Char','arctic-char','freshwater','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Dolly Varden and Lake Trout. Flowing and salt waters: 10 per day combined with Dolly Varden and Lake Trout.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Dolly Varden and Lake Trout; flowing/saltwater group may include no more than 2 Lake Trout.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession combined; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Dolly Varden','dolly-varden','freshwater','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Lake Trout. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Lake Trout; flowing/saltwater group may include no more than 2 Lake Trout.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession combined; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Lake Trout','lake-trout','freshwater','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Dolly Varden. Flowing and salt waters: included in 10-fish combined limit.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Dolly Varden; no more than 2 Lake Trout may be retained in the flowing/saltwater group.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession combined; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Northern Pike','northern-pike','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day.','10 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Burbot','burbot','freshwater','Open year-round unless special regulations or an emergency order apply.','15 per day.','15 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"15 per day.","possession_limit":"15 in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Pacific Halibut','pacific-halibut','saltwater','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federal rules govern Pacific Halibut. Guided anglers must check current federal limits; special filleting/identification requirements apply.','{"season":"February 1-December 31 open; January 1-31 closed.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits and in-season changes are federal."}'::jsonb)
  ) as x(species_name,species_key,water_type,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='northern-northwestern-drainages'
      and q.verification_status='verified'
  );

  -- NORTHERN: Kuskokwim and Goodnews drainages.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Northern Alaska — Kuskokwim and Goodnews Drainages','northern-kuskokwim-goodnews',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Northern Alaska Sport Fishing Regulations Summary, Kuskokwim and Goodnews Drainages, page 10.',
    v_north_id,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','May 1-July 25 open; otherwise closed unless a special regulation or emergency order applies.','20 inches or longer: 3 per day; only 2 may be 28 inches or longer. Under 20 inches: 10 per day.','20 inches or longer: 3 in possession; only 2 may be 28 inches or longer. Under 20 inches: 10 in possession.','20 inches; maximum 2 fish at least 28 inches.','King salmon season is specifically May 1-July 25 in the 2026 general rule. Check current emergency orders.','{"season":"May 1-July 25 open.","20_inches_or_longer":"3 per day, 3 in possession; only 2 may be 28 inches or longer.","under_20_inches":"10 per day, 10 in possession."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Coho, Pink, and Sockeye Salmon.','5 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Chum, Pink, and Sockeye Salmon.','5 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Chum, Coho, and Sockeye Salmon.','5 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Chum, Coho, and Pink Salmon.','5 in possession combined with Chum, Coho, and Pink Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Dolly Varden and Lake Trout. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Dolly Varden and Lake Trout; no more than 2 Lake Trout may be included.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Lake Trout. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Lake Trout; no more than 2 Lake Trout may be included.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Dolly Varden. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Dolly Varden; no more than 2 Lake Trout may be included.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations or an emergency order apply.','2 per day.','2 in possession.','Only 1 may be 20 inches or longer.','Check special drainage rules and emergency orders.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","large_fish_limit":"Only 1 may be 20 inches or longer."}'::jsonb),
    ('Northern Pike','northern-pike','Open year-round unless special regulations or an emergency order apply.','10 per day.','10 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Burbot','burbot','Open year-round unless special regulations or an emergency order apply.','15 per day.','15 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"15 per day.","possession_limit":"15 in possession.","size_limit":"No size limit in the general rule."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='northern-kuskokwim-goodnews'
      and q.verification_status='verified'
  );

  -- SOUTHWEST: Alaska Peninsula and Aleutian Islands freshwater.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southwest Alaska — Alaska Peninsula and Aleutian Islands Freshwater',
    'southwest-alaska-peninsula-aleutians','freshwater',x.season_text,
    x.daily_text,x.possession_text,x.minimum_text,x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Alaska Peninsula and Aleutian Islands Freshwater, page 19.',
    v_sw_id,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','January 1-July 25 open; closed outside this season unless a special regulation or emergency order applies.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 2 in possession. Under 20 inches: 10 in possession.','20 inches minimum for the 2-fish limit.','Annual limit of 5 Chinook Salmon 20 inches or longer; harvest record required. Chignik River drainage was closed by 2026 emergency order.','{"season":"January 1-July 25 open.","20_inches_or_longer":"2 per day, 2 in possession.","under_20_inches":"10 per day, 10 in possession.","annual_limit":"5 Chinook Salmon 20 inches or longer; harvest record required.","closure":"Chignik River drainage closed by 2026 emergency order."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Coho, Pink, and Sockeye at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit: 5 per day and 5 in possession at 20 inches or longer, with species-specific sublimits for coho and sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Chum, Pink, and Sockeye at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit: 5 per day and 5 in possession at 20 inches or longer, with no more than 2 Coho.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Chum, Coho, and Sockeye at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit and named species sublimits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Chum, Coho, and Pink at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit and named species sublimits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations or an emergency order apply.','2 per day combined with Steelhead.','2 in possession combined with Steelhead.',null,'Only 1 may be 20 inches or longer. Annual limit of 2 fish 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","daily_limit":"2 per day, 2 in possession combined.","large_fish_limit":"Only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Steelhead','steelhead','Open year-round unless special regulations or an emergency order apply.','2 per day combined with Rainbow Trout.','2 in possession combined with Rainbow Trout.',null,'Only 1 may be 20 inches or longer. Annual limit of 2 fish 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","daily_limit":"2 per day, 2 in possession combined.","large_fish_limit":"Only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations or an emergency order apply.','10 per day.','10 in possession.',null,'No size limit in the Alaska Peninsula/Aleutian Islands freshwater general rule; special waters may differ.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit in the general rule."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='southwest-alaska-peninsula-aleutians'
      and q.verification_status='verified'
  );

  -- SOUTHCENTRAL: Susitna River Drainage Unit 1.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — Susitna River Drainage Unit 1','southcentral-susitna-unit-1',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Susitna River Drainage, Unit 1, page 17.',
    v_sc_id,'2026-01-01','verified',now()
  from (values
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order apply.','16 inches or longer: 3 per day combined with Coho and Sockeye. Under 16 inches: 10 per day combined.','16 inches or longer: 6 in possession combined with Coho and Sockeye. Under 16 inches: 10 in possession combined.','16 inches separates the size groups.','The 3-fish large salmon limit is shared with Coho and Sockeye.','{"combined_species":"Chum, Coho, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 6 in possession combined.","under_16_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order apply.','16 inches or longer: 3 per day combined with Chum and Sockeye. Under 16 inches: 10 per day combined.','16 inches or longer: 6 in possession combined with Chum and Sockeye. Under 16 inches: 10 in possession combined.','16 inches separates the size groups.','The 3-fish large salmon limit is shared with Chum and Sockeye. Area-specific coho handling and after-limit restrictions may apply.','{"combined_species":"Chum, Coho, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 6 in possession combined.","under_16_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order apply.','16 inches or longer: 3 per day combined with Chum and Coho. Under 16 inches: 10 per day combined.','16 inches or longer: 6 in possession combined with Chum and Coho. Under 16 inches: 10 in possession combined.','16 inches separates the size groups.','The 3-fish large salmon limit is shared with Chum and Coho.','{"combined_species":"Chum, Coho, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 6 in possession combined.","under_16_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order apply.','6 per day.','6 in possession.',null,'No size limit in this Unit 1 general rule.','{"daily_limit":"6 per day.","possession_limit":"6 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Flowing waters: April 15-June 14 catch-and-release only; June 15-April 14 open. Lakes: open year-round.','Flowing and unstocked lakes: 2 per day combined with Steelhead. Stocked lakes: 5 per day combined with Steelhead.','Flowing and unstocked lakes: 2 combined. Stocked lakes: 5 combined.','Only 1 may be 20 inches or longer.','Rainbow Trout and Steelhead share a combined limit. Specific stocked-lake and drainage rules may differ.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"April 15-June 14: catch-and-release only. June 15-April 14: 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","unstocked_lakes":"Open year-round; 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","stocked_lakes":"Open year-round; 5 per day, 5 in possession combined; only 1 may be 20 inches or longer."}'::jsonb),
    ('Steelhead','steelhead','Flowing waters: April 15-June 14 catch-and-release only; June 15-April 14 open. Lakes: open year-round.','Flowing and unstocked lakes: 2 per day combined with Rainbow Trout. Stocked lakes: 5 per day combined.','Flowing and unstocked lakes: 2 combined. Stocked lakes: 5 combined.','Only 1 may be 20 inches or longer.','Rainbow Trout and Steelhead share a combined limit. Specific stocked-lake and drainage rules may differ.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"April 15-June 14: catch-and-release only. June 15-April 14: 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","unstocked_lakes":"Open year-round; 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","stocked_lakes":"Open year-round; 5 per day, 5 in possession combined; only 1 may be 20 inches or longer."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Dolly Varden in unstocked lakes and flowing waters; stocked lakes also have a 5-fish combined limit.','5 in possession combined with Dolly Varden.','In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.','Arctic Char and Dolly Varden share a combined limit; stocked lakes may have separate details.','{"combined_species":"Arctic Char and Dolly Varden.","unstocked_lakes_and_flowing_waters":"5 per day, 5 in possession combined; only 1 may be 12 inches or longer.","stocked_lakes":"5 per day, 5 in possession combined; check stocked-lake exceptions."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Arctic Char in unstocked lakes and flowing waters; stocked lakes also have a 5-fish combined limit.','5 in possession combined with Arctic Char.','In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.','Arctic Char and Dolly Varden share a combined limit; stocked lakes may have separate details.','{"combined_species":"Arctic Char and Dolly Varden.","unstocked_lakes_and_flowing_waters":"5 per day, 5 in possession combined; only 1 may be 12 inches or longer.","stocked_lakes":"5 per day, 5 in possession combined; check stocked-lake exceptions."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations or an emergency order apply.','2 per day.','2 in possession.',null,'No size limit in the Unit 1 general table; special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit in the Unit 1 general table."}'::jsonb),
    ('Burbot','burbot','Open year-round unless special regulations or an emergency order apply.','5 per day.','5 in possession.',null,'No size limit in the Unit 1 general table; special waters and set-line rules may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","size_limit":"No size limit in the Unit 1 general table."}'::jsonb),
    ('Northern Pike','northern-pike','Open year-round unless special regulations or an emergency order apply.','No limit.','No limit.',null,'Live release is prohibited in the Susitna River Drainage. Pike must not be released alive.','{"daily_limit":"No limit.","possession_limit":"No limit.","live_release":"Prohibited; live northern pike may not be released."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='southcentral-susitna-unit-1'
      and q.verification_status='verified'
  );

end $$;

-- This is a single add-on script for all four ADF&G regions when combined with
-- the already-run Southeast and West Cook Inlet records. It intentionally does
-- not invent missing rules for every lake, river, or marine management area.
-- Check the exact location and current emergency orders before using any limit.


-- ============================================================================
-- Consolidated from 202611260016_alaska_remaining_regions_batch.sql
-- ============================================================================
-- FishBound Alaska remaining regional rules — 2026
-- Adds verified general rules for Bristol Bay, Kodiak, Kenai Peninsula,
-- North Gulf Coast, and Prince William Sound.
-- This is additive and safe to run again: it skips an existing verified
-- record with the same state/species/waterbody key.
--
-- These are regional/general summaries, NOT a complete list of every special
-- stream, lake, marine statistical area, or emergency order. Exact-water rules
-- take precedence. ADF&G emergency orders can change limits during the season.
--
-- Official sources:
-- Southwest 2026 booklet:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/Southwest/2026sw_sfregs_complete.pdf
-- Southcentral 2026 booklet:
-- https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf
-- ADF&G emergency orders:
-- https://www.adfg.alaska.gov/sf/EONR
--
-- Relevant 2026 updates incorporated:
-- Bristol Bay: Naknek king salmon update; Nushagak and Wood River sockeye limits 10/day and 10 possession through Dec. 31.
-- Kodiak: Buskin sockeye closure; Ayakulik sockeye limit 10; Kodiak/Afognak rockfish and northern Afognak/Shuyak lingcod restrictions.
-- PWS: 2026 king salmon saltwater emergency limit April 1-Sept. 15.

do $$
declare
  v_sw uuid;
  v_sc uuid;
begin
  select id into v_sw from public.regulation_sources
  where state_code='AK'
    and source_title='2026 Southwest Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;

  select id into v_sc from public.regulation_sources
  where state_code='AK'
    and source_title='2026 Southcentral Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;

  if v_sw is null or v_sc is null then
    raise exception 'FishBound Alaska 2026 source rows are missing. Run the Alaska master migration 202611260015 first.';
  end if;

  -- BRISTOL BAY: general fresh and salt waters.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southwest Alaska — Bristol Bay General Fresh and Salt Waters',
    'bristol-bay-general',x.water_type,x.season_text,x.daily_text,x.possession_text,
    x.minimum_text,x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Bristol Bay, pages 10-11.',
    v_sw,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','freshwater','May 1-July 31 for king salmon; check exact drainage rules.','20 inches or longer: 3 per day; only 1 may be 28 inches or longer. Under 20 inches: 10 per day.','20 inches or longer: 3 in possession; under 20 inches: 10 in possession.','20 inches; only 1 fish 28 inches or longer in the daily/possession group.','Annual limit 5 fish 20 inches or longer across Bristol Bay fresh and salt waters. Nushagak/Mulchatna maximum 4; Wood River maximum 2. Naknek drainage has its own 2026 annual sublimit. A fish removed from water must be retained.','{"season":"May 1-July 31.","freshwater_20_inches_or_longer":"3 per day, 3 in possession; only 1 may be 28 inches or longer.","freshwater_under_20_inches":"10 per day, 10 in possession.","annual_limit":"5 fish 20 inches or longer across Bristol Bay fresh and salt waters; max 4 from Nushagak/Mulchatna and max 2 from Wood River. Check Naknek drainage annual sublimit separately.","handling":"A king salmon removed from the water must be retained."}'::jsonb),
    ('Chinook Salmon','chinook-salmon','saltwater','May 1-July 31 for king salmon; check exact management area rules.','3 per day; only 2 may be 28 inches or longer.','3 in possession; only 2 may be 28 inches or longer.','Only 2 may be 28 inches or longer.','Annual limit 5 fish 20 inches or longer across Bristol Bay fresh and salt waters. Exact drainage/area rules may be more restrictive. A fish removed from water must be retained.','{"season":"May 1-July 31.","daily_limit":"3 per day, 3 in possession; only 2 may be 28 inches or longer.","annual_limit":"5 fish 20 inches or longer across Bristol Bay fresh and salt waters; drainage sublimits apply.","handling":"A king salmon removed from the water must be retained."}'::jsonb),
    ('Chum Salmon','chum-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Coho, Pink, and Sockeye Salmon.','5 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Nushagak/Mulchatna and Wood River sockeye emergency limits are 10 per day and 10 in possession through Dec. 31, 2026; those sockeye limits are in combination with the 5-fish limit for other salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","emergency_order_note":"Nushagak/Mulchatna and Wood River sockeye limits are 10 per day and 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Coho Salmon','coho-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Chum, Pink, and Sockeye Salmon.','5 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Nushagak/Mulchatna and Wood River sockeye emergency limits are 10 per day and 10 in possession through Dec. 31, 2026; other salmon remain 5 combined.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","emergency_order_note":"Nushagak/Mulchatna and Wood River sockeye limits are 10 per day and 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Pink Salmon','pink-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Chum, Coho, and Sockeye Salmon.','5 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Nushagak/Mulchatna and Wood River sockeye emergency limits are 10 per day and 10 in possession through Dec. 31, 2026; other salmon remain 5 combined.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","emergency_order_note":"Nushagak/Mulchatna and Wood River sockeye limits are 10 per day and 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Chum, Coho, and Pink Salmon in general Bristol Bay waters.','5 in possession combined in general Bristol Bay waters.',null,'Nushagak/Mulchatna and Wood River drainages have a 2026 emergency limit of 10 sockeye per day and 10 in possession through Dec. 31, 2026.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","nushagak_mulchatna_eo":"Sockeye: 10 per day, 10 in possession through 2026-12-31; other salmon remain 5 combined.","wood_river_eo":"Sockeye: 10 per day, 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Arctic Char','arctic-char','freshwater','June 8-October 31 and November 1-June 7; see seasonal limits.','June 8-October 31: 3 per day combined with Dolly Varden. November 1-June 7: 10 per day combined.','June 8-October 31: 3 in possession combined. November 1-June 7: 10 in possession combined.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","june_8_october_31":"3 per day, 3 in possession combined.","november_1_june_7":"10 per day, 10 in possession combined."}'::jsonb),
    ('Dolly Varden','dolly-varden','freshwater','June 8-October 31 and November 1-June 7; see seasonal limits.','June 8-October 31: 3 per day combined with Arctic Char. November 1-June 7: 10 per day combined.','June 8-October 31: 3 in possession combined. November 1-June 7: 10 in possession combined.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","june_8_october_31":"3 per day, 3 in possession combined.","november_1_june_7":"10 per day, 10 in possession combined."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','freshwater','Open year-round; seasonal bag limits apply.','June 8-October 31: 2 per day. November 1-June 7: 5 per day.','June 8-October 31: 2 in possession. November 1-June 7: 5 in possession.','Only 1 may be 20 inches or longer.','Bristol Bay general freshwater rule. Special waters may differ.','{"june_8_october_31":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","november_1_june_7":"5 per day, 5 in possession; only 1 may be 20 inches or longer."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','freshwater','Open year-round unless a special regulation applies.','2 per day.','2 in possession.',null,'Special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','freshwater','Open year-round unless a special regulation applies.','4 per day.','4 in possession.',null,'Special waters may differ.','{"daily_limit":"4 per day.","possession_limit":"4 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Northern Pike','northern-pike','freshwater','Open year-round unless a special regulation applies.','5 per day.','5 in possession.','Only 1 may be 30 inches or longer.','Special waters may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","large_fish_limit":"Only 1 may be 30 inches or longer."}'::jsonb),
    ('Burbot','burbot','freshwater','Open year-round unless a special regulation applies.','15 per day.','15 in possession.',null,'Special waters may differ.','{"daily_limit":"15 per day.","possession_limit":"15 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Pacific Halibut','pacific-halibut','saltwater','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federally managed. Guided angler limits are set by federal regulations.','{"season":"February 1-December 31 open.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits are federal."}'::jsonb)
  ) as x(species_name,species_key,water_type,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='bristol-bay-general' and q.verification_status='verified'
  );

  -- BRISTOL BAY: current 2026 sockeye emergency-order areas.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,special_restrictions,
    rule_details,official_reference,source_id,effective_from,effective_to,
    verification_status,verified_at
  )
  select 'AK','Sockeye Salmon','sockeye-salmon','waterbody',x.area_name,x.area_key,
    'freshwater','June 30-December 31, 2026','10 per day','10 in possession',
    '2026 ADF&G emergency order: limit increased to 10 sockeye per day and 10 in possession. Other salmon, except king and sockeye, remain 5 combined.',
    x.details,x.reference,v_sw,'2026-06-30','2026-12-31','verified',now()
  from (values
    ('Nushagak-Mulchatna River Drainage','bristol-bay-nushagak-mulchatna','{"emergency_order":"2-RS-2-37-26","sockeye_limit":"10 per day, 10 in possession through 2026-12-31.","other_salmon":"Other salmon, excluding king and sockeye, remain 5 combined."}'::jsonb,'ADF&G EO 2-RS-2-37-26, released June 29, 2026.'),
    ('Wood River Drainage','bristol-bay-wood-river','{"emergency_order":"2-RS-2-36-26","sockeye_limit":"10 per day, 10 in possession through 2026-12-31; no size limit.","other_salmon":"Other salmon, excluding king and sockeye, remain 5 combined."}'::jsonb,'ADF&G EO 2-RS-2-36-26, released June 29, 2026.')
  ) as x(area_name,area_key,details,reference)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key='sockeye-salmon'
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- KODIAK ISLAND FRESH WATER: road zone and remote zone.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',x.area_name,x.area_key,
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Kodiak Island Fresh Water, page 24; 2026 emergency orders where noted.',
    v_sw,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','Kodiak Island — General Freshwater','kodiak-freshwater-general','Open year-round except where closed by emergency order or special regulation.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 2 in possession. Under 20 inches: 10 in possession.',null,'Annual limit 5 fish. Karluk and Ayakulik River drainages closed to king salmon fishing in 2026.','{"20_inches_or_longer":"2 per day, 2 in possession.","under_20_inches":"10 per day, 10 in possession.","annual_limit":"5 fish; harvest record required.","closures":"Karluk and Ayakulik River drainages closed to king salmon fishing in 2026."}'::jsonb),
    ('Chum Salmon','chum-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Coho, Pink, and Sockeye. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Combined salmon limits apply to Chum, Coho, Pink, and Sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined.","under_20_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Coho Salmon','coho-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Chum, Pink, and Sockeye. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Combined salmon limits apply to Chum, Coho, Pink, and Sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined.","under_20_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Pink Salmon','pink-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Chum, Coho, and Sockeye. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Combined salmon limits apply to Chum, Coho, Pink, and Sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined.","under_20_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Chum, Coho, and Pink. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Ayakulik River has a 2026 sockeye limit of 10 per day; Buskin River is closed to sockeye sport fishing through Dec. 31, 2026.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined in the general remote zone.","under_20_inches":"10 per day, 10 in possession combined.","ayakulik_eo":"Sockeye 10 per day, 10 in possession through 2026-12-31; king salmon fishing closed.","buskin_eo":"Sport fishing for sockeye salmon, including catch-and-release, closed through 2026-12-31."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations apply.','2 per day combined with Steelhead.','2 in possession combined with Steelhead.','Only 1 may be 20 inches or longer.','Annual limit of 2 rainbow/steelhead trout 20 inches or longer; harvest record required. Road Zone is catch-and-release except listed stocked lakes.','{"daily_limit":"2 per day, 2 in possession combined with Steelhead; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required.","road_zone":"Catch-and-release only in Road Zone except listed stocked lakes, where rainbow trout are 10 per day and 10 in possession, only 1 may be 20 inches or longer."}'::jsonb),
    ('Steelhead','steelhead','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations apply.','2 per day combined with Rainbow Trout.','2 in possession combined with Rainbow Trout.','Only 1 may be 20 inches or longer.','Annual limit of 2 rainbow/steelhead trout 20 inches or longer; harvest record required. Road Zone is catch-and-release except listed stocked lakes.','{"daily_limit":"2 per day, 2 in possession combined with Rainbow Trout; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required.","road_zone":"Catch-and-release only except listed stocked lakes."}'::jsonb),
    ('Arctic Char','arctic-char','Kodiak Island — General Freshwater','kodiak-freshwater-general','Open year-round unless special regulations apply.','10 per day combined with Dolly Varden.','10 in possession combined with Dolly Varden.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','Kodiak Island — General Freshwater','kodiak-freshwater-general','Open year-round unless special regulations apply.','10 per day combined with Arctic Char.','10 in possession combined with Arctic Char.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb)
  ) as x(species_name,species_key,area_name,area_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- KODIAK: Ayakulik and Buskin current sockeye emergency orders.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,special_restrictions,
    rule_details,official_reference,source_id,effective_from,effective_to,
    verification_status,verified_at
  )
  select 'AK','Sockeye Salmon','sockeye-salmon','waterbody',x.area_name,x.area_key,
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.special_text,
    x.details,x.reference,v_sw,x.start_date,'2026-12-31','verified',now()
  from (values
    ('Ayakulik River Drainage','kodiak-ayakulik-sockeye','June 26-December 31, 2026','10 per day','10 in possession','King salmon fishing remains closed; incidental king salmon must be immediately returned to the water.','{"emergency_order":"2-RS-4-30-26","sockeye_limit":"10 per day; 10 in possession through 2026-12-31.","king_salmon":"Sport fishing for king salmon remains closed; incidentally caught kings must be immediately returned to the water."}'::jsonb,'ADF&G EO 2-RS-4-30-26, released June 24, 2026.','2026-06-26'::date),
    ('Buskin River Drainage','kodiak-buskin-sockeye','June 24-December 31, 2026','Closed to sport fishing','No retention or possession','Sport fishing for sockeye salmon is closed, including catch-and-release; incidentally caught sockeye must be released immediately without removing them from the water.','{"emergency_order":"2-RS-4-27-26","closure":"Sport fishing for sockeye salmon, including catch-and-release, is closed through 2026-12-31.","incidental_catch":"Do not target, possess, retain, or remove incidentally caught sockeye from the water."}'::jsonb,'ADF&G EO 2-RS-4-27-26, released June 22, 2026.','2026-06-24'::date)
  ) as x(area_name,area_key,season_text,daily_text,possession_text,special_text,details,reference,start_date)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key='sockeye-salmon'
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- KODIAK / ALASKA PENINSULA / ALEUTIANS SALT WATER.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',x.area_name,x.area_key,
    'saltwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Alaska Peninsula, Aleutian Islands, and Kodiak Island Salt Waters, pages 21-23; 2026 ADF&G emergency orders.',
    v_sw,'2026-01-01','verified',now()
  from (values
    ('Pacific Halibut','pacific-halibut','Alaska Peninsula, Aleutian Islands, and Kodiak — Salt Water','sw-kodiak-peninsula-halibut','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federally managed. Guided angler limits are federal.','{"season":"February 1-December 31 open.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits are federal."}'::jsonb),
    ('Lingcod','lingcod','Alaska Peninsula, Aleutian Islands, and Kodiak — Salt Water','sw-kodiak-peninsula-lingcod','July 1-December 31 open; January 1-June 30 closed.','Remainder of area: 2 per day. Northern Afognak/Shuyak special area: 1 per day.','Remainder of area: 4 in possession. Northern Afognak/Shuyak special area: 2 in possession.','Northern Afognak/Shuyak special area: 35 inches or longer.','Northern Afognak and Shuyak Islands north of Tonki Cape/Black Cape: 1 per day, 2 in possession, 35 inches or longer through Dec. 31, 2026.','{"general_season":"July 1-December 31.","general_limit":"2 per day, 4 in possession; no size limit.","afognak_shuyak_eo":"1 per day, 2 in possession, 35 inches or longer through 2026-12-31."}'::jsonb),
    ('Rockfish','rockfish','Alaska Peninsula and Aleutian Islands — Salt Water','sw-peninsula-aleutian-rockfish','Open year-round unless a special regulation or emergency order applies.','10 per day.','20 in possession.',null,'Kodiak and Afognak have separate limits.','{"daily_limit":"10 per day, 20 in possession.","kodiak_exception":"Kodiak and Afognak waters have separate limits; see separate Kodiak entries."}'::jsonb),
    ('Rockfish','rockfish','Kodiak Island — General Salt Water','sw-kodiak-rockfish-general','Open year-round unless a special regulation or emergency order applies.','5 per day.','10 in possession.',null,'Remainder of Kodiak Island: only 2 per day and 4 in possession may be nonpelagic; only 1 per day and 2 in possession may be Yelloweye Rockfish. 2026 EO zones have separate species-specific limits.','{"general_kodiak":"5 per day, 10 in possession; only 2 per day and 4 in possession may be nonpelagic; only 1 per day and 2 in possession may be Yelloweye Rockfish.","cape_ikolik_dangerous_cape_eo":"5 per day, 10 in possession; no more than 2 per day and 4 in possession of one rockfish species; max 1 per day and 2 in possession Yelloweye; max 1 per day and 2 in possession Black Rockfish.","north_afognak_shuyak_eo":"3 per day, 3 in possession; only 1 may be a single rockfish species."}'::jsonb),
    ('Rockfish','rockfish','Kodiak and Afognak — Cape Ikolik/Dangerous Cape EO Area','sw-kodiak-rockfish-eo-cape-ikolik','June 1-December 31, 2026','5 per day.','10 in possession.',null,'No more than 2 per day and 4 in possession may be one rockfish species; max 1 per day and 2 in possession Yelloweye; max 1 per day and 2 in possession Black Rockfish.','{"emergency_order":"2-RF-4-23-26","daily_limit":"5 per day, 10 in possession.","single_species_cap":"No more than 2 per day, 4 in possession of one species.","yelloweye_cap":"1 per day, 2 in possession.","black_rockfish_cap":"1 per day, 2 in possession."}'::jsonb),
    ('Rockfish','rockfish','Northern Afognak and Shuyak Islands — Salt Water','sw-north-afognak-shuyak-rockfish-eo','June 1-December 31, 2026','3 per day.','3 in possession.',null,'Only 1 may be a single rockfish species.','{"emergency_order":"2-RF-4-23-26","daily_limit":"3 per day, 3 in possession.","single_species_cap":"Only 1 may be a single rockfish species."}'::jsonb)
  ) as x(species_name,species_key,area_name,area_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- SOUTHCENTRAL: Kenai Peninsula fresh waters (excluding Kenai River and North Gulf Coast).
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — Kenai Peninsula Fresh Waters','southcentral-kenai-peninsula-fresh',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Kenai Peninsula Fresh Waters, pages 60-61.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','Closed to king salmon fishing in 2026 except Kasilof River and Ninilchik River.','Closed in all other Kenai Peninsula fresh waters.','No retention in closed waters.',null,'Kasilof and Ninilchik have separate 2026 emergency orders and rules. The combined annual limit of 5 king salmon 20 inches or longer applies across listed Southcentral areas where retention is allowed.','{"general_status":"King salmon fishing closed in 2026 except Kasilof River and Ninilchik River.","exceptions":"Kasilof River and Ninilchik River have separate rules and emergency orders.","annual_limit":"Combined annual limit of 5 fish 20 inches or longer across designated Southcentral areas."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Coho, Pink, and Sockeye; only 2 may be Coho. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','Combined salmon limits apply in unstocked lakes and flowing waters. Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Chum, Pink, and Sockeye; only 2 may be Coho. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','A Coho 16 inches or longer removed from the water must be retained and counts toward the angler’s limit. Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","handling":"A Coho 16 inches or longer removed from the water must be retained.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Chum, Coho, and Sockeye. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Chum, Coho, and Pink. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Steelhead. Lakes: 5 per day combined with Steelhead.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Combined with Steelhead. Total annual limit of 2 fish 20 inches or longer north of Point Adam across designated Southcentral areas.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer across designated Southcentral areas north of Point Adam; harvest record required."}'::jsonb),
    ('Steelhead','steelhead','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Rainbow Trout. Lakes: 5 per day combined with Rainbow Trout.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Combined with Rainbow Trout. Total annual limit of 2 fish 20 inches or longer north of Point Adam across designated Southcentral areas.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer across designated Southcentral areas north of Point Adam; harvest record required."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Dolly Varden. Lakes: 5 per day combined with Dolly Varden.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Arctic Char. Lakes: 5 per day combined with Arctic Char.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','Open year-round unless special regulations apply.','5 per day.','5 in possession.',null,'Special waters may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations apply.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 2 in possession. Under 20 inches: 10 in possession.','20 inches separates size groups.','Special waters may differ.','{"20_inches_or_longer":"2 per day, 2 in possession.","under_20_inches":"10 per day, 10 in possession."}'::jsonb),
    ('Burbot','burbot','Open year-round unless special regulations apply.','2 per day.','2 in possession.',null,'Special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='southcentral-kenai-peninsula-fresh'
      and q.verification_status='verified'
  );

  -- SOUTHCENTRAL: North Gulf Coast freshwaters.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — North Gulf Coast Freshwaters','southcentral-north-gulf-fresh',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, North Gulf Coast Freshwater, pages 70-73.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','Closed year-round to king salmon fishing, except youth-only fisheries specifically announced by ADF&G.','Closed.','No retention.',null,'2026 North Gulf Coast general rule. Check any current youth-only fishery announcement.','{"status":"Closed year-round to king salmon fishing; youth-only fisheries may be separately announced."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Coho, Pink, and Sockeye; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Coho, Pink, and Sockeye. Only 2 of the 3 large salmon may be Coho.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined, only 2 may be Coho; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined; only 2 may be Coho."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Chum, Pink, and Sockeye; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Chum, Pink, and Sockeye. Only 2 of the 3 salmon may be Coho.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined, only 2 may be Coho; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined; only 2 may be Coho."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Chum, Coho, and Sockeye; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Chum, Coho, and Sockeye.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Chum, Coho, and Pink; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Chum, Coho, and Pink.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Steelhead. Lakes: 5 per day combined with Steelhead.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Annual limit 2 rainbow/steelhead trout 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Steelhead','steelhead','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Rainbow Trout. Lakes: 5 per day combined with Rainbow Trout.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Annual limit 2 rainbow/steelhead trout 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Dolly Varden. Lakes: 5 per day combined with Dolly Varden.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Arctic Char. Lakes: 5 per day combined with Arctic Char.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','Open year-round unless special regulations apply.','5 per day.','5 in possession.',null,'Special waters may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations apply.','2 per day.','2 in possession.',null,'No size limit in North Gulf Coast freshwater general rule.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='southcentral-north-gulf-fresh'
      and q.verification_status='verified'
  );

  -- PRINCE WILLIAM SOUND: general fresh and salt water.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — Prince William Sound General Fresh and Salt Waters',
    'southcentral-prince-william-sound',x.water_type,x.season_text,x.daily_text,
    x.possession_text,x.minimum_text,x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Prince William Sound, pages 74-75.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','freshwater','Open year-round unless a special regulation applies.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 4 in possession. Under 20 inches: 10 in possession.',null,'No annual limit or harvest recording requirement; king salmon stamp is required. Charter operators and crew may not retain king salmon while clients are on board.','{"freshwater_20_inches_or_longer":"2 per day, 4 in possession.","freshwater_under_20_inches":"10 per day, 10 in possession.","annual_limit":"No annual limit or recording requirement; king stamp required."}'::jsonb),
    ('Chinook Salmon','chinook-salmon','saltwater','April 1-September 15: 1 per day, 1 in possession, any size by 2026 emergency order. September 16-March 31: 2 per day, 4 in possession, no size limit.','April 1-September 15: 1 per day. September 16-March 31: 2 per day.','April 1-September 15: 1 in possession. September 16-March 31: 4 in possession.',null,'Terminal Harvest Areas have separate year-round limits. Charter operators and crew may not retain king salmon while clients are on board.','{"saltwater_april_1_september_15":"1 per day, 1 in possession, any size by 2026 emergency order.","saltwater_september_16_march_31":"2 per day, 4 in possession, no size limit.","terminal_harvest_areas":"Whittier, Cordova, Valdez, and Chenega Terminal Harvest Areas: 2 per day, 4 in possession, year-round.","annual_limit":"No annual limit or recording requirement; king stamp required."}'::jsonb),
    ('Chum Salmon','chum-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Coho, Pink, and Sockeye Salmon.','12 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Coho Salmon','coho-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Pink, and Sockeye Salmon.','12 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Pink Salmon','pink-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Sockeye Salmon.','12 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Pink Salmon.','12 in possession combined with Chum, Coho, and Pink Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Chum Salmon','chum-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Coho, Pink, and Sockeye Salmon.','12 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon. Pink and Chum taken in sport fisheries may be used as bait but count toward the bag limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho.","bait_note":"Pink and Chum sport-caught salmon used as bait count toward the bag limit and must not be alive."}'::jsonb),
    ('Coho Salmon','coho-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Pink, and Sockeye Salmon.','12 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Pink Salmon','pink-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Sockeye Salmon.','12 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon. Pink and Chum used as bait count toward bag limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho.","bait_note":"Pink and Chum sport-caught salmon used as bait count toward the bag limit and must not be alive."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Pink Salmon.','12 in possession combined with Chum, Coho, and Pink Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','freshwater','June 15-April 14 open for unstocked lakes and flowing waters; stocked lakes open year-round.','Unstocked lakes and flowing waters: 2 per day. Stocked lakes: 10 per day.','Unstocked lakes and flowing waters: 2 in possession. Stocked lakes: 10 in possession.','Unstocked lakes, flowing waters, and salt waters: 11-inch minimum and 16-inch maximum during June 15-April 14.','Combined with Steelhead and Cutthroat Trout. Stocked lakes have separate limits.','{"unstocked_lakes_flowing_and_salt":"June 15-April 14: 2 per day, 2 in possession, 11-inch minimum and 16-inch maximum, combined with Steelhead and Cutthroat.","stocked_lakes":"10 per day, 10 in possession, no size limit."}'::jsonb),
    ('Steelhead','steelhead','freshwater','June 15-April 14 open for unstocked lakes and flowing waters; stocked lakes open year-round.','Unstocked lakes and flowing waters: 2 per day. Stocked lakes: 10 per day.','Unstocked lakes and flowing waters: 2 in possession. Stocked lakes: 10 in possession.','Unstocked lakes, flowing waters, and salt waters: 11-inch minimum and 16-inch maximum during June 15-April 14.','Combined with Rainbow Trout and Cutthroat Trout.','{"unstocked_lakes_flowing_and_salt":"June 15-April 14: 2 per day, 2 in possession, 11-inch minimum and 16-inch maximum, combined with Rainbow Trout and Cutthroat.","stocked_lakes":"10 per day, 10 in possession, no size limit."}'::jsonb),
    ('Arctic Char','arctic-char','freshwater','Open year-round unless a special regulation applies.','10 per day combined with Dolly Varden.','10 in possession combined with Dolly Varden.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','freshwater','Open year-round unless a special regulation applies.','10 per day combined with Arctic Char.','10 in possession combined with Arctic Char.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','freshwater','Open year-round unless a special regulation applies.','10 per day.','10 in possession.',null,'Special waters may differ.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','freshwater','Open year-round unless a special regulation applies.','2 per day.','2 in possession.',null,'Special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lingcod','lingcod','saltwater','July 1-December 31 open; January 1-June 30 closed.','1 per day.','1 in possession.','Minimum 35 inches with head attached, or 28 inches with head removed.','Deepwater release device required when sport fishing in salt water.','{"season":"July 1-December 31.","daily_limit":"1 per day, 1 in possession.","minimum_size":"35 inches with head attached, or 28 inches with head removed."}'::jsonb),
    ('Rockfish','rockfish','saltwater','Open year-round unless a special regulation applies.','3 per day.','6 in possession.',null,'Only 1 per day and 1 in possession may be a nonpelagic rockfish. January 1-June 30: no retention of Yelloweye Rockfish. Deepwater release device required.','{"daily_limit":"3 per day, 6 in possession.","nonpelagic_limit":"Only 1 per day, 1 in possession may be nonpelagic.","yelloweye":"No retention January 1-June 30.","release_device":"Deepwater release device required."}'::jsonb),
    ('Pacific Halibut','pacific-halibut','saltwater','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federally managed. Guided angler limits are federal.','{"season":"February 1-December 31 open.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits are federal."}'::jsonb)
  ) as x(species_name,species_key,water_type,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='southcentral-prince-william-sound'
      and q.waterbody_type=x.water_type and q.verification_status='verified'
  );

  -- PRINCE WILLIAM SOUND: selected Copper River Highway streams special area.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,special_restrictions,
    rule_details,official_reference,source_id,effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'waterbody',
    'Prince William Sound — Copper River Highway Streams','pws-copper-river-highway-streams',
    'freshwater','Open year-round unless a stream-specific closure applies.',
    '3 per day combined with the other listed salmon species.',
    '3 in possession combined with the other listed salmon species.',
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Prince William Sound, page 75.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chum Salmon','chum-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","coho_handling":"A Coho removed from the water must be retained and counts toward the daily limit.","special_areas":"Eyak Lake, Eccles Creek, and Hartney Creek have year-round salmon closures; other named streams have separate limits."}'::jsonb),
    ('Coho Salmon','coho-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","coho_handling":"A Coho removed from the water must be retained and counts toward the daily limit.","special_areas":"Eyak Lake, Eccles Creek, and Hartney Creek have year-round salmon closures; other named streams have separate limits."}'::jsonb),
    ('Pink Salmon','pink-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","special_areas":"Eyak Lake, Eccles Creek, and Hartney Creek have year-round salmon closures; other named streams have separate limits."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","special_areas":"Johnstone Bay fresh waters: only 2 per day and 2 in possession may be Coho. Robe River downstream section: only 1 per day and 1 in possession may be Sockeye and only 1 Coho."}'::jsonb)
  ) as x(species_name,species_key,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='pws-copper-river-highway-streams'
      and q.verification_status='verified'
  );

end $$;

-- Reminder: Alaska's published summaries are not a complete digest of all rules.
-- Check the exact drainage/management area and current ADF&G emergency orders.


-- ============================================================================
-- Consolidated from 202611260017_alaska_naknek_king_salmon_correction.sql
-- ============================================================================
-- FishBound Alaska named-water correction batch — November 2026
-- Adds the current, drainage-specific Naknek River king salmon rule.
-- ADF&G announced this rule became effective July 12, 2026.
-- This script is additive and safe to rerun.

do $$
declare
  v_source uuid;
begin
  select id into v_source
  from public.regulation_sources
  where state_code = 'AK'
    and source_title = '2026 Southwest Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc
  limit 1;

  if v_source is null then
    raise exception 'Missing Alaska Southwest 2026 regulation source. Run the Alaska regional batch first.';
  end if;

  insert into public.regulation_rules (
    state_code,
    species_name,
    species_key,
    rule_scope,
    waterbody_name,
    waterbody_key,
    waterbody_type,
    season_open,
    daily_bag_limit,
    possession_limit,
    minimum_length,
    special_restrictions,
    rule_details,
    official_reference,
    source_id,
    effective_from,
    verification_status,
    verified_at
  )
  select
    'AK',
    'Chinook Salmon',
    'chinook-salmon',
    'waterbody',
    'Naknek River Drainage',
    'bristol-bay-naknek-king',
    'freshwater',
    'May 1-July 31',
    '20 inches or longer: 3 per day; under 20 inches: 10 per day.',
    '20 inches or longer: 3 in possession; under 20 inches: 10 in possession.',
    '20 inches separates the size groups; among fish 28 inches or longer, only 1 may be retained per day.',
    'Annual limit: 5 Chinook Salmon 20 inches or longer from the Naknek River Drainage; no more than 2 of those may be 28 inches or longer. Harvested fish 20 inches or longer must be recorded immediately. Only designated waters are open; check the official drainage map and current emergency orders.',
    jsonb_build_object(
      'season', 'May 1-July 31.',
      'fish_20_inches_or_longer', '3 per day, 3 in possession; only 1 may be 28 inches or longer.',
      'fish_under_20_inches', '10 per day, 10 in possession; no annual limit.',
      'annual_limit', '5 fish 20 inches or longer from the entire Naknek River Drainage; only 2 may be 28 inches or longer.',
      'harvest_record', 'Immediately record each harvested Chinook Salmon 20 inches or longer.',
      'effective_date', '2026-07-12',
      'water_access_note', 'King salmon fishing is open only in designated waters; closed waters and markers still apply.'
    ),
    'ADF&G 2026 Bristol Bay Sport Fishing Regulation notice, released July 14, 2026; effective July 12, 2026. See also 2026 Southwest Alaska Sport Fishing Regulations Summary, Bristol Bay section.',
    v_source,
    '2026-07-12',
    'verified',
    now()
  where not exists (
    select 1
    from public.regulation_rules r
    where r.state_code = 'AK'
      and r.species_key = 'chinook-salmon'
      and r.waterbody_key = 'bristol-bay-naknek-king'
      and r.verification_status = 'verified'
  );
end $$;


-- ============================================================================
-- Consolidated from 202611260018_alaska_anchorage_bowl_general_rules.sql
-- ============================================================================
-- FishBound Alaska Southcentral — Anchorage Bowl general freshwater rules
-- 2026 official ADF&G summary. Additive and safe to rerun.
-- Covers the Anchorage Bowl inclusive waters only; it does not replace
-- individual creek, lake, stocked-water, or emergency-order exceptions.

do $$
declare
  v_source uuid;
begin
  select id into v_source
  from public.regulation_sources
  where state_code = 'AK'
    and source_title = '2026 Southcentral Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc
  limit 1;

  if v_source is null then
    raise exception 'Missing 2026 Southcentral Alaska source row. Run the prior Alaska regional batches first.';
  end if;

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope,
    waterbody_name, waterbody_key, waterbody_type,
    season_open, daily_bag_limit, possession_limit, minimum_length,
    special_restrictions, rule_details, official_reference,
    source_id, effective_from, verification_status, verified_at
  )
  select
    'AK', x.species_name, x.species_key, 'region',
    'Southcentral Alaska — Anchorage Bowl General Fresh Waters',
    'southcentral-anchorage-bowl-general',
    'freshwater',
    x.season_text, x.daily_text, x.possession_text, x.minimum_text,
    x.special_text, x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Anchorage Bowl, pages 38-39.',
    v_source, '2026-01-01', 'verified', now()
  from (values
    (
      'Chinook Salmon','chinook-salmon',
      'Closed in 2026 except for the designated Ship Creek fishery.',
      'Closed to king salmon fishing in 2026 by emergency order.',
      'No retention under this Anchorage Bowl general rule.',
      null,
      'Ship Creek has a separate designated fishery and separate limits; do not apply this general closure to the open Ship Creek section.',
      jsonb_build_object(
        'general_rule','King salmon fishing is closed in the Anchorage Bowl in 2026 by emergency order.',
        'exception','See the separate Ship Creek drainage rules; other local exceptions must be checked against the current ADF&G emergency orders.'
      )
    ),
    (
      'Chum Salmon','chum-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Coho, Pink, and Sockeye Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      null,
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with King, Coho, Pink, and Sockeye Salmon.'
      )
    ),
    (
      'Coho Salmon','coho-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Chum, Pink, and Sockeye Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      'A Coho Salmon 16 inches or longer removed from the water must be retained and counts toward the angler’s bag limit.',
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with other salmon.',
        'handling','A Coho Salmon 16 inches or longer removed from the water must be retained and counts toward the original angler’s bag limit.'
      )
    ),
    (
      'Pink Salmon','pink-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Chum, Coho, and Sockeye Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      null,
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with other salmon.'
      )
    ),
    (
      'Sockeye Salmon','sockeye-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Chum, Coho, and Pink Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      null,
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with other salmon.'
      )
    ),
    (
      'Rainbow Trout','rainbow-trout',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 2 per day, 2 in possession. In stocked lakes: 5 per day, 5 in possession.',
      'Same as daily limit.',
      'Only 1 may be 20 inches or longer.',
      'Rainbow Trout and Steelhead share the combined limit. Total annual limit of 2 Rainbow Trout/Steelhead 20 inches or longer taken north of Point Adam across the listed Southcentral areas, including Anchorage Bowl. Harvest record required for retained fish 20 inches or longer.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','2 per day, 2 in possession; only 1 may be 20 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession; only 1 may be 20 inches or longer.',
        'combined_species','Rainbow Trout and Steelhead.',
        'annual_limit','2 Rainbow Trout/Steelhead 20 inches or longer total north of Point Adam across the listed Southcentral management areas.',
        'harvest_record','Immediately record retained Rainbow Trout/Steelhead 20 inches or longer.'
      )
    ),
    (
      'Steelhead','steelhead',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 2 per day, 2 in possession. In stocked lakes: 5 per day, 5 in possession.',
      'Same as daily limit.',
      'Only 1 may be 20 inches or longer.',
      'Rainbow Trout and Steelhead share the combined limit. Total annual limit of 2 Rainbow Trout/Steelhead 20 inches or longer taken north of Point Adam across the listed Southcentral areas, including Anchorage Bowl. Harvest record required for retained fish 20 inches or longer.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','2 per day, 2 in possession; only 1 may be 20 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession; only 1 may be 20 inches or longer.',
        'combined_species','Rainbow Trout and Steelhead.',
        'annual_limit','2 Rainbow Trout/Steelhead 20 inches or longer total north of Point Adam across the listed Southcentral management areas.',
        'harvest_record','Immediately record retained Rainbow Trout/Steelhead 20 inches or longer.'
      )
    ),
    (
      'Arctic Char','arctic-char',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 5 per day, 5 in possession. In stocked lakes: 5 per day, 5 in possession.',
      '5 in possession, combined with Dolly Varden.',
      'In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.',
      'Arctic Char and Dolly Varden share a combined limit. Stocked-water exceptions may apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','5 per day, 5 in possession combined with Dolly Varden; only 1 may be 12 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession combined with Dolly Varden.',
        'combined_species','Arctic Char and Dolly Varden.'
      )
    ),
    (
      'Dolly Varden','dolly-varden',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 5 per day, 5 in possession. In stocked lakes: 5 per day, 5 in possession.',
      '5 in possession, combined with Arctic Char.',
      'In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.',
      'Dolly Varden and Arctic Char share a combined limit. Stocked-water exceptions may apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','5 per day, 5 in possession combined with Arctic Char; only 1 may be 12 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession combined with Arctic Char.',
        'combined_species','Dolly Varden and Arctic Char.'
      )
    ),
    (
      'Arctic Grayling','arctic-grayling',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 2 per day, 2 in possession. In stocked lakes: 5 per day, 5 in possession.',
      'Same as daily limit.',
      null,
      'Symphony Lake has a special regulation: 2 Rainbow Trout per day and 5 Arctic Grayling per day, with only 1 Grayling 12 inches or longer.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','2 per day, 2 in possession.',
        'stocked_lakes','5 per day, 5 in possession.',
        'symphony_lake_exception','5 Arctic Grayling per day, 5 in possession; only 1 may be 12 inches or longer.'
      )
    ),
    (
      'Lake Trout','lake-trout',
      'Open year-round.',
      '2 per day.',
      '2 in possession.',
      'No size limit.',
      'General Anchorage Bowl rule. Check specific waterbody regulations before fishing.',
      jsonb_build_object('daily_limit','2 per day.','possession_limit','2 in possession.','size_limit','No size limit.')
    ),
    (
      'Northern Pike','northern-pike',
      'Open year-round.',
      'No limit.',
      'No limit.',
      null,
      'Invasive species. Live release is prohibited; live Northern Pike may not be returned to the water. Follow applicable lawful handling and disposal rules.',
      jsonb_build_object(
        'daily_limit','No limit.',
        'possession_limit','No limit.',
        'live_release','Prohibited; live Northern Pike may not be released.'
      )
    )
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules r
    where r.state_code='AK'
      and r.species_key=x.species_key
      and r.waterbody_key='southcentral-anchorage-bowl-general'
      and r.verification_status='verified'
  );
end $$;


-- ============================================================================
-- Consolidated from 202611300003_special_water_rules_batch_1.sql
-- ============================================================================
-- FishBound 2026 special-water rules: verified starter coverage
-- Official special-water exceptions transcribed for Arizona and Michigan only.
-- This is NOT yet complete coverage of all 50 states or all named waters.
-- Safe to rerun: source records are reused and rule rows are checked before insert.
-- Sources:
-- Arizona: https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf
-- Michigan: https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf

do $$
declare
  v_source_id uuid;
begin
  -- ARIZONA special waters: limits and restrictions listed in the 2025-2026 booklet.
  select id into v_source_id
  from public.regulation_sources
  where state_code='AZ'
    and source_url='https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf'
    and regulation_year=2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,effective_from,effective_to,
      checked_at,source_type,verification_status,notes
    ) values (
      'AZ','Arizona Game and Fish Department','2025 & 2026 Fishing Regulations (January 2026 amendment)',
      'https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf',
      2026,'2025-01-01','2026-12-31',now(),'official','verified',
      'Official AZGFD special-water rules. Emergency and in-season updates may supersede the printed booklet.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,rule_scope,
    season_open,season_close,daily_bag_limit,minimum_length,gear_restrictions,special_restrictions,
    rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'AZ',r.species_name,r.species_key,r.waterbody_name,r.waterbody_key,r.waterbody_type,'waterbody',
    r.season_open,r.season_close,r.daily_bag_limit,r.minimum_length,r.gear_restrictions,r.special_restrictions,
    r.rule_details,r.reference,v_source_id,r.effective_from,r.effective_to,'verified',now()
  from (values
    ('Rainbow Trout','rainbow-trout','Chevelon Creek','chevelon-creek','creek',
      'Open year-round unless otherwise closed',null::text,'2 trout per day','No size limit listed',
      'Artificial flies and lures only',
      'Applies from the confluence with Willow Springs Creek to Chevelon Crossing, including Chevelon Canyon Lake.',
      jsonb_build_object('reach','From confluence with Willow Springs Creek to Chevelon Crossing, including Chevelon Canyon Lake','daily_limit','2 trout','gear','Artificial fly and lure only'),
      '2025 & 2026 Arizona Fishing Regulations, Special Regulations, Chevelon Creek entry, p. 10',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Brown Trout','brown-trout','Chevelon Creek','chevelon-creek','creek',
      'September 1 through March 31 for unlimited trout in the downstream reach',null::text,'Unlimited from Chevelon Crossing to the Little Colorado River during Sept. 1–March 31','No size limit listed',
      null::text,
      'The unlimited seasonal rule applies only from Chevelon Crossing to the Little Colorado River. Statewide trout bag limits apply there from April 1 through August 31.',
      jsonb_build_object('reach','From Chevelon Crossing to the Little Colorado River','seasonal_limit','Unlimited rainbow and brown trout Sept. 1–March 31','other_dates','Statewide trout daily bag limit applies April 1–August 31'),
      '2025 & 2026 Arizona Fishing Regulations, Special Regulations, Chevelon Creek entry, p. 10',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Rainbow Trout','rainbow-trout','Frye Mesa Reservoir','frye-mesa-reservoir','reservoir',
      'Open year-round unless otherwise closed',null::text,'2 trout per day in any combination','No size limit listed',
      null::text,'Special-water trout limit is two fish.',
      jsonb_build_object('daily_limit','2 trout in any combination'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Channel Catfish','channel-catfish','Dankworth Pond','dankworth-pond','pond',
      'Open year-round unless otherwise closed',null::text,'4 catfish per day in any combination','No size limit listed',
      null::text,'Special-water catfish limit is four fish.',
      jsonb_build_object('daily_limit','4 catfish in any combination'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Channel Catfish','channel-catfish','Parker Canyon Lake','parker-canyon-lake','lake',
      'Open year-round unless otherwise closed',null::text,'4 channel catfish per day','No size limit listed',
      null::text,'Special-water channel catfish limit is four fish.',
      jsonb_build_object('daily_limit','4 channel catfish'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Channel Catfish','channel-catfish','Roper Lake','roper-lake','lake',
      'Open year-round unless otherwise closed',null::text,'4 catfish per day in any combination','No size limit listed',
      null::text,'Special-water catfish limit is four fish.',
      jsonb_build_object('daily_limit','4 catfish in any combination'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date)
  ) as r(species_name,species_key,waterbody_name,waterbody_key,waterbody_type,season_open,season_close,daily_bag_limit,minimum_length,gear_restrictions,special_restrictions,rule_details,reference,effective_from,effective_to)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='AZ' and x.species_key=r.species_key
      and x.rule_scope='waterbody' and x.waterbody_key=r.waterbody_key
      and x.source_id=v_source_id
  );

  -- MICHIGAN: Saginaw Bay / lower Saginaw River Walleye exception.
  select id into v_source_id
  from public.regulation_sources
  where state_code='MI'
    and source_url='https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf'
    and regulation_year=2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,effective_from,effective_to,
      checked_at,source_type,verification_status,notes
    ) values (
      'MI','Michigan Department of Natural Resources','2026 Michigan Fishing Regulations',
      'https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf',
      2026,'2026-04-01','2027-03-31',now(),'official','verified',
      'Official Michigan DNR 2026 digest; county, lake, and river exceptions may override general statewide rules.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,rule_scope,
    season_open,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,
    source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'MI',r.species_name,r.species_key,r.waterbody_name,r.waterbody_key,r.waterbody_type,'waterbody',
    r.season_open,r.daily_bag_limit,r.minimum_length,r.special_restrictions,r.rule_details,r.reference,
    v_source_id,'2026-04-01','2027-03-31','verified',now()
  from (values
    ('Walleye','walleye','Saginaw Bay and lower Saginaw River','saginaw-bay-lower-saginaw-river','bay/river',
      'Open all year','8 per day','13 inches',
      'Applies to Lake Huron waters of MH-4 including Saginaw Bay and lower Saginaw River, including tributaries, from the river mouth upstream to the West Center Street (Douglas G. Schenk) Bridge.',
      jsonb_build_object('area','Lake Huron waters of MH-4 including Saginaw Bay and lower Saginaw River and tributaries, from the river mouth upstream to West Center Street (Douglas G. Schenk) Bridge','daily_limit','8 walleye','minimum_length','13 inches','season','Open all year'),
      '2026 Michigan Fishing Regulations, Walleye Note 3, p. 13')
  ) as r(species_name,species_key,waterbody_name,waterbody_key,waterbody_type,season_open,daily_bag_limit,minimum_length,special_restrictions,rule_details,reference)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='MI' and x.species_key=r.species_key
      and x.rule_scope='waterbody' and x.waterbody_key=r.waterbody_key
      and x.source_id=v_source_id
  );
end $$;


-- FishBound 2026: 50-STATE FRESHWATER SOURCE MASTER
-- Registers one official state-agency freshwater research source for every state.
-- IMPORTANT: This is a source-registration master, NOT a complete rules dataset.
-- It does not invent seasons, bag limits, size limits, or gear restrictions.
-- Sources are marked needs_review until current freshwater regulations are checked
-- and species/waterbody-specific rules are transcribed into regulation_rules.
-- Existing verified rule rows are preserved. Safe to rerun.
-- Run after 202611260001_fishbound_regulations.sql and source-catalog setup.

do $$
declare n integer;
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run FishBound regulation schema migrations first.';
  end if;
  select count(*) into n from public.regulation_states;
  if n <> 50 then raise exception 'Expected 50 states; found %.', n; end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select
  s.state_code,
  s.agency_name,
  '2026-2027 Freshwater Fishing Regulations - official agency source (review required)',
  s.agency_url,
  2026,
  now(),
  'official',
  'needs_review',
  'Agency landing page registered for freshwater research. Confirm the current freshwater guide, effective dates, species limits, regional/district rules, named-water exceptions, and emergency orders before inserting verified rule rows. Great Lakes rules are freshwater.'
from public.regulation_states s
where not exists (
  select 1
  from public.regulation_sources x
  where x.state_code = s.state_code
    and x.regulation_year = 2026
    and x.source_title = '2026-2027 Freshwater Fishing Regulations - official agency source (review required)'
);

select
  count(*) as freshwater_sources_registered,
  count(*) filter (where verification_status = 'verified') as verified_freshwater_sources,
  (select count(*) from public.regulation_rules where verification_status = 'verified') as existing_verified_rules
from public.regulation_sources
where regulation_year = 2026
  and source_title = '2026-2027 Freshwater Fishing Regulations - official agency source (review required)';


-- FishBound 2026: 50-STATE SALTWATER SOURCE MASTER
-- Registers an official state-agency research starting point for all 50 states.
-- IMPORTANT: This is a source-registration master, NOT a complete rules dataset.
-- It does not invent marine seasons, bag limits, size limits, or gear restrictions.
-- Sources are marked needs_review until marine applicability and current rules
-- are checked. Landlocked states may have no state ocean-saltwater jurisdiction;
-- Great Lakes fishing is freshwater, not saltwater. Federal waters are separate.
-- Existing verified rule rows are preserved. Safe to rerun.
-- Run after 202611260001_fishbound_regulations.sql and source-catalog setup.

do $$
declare n integer;
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run FishBound regulation schema migrations first.';
  end if;
  select count(*) into n from public.regulation_states;
  if n <> 50 then raise exception 'Expected 50 states; found %.', n; end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select
  s.state_code,
  s.agency_name,
  '2026-2027 Saltwater / Marine Recreational Fishing Regulations - applicability review required',
  s.agency_url,
  2026,
  now(),
  'official',
  'needs_review',
  'Official state agency starting point only. Confirm whether the state has coastal/marine recreational jurisdiction and locate its current marine guide. Landlocked states generally have no state ocean-saltwater rules; Great Lakes waters are freshwater. Check state waters, federal waters, interstate/federal management measures, species rules, effective dates, and emergency actions before inserting verified rules.'
from public.regulation_states s
where not exists (
  select 1
  from public.regulation_sources x
  where x.state_code = s.state_code
    and x.regulation_year = 2026
    and x.source_title = '2026-2027 Saltwater / Marine Recreational Fishing Regulations - applicability review required'
);

select
  count(*) as saltwater_sources_registered,
  count(*) filter (where verification_status = 'verified') as verified_saltwater_sources,
  (select count(*) from public.regulation_rules where verification_status = 'verified') as existing_verified_rules
from public.regulation_sources
where regulation_year = 2026
  and source_title = '2026-2027 Saltwater / Marine Recreational Fishing Regulations - applicability review required';



-- ============================================================================
-- FISHBOUND SPECIES COVERAGE MATRIX
-- Creates a review checklist for every guide species in every state and water type.
-- These are NOT fishing-rule records and do NOT create seasons, bag limits, or sizes.
-- A coverage row stays needs_review until the exact official rule and applicability
-- have been researched. This prevents unknown limits from appearing as real rules.
-- ============================================================================
create table if not exists public.regulation_species_coverage (
  state_code text not null references public.regulation_states(state_code) on delete cascade,
  species_key text not null,
  species_name text not null,
  species_category text not null,
  water_type text not null check (water_type in ('freshwater','saltwater')),
  review_status text not null default 'needs_review'
    check (review_status in ('needs_review','covered','not_applicable')),
  notes text not null default 'Check official current regulations, species applicability, waterbody/region exceptions, and emergency orders. No limits are inferred.',
  updated_at timestamptz not null default now(),
  primary key (state_code, species_key, water_type)
);

insert into public.regulation_species_coverage
  (state_code, species_key, species_name, species_category, water_type, review_status, notes)
select
  st.state_code,
  sp.species_key,
  sp.species_name,
  sp.species_category,
  wt.water_type,
  'needs_review',
  'Review official state and, where applicable, federal regulations. This is a coverage checklist only; it does not assert the species occurs here or supply a fishing limit.'
from public.regulation_states st
cross join (values
    ('Largemouth Bass', 'largemouth-bass', 'FRESHWATER · BASS'),
    ('Smallmouth Bass', 'smallmouth-bass', 'FRESHWATER · BASS'),
    ('Rainbow Trout', 'rainbow-trout', 'FRESHWATER · TROUT'),
    ('Brown Trout', 'brown-trout', 'FRESHWATER · TROUT'),
    ('Channel Catfish', 'channel-catfish', 'FRESHWATER · CATFISH'),
    ('Blue Catfish', 'blue-catfish', 'FRESHWATER · CATFISH'),
    ('Black Crappie', 'black-crappie', 'FRESHWATER · PANFISH'),
    ('Bluegill', 'bluegill', 'FRESHWATER · SUNFISH'),
    ('Striped Bass', 'striped-bass', 'FRESHWATER & SALTWATER'),
    ('California Halibut', 'california-halibut', 'SALTWATER · FLATFISH'),
    ('Red Drum', 'red-drum', 'SALTWATER · DRUM'),
    ('Surfperch', 'surfperch', 'SALTWATER · SURFPERCH'),
    ('Northern Pike', 'northern-pike', 'FRESHWATER · PIKE'),
    ('Walleye', 'walleye', 'FRESHWATER · PERCH FAMILY'),
    ('Yellow Perch', 'yellow-perch', 'FRESHWATER · PERCH'),
    ('Kokanee Salmon', 'kokanee-salmon', 'FRESHWATER · SALMON'),
    ('Lake Trout', 'lake-trout', 'FRESHWATER · CHAR'),
    ('White Crappie', 'white-crappie', 'FRESHWATER · PANFISH'),
    ('Yellowtail Amberjack', 'yellowtail-amberjack', 'SALTWATER · JACK'),
    ('Lingcod', 'lingcod', 'SALTWATER · GREENLING'),
    ('Rockfish', 'rockfish', 'SALTWATER · ROCKFISH'),
    ('Chinook Salmon', 'chinook-salmon', 'MIGRATORY · SALMON'),
    ('Jacksmelt', 'jacksmelt', 'SALTWATER · SILVERSIDE'),
    ('White Sturgeon', 'white-sturgeon', 'FRESHWATER · STURGEON'),
    ('Spotted Bass', 'spotted-bass', 'FRESHWATER · BASS'),
    ('White Bass', 'white-bass', 'FRESHWATER · BASS'),
    ('Hybrid Striped Bass', 'hybrid-striped-bass', 'FRESHWATER · HYBRID BASS'),
    ('Shoal Bass', 'shoal-bass', 'FRESHWATER · BASS'),
    ('Redeye Bass', 'redeye-bass', 'FRESHWATER · BASS'),
    ('Pumpkinseed', 'pumpkinseed', 'FRESHWATER · SUNFISH'),
    ('Redear Sunfish', 'redear-sunfish', 'FRESHWATER · SUNFISH'),
    ('Green Sunfish', 'green-sunfish', 'FRESHWATER · SUNFISH'),
    ('Longear Sunfish', 'longear-sunfish', 'FRESHWATER · SUNFISH'),
    ('Warmouth', 'warmouth', 'FRESHWATER · SUNFISH'),
    ('Rock Bass', 'rock-bass', 'FRESHWATER · SUNFISH'),
    ('Black Bullhead', 'black-bullhead', 'FRESHWATER · CATFISH'),
    ('Brown Bullhead', 'brown-bullhead', 'FRESHWATER · CATFISH'),
    ('Flathead Catfish', 'flathead-catfish', 'FRESHWATER · CATFISH'),
    ('Yellow Bullhead', 'yellow-bullhead', 'FRESHWATER · CATFISH'),
    ('Common Carp', 'common-carp', 'FRESHWATER · CARP'),
    ('Grass Carp', 'grass-carp', 'FRESHWATER · CARP'),
    ('Bighead Carp', 'bighead-carp', 'FRESHWATER · CARP'),
    ('Black Carp', 'black-carp', 'FRESHWATER · CARP'),
    ('Freshwater Drum', 'freshwater-drum', 'FRESHWATER · DRUM'),
    ('Bowfin', 'bowfin', 'FRESHWATER · BOWFIN'),
    ('Longnose Gar', 'longnose-gar', 'FRESHWATER · GAR'),
    ('Paddlefish', 'paddlefish', 'FRESHWATER · PADDLEFISH'),
    ('American Shad', 'american-shad', 'MIGRATORY · HERRING'),
    ('Alewife', 'alewife', 'MIGRATORY · HERRING'),
    ('Blueback Herring', 'blueback-herring', 'MIGRATORY · HERRING'),
    ('American Eel', 'american-eel', 'MIGRATORY · EEL'),
    ('Brook Trout', 'brook-trout', 'FRESHWATER · CHAR'),
    ('Cutthroat Trout', 'cutthroat-trout', 'FRESHWATER · TROUT'),
    ('Golden Trout', 'golden-trout', 'FRESHWATER · TROUT'),
    ('Bull Trout', 'bull-trout', 'FRESHWATER · CHAR'),
    ('Arctic Char', 'arctic-char', 'FRESHWATER · CHAR'),
    ('Dolly Varden', 'dolly-varden', 'FRESHWATER · CHAR'),
    ('Atlantic Salmon', 'atlantic-salmon', 'MIGRATORY · SALMON'),
    ('Sockeye Salmon', 'sockeye-salmon', 'MIGRATORY · SALMON'),
    ('Coho Salmon', 'coho-salmon', 'MIGRATORY · SALMON'),
    ('Chum Salmon', 'chum-salmon', 'MIGRATORY · SALMON'),
    ('Pink Salmon', 'pink-salmon', 'MIGRATORY · SALMON'),
    ('Steelhead', 'steelhead', 'MIGRATORY · TROUT'),
    ('Lake Whitefish', 'lake-whitefish', 'FRESHWATER · WHITEFISH'),
    ('Mountain Whitefish', 'mountain-whitefish', 'FRESHWATER · WHITEFISH'),
    ('Burbot', 'burbot', 'FRESHWATER · COD FAMILY'),
    ('Sauger', 'sauger', 'FRESHWATER · PERCH FAMILY'),
    ('Saugeye', 'saugeye', 'FRESHWATER · HYBRID'),
    ('Muskellunge', 'muskellunge', 'FRESHWATER · PIKE'),
    ('Chain Pickerel', 'chain-pickerel', 'FRESHWATER · PIKE'),
    ('Grass Pickerel', 'grass-pickerel', 'FRESHWATER · PIKE'),
    ('White Perch', 'white-perch', 'FRESHWATER & COASTAL · PERCH'),
    ('Black Sea Bass', 'black-sea-bass', 'SALTWATER · SEA BASS'),
    ('California Sheephead', 'california-sheephead', 'SALTWATER · WRASSE'),
    ('Tautog', 'tautog', 'SALTWATER · WRASSE'),
    ('California Corbina', 'california-corbina', 'SALTWATER · CROAKER'),
    ('Spotfin Croaker', 'spotfin-croaker', 'SALTWATER · CROAKER'),
    ('Pacific Cod', 'pacific-cod', 'SALTWATER · COD'),
    ('Atlantic Cod', 'atlantic-cod', 'SALTWATER · COD'),
    ('Haddock', 'haddock', 'SALTWATER · COD'),
    ('Pollock', 'pollock', 'SALTWATER · COD'),
    ('Pacific Halibut', 'pacific-halibut', 'SALTWATER · FLATFISH'),
    ('Sablefish', 'sablefish', 'SALTWATER · DEEPWATER FISH'),
    ('Albacore Tuna', 'albacore-tuna', 'SALTWATER · TUNA'),
    ('Yellowfin Tuna', 'yellowfin-tuna', 'SALTWATER · TUNA'),
    ('Atlantic Bluefin Tuna', 'atlantic-bluefin-tuna', 'SALTWATER · TUNA'),
    ('Mahi-Mahi', 'mahi-mahi', 'SALTWATER · DOLPHINFISH'),
    ('Wahoo', 'wahoo', 'SALTWATER · MACKEREL FAMILY'),
    ('Swordfish', 'swordfish', 'SALTWATER · BILLFISH'),
    ('Blue Marlin', 'blue-marlin', 'SALTWATER · BILLFISH'),
    ('Striped Marlin', 'striped-marlin', 'SALTWATER · BILLFISH'),
    ('Sailfish', 'sailfish', 'SALTWATER · BILLFISH'),
    ('Bluefish', 'bluefish', 'SALTWATER · PREDATOR'),
    ('Atlantic Mackerel', 'atlantic-mackerel', 'SALTWATER · MACKEREL'),
    ('Pacific Mackerel', 'pacific-mackerel', 'SALTWATER · MACKEREL'),
    ('Pacific Bonito', 'pacific-bonito', 'SALTWATER · TUNA FAMILY'),
    ('California Barracuda', 'california-barracuda', 'SALTWATER · BARRACUDA'),
    ('Leopard Shark', 'leopard-shark', 'SALTWATER · SHARK'),
    ('Horn Shark', 'horn-shark', 'SALTWATER · SHARK'),
    ('Cabezon', 'cabezon', 'SALTWATER · SCULPIN'),
    ('Kelp Greenling', 'kelp-greenling', 'SALTWATER · GREENLING'),
    ('Pacific Sanddab', 'pacific-sanddab', 'SALTWATER · FLATFISH'),
    ('English Sole', 'english-sole', 'SALTWATER · FLATFISH'),
    ('Pacific Sardine', 'pacific-sardine', 'SALTWATER · SARDINE'),
    ('Northern Anchovy', 'northern-anchovy', 'SALTWATER · ANCHOVY'),
    ('Pacific Herring', 'pacific-herring', 'SALTWATER · HERRING'),
    ('Opaleye', 'opaleye', 'SALTWATER · SURFPERCH FAMILY'),
    ('Black Perch', 'black-perch', 'SALTWATER · SURFPERCH'),
    ('Barred Surfperch', 'barred-surfperch', 'SALTWATER · SURFPERCH'),
    ('Shiner Perch', 'shiner-perch', 'SALTWATER · SURFPERCH'),
    ('White Seabass', 'white-seabass', 'SALTWATER · CROAKER'),
    ('Queenfish', 'queenfish', 'SALTWATER · CROAKER'),
    ('California Grunion', 'california-grunion', 'SALTWATER · SILVERSIDE'),
    ('Pacific Staghorn Sculpin', 'pacific-staghorn-sculpin', 'SALTWATER · SCULPIN'),
    ('Pacific Tomcod', 'pacific-tomcod', 'SALTWATER · COD FAMILY'),
    ('Green Sturgeon', 'green-sturgeon', 'MIGRATORY · STURGEON')
) as sp(species_name, species_key, species_category)
cross join (values ('freshwater'), ('saltwater')) as wt(water_type)
where not exists (
  select 1
  from public.regulation_species_coverage c
  where c.state_code = st.state_code
    and c.species_key = sp.species_key
    and c.water_type = wt.water_type
);

-- Validation: expected 50 states x 116 species x 2 water types = 11,600 checklist rows.
select
  water_type,
  count(distinct state_code) as states_registered,
  count(distinct species_key) as species_registered,
  count(*) as coverage_rows,
  count(*) filter (where review_status = 'needs_review') as needing_official_review
from public.regulation_species_coverage
group by water_type
order by water_type;



-- ============================================================================
-- INCLUDED COMPONENT: 202611300009_official_sources_batch_1_ar_co_ct_de_fl.sql
-- ============================================================================

-- FishBound: official regulation source verification batch 1
-- States: Arkansas, Colorado, Connecticut, Delaware, Florida
-- Checked: 2026-11-30
-- This migration registers official agency source pages only. It does NOT invent or insert
-- species limits. Individual regulation_rules rows must be entered from the cited official
-- guide/code and reviewed for species, waterbody, region, season, and exceptions.
-- Arkansas and Colorado are landlocked; no saltwater source is applicable for those states.

with source_rows(state_code, source_title, source_url, regulation_year, notes) as (
  values
    ('AR', '2026-27 Arkansas Fishing Guidebook', 'https://www.agfc.com/regulations/guidebooks/', 2026,
     'Official Arkansas Game and Fish Commission guidebook page. Guidebook effective July 1, 2026; emergency and special-water rules must also be checked.'),
    ('CO', '2026 Colorado Fishing Brochure', 'https://cpw.state.co.us/fishing', 2026,
     'Official Colorado Parks and Wildlife fishing page; online brochure is identified by CPW as the most up-to-date version.'),
    ('CT', '2026 Connecticut Freshwater Fishing Guide', 'https://portal.ct.gov/deep/fwfishingguide', 2026,
     'Official Connecticut DEEP freshwater guide; changes effective January 1, 2026.'),
    ('CT', 'Connecticut Current Saltwater Recreational Marine Fisheries Regulations', 'https://portal.ct.gov/DEEP/Fishing/Saltwater/Current-Recreational-Marine-Fisheries-Regulations', 2026,
     'Official Connecticut DEEP saltwater regulation page. Verify species-specific and regional rules before entering rule rows.'),
    ('DE', 'Delaware Non-Tidal Finfish and Freshwater Fishing Regulations', 'https://dnrec.delaware.gov/fish-wildlife/fishing/gamefish/', 2026,
     'Official Delaware DNREC freshwater and non-tidal gamefish restrictions page; consult the Delaware Administrative Code for controlling details.'),
    ('DE', 'Delaware Tidal Finfish Regulations', 'https://dnrec.delaware.gov/fish-wildlife/fishing/regulations/', 2026,
     'Official Delaware DNREC regulations directory; tidal finfish rules are published in 7 DE Admin. Code 3500 and related species sections.'),
    ('FL', 'Florida Freshwater Fishing Regulations', 'https://myfwc.com/fishing/freshwater/regulations/', 2026,
     'Official Florida Fish and Wildlife Conservation Commission freshwater regulations page; check Florida Wildlife Code and current special-water rules.'),
    ('FL', 'Florida Saltwater Recreational Fishing Regulations by Species', 'https://myfwc.com/fishing/saltwater/recreational/', 2026,
     'Official Florida Fish and Wildlife Conservation Commission saltwater species regulations page; state-water and federal-water rules may differ.')
)
insert into public.regulation_sources (
  state_code,
  agency_name,
  source_title,
  source_url,
  regulation_year,
  checked_at,
  source_type,
  verification_status,
  notes
)
select
  s.state_code,
  s.agency_name,
  r.source_title,
  r.source_url,
  r.regulation_year,
  now(),
  'official',
  'verified',
  r.notes
from source_rows r
join public.regulation_states s on s.state_code = r.state_code
where not exists (
  select 1
  from public.regulation_sources existing
  where existing.state_code = r.state_code
    and existing.source_title = r.source_title
    and existing.source_url = r.source_url
);

-- Validation: should show 8 official source records for this batch after a successful run.
select
  state_code,
  count(*) as official_sources_registered,
  count(*) filter (where verification_status = 'verified') as verified_sources
from public.regulation_sources
where (state_code, source_title) in (
  ('AR', '2026-27 Arkansas Fishing Guidebook'),
  ('CO', '2026 Colorado Fishing Brochure'),
  ('CT', '2026 Connecticut Freshwater Fishing Guide'),
  ('CT', 'Connecticut Current Saltwater Recreational Marine Fisheries Regulations'),
  ('DE', 'Delaware Non-Tidal Finfish and Freshwater Fishing Regulations'),
  ('DE', 'Delaware Tidal Finfish Regulations'),
  ('FL', 'Florida Freshwater Fishing Regulations'),
  ('FL', 'Florida Saltwater Recreational Fishing Regulations by Species')
)
group by state_code
order by state_code;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300009_texas_2026_2027_freshwater_rules.sql
-- ============================================================================

-- FishBound: Texas 2026-2027 statewide freshwater rules
-- Official source: Texas Parks & Wildlife Department (TPWD), Outdoor Annual.
-- Effective September 1, 2026 through August 31, 2027.
-- This batch contains statewide freshwater baselines only. Named-water exceptions,
-- emergency closures, border waters, and federal waters must be checked separately.
-- Saltwater rules are intentionally handled in a separate batch.
-- Safe to rerun: source is reused and rule rows are checked before insertion.

do $$
declare
  v_source_id uuid;
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;

  select id into v_source_id
  from public.regulation_sources
  where state_code = 'TX'
    and source_url = 'https://tpwd.texas.gov/regulations/outdoor-annual/fishing/freshwater-fishing/bag-length-limits'
    and regulation_year = 2027
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      effective_from, effective_to, checked_at, source_type,
      verification_status, notes
    ) values (
      'TX',
      'Texas Parks and Wildlife Department',
      '2026-2027 Outdoor Annual: Freshwater Bag and Length Limits',
      'https://tpwd.texas.gov/regulations/outdoor-annual/fishing/freshwater-fishing/bag-length-limits',
      2027,
      '2026-09-01',
      '2027-08-31',
      now(),
      'official',
      'verified',
      'Official TPWD statewide freshwater bag and length limits. Statewide baselines only; named-water exceptions and special restrictions may override. Saltwater finfish caught in brackish or fresh Texas waters follow the saltwater limits.'
    )
    returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope,
    daily_bag_limit, possession_limit, minimum_length,
    special_restrictions, rule_details, official_reference,
    source_id, effective_from, effective_to,
    verification_status, verified_at
  )
  select
    'TX', r.species_name, r.species_key, 'statewide',
    r.daily_bag_limit, r.possession_limit, r.minimum_length,
    r.special_restrictions, r.rule_details, r.official_reference,
    v_source_id, '2026-09-01', '2027-08-31',
    'verified', now()
  from (values
    (
      'Largemouth Bass','largemouth-bass',
      '5 fish per day in a combined black bass group',
      'Twice the daily bag limit unless a water-specific rule differs',
      '14 inches',
      'Shares the 5-fish daily aggregate with smallmouth, Alabama, Guadalupe, and spotted bass. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Largemouth, smallmouth, Alabama, Guadalupe, and spotted bass','daily_limit','5 total in any combination','minimum_length','14 inches for largemouth bass','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Largemouth Bass entry.'
    ),
    (
      'Smallmouth Bass','smallmouth-bass',
      '5 fish per day in a combined black bass group',
      'Twice the daily bag limit unless a water-specific rule differs',
      '14 inches',
      'Shares the 5-fish daily aggregate with largemouth, Alabama, Guadalupe, and spotted bass. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Largemouth, smallmouth, Alabama, Guadalupe, and spotted bass','daily_limit','5 total in any combination','minimum_length','14 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Smallmouth Bass entry.'
    ),
    (
      'Spotted Bass','spotted-bass',
      '5 fish per day in a combined black bass group',
      'Twice the daily bag limit unless a water-specific rule differs',
      'No minimum length',
      'Shares the 5-fish daily aggregate with largemouth, smallmouth, Alabama, and Guadalupe bass. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Largemouth, smallmouth, Alabama, Guadalupe, and spotted bass','daily_limit','5 total in any combination','minimum_length','No minimum length listed','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Spotted, Guadalupe and Alabama Bass entry.'
    ),
    (
      'Striped Bass','striped-bass',
      '5 per day in any combination with hybrid striped bass',
      'Special possession-limit exception for Lake Texoma; otherwise generally twice the daily bag limit',
      '18 inches',
      'Special-water regulations may apply. Lake Texoma has a possession-limit exception.',
      jsonb_build_object('combined_group','Striped and hybrid striped bass','daily_limit','5 in any combination','minimum_length','18 inches','exceptions','Lake Texoma possession-limit exception; check current site-specific regulations'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Striped and Hybrid Striped Bass entry.'
    ),
    (
      'White Bass','white-bass',
      '25 per day',
      '50 unless a water-specific rule differs',
      '10 inches',
      'Special-water regulations may apply.',
      jsonb_build_object('daily_limit','25','minimum_length','10 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; White Bass entry.'
    ),
    (
      'Yellow Bass','yellow-bass',
      'No statewide daily bag limit',
      'No statewide numeric possession limit listed',
      'No minimum length',
      'No statewide bag or length limit listed for yellow bass.',
      jsonb_build_object('daily_limit','No limit listed','minimum_length','None'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Yellow Bass entry.'
    ),
    (
      'Channel Catfish','channel-catfish',
      '25 per day in combination with blue catfish and their hybrids/subspecies; no more than 10 may be 20 inches or longer',
      'Twice the statewide daily bag limit unless a water-specific rule differs',
      'No minimum length',
      'Shares the daily bag with blue catfish, their hybrids, and subspecies. Only 10 fish in the combined 25-fish bag may be 20 inches or longer. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Channel catfish, blue catfish, their hybrids and subspecies','daily_limit','25 combined; no more than 10 may be 20 inches or longer','minimum_length','No limit','possession_limit','Twice the statewide daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Channel and Blue Catfish entry.'
    ),
    (
      'Blue Catfish','blue-catfish',
      '25 per day in combination with channel catfish and their hybrids/subspecies; no more than 10 may be 20 inches or longer',
      'Twice the statewide daily bag limit unless a water-specific rule differs',
      'No minimum length',
      'Shares the daily bag with channel catfish, their hybrids, and subspecies. Only 10 fish in the combined 25-fish bag may be 20 inches or longer. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Channel catfish, blue catfish, their hybrids and subspecies','daily_limit','25 combined; no more than 10 may be 20 inches or longer','minimum_length','No limit','possession_limit','Twice the statewide daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Channel and Blue Catfish entry.'
    ),
    (
      'Flathead Catfish','flathead-catfish',
      '5 per day',
      '10 unless a water-specific rule differs',
      '18 inches',
      'Special-water exceptions may apply.',
      jsonb_build_object('daily_limit','5','minimum_length','18 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Flathead Catfish entry.'
    ),
    (
      'White Crappie','white-crappie',
      '25 per day in combination with black crappie, hybrids, and subspecies',
      '50 unless a water-specific rule differs',
      '10 inches',
      'Shares the daily bag with black crappie, their hybrids, and subspecies. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','White and black crappie, their hybrids and subspecies','daily_limit','25 combined','minimum_length','10 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; White and Black Crappie entry.'
    ),
    (
      'Black Crappie','black-crappie',
      '25 per day in combination with white crappie, hybrids, and subspecies',
      '50 unless a water-specific rule differs',
      '10 inches',
      'Shares the daily bag with white crappie, their hybrids, and subspecies. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','White and black crappie, their hybrids and subspecies','daily_limit','25 combined','minimum_length','10 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; White and Black Crappie entry.'
    ),
    (
      'Alligator Gar','alligator-gar',
      '1 per day',
      'Special possession-limit exception for Falcon International Reservoir; check current TPWD rule',
      'No minimum length',
      'Harvest must be reported to TPWD within 24 hours, except fish harvested from Falcon International Reservoir. Special spawning-area closures may apply. Fish taken with lawful archery equipment may not be released back into the water.',
      jsonb_build_object('daily_limit','1','minimum_length','None','reporting','Report harvest within 24 hours except Falcon International Reservoir','additional_restrictions','Temporary spawning-area closures may apply; fish taken with lawful archery equipment may not be released back into the water'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Alligator Gar special restrictions.'
    ),
    (
      'Paddlefish','paddlefish',
      'No harvest allowed',
      'No harvest allowed',
      'No harvest allowed',
      'No harvest is allowed.',
      jsonb_build_object('retention','No harvest allowed'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Paddlefish entry.'
    ),
    (
      'Rainbow Trout','rainbow-trout',
      '5 per day in combination with brown trout, their hybrids, and subspecies',
      '10 unless a water-specific rule differs',
      'No statewide minimum length',
      'Shares the daily bag with brown trout, their hybrids, and subspecies. Special-water regulations may apply.',
      jsonb_build_object('combined_group','Rainbow and brown trout, their hybrids and subspecies','daily_limit','5 combined','minimum_length','No statewide minimum','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Rainbow and Brown Trout entry.'
    ),
    (
      'Brown Trout','brown-trout',
      '5 per day in combination with rainbow trout, their hybrids, and subspecies',
      '10 unless a water-specific rule differs',
      'No statewide minimum length',
      'Shares the daily bag with rainbow trout, their hybrids, and subspecies. Special-water regulations may apply.',
      jsonb_build_object('combined_group','Rainbow and brown trout, their hybrids and subspecies','daily_limit','5 combined','minimum_length','No statewide minimum','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Rainbow and Brown Trout entry.'
    ),
    (
      'Walleye','walleye',
      '5 per day; only 2 may be shorter than 16 inches',
      '10 unless a water-specific rule differs',
      'No statewide minimum length; sublimit allows only 2 under 16 inches',
      'Special-water regulations may apply.',
      jsonb_build_object('daily_limit','5','under_16_inches','No more than 2 fish under 16 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Walleye entry.'
    ),
    (
      'Saugeye','saugeye',
      '5 per day; only 2 may be shorter than 16 inches',
      '10 unless a water-specific rule differs',
      'No statewide minimum length; sublimit allows only 2 under 16 inches',
      'Special-water regulations may apply.',
      jsonb_build_object('daily_limit','5','under_16_inches','No more than 2 fish under 16 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Saugeye entry.'
    ),
    (
      'Bluegill','bluegill',
      'No statewide daily bag limit',
      'No statewide numeric possession limit listed',
      'No minimum length',
      'Included in the statewide sunfish group; no statewide bag or length limit is listed.',
      jsonb_build_object('daily_limit','No limit listed','minimum_length','None','group','Sunfish species including bluegill, redear, green, warmouth and longear'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Sunfish entry.'
    )
  ) as r(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1
    from public.regulation_rules existing
    where existing.state_code = 'TX'
      and existing.species_key = r.species_key
      and existing.rule_scope = 'statewide'
      and existing.source_id = v_source_id
  );
end $$;

-- Validation: Texas freshwater statewide rules inserted by this source.
select
  count(*) as texas_freshwater_rules,
  count(distinct species_key) as species_covered
from public.regulation_rules
where state_code = 'TX'
  and source_id = (
    select id from public.regulation_sources
    where state_code = 'TX'
      and source_url = 'https://tpwd.texas.gov/regulations/outdoor-annual/fishing/freshwater-fishing/bag-length-limits'
      and regulation_year = 2027
    order by created_at desc
    limit 1
  )
  and verification_status = 'verified';


-- ============================================================================
-- INCLUDED COMPONENT: 202611300010_florida_2026_2027_freshwater_rules.sql
-- ============================================================================

-- FishBound: Florida 2026-2027 statewide freshwater rules
-- Official source: Florida Fish and Wildlife Conservation Commission (FWC).
-- Current 2026-2027 guide; statewide freshwater baselines only.
-- Special waters, Fish Management Areas, Wildlife Management Areas, and emergency
-- changes may override these rules. Check the exact waterbody before fishing.
-- Safe to rerun: source is reused and duplicate rules are skipped.

do $$
declare
  v_source_id uuid;
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;

  select id into v_source_id
  from public.regulation_sources
  where state_code = 'FL'
    and source_url = 'https://myfwc.com/fishing/freshwater/regulations/general/'
    and regulation_year = 2027
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      effective_from, effective_to, checked_at, source_type,
      verification_status, notes
    ) values (
      'FL',
      'Florida Fish and Wildlife Conservation Commission',
      '2026-2027 Freshwater Fishing Regulations: General Statewide Bag and Length Limits',
      'https://myfwc.com/fishing/freshwater/regulations/general/',
      2027,
      '2026-07-01',
      '2027-06-30',
      now(),
      'official',
      'verified',
      'Official FWC 2026-2027 freshwater regulations. General statewide limits only; special waterbody, Fish Management Area, Wildlife Management Area, river-specific and emergency rules can override. General possession cap is two days bag limit.'
    )
    returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope,
    daily_bag_limit, possession_limit, minimum_length,
    maximum_length, special_restrictions, rule_details,
    official_reference, source_id, effective_from, effective_to,
    verification_status, verified_at
  )
  select
    'FL', r.species_name, r.species_key, 'statewide',
    r.daily_bag_limit, r.possession_limit, r.minimum_length,
    r.maximum_length, r.special_restrictions, r.rule_details,
    r.official_reference, v_source_id, '2026-07-01', '2027-06-30',
    'verified', now()
  from (values
    (
      'Largemouth Bass','largemouth-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      'No minimum length for largemouth bass',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish aggregate with Florida, Suwannee, spotted, Choctaw and shoal bass. Special river rules prohibit harvest of Suwannee bass in the specified Wakulla River reach and shoal bass in the Chipola River and its tributaries.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','length_rule','Only one fish may be 16 inches or longer; no minimum length for Florida or largemouth bass','special_waters','Wakulla River: Suwannee bass catch-and-release only. Chipola River and tributaries: shoal bass catch-and-release only.'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry and river-specific notes.'
    ),
    (
      'Spotted Bass','spotted-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      '12 inches',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish aggregate with Florida, largemouth, Suwannee, Choctaw and shoal bass. No spotted bass under 12 inches may be killed or possessed.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','minimum_length','12 inches','length_rule','Only one fish in the aggregate may be 16 inches or longer'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry.'
    ),
    (
      'Suwannee Bass','suwannee-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      '12 inches',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish black bass aggregate. No Suwannee bass under 12 inches may be killed or possessed. Wakulla River from Wakulla Springs headsprings downstream to the St. Marks River confluence is catch-and-release only.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','minimum_length','12 inches','Wakulla_River','No kill or possession; immediately release all Suwannee bass caught in the described reach'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry and Suwannee bass Wakulla River rule.'
    ),
    (
      'Shoal Bass','shoal-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      '12 inches',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish black bass aggregate. No shoal bass under 12 inches may be killed or possessed. Chipola River and its tributaries are catch-and-release only for shoal bass.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','minimum_length','12 inches','Chipola_River','No kill or possession in the Chipola River and its tributaries; immediately release all shoal bass caught'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry and Shoal Bass Chipola River rule.'
    ),
    (
      'Bluegill','bluegill',
      '50 panfish per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'Shares the 50-fish aggregate with redear sunfish, flier, longear sunfish, mud sunfish, shadow bass, spotted sunfish, warmouth and redbreast sunfish. Special waters may differ.',
      jsonb_build_object('combined_group','Panfish including bluegill, redear sunfish, flier, longear, mud sunfish, shadow bass, spotted sunfish, warmouth and redbreast sunfish','daily_limit','50 total in aggregate','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Panfish entry.'
    ),
    (
      'Redear Sunfish','redear-sunfish',
      '50 panfish per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'Shares the 50-fish panfish aggregate with bluegill and the other listed panfish species. Special waters may differ.',
      jsonb_build_object('combined_group','Panfish including bluegill, redear sunfish, flier, longear, mud sunfish, shadow bass, spotted sunfish, warmouth and redbreast sunfish','daily_limit','50 total in aggregate','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Panfish entry.'
    ),
    (
      'Black Crappie','black-crappie',
      '25 crappie per day',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'The 25-fish statewide limit is for crappie (speckled perch); special waters may have different limits.',
      jsonb_build_object('daily_limit','25 crappie','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Crappie entry.'
    ),
    (
      'White Crappie','white-crappie',
      '25 crappie per day',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'The 25-fish statewide limit is for crappie (speckled perch); special waters may have different limits.',
      jsonb_build_object('daily_limit','25 crappie','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Crappie entry.'
    ),
    (
      'Striped Bass','striped-bass',
      '20 striped bass, white bass and sunshine bass per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length except specified river areas',
      'Only 6 fish in the aggregate may be 24 inches or longer',
      'Shares the 20-fish aggregate with white bass and sunshine bass. In the Suwannee River system north and west of the river and its tributaries, striped bass limit is 3 and each must be at least 18 inches. In the lower Ochlockonee River, limit is 3, only one may be 24 inches or longer, with no minimum length.',
      jsonb_build_object('combined_group','Striped bass, white bass and sunshine bass','daily_limit','20 total in aggregate','large_fish_limit','Only 6 may be 24 inches or longer','Suwannee_River','Striped bass: 3 daily, each at least 18 inches','lower_Ochlockonee_River','3 daily; only one may be 24 inches or longer; no minimum length'),
      'FWC General Statewide Bag and Length Limits; Striped Bass, White Bass and Sunshine Bass entry and river exceptions.'
    ),
    (
      'White Bass','white-bass',
      '20 striped bass, white bass and sunshine bass per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      'Only 6 fish in the aggregate may be 24 inches or longer',
      'Shares the 20-fish aggregate with striped bass and sunshine bass. River-specific striped bass restrictions apply to striped bass.',
      jsonb_build_object('combined_group','Striped bass, white bass and sunshine bass','daily_limit','20 total in aggregate','large_fish_limit','Only 6 may be 24 inches or longer'),
      'FWC General Statewide Bag and Length Limits; Striped Bass, White Bass and Sunshine Bass entry.'
    ),
    (
      'Sunshine Bass','sunshine-bass',
      '20 striped bass, white bass and sunshine bass per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      'Only 6 fish in the aggregate may be 24 inches or longer',
      'Hybrid striped bass shares the 20-fish aggregate with striped bass and white bass.',
      jsonb_build_object('combined_group','Striped bass, white bass and sunshine bass','daily_limit','20 total in aggregate','large_fish_limit','Only 6 may be 24 inches or longer'),
      'FWC General Statewide Bag and Length Limits; Striped Bass, White Bass and Sunshine Bass entry.'
    ),
    (
      'Butterfly Peacock Bass','butterfly-peacock-bass',
      '2 per day',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      'Only one may be greater than 17 inches total length',
      'No person may kill or possess speckled peacock bass. Special waters may differ.',
      jsonb_build_object('daily_limit','2','maximum_size_sub_limit','Only one may be greater than 17 inches total length','speckled_peacock_bass','No kill or possession'),
      'FWC General Statewide Bag and Length Limits; Butterfly Peacock Bass entry.'
    ),
    (
      'American Eel','american-eel',
      '25 per day',
      'No more than two days bag limit in possession',
      '9 inches',
      null::text,
      'Recreational harvest minimum is 9 inches total length. Purchased bait eels from a licensed dealer are subject to a documented purchase exemption.',
      jsonb_build_object('daily_limit','25','minimum_length','9 inches total length','bait_exception','Purchased bait eels from a licensed dealer may be possessed above the recreational bag limit when purchase documentation is available'),
      'FWC General Statewide Bag and Length Limits; American Eel entry.'
    ),
    (
      'Alligator Gar','alligator-gar',
      'No recreational harvest; permit required for possession',
      'No recreational harvest; permit required for possession',
      'Not applicable',
      null::text,
      'Possession is prohibited without a scientific collector permit; fish must be released immediately.',
      jsonb_build_object('retention','Prohibited without a scientific collector permit','handling','Release immediately'),
      'FWC General Statewide Bag and Length Limits; Alligator Gar note.'
    ),
    (
      'Grass Carp','grass-carp',
      'No harvest without a permit',
      'No possession without a permit',
      'Not applicable',
      null::text,
      'Triploid grass carp may not be stocked or harvested without a permit.',
      jsonb_build_object('retention','Harvest prohibited without permit','stocking','Stocking prohibited without permit'),
      'FWC General Statewide Bag and Length Limits; Triploid Grass Carp note.'
    ),
    (
      'Gulf Sturgeon','gulf-sturgeon',
      'Protected; no recreational harvest',
      'Protected; no recreational possession',
      'Not applicable',
      null::text,
      'Florida sturgeon species are protected. Do not take or possess sturgeon; any inadvertently caught sturgeon must be released alive immediately.',
      jsonb_build_object('retention','Protected; no take or possession','handling','Immediately release alive if inadvertently caught'),
      'FWC General Statewide Bag and Length Limits; Sturgeon protection note.'
    ),
    (
      'Shortnose Sturgeon','shortnose-sturgeon',
      'Protected; no recreational harvest',
      'Protected; no recreational possession',
      'Not applicable',
      null::text,
      'Florida sturgeon species are protected. Do not take or possess sturgeon; any inadvertently caught sturgeon must be released alive immediately.',
      jsonb_build_object('retention','Protected; no take or possession','handling','Immediately release alive if inadvertently caught'),
      'FWC General Statewide Bag and Length Limits; Sturgeon protection note.'
    )
  ) as r(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,maximum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1
    from public.regulation_rules existing
    where existing.state_code = 'FL'
      and existing.species_key = r.species_key
      and existing.rule_scope = 'statewide'
      and existing.source_id = v_source_id
  );
end $$;

-- Validation: Florida freshwater rules inserted by this source.
select
  count(*) as florida_freshwater_rules,
  count(distinct species_key) as species_covered
from public.regulation_rules
where state_code = 'FL'
  and source_id = (
    select id from public.regulation_sources
    where state_code = 'FL'
      and source_url = 'https://myfwc.com/fishing/freshwater/regulations/general/'
      and regulation_year = 2027
    order by created_at desc
    limit 1
  )
  and verification_status = 'verified';


-- ============================================================================
-- INCLUDED COMPONENT: 202611300011_colorado_georgia_idaho_illinois_indiana_2026_freshwater.sql
-- ============================================================================

-- FishBound 2026 multi-state freshwater rules batch
-- States: Colorado, Georgia, Idaho, Illinois, Indiana.
-- Uses current official state regulation guides/pages. Statewide baselines only;
-- waterbody, region, boundary-water, federal-water, and emergency rules can differ.
-- Idaho's general game-fish bag limits are regional, so this batch adds only the
-- statewide sturgeon catch-and-release rule and does not invent a statewide bag.
-- Safe to rerun: sources are reused and duplicate state/species/source rules skipped.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  effective_from, effective_to, checked_at, source_type,
  verification_status, notes
)
select
  v.state_code, v.agency_name, v.source_title, v.source_url, v.regulation_year,
  v.effective_from, v.effective_to, now(), 'official', 'verified', v.notes
from (values
  ('CO','Colorado Parks and Wildlife','2026 Colorado Fishing Brochure - Statewide Bag and Possession Limits','https://cpw.state.co.us/fishing',2026,'2026-03-01'::date,'2027-03-31'::date,'Official CPW fishing page links the current 2026 brochure. Statewide baseline only; water-specific rules can be more restrictive.'),
  ('GA','Georgia Department of Natural Resources, Wildlife Resources Division','2026-2027 Georgia Hunting and Fishing Regulations - Freshwater Rules','https://georgiawildlife.com/fishing-regulations',2027,'2026-07-01'::date,'2027-06-30'::date,'Official 2026-2027 guide. Daily limits and length rules summarized; shared waters, trout streams and Public Fishing Areas have exceptions.'),
  ('ID','Idaho Department of Fish and Game','2025-2027 Idaho Fishing Seasons and Rules - 2nd Edition revised September 18, 2026','https://idfg.idaho.gov/sites/default/files/seasons-rules-fish-2025-2027.pdf',2026,null::date,null::date,'Official Idaho 2025-2027 brochure, updated November 6, 2026. General bag limits are set by region; this batch records only the statewide sturgeon rule.'),
  ('IL','Illinois Department of Natural Resources','2026 Illinois Fishing Regulation Information','https://dnr.illinois.gov/content/dam/soi/en/web/dnr/publications/documents/00000953.pdf',2026,'2026-04-01'::date,'2027-03-31'::date,'Official 2026 guide effective April 1, 2026 through March 31, 2027. Statewide baseline only; site-specific regulations can be more restrictive.'),
  ('IN','Indiana Department of Natural Resources','2026-2027 Indiana Fishing Regulations Guide','https://secure.in.gov/dnr/fish-and-wildlife/fishing/fishing-guide-and-regulations/',2026,null::date,null::date,'Official Indiana DNR guide. Rules apply to public waters; Ohio River, Lake Michigan, trout waters and named waters have additional exceptions.')
) as v(state_code,agency_name,source_title,source_url,regulation_year,effective_from,effective_to,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code = v.state_code
    and s.source_url = v.source_url
    and s.regulation_year = v.regulation_year
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  daily_bag_limit, possession_limit, minimum_length, maximum_length,
  special_restrictions, rule_details, official_reference, source_id,
  effective_from, effective_to, verification_status, verified_at
)
select
  r.state_code, r.species_name, r.species_key, 'statewide',
  r.daily_bag_limit, r.possession_limit, r.minimum_length, r.maximum_length,
  r.special_restrictions, r.rule_details, r.official_reference,
  s.id, r.effective_from, r.effective_to, 'verified', now()
from (values
  -- COLORADO (2026 season: March 1, 2026 - March 31, 2027)
  ('CO','Rainbow Trout','rainbow-trout','4 trout/char/grayling/salmon (except kokanee)/mountain whitefish in aggregate','8 in aggregate',null::text,null::text,'Brook trout 8 inches or less have an additional allowance of 10. Water-specific rules may be stricter.',jsonb_build_object('aggregate_group','Trout (brook, brown, cutbow, cutthroat, golden, lake, rainbow, splake, tiger), Arctic char, salmon except kokanee, grayling and mountain whitefish','daily_bag','4 in aggregate','possession','8 in aggregate','small_brook_trout_exception','10 additional brook trout 8 inches or less'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits', '2026-03-01'::date,'2027-03-31'::date),
  ('CO','Brook Trout','brook-trout','4 trout/char/grayling/salmon (except kokanee)/mountain whitefish in aggregate; plus 10 brook trout 8 inches or less','8 in aggregate; plus 10 brook trout 8 inches or less',null::text,'8 inches for additional brook trout allowance','The additional 10-fish allowance applies only to brook trout 8 inches or less.',jsonb_build_object('aggregate_group','Trout/char/grayling/salmon except kokanee/mountain whitefish','daily_bag','4 in aggregate','possession','8 in aggregate','additional_brook_trout','10 fish, 8 inches or less'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Brown Trout','brown-trout','4 trout/char/grayling/salmon (except kokanee)/mountain whitefish in aggregate','8 in aggregate',null::text,null::text,'Shares the statewide aggregate with other listed trout, char, grayling, salmon except kokanee, and mountain whitefish.',jsonb_build_object('aggregate_group','Trout/char/grayling/salmon except kokanee/mountain whitefish','daily_bag','4 in aggregate','possession','8 in aggregate'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Cutthroat Trout','cutthroat-trout','4 trout/char/grayling/salmon (except kokanee)/mountain whitefish in aggregate','8 in aggregate',null::text,null::text,'Shares the statewide trout aggregate; special waters can have stricter rules.',jsonb_build_object('aggregate_group','Trout/char/grayling/salmon except kokanee/mountain whitefish','daily_bag','4 in aggregate','possession','8 in aggregate'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Kokanee Salmon','kokanee-salmon','10','10',null::text,null::text,'Separate from the trout/char/grayling/salmon aggregate.',jsonb_build_object('daily_bag','10','possession','10'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Largemouth Bass','largemouth-bass','5 largemouth, smallmouth and spotted bass in aggregate','5 in aggregate',null::text,null::text,'West of the Continental Divide, smallmouth bass only have an unlimited limit; largemouth and spotted bass remain in the 5-fish aggregate.',jsonb_build_object('aggregate_group','Largemouth, smallmouth and spotted bass','daily_bag','5 in aggregate','possession','5 in aggregate','west_of_divide','Smallmouth bass only: unlimited'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Smallmouth Bass','smallmouth-bass','5 largemouth, smallmouth and spotted bass in aggregate','5 in aggregate',null::text,null::text,'West of the Continental Divide, smallmouth bass have an unlimited daily bag and possession limit.',jsonb_build_object('aggregate_group','Largemouth, smallmouth and spotted bass','daily_bag','5 in aggregate','possession','5 in aggregate','west_of_divide','Unlimited daily bag and possession for smallmouth bass'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Walleye','walleye','5 walleye, saugeye and sauger in aggregate','5 in aggregate',null::text,null::text,'Arkansas River and South Fork of the Republican River drainages: 10 in aggregate.',jsonb_build_object('aggregate_group','Walleye, saugeye and sauger','daily_bag','5 in aggregate','possession','5 in aggregate','drainage_exception','Arkansas and South Fork Republican River drainages: 10 in aggregate'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Channel Catfish','channel-catfish','10 channel, blue and flathead catfish in aggregate','10 in aggregate',null::text,null::text,'Shares statewide aggregate with blue and flathead catfish.',jsonb_build_object('aggregate_group','Channel, blue and flathead catfish','daily_bag','10 in aggregate','possession','10 in aggregate'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Black Crappie','black-crappie','20 white and black crappie in aggregate','20 in aggregate',null::text,null::text,'Shares aggregate with white crappie.',jsonb_build_object('aggregate_group','White and black crappie','daily_bag','20 in aggregate','possession','20 in aggregate'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  ('CO','Bluegill','bluegill','20 bluegill, hybrid bluegill, green sunfish, redear sunfish and pumpkinseed sunfish in aggregate','20 in aggregate',null::text,null::text,'Shares aggregate with the listed sunfish species.',jsonb_build_object('aggregate_group','Bluegill, hybrid bluegill, green sunfish, redear sunfish and pumpkinseed sunfish','daily_bag','20 in aggregate','possession','20 in aggregate'),'2026 Colorado Fishing Brochure, Statewide Bag & Possession Limits','2026-03-01'::date,'2027-03-31'::date),
  -- GEORGIA (2026-2027 guide)
  ('GA','Largemouth Bass','largemouth-bass','10 black bass in aggregate','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Total black bass limit is 10. Only 5 of the total may be Altamaha, Bartram''s, Chattahoochee, Coosa, shoal, smallmouth, Suwannee or Tallapoosa bass. Largemouth minimum is 12 inches statewide except named waters and Public Fishing Areas.',jsonb_build_object('aggregate_group','All black bass (Micropterus)','daily_bag','10 total','subgroup_limit','Only 5 may be Altamaha, Bartram''s, Chattahoochee, Coosa, shoal, smallmouth, Suwannee or Tallapoosa bass','minimum_length','12 inches statewide with named-water exceptions'),'2026-2027 Georgia Guide: Game Species Daily Limits and General Regulations','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Smallmouth Bass','smallmouth-bass','10 black bass in aggregate','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Smallmouth bass are included in the 5-fish subgroup cap for selected black bass species. Shared-water rules may differ.',jsonb_build_object('aggregate_group','All black bass (Micropterus)','daily_bag','10 total','subgroup_limit','Only 5 may be selected species including smallmouth bass'),'2026-2027 Georgia Guide: Game Species Daily Limits','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Shoal Bass','shoal-bass','10 black bass in aggregate','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Shoal bass are included in the 5-fish subgroup cap. Flint River downstream of Warwick Dam has a protected 15-20 inch slot.',jsonb_build_object('aggregate_group','All black bass (Micropterus)','daily_bag','10 total','subgroup_limit','Only 5 may be selected species including shoal bass','Flint_River','Bass 15 to 20 inches must be released immediately'),'2026-2027 Georgia Guide: Game Species Daily Limits and General Regulations','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Black Crappie','black-crappie','30 black and white crappie in aggregate','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Shares 30-fish daily aggregate with white crappie. Public Fishing Areas may have special limits.',jsonb_build_object('aggregate_group','Black and white crappie','daily_bag','30 total'),'2026-2027 Georgia Guide: Game Species Daily Limits','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Bluegill','bluegill','50 bream/sunfish in aggregate','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Shares 50-fish aggregate with flier, redbreast, redear, rock bass, spotted sunfish, warmouth and shadow bass. Border-water agreements may differ.',jsonb_build_object('aggregate_group','Bluegill, flier, redbreast, redear, rock bass, spotted sunfish, warmouth and shadow bass','daily_bag','50 in aggregate'),'2026-2027 Georgia Guide: Game Species Daily Limits','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Channel Catfish','channel-catfish','No daily limit','No daily limit',null::text,null::text,'Channel and flathead catfish are excluded from Georgia''s 50-total-game-fish possession cap. Special waters may differ.',jsonb_build_object('daily_bag','No limit','possession','Excluded from 50-total-game-fish cap'),'2026-2027 Georgia Guide: Game Species Daily Limits','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Rainbow Trout','rainbow-trout','8 brook, rainbow, brown trout and hybrids in aggregate','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Shares 8-fish aggregate with brook and brown trout and hybrids. Named trout streams and shared waters have special limits.',jsonb_build_object('aggregate_group','Brook, rainbow, brown trout and hybrids','daily_bag','8 in aggregate','special_waters','Check stream-specific and Georgia-South Carolina shared-water rules'),'2026-2027 Georgia Guide: Game Species Daily Limits','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Walleye','walleye','8','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Public Fishing Areas and shared waters may have special limits.',jsonb_build_object('daily_bag','8'),'2026-2027 Georgia Guide: Game Species Daily Limits','2026-07-01'::date,'2027-06-30'::date),
  ('GA','Striped Bass','striped-bass','15 striped, white and hybrid striped bass in aggregate','Up to 50 total game fish; channel and flathead catfish excluded from 50-fish cap',null::text,null::text,'Only two fish in the aggregate may be 22 inches or longer. Numerous named rivers and the Savannah River have stricter two-fish rules and minimum lengths.',jsonb_build_object('aggregate_group','Striped bass, white bass and hybrid white-striped bass','daily_bag','15 in aggregate','large_fish_sub_limit','Only 2 may be 22 inches or longer','special_waters','Named rivers and Savannah River downstream of Thurmond Dam have stricter limits'),'2026-2027 Georgia Guide: Game Species Daily Limits','2026-07-01'::date,'2027-06-30'::date),
  -- IDAHO: statewide sturgeon rule only; ordinary limits vary by region and water.
  ('ID','White Sturgeon','white-sturgeon','Catch and release only where sturgeon fishing is open','No harvest or possession',null::text,null::text,'Sturgeon fishing is statewide catch-and-release except the Kootenai River, where sturgeon fishing is closed. Check the 2025-2027 regional rules for all other species.',jsonb_build_object('retention','Catch and release only','closed_water','Kootenai River: sturgeon fishing prohibited','season','Open statewide year-round except the Kootenai River'),'Idaho Fish and Game 2025-2027 Fishing Seasons and Rules, Sturgeon Fishing Rules','2026-01-01'::date,'2027-12-31'::date),
  -- ILLINOIS (2026 guide: April 1, 2026 - March 31, 2027)
  ('IL','Largemouth Bass','largemouth-bass','6 largemouth, smallmouth and spotted bass in aggregate','No statewide possession limit stated separately',null::text,null::text,'In most rivers, streams and tributaries, no more than 3 smallmouth bass may be harvested daily. Smallmouth bass must be immediately released April 1-June 15 in many rivers; listed river exceptions apply. No statewide size limit.',jsonb_build_object('aggregate_group','Largemouth, smallmouth and spotted bass','daily_bag','6 in aggregate','river_sub_limit','No more than 3 smallmouth bass in most rivers and streams','smallmouth_season','Immediate release April 1-June 15 in listed rivers; see guide exceptions','minimum_length','No statewide size limit'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Smallmouth Bass','smallmouth-bass','6 largemouth, smallmouth and spotted bass in aggregate','No statewide possession limit stated separately',null::text,null::text,'In most rivers, streams and tributaries, no more than 3 smallmouth bass may be harvested daily. Smallmouth bass must be immediately released April 1-June 15 in many rivers; listed river exceptions apply.',jsonb_build_object('aggregate_group','Largemouth, smallmouth and spotted bass','daily_bag','6 in aggregate','river_sub_limit','No more than 3 smallmouth bass in most rivers and streams','smallmouth_season','Immediate release April 1-June 15 in listed rivers; see guide exceptions'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Channel Catfish','channel-catfish','No statewide daily harvest limit','No statewide possession limit stated separately',null::text,null::text,'Site-specific regulations can set harvest limits or length restrictions.',jsonb_build_object('daily_bag','No statewide daily harvest limit','special_waters','Check site-specific regulations'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Blue Catfish','blue-catfish','No statewide daily harvest limit','No statewide possession limit stated separately',null::text,null::text,'Site-specific regulations can set harvest limits or length restrictions.',jsonb_build_object('daily_bag','No statewide daily harvest limit','special_waters','Check site-specific regulations'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Black Crappie','black-crappie','No statewide daily harvest limit','No statewide possession limit stated separately',null::text,null::text,'White, black and hybrid crappie have no statewide daily harvest or size limit except site-specific regulations.',jsonb_build_object('daily_bag','No statewide daily harvest limit','minimum_length','No statewide size limit','special_waters','Check site-specific regulations'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Bluegill','bluegill','No statewide daily harvest limit','No statewide possession limit stated separately',null::text,null::text,'Bluegill, redear and other sunfish have no statewide harvest or size limits except site-specific regulations.',jsonb_build_object('daily_bag','No statewide daily harvest limit','minimum_length','No statewide size limit','special_waters','Check site-specific regulations'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Rainbow Trout','rainbow-trout','5 trout and salmon in aggregate','No statewide possession limit stated separately',null::text,null::text,'Shares 5-fish daily aggregate with all trout and salmon species. Lake Michigan and named waters have additional restrictions.',jsonb_build_object('aggregate_group','All trout and salmon','daily_bag','5 in aggregate','special_waters','Lake Michigan and site-specific regulations may add size or harvest restrictions'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Walleye','walleye','6 walleye, sauger and saugeye in aggregate','No statewide possession limit stated separately','14 inches except Mississippi, Wabash and site-specific exceptions',null::text,'Shares 6-fish daily aggregate with sauger and saugeye. Site-specific waters can differ.',jsonb_build_object('aggregate_group','Walleye, sauger and saugeye','daily_bag','6 in aggregate','minimum_length','14 inches except Mississippi River, Wabash River and site-specific exceptions'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Northern Pike','northern-pike','3','No statewide possession limit stated separately','24 inches',null::text,'Mississippi River has no minimum size; site-specific rules may differ.',jsonb_build_object('daily_bag','3','minimum_length','24 inches','mississippi_river','No minimum size'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Muskellunge','muskellunge','1 muskellunge or tiger muskie per day','No statewide possession limit stated separately','36 inches',null::text,'Site-specific waters can require a larger minimum size.',jsonb_build_object('daily_bag','1','minimum_length','36 inches','special_waters','Some waters have a 42- or 48-inch minimum'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Alligator Gar','alligator-gar','1 per 24 hours','No statewide possession limit stated separately',null::text,null::text,'Statewide harvest limit is one alligator gar per 24 hours.',jsonb_build_object('daily_bag','1 per 24 hours'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  ('IL','Paddlefish','paddlefish','2','No statewide possession limit stated separately',null::text,null::text,'Mississippi River boundary waters have additional size and immediate-release requirements; every paddlefish landed on the Illinois River must be possessed and counted.',jsonb_build_object('daily_bag','2','special_waters','Mississippi River boundary-water size rules and Illinois River immediate-possession rule apply'),'2026 Illinois Fishing Guide, Statewide Creel and Size Limits','2026-04-01'::date,'2027-03-31'::date),
  -- INDIANA (2026-2027 DNR guide)
  ('IN','Largemouth Bass','largemouth-bass','5 largemouth, smallmouth and spotted bass in aggregate','Twice the daily bag limit','14 inches in lakes; river/stream slot restrictions apply',null::text,'In rivers and streams: no fish 12-15 inches may be kept and no more than two fish over 15 inches may be kept. Lake Michigan aggregate is 3 with 14-inch minimum. Ohio River rules differ.',jsonb_build_object('aggregate_group','Largemouth, smallmouth and spotted bass','daily_bag','5 in aggregate in lakes and rivers','lake_minimum','14 inches','river_slot','No fish 12 to 15 inches; no more than two fish over 15 inches','lake_michigan','3 in aggregate, 14-inch minimum','possession','Twice daily bag'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date),
  ('IN','Smallmouth Bass','smallmouth-bass','5 largemouth, smallmouth and spotted bass in aggregate','Twice the daily bag limit','14 inches in lakes; river/stream slot restrictions apply',null::text,'In rivers and streams: no fish 12-15 inches may be kept and no more than two fish over 15 inches may be kept. Lake Michigan aggregate is 3 with 14-inch minimum. Ohio River rules differ.',jsonb_build_object('aggregate_group','Largemouth, smallmouth and spotted bass','daily_bag','5 in aggregate in lakes and rivers','lake_minimum','14 inches','river_slot','No fish 12 to 15 inches; no more than two fish over 15 inches','lake_michigan','3 in aggregate, 14-inch minimum','possession','Twice daily bag'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date),
  ('IN','Bluegill','bluegill','Unlimited','Unlimited',null::text,null::text,'Lake J.C. Murphey has a special 25-fish daily aggregate limit for bluegill and redear sunfish.',jsonb_build_object('daily_bag','Unlimited','special_waters','J.C. Murphey Lake: 25 singly or in aggregate with redear sunfish'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date),
  ('IN','Redear Sunfish','redear-sunfish','25','Twice the daily bag limit',null::text,null::text,'Lake J.C. Murphey has a special 25-fish daily aggregate limit for bluegill and redear sunfish.',jsonb_build_object('daily_bag','25','possession','50','special_waters','J.C. Murphey Lake: 25 singly or in aggregate with bluegill'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date),
  ('IN','Black Crappie','black-crappie','25','Twice the daily bag limit',null::text,null::text,'Special waters may have a 9-inch minimum or a reduced aggregate limit.',jsonb_build_object('daily_bag','25','possession','50','special_waters','Dogwood Lake and Hardy Lake: 9-inch minimum; J.C. Murphey Lake: 25 daily in aggregate'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date),
  ('IN','Walleye','walleye','6 walleye, saugeye and sauger in aggregate','Twice the daily bag limit','14 inches south of State Road 26; 16 inches north of State Road 26',null::text,'Saugeye and sauger have no statewide minimum size. Ohio River and Lake Michigan rules may differ.',jsonb_build_object('aggregate_group','Walleye, saugeye and sauger','daily_bag','6 in aggregate','walleye_minimum','14 inches south of SR 26; 16 inches north of SR 26','saugeye_sauger_minimum','No statewide minimum'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date),
  ('IN','Northern Pike','northern-pike','3','Twice the daily bag limit','24 inches',null::text,'No more than one fish 30 inches or longer; Hamilton Lake has exceptions.',jsonb_build_object('daily_bag','3','possession','6','minimum_length','24 inches','large_fish_limit','No more than one 30 inches or longer'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date),
  ('IN','Channel Catfish','channel-catfish','10 in lakes; unlimited in rivers and streams','Twice daily bag in lakes; river possession rules apply','13 inches in rivers and streams; no statewide minimum in lakes',null::text,'In rivers/streams, no more than one channel catfish 28 inches or longer may be kept. Turtle Creek Reservoir has no channel catfish bag limit.',jsonb_build_object('lake_daily_bag','10','river_daily_bag','Unlimited','river_minimum','13 inches','large_fish_limit','No more than one channel catfish 28 inches or longer','special_waters','Turtle Creek Reservoir: no channel catfish bag limit'),'2026-2027 Indiana Fishing Regulations Guide, Statewide Size and Bag Limits','2026-01-01'::date,'2027-12-31'::date)
) as r(state_code,species_name,species_key,daily_bag_limit,possession_limit,minimum_length,maximum_length,special_restrictions,rule_details,official_reference,effective_from,effective_to)
join public.regulation_sources s
  on s.state_code = r.state_code
 and s.regulation_year = case when r.state_code = 'GA' then 2027 else 2026 end
 and s.source_url = case r.state_code
   when 'CO' then 'https://cpw.state.co.us/fishing'
   when 'GA' then 'https://georgiawildlife.com/fishing-regulations'
   when 'ID' then 'https://idfg.idaho.gov/sites/default/files/seasons-rules-fish-2025-2027.pdf'
   when 'IL' then 'https://dnr.illinois.gov/content/dam/soi/en/web/dnr/publications/documents/00000953.pdf'
   when 'IN' then 'https://secure.in.gov/dnr/fish-and-wildlife/fishing/fishing-guide-and-regulations/'
 end
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code = r.state_code
    and existing.species_key = r.species_key
    and existing.rule_scope = 'statewide'
    and existing.source_id = s.id
);

-- Summary of this five-state batch.
select
  state_code,
  count(*) filter (where verification_status = 'verified') as verified_rules,
  count(distinct species_key) filter (where verification_status = 'verified') as species_covered
from public.regulation_rules
where state_code in ('CO','GA','ID','IL','IN')
  and source_id in (
    select id from public.regulation_sources
    where state_code in ('CO','GA','ID','IL','IN')
      and source_url in (
        'https://cpw.state.co.us/fishing',
        'https://georgiawildlife.com/fishing-regulations',
        'https://idfg.idaho.gov/sites/default/files/seasons-rules-fish-2025-2027.pdf',
        'https://dnr.illinois.gov/content/dam/soi/en/web/dnr/publications/documents/00000953.pdf',
        'https://secure.in.gov/dnr/fish-and-wildlife/fishing/fishing-guide-and-regulations/'
      )
  )
group by state_code
order by state_code;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300012_kentucky_louisiana_maine_maryland_massachusetts_2026_freshwater.sql
-- ============================================================================

-- FishBound five-state freshwater batch 012
-- States: Kentucky, Louisiana, Maine, Maryland, Massachusetts.
-- Verified records are based on current official agency regulations available
-- on 2026-11-30. Louisiana's surfaced booklet is the 2025 edition, so its
-- source is registered as needs_review and NO Louisiana rules are marked verified.
-- Maine has separate North/South zones; zone-specific limits are recorded as
-- region rows where needed. Waterbody-specific rules can always override.
-- Safe to rerun: source rows are reused and duplicate rules are skipped.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url,
       v.regulation_year, now(), 'official', v.verification_status, v.notes
from (values
  ('KY','Kentucky Department of Fish and Wildlife Resources','2026-2027 Kentucky Fishing and Boating Guide - Statewide Size and Daily Limits','https://fw.ky.gov/Fish/Pages/Species-Sizes-and-Limits.aspx',2027,'verified','Current KDFWR statewide limits page, checked against the 2026-2027 guide and October 2026 amendment notice. Special-regulation waters may differ.'),
  ('LA','Louisiana Department of Wildlife and Fisheries','2025 Louisiana Recreational Fishing Regulations - Freshwater','https://www.wlf.louisiana.gov/assets/Resources/Publications/Regulations/25LAFW.pdf',2025,'needs_review','This is the 2025 booklet surfaced by the official site, not confirmed as the current 2026 edition. Source registered for tracking only; no rules from this source are verified in this batch.'),
  ('ME','Maine Department of Inland Fisheries and Wildlife','2026 Open Water and Ice Fishing Laws - Statewide General Fishing Laws','https://www.maine.gov/ifw/docs/25-MDIFW-23-FISHING-LAWBOOK-2026.pdf',2026,'verified','Official 2026 lawbook. North and South zones have different seasons and bass limits; individual waters may have special laws.'),
  ('MD','Maryland Department of Natural Resources','2026 Freshwater Seasons, Sizes and Limits','https://www.eregulations.com/maryland/fishing/freshwater-seasons-sizes-limits/',2026,'verified','Official Maryland DNR regulation index links this 2026 summary. Last updated September 16, 2026. Summary is abridged; COMAR controls.'),
  ('MA','Massachusetts Division of Fisheries and Wildlife','2026 Freshwater Fishing Regulations','https://www.mass.gov/info-details/freshwater-fishing-regulations',2026,'verified','Current MassWildlife freshwater limits page checked 2026-11-30. Waterbody-specific and reservoir rules can differ.')
) as v(state_code,agency_name,source_title,source_url,regulation_year,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code = v.state_code
    and s.source_url = v.source_url
    and s.regulation_year = v.regulation_year
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope, waterbody_name,
  daily_bag_limit, possession_limit, minimum_length, maximum_length,
  season_open, season_close, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code, r.species_name, r.species_key, r.rule_scope, r.waterbody_name,
  r.daily_bag_limit, r.possession_limit, r.minimum_length, r.maximum_length,
  r.season_open, r.season_close, r.special_restrictions, r.rule_details,
  r.official_reference, s.id, 'verified', now()
from (values
  -- KENTUCKY: general statewide limits. Black bass slot-water amendment
  -- effective Sept. 3, 2026 increases the aggregate daily limit on listed
  -- slot-limit lakes/streams; those water-specific rows are not generalized here.
  ('KY','Largemouth Bass','largemouth-bass','statewide',null::text,'6 black bass in aggregate','12 black bass in aggregate','12 inches',null::text,null::text,null::text,'Shares daily and possession limits with smallmouth, Kentucky spotted and Coosa bass. KDFWR October 2026 amendment increases black bass daily limit to 10 on designated slot-limit lakes/streams; consult current special-water rules.',jsonb_build_object('aggregate_group','Largemouth, smallmouth, Kentucky spotted and Coosa bass','daily_bag','6 in aggregate under statewide general table','possession','12 in aggregate','minimum_length','12 inches for largemouth','2026_amendment','10 daily on designated slot-limit waters effective 2026-09-03'),'KDFWR Statewide Size and Daily Limits; 2026 October regulation amendment'),
  ('KY','Smallmouth Bass','smallmouth-bass','statewide',null::text,'6 black bass in aggregate','12 black bass in aggregate','12 inches',null::text,null::text,null::text,'Shares daily and possession limits with largemouth, Kentucky spotted and Coosa bass. Special waters may set a higher minimum or slot limit.',jsonb_build_object('aggregate_group','Largemouth, smallmouth, Kentucky spotted and Coosa bass','daily_bag','6 in aggregate under statewide general table','possession','12 in aggregate','minimum_length','12 inches','2026_amendment','10 daily on designated slot-limit waters effective 2026-09-03'),'KDFWR Statewide Size and Daily Limits; 2026 October regulation amendment'),
  ('KY','Black Crappie','black-crappie','statewide',null::text,'20 black and white crappie in aggregate','40 black and white crappie in aggregate',null::text,null::text,null::text,null::text,'Some lakes have 10-inch minimum size limits or other special regulations.',jsonb_build_object('aggregate_group','Black and white crappie','daily_bag','20 in aggregate','possession','40 in aggregate','special_waters','Some lakes have 10-inch minimum size'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Walleye','walleye','statewide',null::text,'6 walleye, sauger and hybrids in aggregate','12 in aggregate','14 inches',null::text,null::text,null::text,'Some waters have slot limits or reduced daily limits.',jsonb_build_object('aggregate_group','Walleye, sauger and hybrids','daily_bag','6 in aggregate','possession','12 in aggregate','minimum_length','14 inches','special_waters','Some waters have slot limits and reduced limits'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Rainbow Trout','rainbow-trout','statewide',null::text,'8','16',null::text,null::text,null::text,null::text,'Cumberland River and other trout waters may have special regulations.',jsonb_build_object('daily_bag','8','possession','16','special_waters','Check special trout-water rules'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Brown Trout','brown-trout','statewide',null::text,'1','2','16 inches',null::text,null::text,null::text,'Special trout-water rules may differ.',jsonb_build_object('daily_bag','1','possession','2','minimum_length','16 inches'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Alligator Gar','alligator-gar','statewide',null::text,'Catch and release only','No harvest or possession',null::text,null::text,null::text,null::text,'Catch and release only.',jsonb_build_object('retention','Catch and release only'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Lake Sturgeon','lake-sturgeon','statewide',null::text,'Catch and release only','No harvest or possession',null::text,null::text,null::text,null::text,'Catch and release only.',jsonb_build_object('retention','Catch and release only'),'KDFWR Statewide Size and Daily Limits'),

  -- MAINE: statewide general-law lake/pond and river/stream limits are
  -- different; preserve the differences in the JSON rather than flattening.
  ('ME','Brook Trout','brook-trout','statewide',null::text,'5; South Zone lakes and ponds: 2','5; South Zone lakes and ponds: 2','6 inches',null::text,null::text,null::text,'Includes splake and Arctic char. North/South zones and individual waters have different seasons and special laws.',jsonb_build_object('daily_bag','5; only 2 from South Zone lakes and ponds','possession','Daily bag and possession same','minimum_length','6 inches','season_lakes_ponds','North Zone season varies; South Zone open year-round','season_rivers_streams','April 1-August 15 open water; August 16-September 30 artificial lures or flies only; October 1-March 31 closed','zones','North and South'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Brown Trout','brown-trout','statewide',null::text,'2','2','Lakes/ponds: 14 inches; rivers/streams: 6 inches','Rivers/streams: 25 inches',null::text,null::text,'Different minimum/maximum length rules apply between lakes/ponds and rivers/streams.',jsonb_build_object('daily_bag','2','possession','2','lake_pond_length','14 inches minimum','river_stream_length','6 inches minimum; 25 inches maximum','zones','General laws apply except special waters'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Rainbow Trout','rainbow-trout','statewide',null::text,'2','2','Lakes/ponds: 12 inches; rivers/streams: 6 inches',null::text,null::text,null::text,'Different minimum length rules apply between lakes/ponds and rivers/streams.',jsonb_build_object('daily_bag','2','possession','2','lake_pond_minimum','12 inches','river_stream_minimum','6 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Landlocked Salmon','landlocked-salmon','statewide',null::text,'2','2','14 inches','Rivers/streams: 25 inches maximum',null::text,null::text,'River/stream maximum length is 25 inches; some waters have special laws.',jsonb_build_object('daily_bag','2','possession','2','minimum_length','14 inches','river_stream_maximum','25 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Lake Trout','lake-trout','statewide',null::text,'2','2','18 inches',null::text,null::text,null::text,'Called togue in Maine. Individual waters may have special laws.',jsonb_build_object('daily_bag','2','possession','2','minimum_length','18 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Largemouth Bass','largemouth-bass','region','North Zone','Unlimited','Unlimited',null::text,null::text,null::text,null::text,'North Zone general-law lakes and ponds: unlimited bass. Special waters may differ.',jsonb_build_object('zone','North Zone','daily_bag','Unlimited','possession','Unlimited'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Smallmouth Bass','smallmouth-bass','region','North Zone','Unlimited','Unlimited',null::text,null::text,null::text,null::text,'North Zone general-law lakes and ponds: unlimited bass. Special waters may differ.',jsonb_build_object('zone','North Zone','daily_bag','Unlimited','possession','Unlimited'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Largemouth Bass','largemouth-bass','region','South Zone','2 largemouth and smallmouth bass in aggregate','2 largemouth and smallmouth bass in aggregate',null::text,null::text,null::text,null::text,'South Zone general-law lakes and ponds: 2 bass in aggregate; no minimum length, only one may exceed 14 inches.',jsonb_build_object('zone','South Zone','daily_bag','2 in aggregate','possession','2 in aggregate','length_rule','No minimum; only one may exceed 14 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Smallmouth Bass','smallmouth-bass','region','South Zone','2 largemouth and smallmouth bass in aggregate','2 largemouth and smallmouth bass in aggregate',null::text,null::text,null::text,null::text,'South Zone general-law lakes and ponds: 2 bass in aggregate; no minimum length, only one may exceed 14 inches.',jsonb_build_object('zone','South Zone','daily_bag','2 in aggregate','possession','2 in aggregate','length_rule','No minimum; only one may exceed 14 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),

  -- MARYLAND: 2026 nontidal freshwater summary updated September 16, 2026.
  ('MD','Largemouth Bass','largemouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','10 in aggregate','12 inches unless special regulations apply',null::text,'June 16','Last day of February','Nontidal waters. Catch and release permitted year-round. Special management areas may differ.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','possession','10 in aggregate','minimum_length','12 inches unless special regulations apply','open_season','June 16 through last day of February','catch_release','Permitted year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Smallmouth Bass','smallmouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','10 in aggregate','12 inches unless special regulations apply',null::text,'June 16','Last day of February','Nontidal waters. Catch and release permitted year-round. Special management areas may differ.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','possession','10 in aggregate','minimum_length','12 inches unless special regulations apply','open_season','June 16 through last day of February','catch_release','Permitted year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Channel Catfish','channel-catfish','statewide',null::text,'5','10',null::text,null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','5','possession','10','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Black Crappie','black-crappie','statewide',null::text,'15 black and white crappie in aggregate','30 in aggregate',null::text,null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Black and white crappie','daily_bag','15 in aggregate','possession','30 in aggregate','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Bluegill','bluegill','statewide',null::text,'15 sunfish in aggregate','30 in aggregate',null::text,null::text,'Year-round',null::text,'Includes bluegill and rock bass (commonly called redeye or goggle-eye) in the listed sunfish aggregate.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Sunfish including bluegill and rock bass','daily_bag','15 in aggregate','possession','30 in aggregate','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Rainbow Trout','rainbow-trout','statewide',null::text,'2 trout of all species in aggregate','4 trout in aggregate',null::text,null::text,'Year-round',null::text,'Statewide nontidal limit; put-and-take and special trout management areas have different rules.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','All trout species','daily_bag','2 in aggregate','possession','4 in aggregate','season','Year-round','special_waters','Put-and-take and special trout management areas differ'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Northern Pike','northern-pike','statewide',null::text,'2','4','30 inches',null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','2','possession','4','minimum_length','30 inches','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Chain Pickerel','chain-pickerel','statewide',null::text,'5','10','14 inches',null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','5','possession','10','minimum_length','14 inches','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Walleye','walleye','statewide',null::text,'5','10','15 inches',null::text,'Year-round',null::text,'Deep Creek Lake and Youghiogheny River have seasonal closures and additional size/slot restrictions.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','5','possession','10','minimum_length','15 inches','special_waters','Deep Creek Lake: protected 18-21 inch slot; seasonal closures apply to Deep Creek Lake and a Youghiogheny River reach'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Yellow Perch','yellow-perch','region','Nontidal rivers and streams','5','10','9 inches',null::text,'Year-round',null::text,'2026 rule effective as shown in the September 16, 2026 update.',jsonb_build_object('water_type','Nontidal rivers and streams','daily_bag','5','possession','10','minimum_length','9 inches'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Yellow Perch','yellow-perch','region','Nontidal lakes and ponds','10','20',null::text,null::text,'Year-round',null::text,'2026 rule effective as shown in the September 16, 2026 update.',jsonb_build_object('water_type','Nontidal lakes and ponds','daily_bag','10','possession','20'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),

  -- MASSACHUSETTS: current MassWildlife statewide freshwater page.
  ('MA','Rainbow Trout','rainbow-trout','statewide',null::text,'6 trout in aggregate; no more than 3 brook, brown and tiger trout combined','No separate statewide possession limit stated on summary page',null::text,null::text,'January 1','December 31','Trout aggregate includes brook, brown, rainbow and tiger trout. Special waters have separate limits.',jsonb_build_object('aggregate_group','Brook, brown, rainbow and tiger trout','daily_bag','6 total','sub_limit','No more than 3 brook, brown and tiger trout combined','season','Year-round','special_waters','Housatonic River, South Pond, Quabbin and Wachusett have separate rules'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Brown Trout','brown-trout','statewide',null::text,'6 trout in aggregate; no more than 3 brook, brown and tiger trout combined','No separate statewide possession limit stated on summary page',null::text,null::text,'January 1','December 31','Shares statewide trout aggregate; no more than 3 brook, brown and tiger trout combined.',jsonb_build_object('aggregate_group','Brook, brown, rainbow and tiger trout','daily_bag','6 total','sub_limit','No more than 3 brook, brown and tiger trout combined','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Largemouth Bass','largemouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','No separate statewide possession limit stated on summary page','12 inches',null::text,'January 1','December 31','Shares black bass daily limit with smallmouth bass.',jsonb_build_object('aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','minimum_length','12 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Smallmouth Bass','smallmouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','No separate statewide possession limit stated on summary page','12 inches',null::text,'January 1','December 31','Shares black bass daily limit with largemouth bass.',jsonb_build_object('aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','minimum_length','12 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Chain Pickerel','chain-pickerel','statewide',null::text,'5','No separate statewide possession limit stated on summary page','15 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','5','minimum_length','15 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Northern Pike','northern-pike','statewide',null::text,'1','No separate statewide possession limit stated on summary page','28 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','1','minimum_length','28 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Walleye','walleye','statewide',null::text,'5','No separate statewide possession limit stated on summary page','14 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','5','minimum_length','14 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','American Eel','american-eel','statewide',null::text,'25','No separate statewide possession limit stated on summary page','9 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','25','minimum_length','9 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Sturgeon','sturgeon','statewide',null::text,'No possession; release immediately','No possession',null::text,null::text,'Year-round',null::text,'All sturgeon species are protected from possession; any caught must be immediately released.',jsonb_build_object('retention','No possession; immediate release required'),'MassWildlife Freshwater Fishing Regulations')
) as r(state_code,species_name,species_key,rule_scope,waterbody_name,daily_bag_limit,possession_limit,minimum_length,maximum_length,season_open,season_close,special_restrictions,rule_details,official_reference)
join public.regulation_sources s
  on s.state_code = r.state_code
 and s.verification_status = 'verified'
 and s.source_url = case r.state_code
   when 'KY' then 'https://fw.ky.gov/Fish/Pages/Species-Sizes-and-Limits.aspx'
   when 'ME' then 'https://www.maine.gov/ifw/docs/25-MDIFW-23-FISHING-LAWBOOK-2026.pdf'
   when 'MD' then 'https://www.eregulations.com/maryland/fishing/freshwater-seasons-sizes-limits/'
   when 'MA' then 'https://www.mass.gov/info-details/freshwater-fishing-regulations'
 end
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code = r.state_code
    and existing.species_key = r.species_key
    and existing.rule_scope = r.rule_scope
    and existing.waterbody_name is not distinct from r.waterbody_name
    and existing.source_id = s.id
);

-- Summary: Louisiana intentionally has no verified rules until a current
-- 2026-2027 official booklet is confirmed. Review its source status separately.
select
  s.state_code,
  s.verification_status as source_status,
  count(r.id) filter (where r.verification_status = 'verified') as verified_rules,
  count(distinct r.species_key) filter (where r.verification_status = 'verified') as species_covered
from public.regulation_sources s
left join public.regulation_rules r on r.source_id = s.id
where s.state_code in ('KY','LA','ME','MD','MA')
  and s.source_url in (
    'https://fw.ky.gov/Fish/Pages/Species-Sizes-and-Limits.aspx',
    'https://www.wlf.louisiana.gov/assets/Resources/Publications/Regulations/25LAFW.pdf',
    'https://www.maine.gov/ifw/docs/25-MDIFW-23-FISHING-LAWBOOK-2026.pdf',
    'https://www.eregulations.com/maryland/fishing/freshwater-seasons-sizes-limits/',
    'https://www.mass.gov/info-details/freshwater-fishing-regulations'
  )
group by s.state_code, s.verification_status
order by s.state_code;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300013_minnesota_mississippi_missouri_montana_nebraska_2026_freshwater.sql
-- ============================================================================

-- FishBound 2026 multi-state freshwater rules batch
-- States: Minnesota, Mississippi, Missouri, Montana, Nebraska.
-- Statewide baselines only. Named waters, district/region rules, boundary waters,
-- federal waters, and emergency orders may override these records.
-- Montana's 2026 guide is registered for review only: its rules are district- and
-- water-specific, so this batch deliberately adds no Montana statewide limits.
-- Safe to rerun: source rows and matching rule rows are skipped when already present.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url, 2026,
       now(), 'official', v.verification_status, v.notes
from (values
  ('MN','Minnesota Department of Natural Resources','2026 Minnesota Fishing Regulations (updated June 4, 2026)','https://files.dnr.state.mn.us/rlp/regulations/fishing/fishing_regs.pdf?v=2026.06.11-09.32.46','verified','Official 2026-27 regulations. Inland statewide baseline only; special waters, zones, Lake Superior, and border waters have separate rules.'),
  ('MS','Mississippi Department of Wildlife, Fisheries, and Parks','Statewide Creel Limits - Rule 1.4, revised April 2026','https://www.mdwfp.com/sites/default/files/2026-05/40%20Miss%20Admin%20Code%20Part%203%20Rule%201.4%20Statewide%20Creel%20Limits%20Rev%2004-2026%20FINAL.pdf','verified','Official statewide creel limits revised April 2026. Named lakes, border waters, and specific waterbody exceptions apply.'),
  ('MO','Missouri Department of Conservation','2026 Missouri Fishing Regulations and Seasons','https://mdc.mo.gov/fishing/regulations','verified','Official 2026 fishing regulations and seasons. Area-specific regulations and special waters override statewide baselines.'),
  ('MT','Montana Fish, Wildlife & Parks','2026 Montana Fishing Regulations','https://fwp.mt.gov/fish/regulations','needs_review','Official 2026 regulations located. District standard regulations and water-specific exceptions must be entered separately; no statewide species limits are inferred in this batch.'),
  ('NE','Nebraska Game and Parks Commission','2026 Nebraska Fishing Guide','https://outdoornebraska.gov/guides-maps/fishing-guides-reports/fishing-guide/','verified','Official 2026 guide. Statewide inland baselines only; listed public waters, border waters, and special regulations may differ.')
) as v(state_code,agency_name,source_title,source_url,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code = v.state_code
    and s.source_url = v.source_url
    and s.regulation_year = 2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code, r.species_name, r.species_key, r.rule_scope,
  r.season_open, r.season_close, r.daily_bag_limit, r.possession_limit,
  r.minimum_length, r.maximum_length, r.special_restrictions, r.rule_details,
  r.official_reference, s.id, 'verified', now()
from (values
  -- MINNESOTA: 2026 inland statewide seasons and possession limits.
  ('MN','Walleye','walleye','statewide','May 9, 2026','February 28, 2027','6 combined walleye and sauger','6 combined; only 1 walleye over 20 inches in possession',null::text,null::text,'Special waters and border waters have different rules.',jsonb_build_object('daily_and_possession_limit','6 combined walleye and sauger','over_20_inches','Only 1 walleye over 20 inches in possession'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Sauger','sauger','statewide','May 9, 2026','February 28, 2027','6 combined walleye and sauger','6 combined with walleye',null::text,null::text,'Shares the combined statewide limit with walleye; special and border waters differ.',jsonb_build_object('daily_and_possession_limit','6 combined walleye and sauger'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Muskellunge','muskellunge','statewide','June 6, 2026','November 30, 2026','1','1','54 inches',null::text,'Special waters and border waters may differ.',jsonb_build_object('daily_and_possession_limit','1','minimum_length','54 inches'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Tiger Muskellunge','tiger-muskellunge','statewide','June 6, 2026','November 30, 2026','1','1','40 inches',null::text,'Special waters and border waters may differ.',jsonb_build_object('daily_and_possession_limit','1','minimum_length','40 inches'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Largemouth Bass','largemouth-bass','statewide','March 1, 2026','February 28, 2027','6 combined largemouth and smallmouth bass during open harvest period','6 combined during open harvest period',null::text,null::text,'Catch-and-release only March 1-May 22. Harvest season May 23-February 28. Shares the combined limit with smallmouth bass when smallmouth season is open. Special waters differ.',jsonb_build_object('catch_and_release_period','March 1-May 22, 2026','harvest_period','May 23, 2026-February 28, 2027','combined_limit','6 largemouth and smallmouth bass'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Smallmouth Bass','smallmouth-bass','statewide','March 1, 2026','February 28, 2027','6 combined largemouth and smallmouth bass during open harvest period','6 combined during open harvest period',null::text,null::text,'Catch-and-release only March 1-May 22 and September 14-February 28. Harvest season May 23-September 13. Shares combined limit with largemouth bass. Special waters differ.',jsonb_build_object('catch_and_release_periods','March 1-May 22, 2026; September 14, 2026-February 28, 2027','harvest_period','May 23-September 13, 2026','combined_limit','6 largemouth and smallmouth bass'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),

  -- MISSISSIPPI: statewide daily creel limits in Rule 1.4, April 2026.
  ('MS','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'10 combined black bass','10 combined black bass',null::text,null::text,'Combined limit includes largemouth, spotted, and smallmouth bass. Named waters have special length and creel limits.',jsonb_build_object('combined_species','Largemouth, spotted, and smallmouth bass','daily_creel','10'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'10 combined black bass','10 combined black bass',null::text,null::text,'Combined limit includes largemouth, spotted, and smallmouth bass. Named waters have special length and creel limits.',jsonb_build_object('combined_species','Largemouth, spotted, and smallmouth bass','daily_creel','10'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Spotted Bass','spotted-bass','statewide',null::text,null::text,'10 combined black bass','10 combined black bass',null::text,null::text,'Combined limit includes largemouth, spotted, and smallmouth bass. Named waters have special length and creel limits.',jsonb_build_object('combined_species','Largemouth, spotted, and smallmouth bass','daily_creel','10'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Walleye','walleye','statewide',null::text,null::text,'3','3',null::text,null::text,'Harvest and possession prohibited in the Old Tombigbee River and tributaries north of Highway 278.',jsonb_build_object('daily_creel','3','closed_area','Old Tombigbee River and tributaries north of Highway 278'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Crappie','crappie','statewide',null::text,null::text,'30 combined black and white crappie','30 combined black and white crappie',null::text,null::text,'Named lakes have special minimum lengths and lower creel limits.',jsonb_build_object('combined_species','Black and white crappie','daily_creel','30'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Bluegill','bluegill','statewide',null::text,null::text,'100 combined bream','100 combined bream',null::text,null::text,'Combined bream limit includes bluegill, redear, and other sunfish. Certain state lakes have specific limits.',jsonb_build_object('combined_species','Bluegill, redear, and other sunfish','daily_creel','100'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Alligator Gar','alligator-gar','statewide',null::text,null::text,'2','2',null::text,null::text,'No alligator gar harvest on Bee Lake in Holmes County.',jsonb_build_object('daily_creel','2','closed_area','Bee Lake, Holmes County'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Paddlefish','paddlefish','statewide',null::text,null::text,'2','2','Less than 30 inches',null::text,'Paddlefish greater than 30 inches must be released. No harvest in the Tenn-Tom Waterway, Tombigbee River or tributaries, and Pickwick Lake.',jsonb_build_object('daily_creel','2','length_rule','Must be less than 30 inches','closed_areas','Tenn-Tom Waterway, Tombigbee River and tributaries, Pickwick Lake'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Striped Bass','striped-bass','statewide',null::text,null::text,'6 combined striped bass and hybrids','6 combined striped bass and hybrids','15 inches',null::text,'Combined with striped bass hybrids. Border waters and Pearl River special rules apply.',jsonb_build_object('combined_species','Striped bass and hybrids','minimum_length','15 inches','daily_creel','6'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Shovelnose Sturgeon','shovelnose-sturgeon','statewide',null::text,null::text,'0','0',null::text,null::text,'Harvest and possession of all sturgeon species are prohibited in Mississippi waters.',jsonb_build_object('harvest','Prohibited','possession','Prohibited'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),

  -- MISSOURI: statewide 2026 seasonal tables; impoundment bass rule is explicit.
  ('MO','Largemouth Bass','largemouth-bass','statewide','January 1, 2026','December 31, 2026','6 combined black bass from impoundments','12 combined black bass from impoundments',null::text,null::text,'For impoundments: combined largemouth, smallmouth, and spotted bass. Stream seasons and length limits vary; check area-specific rules.',jsonb_build_object('water_type','Impoundments','combined_species','Largemouth, smallmouth, and spotted bass','daily_limit','6','possession_limit','12'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','Channel Catfish','channel-catfish','statewide','January 1, 2026','December 31, 2026','10','20',null::text,null::text,'Special area regulations may apply.',jsonb_build_object('daily_limit','10','possession_limit','20'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','Flathead Catfish','flathead-catfish','statewide','January 1, 2026','December 31, 2026','5','10',null::text,null::text,'Special area regulations may apply.',jsonb_build_object('daily_limit','5','possession_limit','10'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','Black Crappie','black-crappie','statewide','January 1, 2026','December 31, 2026','30 combined black and white crappie','60 combined black and white crappie',null::text,null::text,'Combined daily and possession limits for black and white crappie; special waters may differ.',jsonb_build_object('combined_species','Black and white crappie','daily_limit','30','possession_limit','60'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','White Bass','white-bass','statewide','January 1, 2026','December 31, 2026','15 combined white, yellow, striped bass and hybrids','30 combined white, yellow, striped bass and hybrids',null::text,null::text,'Combined limits include white bass, yellow bass, striped bass, and their hybrids. Up to four fish longer than 18 inches may be kept per day.',jsonb_build_object('combined_species','White bass, yellow bass, striped bass and hybrids','daily_limit','15','possession_limit','30','over_18_inches','Maximum 4 per day'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),

  -- NEBRASKA: 2026 statewide inland limits; special waters are excluded.
  ('NE','Walleye','walleye','statewide',null::text,null::text,'4','8','15 inches minimum; only one 22 inches or longer',null::text,'Special reservoirs and border waters have modified length limits.',jsonb_build_object('daily_bag','4','possession','8','length_rule','15-inch minimum; one 22 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Flathead Catfish','flathead-catfish','statewide',null::text,null::text,'5','10','No minimum; only one 30 inches or longer',null::text,'Branched Oak Lake is catch-and-release only.',jsonb_build_object('daily_bag','5','possession','10','length_rule','No minimum; one 30 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Black Crappie','black-crappie','statewide',null::text,null::text,'15 combined panfish','30 combined panfish',null::text,null::text,'Panfish aggregate includes crappie, bluegill, redear sunfish, yellow perch, rock bass, and sunfish; selected waters have different size limits.',jsonb_build_object('aggregate_group','Panfish','daily_bag','15 aggregate','possession','30 aggregate'),'2026 Nebraska Fishing Guide, panfish limits'),
  ('NE','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'5','12','No minimum; only one 16 inches or longer',null::text,'Includes rainbow, tiger, and cutbow trout. Soldier Creek Wilderness Area and Two Rivers SRA have exceptions.',jsonb_build_object('combined_species','Rainbow, tiger, and cutbow trout','daily_bag','5','possession','12','length_rule','No minimum; one 16 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Brown Trout','brown-trout','statewide',null::text,null::text,'5','10','No minimum; only one 16 inches or longer',null::text,'Special waters may have different limits.',jsonb_build_object('daily_bag','5','possession','10','length_rule','No minimum; one 16 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Northern Pike','northern-pike','statewide',null::text,null::text,'3','10','No minimum; only one 34 inches or longer',null::text,'Several named lakes have special slot and minimum-length rules.',jsonb_build_object('daily_bag','3','possession','10','length_rule','No minimum; one 34 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Muskellunge','muskellunge','statewide',null::text,null::text,'1','2','40 inches minimum',null::text,'Merritt Reservoir has a 50-inch minimum.',jsonb_build_object('daily_bag','1','possession','2','minimum_length','40 inches','Merritt_Reservoir_exception','50-inch minimum'),'2026 Nebraska Fishing Guide, statewide length and bag limits')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code = r.state_code
 and s.regulation_year = 2026
 and s.verification_status = 'verified'
 and s.source_url = case r.state_code
   when 'MN' then 'https://files.dnr.state.mn.us/rlp/regulations/fishing/fishing_regs.pdf?v=2026.06.11-09.32.46'
   when 'MS' then 'https://www.mdwfp.com/sites/default/files/2026-05/40%20Miss%20Admin%20Code%20Part%203%20Rule%201.4%20Statewide%20Creel%20Limits%20Rev%2004-2026%20FINAL.pdf'
   when 'MO' then 'https://mdc.mo.gov/fishing/regulations'
   when 'NE' then 'https://outdoornebraska.gov/guides-maps/fishing-guides-reports/fishing-guide/'
 end
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code = r.state_code
    and existing.species_key = r.species_key
    and existing.rule_scope = r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id = s.id
    and existing.season_open is not distinct from r.season_open
    and existing.season_close is not distinct from r.season_close
);

-- Coverage note: Montana is intentionally not given invented statewide rules.
-- The official 2026 Montana source remains needs_review pending district and
-- waterbody-specific extraction and verification.
select
  state_code,
  count(*) filter (where verification_status = 'verified') as verified_rules
from public.regulation_rules
where state_code in ('MN','MS','MO','MT','NE')
group by state_code
order by state_code;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300014_nevada_new_hampshire_new_jersey_new_mexico_new_york_2026_freshwater.sql
-- ============================================================================

-- FishBound 2026 multi-state freshwater rules batch
-- States: Nevada, New Hampshire, New Jersey, New Mexico, New York.
-- Regional and named-water exceptions are not represented as statewide rules.
-- Nevada is registered as needs_review because its actual limits are set by region
-- and individual waterbody; this file does not invent a statewide bag limit.
-- Safe to rerun: source rows and matching rule rows are skipped when already present.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url, 2026,
       now(), 'official', v.verification_status, v.notes
from (values
  ('NV','Nevada Department of Wildlife','2026 Nevada Fishing Regulations - General and Regional Regulations','https://www.eregulations.com/nevada/fishing/general-statewide-regulations','needs_review','Current 2026 guide confirms regional general limits and water-specific exceptions; separate Western, Southern, and Eastern region rules must be reviewed before entering species limits.'),
  ('NH','New Hampshire Fish and Game Department','2026 New Hampshire Freshwater Fishing Regulations','https://www.eregulations.com/newhampshire/fishing/freshwater/lakes-ponds-general-rules','verified','2026 statewide lakes and ponds general rules. Rivers, streams, interstate waters, and special waters have separate rules.'),
  ('NJ','New Jersey Department of Environmental Protection, Fish and Wildlife','2026 New Jersey Freshwater Fishing Digest and 2026-2030 Fish Code','https://dep.nj.gov/njfw/digests/freshwater-fishing/','verified','2026 digest and current 2026-2030 Fish Code. Waterbody-specific, Delaware River, Greenwood Lake, trout conservation and stocking closures may differ.'),
  ('NM','New Mexico Department of Wildlife','2026-2027 New Mexico Fishing Rules and Information','https://wildlife.dgf.nm.gov/download/2026-2027-new-mexico-fishing-rules-and-info/','verified','Official 2026-2027 guide. Special Trout Waters, special warm waters, and individual water rules override general limits.'),
  ('NY','New York State Department of Environmental Conservation','2026 New York State Freshwater Fishing Regulations Guide','https://dec.ny.gov/sites/default/files/2026-03/fishguide26.pdf','verified','Official 2026 guide. Statewide limits apply only where special regulations do not apply; DEC regions, inland trout streams, Finger Lakes, Great Lakes and border waters have separate rules.')
) as v(state_code,agency_name,source_title,source_url,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code = v.state_code
    and s.source_url = v.source_url
    and s.regulation_year = 2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code, r.species_name, r.species_key, r.rule_scope,
  r.season_open, r.season_close, r.daily_bag_limit, r.possession_limit,
  r.minimum_length, r.maximum_length, r.special_restrictions, r.rule_details,
  r.official_reference, s.id, 'verified', now()
from (values
  -- NEW HAMPSHIRE: statewide lakes and ponds general rules.
  ('NH','Largemouth Bass','largemouth-bass','statewide','January 1','December 31','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31',null::text,null::text,null::text,'Lakes and ponds general rules only. Rivers, streams, interstate waters and special waters differ.',jsonb_build_object('seasonal_limits','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31','water_type','lakes and ponds'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Smallmouth Bass','smallmouth-bass','statewide','January 1','December 31','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31',null::text,null::text,null::text,'Combined black bass daily limit applies to largemouth and smallmouth? Verify the rule chart for shared limits; this entry records the chart wording per species. Lakes and ponds general rules only.',jsonb_build_object('seasonal_limits','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31','water_type','lakes and ponds'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Trout','trout','statewide','Open water (ice-out to ice-in)','Open water (ice-in)','5 fish or 5 pounds daily, whichever reached first; through ice 2 daily',null::text,'No length limit',null::text,'Lakes and ponds general rules only. Trout ponds and special waters have separate season and gear restrictions.',jsonb_build_object('open_water_limit','5 fish or 5 pounds daily, whichever is reached first','ice_fishing_limit','2 daily','length_limit','None'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Lake Trout','lake-trout','statewide','January 1','September 30','2','2','15 inches',null::text,'General lakes and ponds rules. Designated Lake Trout/Salmon Lakes have additional seasonal restrictions; October-December closed.',jsonb_build_object('daily_limit','2','minimum_length','15 inches','season','January 1-September 30'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Landlocked Salmon','landlocked-salmon','statewide','April 1','September 30','2','2','15 inches',null::text,'General lakes and ponds rules; designated Lake Trout/Salmon Lakes have additional rules.',jsonb_build_object('daily_limit','2','minimum_length','15 inches'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Chain Pickerel','chain-pickerel','statewide','Year-round','Year-round','10',null::text,'No length limit',null::text,'General lakes and ponds rules; special waters may differ.',jsonb_build_object('daily_limit','10','length_limit','None'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Northern Pike','northern-pike','statewide','Year-round','Year-round','1',null::text,'28 inches',null::text,'General lakes and ponds rules; special waters may differ.',jsonb_build_object('daily_limit','1','minimum_length','28 inches'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Walleye','walleye','statewide','Year-round','Year-round','2',null::text,'18 inches',null::text,'General lakes and ponds rules. Connecticut River interstate rules differ.',jsonb_build_object('daily_limit','2','minimum_length','18 inches'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Black Crappie','black-crappie','statewide','Year-round','Year-round','25 per species; 50 combined with white/yellow perch, sunfish and horned pout',null::text,'No length limit',null::text,'General lakes and ponds rules; combined aggregate applies to listed panfish species.',jsonb_build_object('daily_limit','25 per species','aggregate','50 combined with white/yellow perch, sunfish and horned pout'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Yellow Perch','yellow-perch','statewide','Year-round','Year-round','25 per species; 50 combined with white perch, crappie, sunfish and horned pout',null::text,'No length limit',null::text,'General lakes and ponds rules; combined aggregate applies to listed panfish species.',jsonb_build_object('daily_limit','25 per species','aggregate','50 combined'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),

  -- NEW JERSEY: 2026 statewide freshwater season, size and creel limits.
  ('NJ','Largemouth Bass','largemouth-bass','statewide','January 1','December 31','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'Catch and release only April 15-June 15. Lunker Bass Lakes have a 15-inch minimum and 3-fish combined limit.',jsonb_build_object('season','Jan 1-Apr 14 and June 16-Dec 31 harvest; Apr 15-Jun 15 catch and release','daily_limit','5 combined','minimum_length','12 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Smallmouth Bass','smallmouth-bass','statewide','January 1','December 31','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'Catch and release only April 15-June 15. Lunker Bass Lakes have a 15-inch minimum and 3-fish combined limit.',jsonb_build_object('season','Jan 1-Apr 14 and June 16-Dec 31 harvest; Apr 15-Jun 15 catch and release','daily_limit','5 combined','minimum_length','12 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Northern Pike','northern-pike','statewide','Year-round','Year-round','2','2','24 inches',null::text,'Echo Lake Reservoir, Mercer Lake, Mountain Lake and Monksville Reservoir have a March 20-May 20 catch-and-release-only period.',jsonb_build_object('daily_limit','2','minimum_length','24 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Chain Pickerel','chain-pickerel','statewide','Year-round','Year-round','5 combined chain and redfin pickerel','5 combined','15 inches',null::text,'Combined chain and redfin pickerel limit.',jsonb_build_object('daily_limit','5 combined','minimum_length','15 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Walleye','walleye','statewide','January 1','December 31','3','3','18 inches',null::text,'Catch and release only March 1-April 30.',jsonb_build_object('season','Jan 1-Feb 28 harvest; Mar 1-Apr 30 catch and release; May 1-Dec 31 harvest','daily_limit','3','minimum_length','18 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Channel Catfish','channel-catfish','statewide','Year-round','Year-round','5','5','12 inches',null::text,'General statewide limit; local special regulations may apply.',jsonb_build_object('daily_limit','5','minimum_length','12 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Crappie','crappie','statewide','Year-round','Year-round','10 combined black and white crappie','10 combined','8 inches',null::text,'Combined black and white crappie limit.',jsonb_build_object('daily_limit','10 combined','minimum_length','8 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Trout','trout','statewide','January 1','December 31','2 Jan 1-Apr 10; 6 Apr 11-May 31; 2 June 1-Dec 31',null::text,'9 inches',null::text,'River and stream preseason closure March 23-April 11 at 8 AM on trout-stocked waters. Lakes and ponds remain open; special trout waters differ.',jsonb_build_object('daily_limits','2 Jan 1-Apr 10; 6 Apr 11-May 31; 2 June 1-Dec 31','minimum_length','9 inches','stocked_stream_closure','March 23-April 11, 2026 at 8 AM'),'2026 NJ Freshwater Fishing Digest, Trout Fishing Regulations'),

  -- NEW MEXICO: 2026-2027 statewide general limits; special waters override.
  ('NM','Rainbow Trout','rainbow-trout','statewide','Year-round except special waters','Year-round except special waters','5 combined trout and kokanee salmon','10 combined trout and kokanee salmon',null::text,null::text,'Combined trout/salmon limit; no more than 2 lake trout and/or 2 cutthroat trout may be included. Special Trout Waters may have reduced or catch-and-release limits.',jsonb_build_object('combined_daily_limit','5 trout and/or kokanee salmon','possession_limit','10','lake_trout_sub_limit','No more than 2','cutthroat_sub_limit','No more than 2'),'2026-2027 New Mexico Fishing Rules and Information, Cold Water Regulations'),
  ('NM','Brown Trout','brown-trout','statewide','Year-round except special waters','Year-round except special waters','5 combined trout and kokanee salmon','10 combined trout and kokanee salmon',null::text,null::text,'Combined trout/salmon limit; special waters may differ.',jsonb_build_object('combined_daily_limit','5 trout and/or kokanee salmon','possession_limit','10'),'2026-2027 New Mexico Fishing Rules and Information, Cold Water Regulations'),
  ('NM','Brook Trout','brook-trout','statewide','Year-round except special waters','Year-round except special waters','5 combined trout and kokanee salmon','10 combined trout and kokanee salmon',null::text,null::text,'Combined trout/salmon limit; special waters may differ.',jsonb_build_object('combined_daily_limit','5 trout and/or kokanee salmon','possession_limit','10'),'2026-2027 New Mexico Fishing Rules and Information, Cold Water Regulations'),
  ('NM','Largemouth Bass','largemouth-bass','statewide','Year-round except special waters','Year-round except special waters','5 combined black bass','5 combined black bass','14 inches',null::text,'Largemouth and spotted bass minimum 14 inches. Trophy Bass Waters have a 14-inch minimum and reduced bag limit; smallmouth rules differ.',jsonb_build_object('daily_limit','5','minimum_length','14 inches'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Smallmouth Bass','smallmouth-bass','statewide','Year-round except special waters','Year-round except special waters','5 combined black bass','5 combined black bass','12 inches',null::text,'14-inch minimum at Conchas and Ute reservoirs; no minimum in Rio Grande within Taos and Rio Arriba counties.',jsonb_build_object('daily_limit','5','minimum_length','12 inches','exceptions','14 inches at Conchas and Ute reservoirs; no minimum in specified Rio Grande counties'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Channel Catfish','channel-catfish','statewide','Year-round except special waters','Year-round except special waters','15 all catfish species except bullheads and Special Summer Catfish Waters','30',null::text,null::text,'Daily limit applies to all catfish species except bullheads and designated Special Summer Catfish Waters. Animas and San Juan rivers in San Juan County have no limits.',jsonb_build_object('daily_limit','15','possession_limit','30','exceptions','No limits on Animas and San Juan rivers in San Juan County; designated summer catfish waters limit 2'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Crappie','crappie','statewide','Year-round except special waters','Year-round except special waters','20','40',null::text,null::text,'Special water regulations may differ.',jsonb_build_object('daily_limit','20','possession_limit','40'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Striped Bass','striped-bass','statewide','Year-round except special waters','Year-round except special waters','1','2',null::text,null::text,'Animas and San Juan rivers in San Juan County have no limits.',jsonb_build_object('daily_limit','1','possession_limit','2','exception','No limits on Animas and San Juan rivers in San Juan County'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Northern Pike','northern-pike','statewide','Year-round except special waters','Year-round except special waters','10','20',null::text,null::text,'Eagle Nest Lake has no bag or possession limits; northern pike may not be intentionally returned to the lake.',jsonb_build_object('daily_limit','10','possession_limit','20','exception','Eagle Nest Lake has no limits; pike may not be intentionally returned'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Tiger Muskie','tiger-muskie','statewide','Year-round except special waters','Year-round except special waters','1','2','40 inches',null::text,'Found only in Bluewater Lake and Quemado Lake; water-specific rules may differ.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','40 inches'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),

  -- NEW YORK: 2026 statewide freshwater baselines only; special waters excluded.
  ('NY','Brook Trout','brook-trout','statewide','April 1','October 15','5',null::text,'No minimum length',null::text,'Applies to lakes and ponds. Inland trout streams have separate seasonal rules; special waters override.',jsonb_build_object('season','April 1-October 15','daily_limit','5','water_type','lakes and ponds'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Brown Trout','brown-trout','statewide','Year-round','Year-round','5 combined brown, rainbow and splake; only 2 over 12 inches',null::text,'No minimum length',null::text,'Lake/pond and inland trout stream seasons differ; inland trout streams have seasonal catch-and-release restrictions. Special waters override.',jsonb_build_object('daily_limit','5 combined brown, rainbow and splake','size_aggregate','Only 2 over 12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Rainbow Trout','rainbow-trout','statewide','Year-round','Year-round','5 combined brown, rainbow and splake; only 2 over 12 inches',null::text,'No minimum length',null::text,'Lake/pond and inland trout stream seasons differ; special waters override.',jsonb_build_object('daily_limit','5 combined brown, rainbow and splake','size_aggregate','Only 2 over 12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Lake Trout','lake-trout','statewide','April 1','October 15','3','3','21 inches',null::text,'Special waters and Great Lakes regulations differ.',jsonb_build_object('season','April 1-October 15','daily_limit','3','minimum_length','21 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Landlocked Atlantic Salmon','landlocked-atlantic-salmon','statewide','Year-round','Year-round','3','3','15 inches',null::text,'Special waters may differ.',jsonb_build_object('daily_limit','3','minimum_length','15 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Largemouth Bass','largemouth-bass','statewide','June 15','November 30','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'December 1-June 14 catch and release only, artificial lures only. Special waters may differ.',jsonb_build_object('harvest_season','June 15-November 30','closed_harvest_period','December 1-June 14 catch and release only, artificial lures only','daily_limit','5 combined','minimum_length','12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Smallmouth Bass','smallmouth-bass','statewide','June 15','November 30','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'December 1-June 14 catch and release only, artificial lures only. Special waters may differ.',jsonb_build_object('harvest_season','June 15-November 30','closed_harvest_period','December 1-June 14 catch and release only, artificial lures only','daily_limit','5 combined','minimum_length','12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Muskellunge','muskellunge','statewide','June 1','November 30','1','1','40 inches',null::text,'Special waters may differ.',jsonb_build_object('season','June 1-November 30','daily_limit','1','minimum_length','40 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Northern Pike','northern-pike','statewide','May 1','March 15','5','5','18 inches',null::text,'Special waters may differ.',jsonb_build_object('season','May 1-March 15','daily_limit','5','minimum_length','18 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Chain Pickerel','chain-pickerel','statewide','May 1','March 15','5','5','15 inches',null::text,'Special waters may differ.',jsonb_build_object('season','May 1-March 15','daily_limit','5','minimum_length','15 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Walleye','walleye','statewide','May 1','March 15','5','5','15 inches',null::text,'Special waters may differ.',jsonb_build_object('season','May 1-March 15','daily_limit','5','minimum_length','15 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Black Crappie','black-crappie','statewide','Year-round','Year-round','25 combined black and white crappie',null::text,'10 inches',null::text,'Combined black and white crappie limit; special waters may differ.',jsonb_build_object('daily_limit','25 combined','minimum_length','10 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Yellow Perch','yellow-perch','statewide','Year-round','Year-round','50',null::text,'No minimum length',null::text,'Special waters may differ.',jsonb_build_object('daily_limit','50'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Bluegill','bluegill','statewide','Year-round','Year-round','25 combined sunfish',null::text,'No minimum length',null::text,'Combined sunfish limit includes bluegill, pumpkinseed and redbreast sunfish; special waters may differ.',jsonb_build_object('daily_limit','25 combined sunfish'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code = r.state_code
 and s.regulation_year = 2026
 and s.verification_status = 'verified'
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code = r.state_code
    and existing.species_key = r.species_key
    and existing.rule_scope = r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id = s.id
);

-- Coverage summary for this batch.
select
  state_code,
  verification_status,
  count(*) as rules_added_or_already_present,
  count(distinct species_key) as species_covered
from public.regulation_rules
where state_code in ('NV','NH','NJ','NM','NY')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as sources_2026
from public.regulation_sources
where state_code in ('NV','NH','NJ','NM','NY')
  and regulation_year = 2026
group by state_code, verification_status
order by state_code, verification_status;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300015_north_carolina_north_dakota_ohio_oklahoma_oregon_2026_freshwater.sql
-- ============================================================================

-- FishBound 2026 multi-state freshwater batch
-- States: North Carolina, North Dakota, Ohio, Oklahoma, Oregon.
-- NC, ND and OK include verified statewide baseline records from current official sources.
-- Ohio and Oregon sources are registered for review only: current statewide rules have
-- significant site/zone exceptions and were not flattened into potentially misleading rows.
-- Oregon rules are zone- and waterbody-specific; check current emergency updates.
-- Safe to rerun: existing matching source/rule rows are skipped.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url, 2026,
       now(), 'official', v.verification_status, v.notes
from (values
  ('NC','North Carolina Wildlife Resources Commission','2026-2027 North Carolina Inland Fishing Regulations Digest','https://www.ncwildlife.gov/hunt/fishing-hunting-trapping-regulations','verified','Official digest effective August 1, 2026-July 31, 2027. Statewide inland baselines only; named waters and inland/joint/coastal jurisdiction distinctions apply.'),
  ('ND','North Dakota Game and Fish Department','2026-2028 North Dakota Fishing Proclamation','https://gf.nd.gov/regulations/fishing','verified','Official proclamation effective April 1, 2026-March 31, 2028. Statewide daily and possession limits; border rivers, named waters and size exceptions apply.'),
  ('OH','Ohio Department of Natural Resources, Division of Wildlife','2026-2027 Ohio Fishing Regulations','https://ohiodnr.gov/buy-and-apply/hunting-fishing-boating/fishing-resources/fishing-regulations','needs_review','Official 2026-27 booklet located. Current statewide species table and site-specific Lake Erie, Ohio River and inland exceptions require a dedicated extraction/review before inserting rules.'),
  ('OK','Oklahoma Department of Wildlife Conservation','2026-2027 Oklahoma Fishing Regulations and Statewide Daily & Size Limits','https://www.wildlifedepartment.com/fishing/regs','verified','Official 2026-27 regulations. Statewide baselines for public waters; public fishing area special rules, rivers/streams and private ponds differ.'),
  ('OR','Oregon Department of Fish and Wildlife','2026 Oregon Sport Fishing Regulations and current regulation updates','https://myodfw.com/fishing/regulations','needs_review','Official 2026 guide plus live updates. Freshwater limits are zone- and waterbody-specific; current November 2026 updates can supersede the printed guide. No generalized statewide species limits inserted.')
) as v(state_code,agency_name,source_title,source_url,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code=v.state_code and s.source_url=v.source_url
    and s.regulation_year=2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code,r.species_name,r.species_key,r.rule_scope,
  r.season_open,r.season_close,r.daily_bag_limit,r.possession_limit,
  r.minimum_length,r.maximum_length,r.special_restrictions,r.rule_details,
  r.official_reference,s.id,'verified',now()
from (values
  -- NORTH CAROLINA: 2026-27 inland warmwater statewide limits.
  ('NC','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'5; no more than 2 may be under 14 inches',null::text,'14 inches (up to 2 under 14 inches)',null::text,'Applies to public waters except listed special waters. Smallmouth and largemouth have separate entries in the digest but several waters use combined limits.',jsonb_build_object('daily_limit','5','size_rule','14-inch minimum; up to 2 may be under 14 inches'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'5; no more than 2 may be under 14 inches',null::text,'14 inches (up to 2 under 14 inches)',null::text,'Applies to public waters except listed special waters. New River and Lake Santeetlah have separate combined rules.',jsonb_build_object('daily_limit','5','size_rule','14-inch minimum; up to 2 may be under 14 inches'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Crappie','crappie','statewide',null::text,null::text,'No statewide daily creel limit',null::text,null::text,null::text,'Numerous waters have special limits and minimum lengths, including 20 fish and 8-inch minimum in many listed waters. Verify the individual water before relying on statewide baseline.',jsonb_build_object('statewide_daily_limit','No limit','special_water_limits','Apply at listed waters'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Walleye','walleye','statewide',null::text,null::text,'8',null::text,null::text,null::text,'Linville River upstream of NC 126 bridge limit is 4; Lake James has 15-inch minimum; Lake Gaston has 18-inch minimum and 5-fish limit.',jsonb_build_object('daily_limit','8','special_water_exceptions','Linville River 4; Lake James 15-inch minimum; Lake Gaston 18-inch minimum and 5 daily'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Muskellunge','muskellunge','statewide',null::text,null::text,'1',null::text,'42 inches',null::text,'Applies to all public fishing waters; check current local closures.',jsonb_build_object('daily_limit','1','minimum_length','42 inches'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  
  -- NORTH DAKOTA: statewide limits from 2026-2028 proclamation.
  ('ND','Walleye','walleye','statewide','April 1, 2026','March 31, 2028','5 combined walleye, sauger and saugeye','10 combined',null::text,null::text,'Red and Bois de Sioux rivers have a combined daily and possession limit of 3. Some waters have a 14-inch minimum.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined','exceptions','Red and Bois de Sioux rivers: 3; specified waters 14-inch minimum'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Sauger','sauger','statewide','April 1, 2026','March 31, 2028','5 combined walleye, sauger and saugeye','10 combined',null::text,null::text,'Shares combined limit with walleye and saugeye. Red and Bois de Sioux rivers limit is 3 combined.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Northern Pike','northern-pike','statewide','April 1, 2026','March 31, 2028','5','10',null::text,null::text,'Red and Bois de Sioux rivers daily and possession limit is 3.',jsonb_build_object('daily_limit','5','possession_limit','10','exception','Red and Bois de Sioux rivers: 3'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Largemouth Bass','largemouth-bass','statewide','April 1, 2026','March 31, 2028','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit with smallmouth bass.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Smallmouth Bass','smallmouth-bass','statewide','April 1, 2026','March 31, 2028','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit with largemouth bass.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Rainbow Trout','rainbow-trout','statewide','April 1, 2026','March 31, 2028','3 combined trout species','6 combined',null::text,null::text,'Combined with brown, cutthroat, lake and tiger hybrid trout.',jsonb_build_object('daily_limit','3 combined trout','possession_limit','6 combined trout'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Brown Trout','brown-trout','statewide','April 1, 2026','March 31, 2028','3 combined trout species','6 combined',null::text,null::text,'Combined with rainbow, cutthroat, lake and tiger hybrid trout.',jsonb_build_object('daily_limit','3 combined trout','possession_limit','6 combined trout'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Muskellunge','muskellunge','statewide','April 1, 2026','March 31, 2028','1','1','48 inches',null::text,'Minimum size applies statewide.',jsonb_build_object('daily_limit','1','possession_limit','1','minimum_length','48 inches'),'2026-2028 ND Fishing Proclamation, Section 4-3'),
  ('ND','Bluegill','bluegill','statewide','April 1, 2026','March 31, 2028','10','20',null::text,null::text,'Some waters have special regulations.',jsonb_build_object('daily_limit','10','possession_limit','20'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Crappie','crappie','statewide','April 1, 2026','March 31, 2028','10','20',null::text,null::text,'Some waters have special regulations.',jsonb_build_object('daily_limit','10','possession_limit','20'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Yellow Perch','yellow-perch','statewide','April 1, 2026','March 31, 2028','20','40',null::text,null::text,'Some waters have special regulations.',jsonb_build_object('daily_limit','20','possession_limit','40'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','White Bass','white-bass','statewide','April 1, 2026','March 31, 2028','30','60',null::text,null::text,'Limit increased for 2026-2028 proclamation; some waters have special regulations.',jsonb_build_object('daily_limit','30','possession_limit','60'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Channel Catfish','channel-catfish','statewide','April 1, 2026','March 31, 2028','5 east of ND Highway 1; 20 west of ND Highway 1','5 east; 40 west',null::text,null::text,'Red and Bois de Sioux rivers: daily and possession limit 5; only one catfish over 24 inches.',jsonb_build_object('east_of_highway_1','5 daily and 5 possession','west_of_highway_1','20 daily and 40 possession','border_river_exception','5; only one over 24 inches'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  
  -- OKLAHOMA: statewide public-water limits, excluding special waters.
  ('OK','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined','One fish over 16 inches required in daily catch',null::text,'Rivers and streams: 6 combined black bass, only one smallmouth; largemouth and smallmouth minimum 14 inches. Spotted bass no statewide limit. Special waters differ.',jsonb_build_object('daily_limit','6 combined largemouth/smallmouth','size_rule','One over 16 inches in statewide public-water rule; river/stream-specific bass rules apply'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined','One fish over 16 inches required in daily catch',null::text,'Rivers and streams: 6 combined black bass, only one smallmouth; largemouth and smallmouth minimum 14 inches. Special waters differ.',jsonb_build_object('daily_limit','6 combined largemouth/smallmouth','size_rule','One over 16 inches in statewide public-water rule'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Channel Catfish','channel-catfish','statewide',null::text,null::text,'15 combined channel and blue catfish','15 combined',null::text,null::text,'Combined with blue catfish. No channel catfish size limit. Public fishing area exceptions apply.',jsonb_build_object('daily_limit','15 combined channel/blue catfish','size_rule','No channel catfish size limit'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Blue Catfish','blue-catfish','statewide',null::text,null::text,'15 combined channel and blue catfish','15 combined',null::text,'Only 1 over 30 inches','Combined with channel catfish; only one blue catfish may exceed 30 inches. Public fishing area exceptions apply.',jsonb_build_object('daily_limit','15 combined channel/blue catfish','size_rule','Only one blue catfish over 30 inches'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Flathead Catfish','flathead-catfish','statewide',null::text,null::text,'5','5',null::text,null::text,'Public fishing area exceptions apply.',jsonb_build_object('daily_limit','5'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Black Crappie','black-crappie','statewide',null::text,null::text,'37 combined black and white crappie','37 combined',null::text,null::text,'Several public waters have special limits: Eufaula and Atoka 20; Boomer, Dahlgren, Holdenville, Purcell, Shell, Wewoka and Close To Home waters no daily limit.',jsonb_build_object('daily_limit','37 combined','special_water_exceptions','Eufaula and Atoka 20; named Close To Home and other listed waters no daily limit'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Walleye','walleye','statewide',null::text,null::text,'6 combined walleye, sauger and saugeye','6 combined','14 inches',null::text,'Public fishing area exceptions apply. Shell and Bluestem Lakes 18-inch special limit reverted to statewide 14-inch rule for 2026-27.',jsonb_build_object('daily_limit','6 combined','minimum_length','14 inches'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'3 combined rainbow and brown trout','3 combined',null::text,null::text,'Check trout regulations for seasonal and area-specific rules; culling prohibited.',jsonb_build_object('daily_limit','3 combined rainbow/brown trout','culling','Prohibited'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Brown Trout','brown-trout','statewide',null::text,null::text,'3 combined rainbow and brown trout','3 combined',null::text,null::text,'Check trout regulations for seasonal and area-specific rules; culling prohibited.',jsonb_build_object('daily_limit','3 combined rainbow/brown trout','culling','Prohibited'),'2026-27 Oklahoma Statewide Daily & Size Limits')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code=r.state_code and s.regulation_year=2026
 and s.verification_status='verified'
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code=r.state_code
    and existing.species_key=r.species_key
    and existing.rule_scope=r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id=s.id
);

-- Batch results.
select state_code, verification_status, count(*) as rule_count,
       count(distinct species_key) as species_count
from public.regulation_rules
where state_code in ('NC','ND','OH','OK','OR')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('NC','ND','OH','OK','OR') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300016_pennsylvania_rhode_island_south_carolina_south_dakota_tennessee_2026_freshwater.sql
-- ============================================================================

-- FishBound 2026 multi-state freshwater batch
-- States: Pennsylvania, Rhode Island, South Carolina, South Dakota, Tennessee.
-- South Dakota and Tennessee have verified statewide baseline rows from current official sources.
-- Pennsylvania, Rhode Island and South Carolina sources are registered for review only;
-- their current season/waterbody details require extraction before inserting generalized rules.
-- Safe to rerun: existing matching source/rule rows are skipped.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url, 2026,
       now(), 'official', v.verification_status, v.notes
from (values
  ('PA','Pennsylvania Fish and Boat Commission','Pennsylvania Fishing Summary and 2027 Seasons, Sizes and Daily Limits','https://www.pa.gov/agencies/fishandboat/fishing/regulations','needs_review','Official 2027 season information is published, but the 2026-27 effective dates and the complete current summary/water exceptions must be reconciled before statewide rules are inserted.'),
  ('RI','Rhode Island Department of Environmental Management','Rhode Island Freshwater Fishing Regulations and 2026-2027 Season Updates','https://dem.ri.gov/natural-resources-bureau/fish-wildlife/rules-regulations','needs_review','Official season update confirms April 11, 2026-February 28, 2027 for freshwater fishing; the posted sizes/limits table shows a 2022 revision and needs confirmation against current rule text and special-water exceptions.'),
  ('SC','South Carolina Department of Natural Resources','2026-2027 South Carolina Hunting and Fishing Laws and Regulations','https://www.dnr.sc.gov/regulations.html','needs_review','Official 2026-27 guide is available; statewide freshwater size/possession tables and managed-water exceptions require current-guide extraction before inserting rules.'),
  ('SD','South Dakota Game, Fish and Parks','2026 South Dakota Fishing Handbook and Statewide Harvest and Length Limits','https://gfp.sd.gov/regulations/','verified','Official 2026 handbook. Statewide baseline only; fish management area, border-water and water-specific exceptions apply.'),
  ('TN','Tennessee Wildlife Resources Agency','2026-2027 Tennessee Fishing Guide and Statewide Creel and Length Limits','https://www.tn.gov/twra/fishing-regs.html','verified','Official 2026-27 guide and current statewide limits. Many waters have special exceptions; consult the named-water rules before relying on statewide baselines.')
) as v(state_code,agency_name,source_title,source_url,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code=v.state_code and s.source_url=v.source_url
    and s.regulation_year=2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code,r.species_name,r.species_key,r.rule_scope,
  r.season_open,r.season_close,r.daily_bag_limit,r.possession_limit,
  r.minimum_length,r.maximum_length,r.special_restrictions,r.rule_details,
  r.official_reference,s.id,'verified',now()
from (values
  -- SOUTH DAKOTA: statewide harvest/length limits, 2026 handbook.
  ('SD','Walleye','walleye','statewide','2026 handbook year','2026 handbook year','4 (only 1 may be 20 inches or longer)','8',null::text,null::text,'Includes walleye, sauger and saugeye. Fisheries-area and border-water exceptions apply.',jsonb_build_object('daily_limit','4','possession_limit','8','length_rule','Only one 20 inches or longer'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Northern Pike','northern-pike','statewide','2026 handbook year','2026 handbook year','6','12',null::text,null::text,'Fisheries-area and border-water exceptions apply.',jsonb_build_object('daily_limit','6','possession_limit','12'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Rainbow Trout','rainbow-trout','statewide','2026 handbook year','2026 handbook year','5 combined trout, salmon and splake','10 combined',null::text,null::text,'Combined limit includes trout, salmon and splake. Water-specific exceptions apply.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Largemouth Bass','largemouth-bass','statewide','2026 handbook year','2026 handbook year','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit; water-specific exceptions apply.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Smallmouth Bass','smallmouth-bass','statewide','2026 handbook year','2026 handbook year','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit; water-specific exceptions apply.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Yellow Perch','yellow-perch','statewide','2026 handbook year','2026 handbook year','15','30',null::text,null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','15','possession_limit','30'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Crappie','crappie','statewide','2026 handbook year','2026 handbook year','15','30',null::text,null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','15','possession_limit','30'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Bluegill','bluegill','statewide','2026 handbook year','2026 handbook year','15 combined sunfish','30 combined',null::text,null::text,'Combined with green, pumpkinseed, redear and orangespotted sunfish. Water-specific exceptions apply.',jsonb_build_object('daily_limit','15 combined sunfish','possession_limit','30 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Channel Catfish','channel-catfish','statewide','2026 handbook year','2026 handbook year','10 combined catfish; only 1 flathead may be 30 inches or longer','20 combined',null::text,null::text,'Combined catfish limit. Flathead length restriction and water-specific exceptions apply.',jsonb_build_object('daily_limit','10 combined catfish','possession_limit','20 combined','flathead_exception','Only one flathead catfish 30 inches or longer'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Muskellunge','muskellunge','statewide','2026 handbook year','2026 handbook year','Catch and release only',null::text,null::text,null::text,'Muskellunge and tiger muskie are catch-and-release only.',jsonb_build_object('harvest','Catch and release only'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),

  -- TENNESSEE: 2026-27 statewide creel/length limits; named waters may differ.
  ('TN','Largemouth Bass','largemouth-bass','statewide','2026-2027 guide year','2026-2027 guide year','5 combined black bass',null::text,null::text,null::text,'Combined with smallmouth, spotted, Alabama and Coosa bass and hybrids. Numerous named-water exceptions apply.',jsonb_build_object('daily_limit','5 combined black bass'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Smallmouth Bass','smallmouth-bass','statewide','2026-2027 guide year','2026-2027 guide year','5 combined black bass',null::text,null::text,null::text,'Combined with largemouth, spotted, Alabama and Coosa bass and hybrids. Numerous named-water exceptions apply.',jsonb_build_object('daily_limit','5 combined black bass'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Crappie','crappie','statewide','2026-2027 guide year','2026-2027 guide year','15','30','10 inches',null::text,'Region 1 has a 30-fish daily limit with no statewide minimum length unless a specific water rule applies.',jsonb_build_object('daily_limit','15','possession_limit','30','minimum_length','10 inches','region_1_exception','30 daily; no minimum length unless water-specific rule'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Walleye','walleye','statewide','2026-2027 guide year','2026-2027 guide year','5','10','16 inches',null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','5','possession_limit','10','minimum_length','16 inches'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Sauger','sauger','statewide','2026-2027 guide year','2026-2027 guide year','10','20','15 inches',null::text,'Sauger/walleye hybrids share the limit. Water-specific exceptions apply.',jsonb_build_object('daily_limit','10','possession_limit','20','minimum_length','15 inches'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Rainbow Trout','rainbow-trout','statewide','2026-2027 guide year','2026-2027 guide year','7 combined trout species','14 combined',null::text,null::text,'All trout species combined; no statewide minimum length. Only 2 of the 7 may be lake trout. Special trout waters have separate rules.',jsonb_build_object('daily_limit','7 combined trout','possession_limit','14 combined','lake_trout_limit','Only 2 of 7 may be lake trout'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Muskellunge','muskellunge','statewide','2026-2027 guide year','2026-2027 guide year','1','2','36 inches',null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','36 inches'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Channel Catfish','channel-catfish','statewide','2026-2027 guide year','2026-2027 guide year','No harvest limit below 34 inches; only 1 catfish over 34 inches','No harvest limit below 34 inches; only 1 over 34 inches',null::text,'34 inches','Statewide rule covers catfish; local waters may have exceptions.',jsonb_build_object('daily_limit','No harvest limit below 34 inches','large_fish_limit','Only one catfish over 34 inches'),'2026-27 TWRA Statewide Creel and Length Limits')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code=r.state_code and s.regulation_year=2026
 and s.verification_status='verified'
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code=r.state_code
    and existing.species_key=r.species_key
    and existing.rule_scope=r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id=s.id
);

-- Batch results.
select state_code, verification_status, count(*) as rule_count,
       count(distinct species_key) as species_count
from public.regulation_rules
where state_code in ('PA','RI','SC','SD','TN')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('PA','RI','SC','SD','TN') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300017_utah_vermont_virginia_washington_west_virginia_2026_freshwater.sql
-- ============================================================================

-- FishBound 2026 multi-state freshwater batch
-- States: Utah, Vermont, Virginia, Washington, West Virginia.
-- Utah, Virginia and West Virginia include verified statewide baseline rules from current official sources.
-- Vermont and Washington sources are registered for review only; their current waterbody/zone-specific
-- rules and live amendments require detailed extraction before generalized rules are inserted.
-- Safe to rerun: existing matching source/rule rows are skipped.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url, 2026,
       now(), 'official', v.verification_status, v.notes
from (values
  ('UT','Utah Division of Wildlife Resources','2026 Utah Fishing Guidebook and current revisions','https://wildlife.utah.gov/guidebooks','verified','Official 2026.1 guidebook effective Jan. 1-Dec. 31, 2026, plus agency-posted revisions/emergency changes. Statewide limits are baselines; specific-water rules override them.'),
  ('VT','Vermont Fish and Wildlife Department','2026 Vermont Fishing Guide and updated fishing regulations','https://vtfishandwildlife.com/fish/fishing-regulations','needs_review','Official regulation portal and 2026 updates located. Online waterbody tool and water-specific exceptions need complete extraction before statewide species limits are entered.'),
  ('VA','Virginia Department of Wildlife Resources','2026 Freshwater Fishing in Virginia Digest and Creel/Length Limits','https://dwr.virginia.gov/fishing/regulations/','verified','Official 2026 freshwater digest and current creel/length tables. Statewide baselines only; listed rivers, lakes and trout waters have exceptions. Tidal/saltwater rules are managed separately.'),
  ('WA','Washington Department of Fish and Wildlife','2026-2027 Washington State Recreational Fishing Seasons and Regulations','https://wdfw.wa.gov/fishing/regulations','needs_review','Official pamphlet effective July 1, 2026-June 30, 2027. Freshwater rules are area/species specific and emergency updates can supersede the printed pamphlet; no generalized statewide species rules inserted.'),
  ('WV','West Virginia Division of Natural Resources','2026 West Virginia Fishing Regulations Summary','https://wvdnr.gov/fishing/fishing-regulations/','verified','Official 2026 summary effective Jan. 1, 2026. Statewide creel/size baselines only; special regulation waters and reciprocal border waters override or modify them.')
) as v(state_code,agency_name,source_title,source_url,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code=v.state_code and s.source_url=v.source_url
    and s.regulation_year=2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code,r.species_name,r.species_key,r.rule_scope,
  r.season_open,r.season_close,r.daily_bag_limit,r.possession_limit,
  r.minimum_length,r.maximum_length,r.special_restrictions,r.rule_details,
  r.official_reference,s.id,'verified',now()
from (values
  -- UTAH: statewide daily limits from 2026 guidebook; specific-water rules override.
  ('UT','Black Crappie','black-crappie','statewide','January 1, 2026','December 31, 2026','50 combined black and white crappie',null::text,null::text,null::text,'Combined total with white crappie. Specific waters may have different limits.',jsonb_build_object('daily_limit','50 combined black and white crappie'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','White Crappie','white-crappie','statewide','January 1, 2026','December 31, 2026','50 combined black and white crappie',null::text,null::text,null::text,'Combined total with black crappie. Specific waters may have different limits.',jsonb_build_object('daily_limit','50 combined black and white crappie'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Bluegill','bluegill','statewide','January 1, 2026','December 31, 2026','50 combined bluegill and green sunfish',null::text,null::text,null::text,'Combined total with green sunfish. Specific waters may have different limits.',jsonb_build_object('daily_limit','50 combined bluegill and green sunfish'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Channel Catfish','channel-catfish','statewide','January 1, 2026','December 31, 2026','8',null::text,null::text,null::text,'Specific waters may have different limits.',jsonb_build_object('daily_limit','8'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Largemouth Bass','largemouth-bass','statewide','January 1, 2026','December 31, 2026','6 combined largemouth and smallmouth bass',null::text,null::text,null::text,'Combined total with smallmouth bass. Specific waters may have different limits.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Smallmouth Bass','smallmouth-bass','statewide','January 1, 2026','December 31, 2026','6 combined largemouth and smallmouth bass',null::text,null::text,null::text,'Combined total with largemouth bass. Specific waters may have different limits.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Northern Pike','northern-pike','statewide','January 1, 2026','December 31, 2026','20; only 1 may be over 36 inches',null::text,null::text,null::text,'Only one may exceed 36 inches. Specific waters may have different limits.',jsonb_build_object('daily_limit','20','length_rule','Only 1 over 36 inches'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Rainbow Trout','rainbow-trout','statewide','January 1, 2026','December 31, 2026','4 combined trout, kokanee salmon and Arctic grayling',null::text,null::text,null::text,'Combined total includes trout, kokanee salmon and Arctic grayling. Kokanee may not be possessed statewide Sept. 10-Nov. 30. Specific waters may have different limits.',jsonb_build_object('daily_limit','4 combined trout/kokanee/Arctic grayling','kokanee_closure','No kokanee possession Sept. 10-Nov. 30'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Walleye','walleye','statewide','January 1, 2026','December 31, 2026','10; only 1 may be over 24 inches',null::text,null::text,null::text,'Only one may exceed 24 inches. Specific waters may have different limits.',jsonb_build_object('daily_limit','10','length_rule','Only 1 over 24 inches'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),

  -- VIRGINIA: statewide freshwater creel/length baselines from 2026 digest.
  ('VA','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'5 combined largemouth and smallmouth bass',null::text,null::text,null::text,'No statewide length limit. Numerous listed lakes and rivers have special size/slot limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','statewide_length_limit','None'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'5 combined largemouth and smallmouth bass',null::text,null::text,null::text,'No statewide length limit. Numerous listed lakes and rivers have special size/slot limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','statewide_length_limit','None'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Bluegill','bluegill','statewide',null::text,null::text,'50 combined bluegill and other sunfish',null::text,null::text,null::text,'Aggregate limit excludes crappie, rock bass and Roanoke bass. Some named waters have no daily limit.',jsonb_build_object('daily_limit','50 combined sunfish'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Crappie','crappie','statewide',null::text,null::text,'25 combined black and white crappie',null::text,null::text,null::text,'No statewide length limit. Some named waters have 9- or 10-inch minimums or different daily limits.',jsonb_build_object('daily_limit','25 combined black and white crappie','statewide_length_limit','None'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'6 combined trout',null::text,'7 inches',null::text,'Special stocked trout, heritage trout and other designated waters have separate seasons and limits.',jsonb_build_object('daily_limit','6 combined trout','minimum_length','7 inches','special_waters','Separate rules apply'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Channel Catfish','channel-catfish','statewide',null::text,null::text,'20 combined channel, white and flathead catfish',null::text,null::text,null::text,'Aggregate limit with white and flathead catfish. Rivers below the fall line may have no daily limit.',jsonb_build_object('daily_limit','20 combined channel/white/flathead catfish'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Walleye','walleye','statewide',null::text,null::text,'5 combined walleye and saugeye',null::text,'18 inches',null::text,'Claytor Lake and New River upstream to Fries Dam have a 2-fish limit and protected slot. Other waters may have exceptions.',jsonb_build_object('daily_limit','5 combined walleye and saugeye','minimum_length','18 inches','special_water_exception','Claytor Lake/New River upstream to Fries Dam: 2 daily; no fish 19-28 inches'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),

  -- WEST VIRGINIA: statewide creel/size limits from 2026 official summary.
  ('WV','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'6 combined black bass', '12 combined black bass',null::text,null::text,'Combined with smallmouth and spotted bass. Special regulation waters include catch-and-release, slot and minimum-size areas.',jsonb_build_object('daily_limit','6 combined black bass','possession_limit','12 combined black bass'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'6 combined black bass','12 combined black bass',null::text,null::text,'Combined with largemouth and spotted bass. Special regulation waters include catch-and-release, slot and minimum-size areas.',jsonb_build_object('daily_limit','6 combined black bass','possession_limit','12 combined black bass'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'6 combined trout species','12 combined trout species',null::text,null::text,'Combined with golden rainbow, brook, tiger and brown trout. Special trout waters and reciprocal border waters may differ.',jsonb_build_object('daily_limit','6 combined trout','possession_limit','12 combined trout'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Brown Trout','brown-trout','statewide',null::text,null::text,'6 combined trout species','12 combined trout species',null::text,null::text,'Combined with rainbow, golden rainbow, brook and tiger trout. Special trout waters and reciprocal border waters may differ.',jsonb_build_object('daily_limit','6 combined trout','possession_limit','12 combined trout'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Muskellunge','muskellunge','statewide',null::text,null::text,'1','2','30 inches',null::text,'Special regulations may apply on listed waters.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','30 inches'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Northern Pike','northern-pike','statewide',null::text,null::text,'1','2','30 inches',null::text,'Special regulations may apply on listed waters.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','30 inches'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Chain Pickerel','chain-pickerel','statewide',null::text,null::text,'1','2',null::text,null::text,'Jennings Randolph Lake follows Maryland regulations.',jsonb_build_object('daily_limit','1','possession_limit','2'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Yellow Perch','yellow-perch','statewide',null::text,null::text,'30','60',null::text,null::text,'Cheat Lake daily creel limit is 15. Jennings Randolph Lake follows Maryland regulations.',jsonb_build_object('daily_limit','30','possession_limit','60','Cheat_Lake_exception','15 daily'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code=r.state_code and s.regulation_year=2026
 and s.verification_status='verified'
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code=r.state_code
    and existing.species_key=r.species_key
    and existing.rule_scope=r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id=s.id
);

-- Batch results.
select state_code, verification_status, count(*) as rule_count,
       count(distinct species_key) as species_count
from public.regulation_rules
where state_code in ('UT','VT','VA','WA','WV')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('UT','VT','VA','WA','WV') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300018_wisconsin_wyoming_2026_freshwater.sql
-- ============================================================================

-- FishBound 2026 multi-state freshwater batch
-- States: Wisconsin and Wyoming.
-- Both states use current official 2026-2027 / 2026 sources.
-- These are statewide baseline rules only; named waters, drainage areas, zones,
-- and special regulations can override them. Safe to rerun.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url, 2026,
       now(), 'official', 'verified', v.notes
from (values
  ('WI','Wisconsin Department of Natural Resources','2026-2027 Guide to Wisconsin Hook and Line Fishing Regulations','https://dnr.wisconsin.gov/topic/fishing/regulations','Official 2026-2027 hook-and-line guide and current daily-bag-limit tables. Statewide/general inland-water baselines only; county, lake, river, Great Lakes and other special regulations can override them.'),
  ('WY','Wyoming Game and Fish Department','2026 Wyoming Fishing Regulations','https://wgfd.wyo.gov/Regulations/Fish/Fishing-Regulation','Official 2026 regulation summary effective Jan. 1, 2026. Statewide creel limits only; drainage-area and individual-water exceptions are extensive and take precedence.')
) as v(state_code,agency_name,source_title,source_url,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code=v.state_code and s.source_url=v.source_url
    and s.regulation_year=2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code,r.species_name,r.species_key,r.rule_scope,
  r.season_open,r.season_close,r.daily_bag_limit,r.possession_limit,
  r.minimum_length,r.maximum_length,r.special_restrictions,r.rule_details,
  r.official_reference,s.id,'verified',now()
from (values
  -- WISCONSIN: general inland-water statewide baselines.
  ('WI','Largemouth Bass','largemouth-bass','statewide', 'May 2, 2026','March 7, 2027','5 combined largemouth and smallmouth bass',null::text,'14 inches',null::text,'Combined daily limit with smallmouth bass. Northern-zone smallmouth harvest season differs; special waters may have different size and bag limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','minimum_length','14 inches','season_note','Smallmouth bass northern-zone season differs'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Smallmouth Bass','smallmouth-bass','statewide','June 20, 2026','March 7, 2027','5 combined largemouth and smallmouth bass',null::text,'14 inches',null::text,'Combined daily limit with largemouth bass. Season dates differ by zone and water; special waters may have different size and bag limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','minimum_length','14 inches','season_note','Season varies by zone and water'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Bluegill','bluegill','statewide','January 1, 2026','December 31, 2026','25 combined panfish',null::text,null::text,null::text,'Combined with pumpkinseed, sunfish, crappie and yellow perch under the general inland-water limit. Individual waters may have lower or species-specific limits.',jsonb_build_object('daily_limit','25 combined panfish','includes','Bluegill, pumpkinseed, sunfish, crappie and yellow perch'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Crappie','crappie','statewide','January 1, 2026','December 31, 2026','25 combined panfish',null::text,null::text,null::text,'Combined with bluegill, pumpkinseed, sunfish and yellow perch under the general inland-water limit. Individual waters may have lower or species-specific limits.',jsonb_build_object('daily_limit','25 combined panfish'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Channel Catfish','channel-catfish','statewide','January 1, 2026','December 31, 2026','10 combined channel and flathead catfish',null::text,null::text,null::text,'General inland-water limit. Total daily bag limit across waters is 25 catfish; individual waters may have lower limits.',jsonb_build_object('daily_limit','10 combined channel and flathead catfish','total_daily_bag_limit','25 catfish'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Muskellunge','muskellunge','statewide','May 2, 2026','December 31, 2026','1',null::text,null::text,null::text,'Open-water season statewide baseline. Check special water and regional regulations before fishing.',jsonb_build_object('daily_limit','1','season','May 2-December 31, 2026'),'Wisconsin DNR, New Regulations for the 2026-2027 Fishing Season'),
  -- WYOMING: statewide creel limits; drainage and water exceptions apply.
  ('WY','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'3 in streams; 6 in lakes; 6 total streams and lakes combined', '6 total streams and lakes combined',null::text,'One trout over 16 inches maximum','Combined with brown, cutthroat, grayling, golden, salmon, tiger trout and other trout hybrids; excludes brook trout, lake trout and splake. Drainage and water exceptions apply.',jsonb_build_object('stream_limit','3','lake_limit','6','combined_limit','6','length_rule','No more than 1 over 16 inches'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Brown Trout','brown-trout','statewide',null::text,null::text,'3 in streams; 6 in lakes; 6 total streams and lakes combined','6 total streams and lakes combined',null::text,'One trout over 16 inches maximum','Combined with rainbow, cutthroat, grayling, golden, salmon, tiger trout and other trout hybrids; excludes brook trout, lake trout and splake. Drainage and water exceptions apply.',jsonb_build_object('stream_limit','3','lake_limit','6','combined_limit','6','length_rule','No more than 1 over 16 inches'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Brook Trout','brook-trout','statewide',null::text,null::text,'16', '16',null::text,null::text,'Separate statewide category; drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','16','possession_limit','16'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Lake Trout','lake-trout','statewide',null::text,null::text,'6 combined lake trout and splake','6 combined lake trout and splake',null::text,'One over 24 inches maximum','Combined with splake. No more than one may exceed 24 inches; drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6 combined lake trout and splake','length_rule','No more than 1 over 24 inches'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Channel Catfish','channel-catfish','statewide',null::text,null::text,'6','6',null::text,null::text,'Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6','possession_limit','6'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined largemouth and smallmouth bass',null::text,null::text,'Combined with smallmouth bass. Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass','possession_limit','6 combined largemouth and smallmouth bass'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined largemouth and smallmouth bass',null::text,null::text,'Combined with largemouth bass. Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass','possession_limit','6 combined largemouth and smallmouth bass'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Walleye','walleye','statewide',null::text,null::text,'6','6',null::text,null::text,'Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6','possession_limit','6'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Yellow Perch','yellow-perch','statewide',null::text,null::text,'50 combined panfish species','50 combined panfish species',null::text,null::text,'Combined with black bullhead, stonecat, crappie, rock bass, bluegill, pumpkinseed, green sunfish, green sunfish-bluegill hybrid and freshwater drum. Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','50 combined listed species','possession_limit','50 combined listed species'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code=r.state_code and s.regulation_year=2026
 and s.verification_status='verified'
 and s.source_url = case r.state_code
   when 'WI' then 'https://dnr.wisconsin.gov/topic/fishing/regulations'
   when 'WY' then 'https://wgfd.wyo.gov/Regulations/Fish/Fishing-Regulation'
 end
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code=r.state_code
    and existing.species_key=r.species_key
    and existing.rule_scope=r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id=s.id
);

-- Batch results.
select state_code, verification_status, count(*) as rule_count,
       count(distinct species_key) as species_count
from public.regulation_rules
where state_code in ('WI','WY')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('WI','WY') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300019_all_50_states_state_and_federal_freshwater_saltwater_master.sql
-- ============================================================================

-- FishBound: all-50-state + federal recreational fishing master
-- One consolidated coverage/source master for freshwater, saltwater, and NOAA federal waters.
-- IMPORTANT: This file does not fabricate missing limits. It registers authoritative source
-- locations, adds federal-region rule storage, and creates a coverage tracker. State/federal
-- species rules must be transcribed from the current official regulations before verification.
-- Existing public.regulation_rules records are preserved.
-- Safe to rerun.

do $$
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
  if (select count(*) from public.regulation_states) <> 50 then
    raise exception 'Expected all 50 states in public.regulation_states.';
  end if;
end $$;

-- Identify water type on future state rule rows. Existing rows remain unchanged/null
-- because their water type cannot safely be inferred from species name alone.
alter table public.regulation_rules
  add column if not exists water_type text
  check (water_type is null or water_type in ('freshwater','saltwater'));

-- NOAA federal management areas. Region boundaries and applicable fisheries can overlap;
-- this catalog is a navigation/organization layer, not a claim that every rule is regional.
create table if not exists public.regulation_federal_regions (
  region_code text primary key,
  region_name text not null,
  managing_office text not null,
  official_url text not null,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.regulation_federal_sources (
  id uuid primary key default gen_random_uuid(),
  region_code text not null references public.regulation_federal_regions(region_code) on delete cascade,
  source_title text not null,
  source_url text not null,
  regulation_year integer not null default 2026,
  checked_at timestamptz,
  verification_status text not null default 'needs_review'
    check (verification_status in ('needs_review','verified','superseded','unavailable')),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.regulation_federal_rules (
  id uuid primary key default gen_random_uuid(),
  region_code text not null references public.regulation_federal_regions(region_code) on delete cascade,
  species_name text not null,
  species_key text not null,
  management_area text,
  rule_scope text not null default 'region'
    check (rule_scope in ('region','management_area','waterbody','special')),
  season_open text,
  season_close text,
  daily_bag_limit text,
  possession_limit text,
  minimum_length text,
  maximum_length text,
  gear_restrictions text,
  special_restrictions text,
  rule_details jsonb not null default '{}'::jsonb,
  official_reference text,
  source_id uuid not null references public.regulation_federal_sources(id) on delete restrict,
  effective_from date,
  effective_to date,
  verification_status text not null default 'needs_review'
    check (verification_status in ('needs_review','verified','superseded')),
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint federal_rules_verified_has_verified_source check (
    verification_status <> 'verified' or verified_at is not null
  )
);

create index if not exists regulation_federal_rules_lookup_idx
  on public.regulation_federal_rules (region_code, species_key);
create index if not exists regulation_federal_rules_status_idx
  on public.regulation_federal_rules (verification_status);
create index if not exists regulation_federal_sources_region_year_idx
  on public.regulation_federal_sources (region_code, regulation_year desc);
create unique index if not exists regulation_federal_sources_natural_key
  on public.regulation_federal_sources (region_code, source_url, regulation_year);

alter table public.regulation_federal_regions enable row level security;
alter table public.regulation_federal_sources enable row level security;
alter table public.regulation_federal_rules enable row level security;

drop policy if exists "Public can read federal regulation regions" on public.regulation_federal_regions;
create policy "Public can read federal regulation regions"
  on public.regulation_federal_regions for select to anon, authenticated using (true);
drop policy if exists "Public can read federal regulation sources" on public.regulation_federal_sources;
create policy "Public can read federal regulation sources"
  on public.regulation_federal_sources for select to anon, authenticated using (true);
drop policy if exists "Public can read verified federal regulation rules" on public.regulation_federal_rules;
create policy "Public can read verified federal regulation rules"
  on public.regulation_federal_rules for select to anon, authenticated
  using (verification_status = 'verified');

insert into public.regulation_federal_regions
  (region_code, region_name, managing_office, official_url, notes)
values
  ('ALASKA','Alaska','NOAA Fisheries Alaska Region','https://www.fisheries.noaa.gov/alaska',
   'Federal fisheries in Alaska; species and area-specific rules, including federal subsistence/commercial programs. This database is for recreational rules only.'),
  ('GREATER_ATLANTIC','Greater Atlantic (New England/Mid-Atlantic)','NOAA Fisheries Greater Atlantic Region','https://www.fisheries.noaa.gov/new-england-mid-atlantic',
   'Federal recreational rules from Maine through North Carolina; state landing rules can also apply.'),
  ('GULF','Gulf of America','NOAA Fisheries Southeast Region / Gulf','https://www.fisheries.noaa.gov/southeast/gulf-mexico',
   'Gulf federal recreational fisheries; some private-angler management is delegated to Gulf states and federal for-hire rules may differ.'),
  ('SOUTH_ATLANTIC','South Atlantic','NOAA Fisheries Southeast Region / South Atlantic','https://www.fisheries.noaa.gov/southeast/south-atlantic',
   'South Atlantic federal recreational fisheries; state rules can also apply to fish landed.'),
  ('CARIBBEAN','U.S. Caribbean','NOAA Fisheries Southeast Region / Caribbean','https://www.fisheries.noaa.gov/southeast/caribbean',
   'Puerto Rico and U.S. Virgin Islands federal waters; seasonal closures and area restrictions can change during the year.'),
  ('WEST_COAST','West Coast','NOAA Fisheries West Coast Region','https://www.fisheries.noaa.gov/west-coast',
   'Federal recreational fisheries off Washington, Oregon and California; Pacific Council management and in-season updates.'),
  ('PACIFIC_ISLANDS','Pacific Islands','NOAA Fisheries Pacific Islands Region','https://www.fisheries.noaa.gov/pacific-islands',
   'Federal recreational fisheries around Hawaii and U.S. Pacific territories; permits and species-specific rules may apply.')
on conflict (region_code) do update set
  region_name=excluded.region_name,
  managing_office=excluded.managing_office,
  official_url=excluded.official_url,
  notes=excluded.notes;

-- Register state agency source entries separately for freshwater and saltwater.
-- These are official agency landing pages, not verified rule publications.
-- Existing source records and previously verified rules are not downgraded or replaced.
insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select
  s.state_code,
  s.agency_name,
  v.source_title,
  s.agency_url,
  2026,
  now(),
  'official',
  'needs_review',
  v.notes
from public.regulation_states s
cross join (values
  ('2026 freshwater recreational fishing source index (review required)',
   'Official state agency landing page registered as a starting point only. Locate and verify the current freshwater guide, species limits, seasons, special waters, regional exceptions, and emergency orders before entering rule rows.'),
  ('2026 saltwater recreational fishing source index (review required)',
   'Official state agency landing page registered as a starting point only. Confirm whether the state has marine waters; locate current marine recreational rules, species limits, seasons, size/bag limits, closures, and state/federal boundary rules. Landlocked states may have no state saltwater rules.')
) as v(source_title,notes)
where not exists (
  select 1
  from public.regulation_sources existing
  where existing.state_code=s.state_code
    and existing.regulation_year=2026
    and existing.source_title=v.source_title
);

-- Register NOAA's current regional regulation landing pages as review-required sources.
-- Species rules and temporary fishery bulletins must be checked before being verified.
insert into public.regulation_federal_sources
  (region_code,source_title,source_url,regulation_year,checked_at,verification_status,notes)
values
  ('ALASKA','2026 Alaska federal recreational fishing regulations','https://www.fisheries.noaa.gov/alaska/recreational-fishing','2026',now(),'needs_review','Use current NOAA Alaska recreational regulations, federal Register notices, area maps and in-season updates.'),
  ('GREATER_ATLANTIC','2026 Greater Atlantic federal recreational saltwater regulations','https://www.fisheries.noaa.gov/new-england-mid-atlantic/recreational-fishing/recreational-saltwater-fishing-greater-atlantic','2026',now(),'needs_review','NOAA species pages contain current size, season and possession measures; state landing rules may also apply.'),
  ('GULF','2026 Gulf of America federal recreational fishing regulations','https://www.fisheries.noaa.gov/southeast/gulf-mexico/recreational-fishing','2026',now(),'needs_review','Verify reef fish, coastal migratory pelagics, red snapper sector rules, for-hire permits and current fishery bulletins.'),
  ('SOUTH_ATLANTIC','2026 South Atlantic federal recreational fishing regulations','https://www.fisheries.noaa.gov/southeast/south-atlantic/recreational-fishing','2026',now(),'needs_review','Verify species-specific measures, seasons, size limits, bag limits and in-season bulletins.'),
  ('CARIBBEAN','2026 U.S. Caribbean federal recreational fishing regulations','https://www.fisheries.noaa.gov/southeast/caribbean/recreational-fishing','2026',now(),'needs_review','Verify Puerto Rico and U.S. Virgin Islands rules, seasonal closures, spawning-area closures and fishery bulletins.'),
  ('WEST_COAST','2026 West Coast federal recreational fishing regulations','https://www.fisheries.noaa.gov/west-coast/recreational-fishing','2026',now(),'needs_review','Verify Pacific groundfish, salmon, highly migratory species and in-season changes by area and sector.'),
  ('PACIFIC_ISLANDS','2026 Pacific Islands federal recreational fishing regulations','https://www.fisheries.noaa.gov/pacific-islands/recreational-fishing','2026',now(),'needs_review','Verify Hawaii and U.S. Pacific Islands federal rules, bottomfish permits, protected species measures and area-specific requirements.')
on conflict (region_code,source_url,regulation_year) do update set
  source_title=excluded.source_title,
  checked_at=excluded.checked_at,
  verification_status=case
    when public.regulation_federal_sources.verification_status='verified'
      then 'verified'
    else excluded.verification_status
  end,
  notes=excluded.notes,
  updated_at=now();

-- Coverage tracker: 50 states x freshwater/saltwater plus 7 NOAA federal areas.
create table if not exists public.regulation_program_coverage (
  jurisdiction_type text not null check (jurisdiction_type in ('state','federal')),
  jurisdiction_code text not null,
  jurisdiction_name text not null,
  water_type text not null check (water_type in ('freshwater','saltwater')),
  review_status text not null default 'needs_review'
    check (review_status in ('needs_review','in_progress','partially_verified','verified','not_applicable')),
  notes text,
  updated_at timestamptz not null default now(),
  primary key (jurisdiction_type,jurisdiction_code,water_type)
);

alter table public.regulation_program_coverage enable row level security;
drop policy if exists "Public can read regulation program coverage" on public.regulation_program_coverage;
create policy "Public can read regulation program coverage"
  on public.regulation_program_coverage for select to anon, authenticated using (true);

insert into public.regulation_program_coverage
  (jurisdiction_type,jurisdiction_code,jurisdiction_name,water_type,review_status,notes)
select 'state',s.state_code,s.state_name,v.water_type,'needs_review',
       case when v.water_type='freshwater'
         then 'Track verified species rules plus drainage, county, lake, river, zone and special-water exceptions.'
         else 'Track marine state-water species rules, seasons, size/bag limits, closures and state/federal boundary interactions. Not applicable for states without marine state waters.'
       end
from public.regulation_states s
cross join (values ('freshwater'),('saltwater')) as v(water_type)
on conflict (jurisdiction_type,jurisdiction_code,water_type) do nothing;

insert into public.regulation_program_coverage
  (jurisdiction_type,jurisdiction_code,jurisdiction_name,water_type,review_status,notes)
select 'federal',r.region_code,r.region_name,'saltwater','needs_review',
       'Track NOAA recreational rules by species, management area, sector, season and in-season bulletin.'
from public.regulation_federal_regions r
on conflict (jurisdiction_type,jurisdiction_code,water_type) do nothing;

-- Results: coverage rows, state source registrations, NOAA regions and existing verified state rules.
select jurisdiction_type,water_type,review_status,count(*) as coverage_rows
from public.regulation_program_coverage
group by jurisdiction_type,water_type,review_status
order by jurisdiction_type,water_type,review_status;

select
  count(distinct state_code) as states_with_2026_source_records,
  count(*) as state_source_records,
  count(*) filter (where verification_status='verified') as verified_source_records,
  count(*) filter (where verification_status='needs_review') as sources_needing_review
from public.regulation_sources
where regulation_year=2026;

select
  count(*) as federal_regions,
  (select count(*) from public.regulation_federal_sources where regulation_year=2026) as federal_source_records,
  (select count(*) from public.regulation_federal_rules where verification_status='verified') as verified_federal_rule_records
from public.regulation_federal_regions;

select state_code,count(*) as verified_state_rule_records
from public.regulation_rules
where verification_status='verified'
group by state_code
order by state_code;

-- IMPORTANT NEXT DATA STEP:
-- Populate state rules in public.regulation_rules, setting water_type to freshwater or saltwater.
-- Populate NOAA rules in public.regulation_federal_rules, linked to verified NOAA sources.
-- Do not mark a rule verified until its exact current official source, effective dates,
-- geography, species, sector and exceptions have been checked. NOAA fishery bulletins and
-- state emergency orders can supersede printed annual guides.


-- ============================================================================
-- INCLUDED COMPONENT: 202611300020_florida_2026_saltwater_regional_rules.sql
-- ============================================================================

-- FishBound migration 020: Florida 2026 saltwater regional rules
-- Official FWC recreational rules checked 2026-11-30.
-- Scope: red drum, snook, and spotted seatrout by FWC management region.
-- Rerunnable: source and rule inserts are guarded against duplicates.
-- Other Florida species, local park rules, and additional exceptions are not covered here.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run FishBound regulation migrations 001 and 019 first.';
  end if;
  if not exists (select 1 from public.regulation_states where state_code='FL') then
    raise exception 'Florida (FL) is missing from public.regulation_states.';
  end if;
  if not exists (
    select 1 from information_schema.columns
    where table_schema='public' and table_name='regulation_rules' and column_name='water_type'
  ) then
    raise exception 'Run migration 019 first to add regulation_rules.water_type.';
  end if;
end $$;

insert into public.regulation_sources
  (state_code,agency_name,source_title,source_url,regulation_year,checked_at,
   source_type,verification_status,notes)
select 'FL','Florida Fish and Wildlife Conservation Commission',
       v.source_title,v.source_url,2026,now(),'official','verified',v.notes
from (values
  ('2026 FWC recreational saltwater rules — red drum',
   'https://myfwc.com/fishing/saltwater/recreational/red-drum/',
   'Official FWC red drum page; regional harvest status, slot, person and vessel limits, and gear restrictions checked 2026-11-30.'),
  ('2026 FWC recreational saltwater rules — snook',
   'https://myfwc.com/fishing/saltwater/recreational/snook/',
   'Official FWC snook page; regional closed seasons, slot limits, bag limits, permit and gear requirements checked 2026-11-30.'),
  ('2026 FWC recreational saltwater rules — spotted seatrout',
   'https://myfwc.com/fishing/saltwater/recreational/spotted-seatrout/',
   'Official FWC spotted seatrout page; regional seasons, slot limits, over-slot allowance and bag limits checked 2026-11-30.')
) as v(source_title,source_url,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code='FL' and s.regulation_year=2026
    and s.source_title=v.source_title and s.source_url=v.source_url
);

with rule_rows as (
  select *
  from (values
    -- RED DRUM (REDFISH): 9 FWC management regions
    ('red-drum','Red Drum','Panhandle Region','panhandle','Open year-round',null::text,'1 fish per person per day; 4 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Big Bend Region','big-bend','Open year-round',null::text,'1 fish per person per day; 4 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Tampa Bay Region','tampa-bay','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Sarasota Bay Region','sarasota-bay','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Charlotte Harbor Region','charlotte-harbor','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Southwest Region','southwest','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Southeast Region','southeast','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Special Biscayne National Park rules apply. Spearing, snatch hooking, and multiple hooks with natural bait are prohibited.'),
    ('red-drum','Red Drum','Indian River Lagoon Region','indian-river-lagoon','Catch-and-release only',null::text,'0 retained; catch and release only',null::text,null::text,null::text,null::text,'Catch-and-release only','Harvest is prohibited in this management region.'),
    ('red-drum','Red Drum','Northeast Region','northeast','Open year-round',null::text,'1 fish per person per day; 4 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),

    -- SNOOK: rules apply in inland, state, and adjacent federal waters
    ('snook','Snook','Panhandle Region','panhandle','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Big Bend Region','big-bend','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Tampa Bay Region','tampa-bay','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Sarasota Bay Region','sarasota-bay','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Charlotte Harbor Region','charlotte-harbor','Open outside closed seasons','Closed Dec 1–end of February and May 1–Sep 30','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Southwest Region','southwest','Open outside closed seasons','Closed Dec 1–end of February and May 1–Sep 30','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Southeast Region','southeast','Open outside closed seasons','Closed Dec 15–Jan 31 and Jun 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','32 inches total length','28–32 inches total length','Hook and line only','Snook permit and recreational fishing license required; special Biscayne National Park rules apply; no commercial harvest or sale.'),
    ('snook','Snook','Indian River Lagoon Region','indian-river-lagoon','Open outside closed seasons','Closed Dec 15–Jan 31 and Jun 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','32 inches total length','28–32 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Northeast Region','northeast','Open outside closed seasons','Closed Dec 15–Jan 31 and Jun 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','32 inches total length','28–32 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),

    -- SPOTTED SEATROUT: 9 FWC management regions
    ('spotted-seatrout','Spotted Seatrout','Panhandle Region','panhandle','Mar 1–Jan 31','Closed February','3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Big Bend Region','big-bend','Open year-round',null::text,'5 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Tampa Bay Region','tampa-bay','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Sarasota Bay Region','sarasota-bay','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Charlotte Harbor Region','charlotte-harbor','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Southwest Region','southwest','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Southeast Region','southeast','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Special Biscayne National Park rules apply. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Indian River Lagoon Region','indian-river-lagoon','Jan 1–Oct 31','Closed Nov 1–Dec 31','2 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','No fish over 19 inches may be possessed. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Northeast Region','northeast','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','No fish over 19 inches may be possessed. Multiple hooks with natural bait and snatching are prohibited.')
  ) as x(species_key,species_name,region_name,region_key,season_open,season_close,
         daily_bag_limit,possession_limit,minimum_length,maximum_length,slot_limit,
         gear_restrictions,special_restrictions)
)
insert into public.regulation_rules (
  state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,
  rule_scope,season_open,season_close,daily_bag_limit,possession_limit,
  minimum_length,maximum_length,slot_limit,gear_restrictions,special_restrictions,
  rule_details,official_reference,source_id,effective_from,effective_to,
  verification_status,verified_at,water_type
)
select
  'FL',r.species_name,r.species_key,r.region_name,r.region_key,'FWC management region',
  'region',r.season_open,r.season_close,r.daily_bag_limit,r.possession_limit,
  r.minimum_length,r.maximum_length,r.slot_limit,r.gear_restrictions,r.special_restrictions,
  jsonb_build_object(
    'management_region',r.region_name,
    'checked_on','2026-11-30',
    'jurisdiction_note',case when r.species_key='snook'
      then 'FWC states these snook rules apply in inland, state, and adjacent federal waters.'
      when r.species_key='spotted-seatrout'
      then 'FWC states these spotted seatrout rules apply in inland, state, and adjacent federal waters.'
      else 'Use FWC management-region boundaries; special park rules may also apply.'
    end
  ),
  case r.species_key
    when 'red-drum' then 'https://myfwc.com/fishing/saltwater/recreational/red-drum/'
    when 'snook' then 'https://myfwc.com/fishing/saltwater/recreational/snook/'
    else 'https://myfwc.com/fishing/saltwater/recreational/spotted-seatrout/'
  end,
  s.id,null::date,null::date,'verified',now(),'saltwater'
from rule_rows r
join public.regulation_sources s
  on s.state_code='FL' and s.regulation_year=2026
 and s.verification_status='verified'
 and s.source_url=case r.species_key
    when 'red-drum' then 'https://myfwc.com/fishing/saltwater/recreational/red-drum/'
    when 'snook' then 'https://myfwc.com/fishing/saltwater/recreational/snook/'
    else 'https://myfwc.com/fishing/saltwater/recreational/spotted-seatrout/'
 end
where not exists (
  select 1 from public.regulation_rules old
  where old.state_code='FL'
    and old.species_key=r.species_key
    and old.water_type='saltwater'
    and old.rule_scope='region'
    and old.waterbody_key=r.region_key
    and old.source_id=s.id
);

update public.regulation_program_coverage
set review_status='partially_verified',
    notes='Verified 2026 FWC regional saltwater rules entered for red drum, snook, and spotted seatrout. Other marine species, special park rules, and remaining exceptions still need coverage.',
    updated_at=now()
where jurisdiction_type='state' and jurisdiction_code='FL' and water_type='saltwater';

select
  state_code,water_type,verification_status,count(*) as rule_rows,
  count(distinct species_key) as species_covered,
  count(distinct waterbody_key) as management_regions
from public.regulation_rules
where state_code='FL' and water_type='saltwater'
group by state_code,water_type,verification_status
order by verification_status;

select species_name,count(*) as verified_region_rules
from public.regulation_rules
where state_code='FL' and water_type='saltwater'
  and verification_status='verified'
  and species_key in ('red-drum','snook','spotted-seatrout')
group by species_name
order by species_name;


-- ============================================================================
-- INCLUDED COMPONENT: 202611300021_final_regulation_master_validation.sql
-- ============================================================================

-- FishBound final regulation master validation
-- Date prepared: 2026-11-30
--
-- PURPOSE
-- This is the safe, consolidated validation/reporting script for the regulation
-- data already installed by migrations 008-020. It does not delete, overwrite,
-- downgrade, or invent any fishing rule. It checks state/species coverage,
-- official-source status, federal-region coverage, and row-level verification.
--
-- IMPORTANT LIMITATION
-- A complete 50-state x 116-species freshwater/saltwater rulebook cannot be
-- truthfully generated from source indexes or coverage placeholders. Each rule,
-- exception, season, size, bag limit, waterbody and emergency order must be
-- transcribed from the applicable current official publication. Missing or
-- uncertain values must remain needs_review until verified.
--
-- RUN
-- Supabase Dashboard -> SQL Editor -> New query -> paste entire file -> Run.
-- Read all result sets. This script is read-only; it does not alter regulation
-- records or any FishBound user data.

do $$
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null
     or to_regclass('public.regulation_species_coverage') is null
     or to_regclass('public.regulation_federal_regions') is null
     or to_regclass('public.regulation_federal_sources') is null
     or to_regclass('public.regulation_federal_rules') is null
     or to_regclass('public.regulation_program_coverage') is null then
    raise exception 'FishBound regulation schema is incomplete. Run migrations 001, 008, and 019-020 before this audit.';
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_schema='public'
      and table_name='regulation_rules'
      and column_name='water_type'
  ) then
    raise exception 'regulation_rules.water_type is missing. Run migration 019 first.';
  end if;
end
$$;

-- RESULT 1: Overall installation and coverage counts.
select 'state_directory' as section,
       'states_registered' as metric,
       count(*)::bigint as metric_value,
       'Expected: 50' as detail
from public.regulation_states
union all
select 'species_matrix','species_coverage_rows',count(*)::bigint,
       'Expected: 11,600 rows (50 states x 116 species x 2 water types)'
from public.regulation_species_coverage
union all
select 'species_matrix','freshwater_species_rows',count(*)::bigint,
       'Expected: 5,800'
from public.regulation_species_coverage where water_type='freshwater'
union all
select 'species_matrix','saltwater_species_rows',count(*)::bigint,
       'Expected: 5,800'
from public.regulation_species_coverage where water_type='saltwater'
union all
select 'federal_directory','NOAA_management_regions',count(*)::bigint,
       'Expected: 7 FishBound federal management-area records'
from public.regulation_federal_regions
union all
select 'program_coverage','coverage_rows',count(*)::bigint,
       'Expected: 100 state water-type rows plus 7 federal saltwater rows'
from public.regulation_program_coverage
order by section, metric;

-- RESULT 2: Species checklist status. "needs_review" is not a fishing rule.
select water_type, review_status, count(*) as species_checklist_rows,
       count(distinct state_code) as states_represented,
       count(distinct species_key) as species_represented
from public.regulation_species_coverage
group by water_type, review_status
order by water_type, review_status;

-- RESULT 3: Verified state rule rows by state and water type.
-- Older verified rows may have water_type IS NULL because their original
-- source did not safely distinguish freshwater from saltwater. They are
-- reported as unclassified rather than guessed into either category.
select state_code,
       coalesce(water_type,'unclassified') as water_type,
       verification_status,
       count(*) as rule_rows,
       count(distinct species_key) as distinct_species,
       count(*) filter (where rule_scope='waterbody') as waterbody_rules,
       count(*) filter (where rule_scope='region') as regional_rules,
       count(*) filter (where rule_scope='special') as special_rules
from public.regulation_rules
group by state_code, coalesce(water_type,'unclassified'), verification_status
order by state_code, water_type, verification_status;

-- RESULT 4: Official state source registration and verification status.
-- A registered agency landing page is not equivalent to verified rule coverage.
select state_code, regulation_year, verification_status,
       count(*) as source_records,
       count(distinct source_url) as distinct_source_urls
from public.regulation_sources
group by state_code, regulation_year, verification_status
order by state_code, regulation_year desc, verification_status;

-- RESULT 5: State/species pairs with verified rules versus checklist status.
-- This deliberately counts only records with an explicit matching water_type.
select c.state_code, c.water_type,
       count(*) as checklist_species,
       count(*) filter (where c.review_status='covered') as marked_covered,
       count(*) filter (where c.review_status='needs_review') as needs_review,
       count(distinct r.species_key) filter
         (where r.verification_status='verified') as species_with_verified_rule_rows
from public.regulation_species_coverage c
left join public.regulation_rules r
  on r.state_code=c.state_code
 and r.species_key=c.species_key
 and r.water_type=c.water_type
group by c.state_code, c.water_type
order by c.state_code, c.water_type;

-- RESULT 6: Federal NOAA region status, sources and rule rows.
select g.region_code, g.region_name,
       coalesce(s.source_rows,0) as source_rows,
       coalesce(s.verified_sources,0) as verified_sources,
       coalesce(s.review_sources,0) as sources_needing_review,
       coalesce(r.rule_rows,0) as rule_rows,
       coalesce(r.verified_rules,0) as verified_rule_rows,
       coalesce(r.review_rules,0) as rule_rows_needing_review
from public.regulation_federal_regions g
left join (
  select region_code, count(*) as source_rows,
         count(*) filter (where verification_status='verified') as verified_sources,
         count(*) filter (where verification_status='needs_review') as review_sources
  from public.regulation_federal_sources
  group by region_code
) s on s.region_code=g.region_code
left join (
  select region_code, count(*) as rule_rows,
         count(*) filter (where verification_status='verified') as verified_rules,
         count(*) filter (where verification_status='needs_review') as review_rules
  from public.regulation_federal_rules
  group by region_code
) r on r.region_code=g.region_code
order by g.region_code;

-- RESULT 7: Federal/state verified-rule source integrity.
-- Expected result: zero rows. A verified rule must reference a verified source.
select 'state' as jurisdiction_type, r.state_code as jurisdiction_code,
       r.species_key, r.id as rule_id, r.source_id,
       s.verification_status as source_status
from public.regulation_rules r
join public.regulation_sources s on s.id=r.source_id
where r.verification_status='verified'
  and s.verification_status <> 'verified'
union all
select 'federal', r.region_code, r.species_key, r.id, r.source_id,
       s.verification_status
from public.regulation_federal_rules r
join public.regulation_federal_sources s on s.id=r.source_id
where r.verification_status='verified'
  and s.verification_status <> 'verified'
order by jurisdiction_type, jurisdiction_code, species_key;

-- RESULT 8: Duplicate candidates for manual review.
-- These are reports only; no rows are automatically deleted or merged.
select state_code, species_key, coalesce(water_type,'unclassified') as water_type,
       rule_scope, coalesce(waterbody_key,'') as waterbody_key,
       source_id, count(*) as matching_rows
from public.regulation_rules
group by state_code, species_key, coalesce(water_type,'unclassified'),
         rule_scope, coalesce(waterbody_key,''), source_id
having count(*) > 1
order by matching_rows desc, state_code, species_key;

-- RESULT 9: Row-level security status for regulation tables.
select c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'
  and c.relname in (
    'regulation_states','regulation_sources','regulation_rules',
    'regulation_species_coverage','regulation_federal_regions',
    'regulation_federal_sources','regulation_federal_rules',
    'regulation_program_coverage'
  )
order by c.relname;

-- END. No rule data was changed by this audit.
