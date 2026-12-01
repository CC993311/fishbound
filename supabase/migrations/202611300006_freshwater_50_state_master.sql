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
