-- FishBound SQL 026: Oregon Willamette Zone baseline + Nevada source registration
-- Oregon rules are zone-scoped and remain subject to water-specific exceptions.
-- Nevada's current official regulation source is registered, but no Nevada limits
-- are inserted without transcribing the applicable region/water table.
-- Safe to rerun.

INSERT INTO public.regulation_sources
(state_code,agency_name,source_title,source_url,regulation_year,checked_at,source_type,verification_status,notes)
SELECT
  'OR',
  'Oregon Department of Fish and Wildlife',
  'Willamette Zone - official zone-wide fishing regulations',
  'https://myodfw.com/fishing/willamette-zone',
  2026,
  now(),
  'official',
  'verified',
  'Official ODFW Willamette Zone page. Zone-wide baselines only; check current Sport Fishing Regulations and in-season updates for water-specific exceptions.'
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_sources s
  WHERE s.state_code='OR'
    AND s.source_title='Willamette Zone - official zone-wide fishing regulations'
    AND s.regulation_year=2026
);

WITH rules(species_name,species_key,waterbody_name,waterbody_key,daily,minimum_length,season_open,season_close,details) AS (
  VALUES
  ('Trout - Lakes and Ponds','trout','Willamette Zone Lakes and Ponds','willamette-zone-lakes-ponds','5','8 inches','January 1','December 31','Zone-wide baseline: five trout per day, 8-inch minimum, open year-round. Water-specific exceptions may apply.'),
  ('Trout - Rivers and Streams','trout','Willamette Zone Rivers and Streams','willamette-zone-rivers-streams','Catch and release','No harvest','May 22','October 31','Zone-wide baseline: catch-and-release only during the stated season. Check water-specific exceptions and current updates.'),
  ('Bass','bass','Willamette Zone','willamette-zone','5','No general minimum','Year-round',NULL,'No more than 3 bass over 15 inches per day. Water-specific exceptions may apply.')
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
 daily_bag_limit,minimum_length,season_open,season_close,special_restrictions,
 rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT
  'OR',r.species_name,r.species_key,'region',r.waterbody_name,r.waterbody_key,
  r.daily,r.minimum_length,r.season_open,r.season_close,r.details,
  jsonb_build_object('zone','Willamette','water_specific_exceptions_apply',true),
  s.source_url,s.id,DATE '2026-01-01',DATE '2026-12-31','verified',now()
FROM rules r
JOIN public.regulation_sources s
  ON s.state_code='OR'
 AND s.source_title='Willamette Zone - official zone-wide fishing regulations'
 AND s.regulation_year=2026
 AND s.verification_status='verified'
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules x
  WHERE x.state_code='OR'
    AND x.species_key=r.species_key
    AND x.species_name=r.species_name
    AND x.rule_scope='region'
    AND x.waterbody_key=r.waterbody_key
    AND x.effective_from=DATE '2026-01-01'
    AND x.source_id=s.id
);

-- Nevada's regulations set limits by region and list exceptions by individual water.
-- Existing Nevada source registrations are preserved; no generalized limits are inferred.
INSERT INTO public.regulation_sources
(state_code,agency_name,source_title,source_url,regulation_year,checked_at,source_type,verification_status,notes)
SELECT
  'NV',
  'Nevada Department of Wildlife',
  '2026-2027 Nevada Fishing Seasons CR 25-16 Amendment 1 - official regulation',
  'https://www.ndow.org/wp-content/uploads/2026/09/CR-25-16-Amendment-1-Notice-of-Hearing-for-Adoption-September-2026.pdf',
  2026,
  now(),
  'official',
  'verified',
  'Official Nevada regulation. Limits are region-specific with individual-water special regulations; no rule rows are inferred in this batch.'
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_sources s
  WHERE s.state_code='NV'
    AND s.source_title='2026-2027 Nevada Fishing Seasons CR 25-16 Amendment 1 - official regulation'
    AND s.regulation_year=2026
);
