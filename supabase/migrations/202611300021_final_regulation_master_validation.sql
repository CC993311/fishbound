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
