-- FishBound: next verified freshwater species-rule batch
-- Adds only rule details supported by current official agency sources.
-- States covered with new rule rows: HI, PA, RI.
-- Other zero-rule states remain unchanged until their current species/waterbody tables
-- are fully extracted; this script does not invent statewide limits for them.
-- Safe to rerun: each rule is matched by state, species, waterbody key, and source_id.

BEGIN;

-- Hawaiʻi: current official DAR freshwater regulated-species page.
INSERT INTO public.regulation_sources
(state_code, agency_name, source_title, source_url, regulation_year,
 checked_at, source_type, verification_status, notes)
SELECT
  'HI',
  rs.agency_name,
  'Freshwater Regulated Species - Non-Commercial Fishing',
  'https://dar.hawaii.gov/know-the-rules/fishing-regulations/freshwater-regulated-species/',
  2026,
  now(),
  'official',
  'verified',
  'Current official DAR species table. Public Fishing Area exceptions are included in each rule note; check the named area before fishing.'
FROM public.regulation_states rs
WHERE rs.state_code = 'HI'
AND NOT EXISTS (
  SELECT 1 FROM public.regulation_sources s
  WHERE s.state_code = 'HI'
    AND s.source_url = 'https://dar.hawaii.gov/know-the-rules/fishing-regulations/freshwater-regulated-species/'
    AND s.regulation_year = 2026
);

WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code = 'HI'
    AND source_url = 'https://dar.hawaii.gov/know-the-rules/fishing-regulations/freshwater-regulated-species/'
    AND regulation_year = 2026
    AND verification_status = 'verified'
),
rules(species_name, species_key, daily_bag_limit, minimum_length, maximum_length, notes, details) AS (
  VALUES
  ('Bluegill Sunfish','bluegill','No statewide bag limit',NULL::text,NULL::text,
   'Wailua Reservoir Public Fishing Area: limit 2, minimum 7 inches total length.',
   jsonb_build_object('statewide_bag_limit','No limit','Wailua Reservoir PFA','2 fish; 7-inch minimum')),
  ('Oscar','oscar','3', '10 inches',NULL,
   'Wahiawā Public Fishing Area: daily bag limit 1.',
   jsonb_build_object('daily_limit',3,'minimum_length','10 inches','Wahiawa PFA limit',1)),
  ('Tucunare','tucunare','3','12 inches',NULL,
   'Wahiawā Public Fishing Area: catch and release only. Wailua Reservoir PFA: limit 2, 12-inch minimum and 15-inch maximum.',
   jsonb_build_object('daily_limit',3,'minimum_length','12 inches','Wahiawa PFA','Catch and release only','Wailua Reservoir PFA','2 fish; 12-15 inches')),
  ('Channel Catfish','channel-catfish','3',NULL,NULL,
   'Nuʻuanu Reservoir No. 4 is closed to fishing.',
   jsonb_build_object('daily_limit',3,'closed_water','Nuʻuanu Reservoir No. 4')),
  ('Rainbow Trout','rainbow-trout','10 or as announced',NULL,NULL,
   'Kōkeʻe Public Fishing Area, Kauaʻi: season, daily fishing hours and daily limit are announced each year; check current area announcement.',
   jsonb_build_object('daily_limit','10 or as announced','Kokee PFA','Annual season and limit announcement')),
  ('Largemouth Bass','largemouth-bass','10 combined with smallmouth bass','9 inches',NULL,
   'Wahiawā Public Fishing Area: catch and release only. Wailua Reservoir PFA: limit 2, 9-inch minimum and 14-inch maximum.',
   jsonb_build_object('daily_limit','10 combined with smallmouth bass','minimum_length','9 inches','Wahiawa PFA','Catch and release only','Wailua Reservoir PFA','2 fish; 9-14 inches')),
  ('Smallmouth Bass','smallmouth-bass','10 combined with largemouth bass','9 inches',NULL,
   'Wahiawā Public Fishing Area: catch and release only. Wailua Reservoir PFA: limit 2, 9-inch minimum.',
   jsonb_build_object('daily_limit','10 combined with largemouth bass','minimum_length','9 inches','Wahiawa PFA','Catch and release only','Wailua Reservoir PFA','2 fish; 9-inch minimum'))
)
INSERT INTO public.regulation_rules
(state_code, species_name, species_key, waterbody_name, waterbody_key,
 waterbody_type, rule_scope, season_open, daily_bag_limit, minimum_length,
 maximum_length, special_restrictions, rule_details, official_reference,
 source_id, effective_from, verification_status, verified_at)
SELECT
  'HI', r.species_name, r.species_key,
  'Statewide freshwater baseline with Public Fishing Area exceptions',
  'statewide-freshwater', 'freshwater', 'statewide',
  'Subject to species and Public Fishing Area rules',
  r.daily_bag_limit, r.minimum_length, r.maximum_length,
  r.notes, r.details,
  'Hawaiʻi DAR - Freshwater Regulated Species; HAR chapters 13-62, 13-64, 13-65, 13-74 and 13-99',
  src.id, '2026-01-01', 'verified', now()
FROM src CROSS JOIN rules r
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules old
  WHERE old.state_code = 'HI'
    AND old.species_key = r.species_key
    AND old.waterbody_key = 'statewide-freshwater'
    AND old.source_id = src.id
);

