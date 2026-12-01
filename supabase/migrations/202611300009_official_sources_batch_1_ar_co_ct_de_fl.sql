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
