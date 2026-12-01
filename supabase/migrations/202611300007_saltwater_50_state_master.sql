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
