-- FishBound: one master source catalog for all 50 U.S. states
-- Requires the existing FishBound regulations tables and 50-state agency directory.
-- This file registers official agency landing pages as sources needing review.
-- It does NOT invent or certify species limits, seasons, or waterbody exceptions.
-- Existing verified regulation rows are preserved.

do $$
declare
  state_count integer;
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulations schema migrations first.';
  end if;
  select count(*) into state_count from public.regulation_states;
  if state_count <> 50 then
    raise exception 'Expected 50 states in regulation_states; found %.', state_count;
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  source_type, verification_status, notes
)
select
  s.state_code,
  s.agency_name,
  '2026 fishing regulations - official agency landing page (review required)',
  s.agency_url,
  2026,
  'official',
  'needs_review',
  'Agency landing page only. Verify the current official freshwater and saltwater publications where applicable, species-specific limits, waterbody exceptions, and in-season emergency orders before adding verified rules.'
from public.regulation_states s
where not exists (
  select 1 from public.regulation_sources src
  where src.state_code = s.state_code
    and src.regulation_year = 2026
    and src.source_url = s.agency_url
    and src.source_title = '2026 fishing regulations - official agency landing page (review required)'
);

select
  (select count(*) from public.regulation_states) as states_in_directory,
  (select count(*) from public.regulation_sources where regulation_year = 2026) as "2026_sources_registered",
  (select count(*) from public.regulation_rules where verification_status = 'verified') as verified_rule_records;