-- Pennsylvania: 2026 Commonwealth inland-water season, size and daily-limit table.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code = 'PA'
    AND source_url = 'https://www.pa.gov/agencies/fishandboat/fishing/regulations'
    AND regulation_year = 2026
    AND verification_status = 'verified'
),
rules(species_name, species_key, season_text, details, notes) AS (
  VALUES
  ('All Trout Species','trout',
   'Regular season: April 4, 2026 at 8:00 a.m. through September 7, 2026. Extended season: January 1-February 15 and September 8-December 31, 2026 on stocked trout waters.',
   jsonb_build_object('regular_season_daily_limit',5,'regular_season_minimum_length','7 inches',
     'extended_stocked_waters_daily_limit',3,'extended_stocked_waters_minimum_length','7 inches',
     'extended_non_stocked_waters','Catch and immediate release only; no harvest'),
   'Daily limit is combined across trout species. The extended-season rule differs between stocked and non-stocked waters.'),
  ('Black Bass (Largemouth, Smallmouth, Spotted)','black-bass',
   'Open year-round. No harvest April 11-June 12, 2026. Harvest periods: January 1-April 10 and October 1-December 31; June 13-September 30.',
   jsonb_build_object('jan1_apr10_daily_limit',4,'jan1_apr10_minimum_length','15 inches',
     'jun13_sep30_daily_limit',6,'jun13_sep30_minimum_length','12 inches',
     'oct1_dec31_daily_limit',4,'oct1_dec31_minimum_length','15 inches',
     'no_harvest_period','April 11-June 12, 2026; immediately release all bass'),
   'Limits are combined across largemouth, smallmouth and spotted bass. No harvest during the stated spring period.')
)
INSERT INTO public.regulation_rules
(state_code, species_name, species_key, waterbody_name, waterbody_key,
 waterbody_type, rule_scope, season_open, season_close, daily_bag_limit,
 minimum_length, special_restrictions, rule_details, official_reference,
 source_id, effective_from, effective_to, verification_status, verified_at)
SELECT
  'PA', r.species_name, r.species_key,
  'Commonwealth inland waters - statewide baseline', 'statewide-inland-waters',
  'freshwater', 'statewide', r.season_text, NULL,
  'Varies by season; see rule details', NULL, r.notes, r.details,
  'Pennsylvania Fish and Boat Commission - 2026 seasons, sizes and daily limits',
  src.id, '2026-01-01', '2026-12-31', 'verified', now()
FROM src CROSS JOIN rules r
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules old
  WHERE old.state_code = 'PA'
    AND old.species_key = r.species_key
    AND old.waterbody_key = 'statewide-inland-waters'
    AND old.source_id = src.id
);

-- Rhode Island: additional current freshwater species rules from the 2026-2027 guide.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code = 'RI'
    AND source_url = 'https://rules.sos.ri.gov/regulations/part/250-60-00-10'
    AND regulation_year = 2026
    AND verification_status = 'verified'
),
rules(species_name, species_key, daily_bag_limit, minimum_length, season_text, notes, details) AS (
  VALUES
  ('Black Bass (Largemouth and Smallmouth)','black-bass','5 combined','12 inches',
   'Open subject to water-specific restrictions',
   'Daily creel and possession limit is 5 fish in aggregate. No black bass under 12 inches may be possessed.',
   jsonb_build_object('daily_limit',5,'minimum_length','12 inches','aggregate_species','Largemouth and smallmouth bass')),
  ('Domestic (Landlocked) Atlantic Salmon','landlocked-atlantic-salmon','2','11 inches',
   'Subject to freshwater season and water-specific rules',
   'Included in the daily limit for trout, salmon or charr. No Atlantic salmon may be taken from the Pawcatuck River downstream of Potter Hill Dam.',
   jsonb_build_object('daily_limit',2,'minimum_length','11 inches','included_in_trout_salmon_charr_limit',true,
     'closed_area','Pawcatuck River downstream of Potter Hill Dam')),
  ('American Eel','american-eel','25','9 inches',
   'Open year-round',
   'A valid Rhode Island freshwater fishing license is required to take American eel from freshwaters.',
   jsonb_build_object('daily_limit',25,'minimum_length','9 inches','season','No closed season'))
)
INSERT INTO public.regulation_rules
(state_code, species_name, species_key, waterbody_name, waterbody_key,
 waterbody_type, rule_scope, season_open, daily_bag_limit, minimum_length,
 special_restrictions, rule_details, official_reference, source_id,
 effective_from, verification_status, verified_at)
SELECT
  'RI', r.species_name, r.species_key,
  'Statewide freshwater baseline', 'statewide-freshwater',
  'freshwater', 'statewide', r.season_text, r.daily_bag_limit,
  r.minimum_length, r.notes, r.details,
  'Rhode Island 2026-2027 Freshwater Fishing Regulation Guide and 250-RICR-60-00-10',
  src.id, '2026-07-28', 'verified', now()
FROM src CROSS JOIN rules r
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules old
  WHERE old.state_code = 'RI'
    AND old.species_key = r.species_key
    AND old.waterbody_key = 'statewide-freshwater'
    AND old.source_id = src.id
);

-- Report the rows added or already present from this batch.
SELECT
  state_code,
  species_name,
  waterbody_name,
  verification_status,
  official_reference
FROM public.regulation_rules
WHERE (state_code = 'HI' AND source_id IN (
        SELECT id FROM public.regulation_sources
        WHERE source_url = 'https://dar.hawaii.gov/know-the-rules/fishing-regulations/freshwater-regulated-species/'
          AND regulation_year = 2026))
   OR (state_code = 'PA' AND source_id IN (
        SELECT id FROM public.regulation_sources
        WHERE source_url = 'https://www.pa.gov/agencies/fishandboat/fishing/regulations'
          AND regulation_year = 2026))
   OR (state_code = 'RI' AND source_id IN (
        SELECT id FROM public.regulation_sources
        WHERE source_url = 'https://rules.sos.ri.gov/regulations/part/250-60-00-10'
          AND regulation_year = 2026))
ORDER BY state_code, species_name;

COMMIT;
