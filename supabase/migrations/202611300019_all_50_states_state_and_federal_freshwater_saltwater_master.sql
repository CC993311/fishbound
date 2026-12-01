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
  verification_status=excluded.verification_status,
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
