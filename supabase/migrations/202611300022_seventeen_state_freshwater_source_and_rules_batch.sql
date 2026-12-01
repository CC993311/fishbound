-- FishBound: 17-state freshwater regulation source and verified starter-rule batch
-- Coverage states: AR, CT, DE, HI, IA, KS, LA, MT, NV, OH, OR, PA, RI, SC, VT, VA, WA
-- This batch adds official source records for all 17 states.
-- It adds only rule facts that are directly supported by current official sources.
-- States with source_status = needs_review are deliberately not given invented limits.
-- Safe to rerun: source and rule inserts skip existing matching records.

BEGIN;

CREATE TABLE IF NOT EXISTS public.fishbound_17_state_sources (
  state_code text PRIMARY KEY,
  source_title text NOT NULL,
  source_url text NOT NULL,
  regulation_year integer NOT NULL,
  source_status text NOT NULL,
  notes text
);

TRUNCATE TABLE public.fishbound_17_state_sources;

INSERT INTO public.fishbound_17_state_sources
(state_code, source_title, source_url, regulation_year, source_status, notes)
VALUES
('AR','2026-27 General Fishing Regulations and Fishing Guidebook','https://www.agfc.com/regulations/general-fishing-regulations/',2026,'verified','Official AGFC 2026-27 guidebook page; check emergency trout notices and water-specific exceptions.'),
('CT','2026 Freshwater Fishing Guide - Species Regulations','https://portal.ct.gov/deep/fishing/freshwater-fishing-guide/species-regulations',2026,'verified','Official DEEP 2026 freshwater species and season guidance; waterbody exceptions also apply.'),
('DE','Freshwater Trout Fishing','https://dnrec.delaware.gov/fish-wildlife/fishing/freshwater-trout/',2026,'verified','Official DNREC freshwater trout program page; other species and water-specific rules require separate review.'),
('HI','Freshwater Regulated Species','https://dar.hawaii.gov/know-the-rules/fishing-regulations/freshwater-regulated-species/',2025,'needs_review','Official DAR page; current freshwater game rules and public fishing area exceptions need a 2026 check.'),
('IA','2026 Fishing Regulations and Laws','https://www.iowadnr.gov/things-do/fishing/regulations-laws',2026,'verified','Official Iowa DNR 2026 regulation publication; species and waterbody tables require extraction before rule entry.'),
('KS','2026 Kansas Fishing Regulations Summary','https://www.ksoutdoors.gov/programs-services/law-enforcement/regulations-statutes/fishing-regulations',2026,'verified','Official KDWP 2026 summary; individual waters may have different limits.'),
('LA','Louisiana Freshwater Fishing Regulations','https://www.wlf.louisiana.gov/assets/Resources/Publications/Regulations/25LAFW.pdf',2025,'needs_review','Available official PDF is the 2025 guide; obtain and verify the current 2026-27 freshwater guide before entering limits.'),
('MT','2026 Montana Fishing Regulations','https://fwp.mt.gov/fish/regulations',2026,'verified','Official 2026 regulations; district standards and named-water exceptions must be evaluated together.'),
('NV','2026-2027 Fishing Seasons and Regulations (CR 25-16)','https://www.ndow.org/wp-content/uploads/2025/09/24-A-CR-25-16-Fishing-Seasons-and-Regulations-for-January-1-2026-through-December-31-2027.pdf',2026,'verified','Official Nevada regulation; limits vary by region and individual water.'),
('OH','2026-27 Ohio Fishing Regulations','https://ohiodnr.gov/buy-and-apply/hunting-fishing-boating/fishing-resources/fishing-regulations',2026,'verified','Official ODNR 2026-27 regulations; species and water-specific exceptions need extraction.'),
('OR','2026 Oregon Sport Fishing Regulations and Updates','https://myodfw.com/fishing/seasonal-opportunities',2026,'verified','Official ODFW 2026 regulation updates; zone and water-specific rules supersede general booklet entries.'),
('PA','Pennsylvania Fishing Regulations','https://www.pa.gov/agencies/fishandboat/fishing/regulations',2026,'verified','Official PFBC regulation page; regional and water-specific trout rules also apply.'),
('RI','2026-2027 Freshwater Fishing Regulations (250-RICR-60-00-10)','https://rules.sos.ri.gov/regulations/part/250-60-00-10',2026,'verified','Official active regulation; current amendment effective July 28, 2026.'),
('SC','South Carolina Fishing Regulations','https://dnr.sc.gov/regs/fishing.html',2026,'verified','Official SCDNR fishing regulations; use freshwater game fish rules and water-specific regulations.'),
('VT','Vermont Fishing Regulations','https://vtfishandwildlife.com/fish/fishing-regulations',2026,'needs_review','Official regulation portal; exact current season and species tables require review before rule entry.'),
('VA','2026 Freshwater Fishing in Virginia Digest','https://dwr.virginia.gov/fishing/regulations/',2026,'verified','Official 2026 DWR digest; stocked trout and special-water exceptions apply.'),
('WA','2026-2027 Sport Fishing Rules','https://wdfw.wa.gov/fishing/regulations',2026,'verified','Official July 1, 2026-June 30, 2027 pamphlet; emergency rules and water-specific entries must also be checked.');

-- Register official source rows without overwriting older or already verified sources.
INSERT INTO public.regulation_sources
(state_code, agency_name, source_title, source_url, regulation_year,
 checked_at, source_type, verification_status, notes)
SELECT
  s.state_code,
  rs.agency_name,
  s.source_title,
  s.source_url,
  s.regulation_year,
  now(),
  'official',
  s.source_status,
  s.notes
FROM public.fishbound_17_state_sources s
JOIN public.regulation_states rs ON rs.state_code = s.state_code
WHERE NOT EXISTS (
  SELECT 1
  FROM public.regulation_sources old
  WHERE old.state_code = s.state_code
    AND old.source_url = s.source_url
    AND old.regulation_year = s.regulation_year
);

-- Arkansas: general flowing-water smallmouth rule and Blue Ribbon stream exception.
WITH src AS (
  SELECT id, state_code FROM public.regulation_sources
  WHERE state_code = 'AR'
    AND source_url = 'https://www.agfc.com/regulations/general-fishing-regulations/'
    AND regulation_year = 2026
    AND verification_status = 'verified'
)
INSERT INTO public.regulation_rules
(state_code, species_name, species_key, waterbody_name, waterbody_key,
 waterbody_type, rule_scope, season_open, season_close, daily_bag_limit,
 possession_limit, minimum_length, special_restrictions, rule_details,
 official_reference, source_id, effective_from, verification_status, verified_at)
SELECT 'AR','Smallmouth Bass','smallmouth-bass','Other flowing waters','other-flowing-waters',
 'river/stream','region','Open year-round unless a water-specific closure applies',NULL,
 '2 per day','See current AGFC possession rules','12 inches',
 'Does not apply to the 10 designated Blue Ribbon Smallmouth Streams; those streams have a separate one-fish daily limit and greater-than-15-inch requirement.',
 jsonb_build_object('daily_limit','2','minimum_length','Greater than 12 inches','coverage','Other flowing waters; consult named-water exceptions'),
 'AGFC 2026-27 Fishing Guidebook',src.id,'2026-07-01','verified',now()
FROM src
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules r
  WHERE r.state_code='AR' AND r.species_key='smallmouth-bass'
    AND r.waterbody_key='other-flowing-waters'
    AND r.source_id=src.id
);

-- Arkansas: Blue Ribbon Smallmouth Streams special regulation.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code='AR'
    AND source_url='https://www.agfc.com/regulations/general-fishing-regulations/'
    AND regulation_year=2026 AND verification_status='verified'
)
INSERT INTO public.regulation_rules
(state_code, species_name, species_key, waterbody_name, waterbody_key,
 waterbody_type, rule_scope, season_open, daily_bag_limit, possession_limit,
 minimum_length, special_restrictions, rule_details, official_reference,
 source_id, effective_from, verification_status, verified_at)
SELECT 'AR','Smallmouth Bass','smallmouth-bass',
 'Blue Ribbon Smallmouth Streams (designated waters)','blue-ribbon-smallmouth-streams',
 'river/stream','special','Open unless a water-specific closure applies',
 '1 per day','See current AGFC possession rules','Greater than 15 inches',
 'Applies to the designated Blue Ribbon Smallmouth Streams: Buffalo, Caddo, Crooked, Current, Eleven Point, Illinois, Kings, Spring, War Eagle, and White rivers.',
 jsonb_build_object('daily_limit','1','minimum_length','Greater than 15 inches','designated_stream_count',10),
 'AGFC 2026-27 Fishing Guidebook; 2026-27 regulation changes',src.id,'2026-07-01','verified',now()
FROM src
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules r
  WHERE r.state_code='AR' AND r.species_key='smallmouth-bass'
    AND r.waterbody_key='blue-ribbon-smallmouth-streams'
    AND r.source_id=src.id
);

-- Connecticut: statewide trout minimum size and seasonal catch-and-release period.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code='CT'
    AND source_url='https://portal.ct.gov/deep/fishing/freshwater-fishing-guide/species-regulations'
    AND regulation_year=2026 AND verification_status='verified'
)
INSERT INTO public.regulation_rules
(state_code, species_name, species_key, waterbody_name, waterbody_key,
 waterbody_type, rule_scope, season_open, season_close, minimum_length,
 special_restrictions, rule_details, official_reference, source_id,
 effective_from, verification_status, verified_at)
SELECT 'CT','Trout (all species)','trout','Statewide inland waters','statewide-inland-waters',
 'freshwater','statewide',
 'Open year-round, subject to water-specific rules',
 NULL,'9 inches',
 'From March 1 until 6:00 a.m. on the second Saturday in April, trout fishing in rivers and streams is catch-and-release only; lakes and ponds have the same restriction except designated Trout Management Lakes. Check the individual waterbody listing.',
 jsonb_build_object('minimum_length','9 inches','seasonal_restriction','Catch-and-release from March 1 until 6:00 a.m. on second Saturday in April, with stated exceptions'),
 'Connecticut DEEP 2026 Freshwater Fishing Guide - Species Regulations',src.id,
 '2026-01-01','verified',now()
FROM src
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules r
  WHERE r.state_code='CT' AND r.species_key='trout'
    AND r.waterbody_key='statewide-inland-waters'
    AND r.source_id=src.id
);

-- Kansas: current statewide summary limits. Special-water exceptions remain in force.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code='KS'
    AND source_url='https://www.ksoutdoors.gov/programs-services/law-enforcement/regulations-statutes/fishing-regulations'
    AND regulation_year=2026 AND verification_status='verified'
),
rules(species_name,species_key,daily_bag_limit,minimum_length,special_restrictions) AS (
  VALUES
  ('Black Bass (largemouth, smallmouth, spotted)','black-bass','5 in combination','15 inches','Individual waters may have different limits.'),
  ('Walleye, Sauger and Saugeye','walleye-sauger-saugeye','5 in combination','15 inches','The statewide 15-inch minimum does not apply in rivers, streams and tailwaters; check individual waters.'),
  ('Channel Catfish','channel-catfish','10',NULL,'Individual waters may have different limits.'),
  ('Blue Catfish','blue-catfish','5',NULL,'Individual waters may have different limits.'),
  ('Crappie','crappie','50',NULL,'Individual waters may have different limits.')
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,
 rule_scope,season_open,daily_bag_limit,minimum_length,special_restrictions,
 rule_details,official_reference,source_id,effective_from,verification_status,verified_at)
SELECT 'KS',rules.species_name,rules.species_key,'Statewide general regulation','statewide-general',
 'freshwater','statewide','Open year-round unless otherwise specified',
 rules.daily_bag_limit,rules.minimum_length,rules.special_restrictions,
 jsonb_build_object('daily_limit',rules.daily_bag_limit,'minimum_length',rules.minimum_length,
                    'scope','Statewide baseline; special-water rules supersede'),
 'Kansas Fishing Regulations Summary 2026',src.id,'2026-01-01','verified',now()
FROM src CROSS JOIN rules
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules r
  WHERE r.state_code='KS' AND r.species_key=rules.species_key
    AND r.waterbody_key='statewide-general' AND r.source_id=src.id
);

-- Pennsylvania: statewide black bass season and no-harvest period.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code='PA'
    AND source_url='https://www.pa.gov/agencies/fishandboat/fishing/regulations'
    AND regulation_year=2026 AND verification_status='verified'
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,
 rule_scope,season_open,season_close,daily_bag_limit,special_restrictions,
 rule_details,official_reference,source_id,effective_from,verification_status,verified_at)
SELECT 'PA','Black Bass (largemouth, smallmouth, spotted)','black-bass',
 'Statewide general regulation','statewide-general','freshwater','statewide',
 'Open year-round','Open year-round','No harvest during the annual no-harvest period',
 'From 12:01 a.m. on the second Saturday in April to 12:01 a.m. on the second Saturday in June, all bass must be immediately returned to the water. No casting into spawning beds.',
 jsonb_build_object('season','Open year-round','no_harvest_period','Second Saturday in April through 12:01 a.m. second Saturday in June'),
 'Pennsylvania Fish and Boat Commission - Fishing Regulations',src.id,
 '2026-01-01','verified',now()
FROM src
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules r
  WHERE r.state_code='PA' AND r.species_key='black-bass'
    AND r.waterbody_key='statewide-general' AND r.source_id=src.id
);

-- Rhode Island: current trout season and daily creel limits.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code='RI'
    AND source_url='https://rules.sos.ri.gov/regulations/part/250-60-00-10'
    AND regulation_year=2026 AND verification_status='verified'
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,
 rule_scope,season_open,season_close,daily_bag_limit,possession_limit,
 special_restrictions,rule_details,official_reference,source_id,effective_from,
 verification_status,verified_at)
SELECT 'RI','Trout, Salmon and Charr','trout-salmon-charr',
 'Statewide freshwater waters','statewide-freshwater','freshwater','statewide',
 '6:00 a.m. on the second Saturday in April','Midnight on the last day of February',
 '5 per day April opening through November 30; 2 per day December 1 through February 28/29',
 'Same as daily creel limit under the cited seasonal rule',
 'The season closes from March 1 until 6:00 a.m. on the second Saturday in April. Check designated waters and species-specific exceptions.',
 jsonb_build_object('daily_limit_april_through_november','5','daily_limit_december_through_february','2',
                    'season_open','Second Saturday in April at 6:00 a.m.','season_close','Last day of February at midnight'),
 '250-RICR-60-00-10, active regulation; effective July 28, 2026',src.id,
 '2026-07-28','verified',now()
FROM src
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules r
  WHERE r.state_code='RI' AND r.species_key='trout-salmon-charr'
    AND r.waterbody_key='statewide-freshwater' AND r.source_id=src.id
);

-- Virginia: year-round general season baseline for freshwater game fish.
-- This does not replace species creel/length tables or designated trout-water rules.
WITH src AS (
  SELECT id FROM public.regulation_sources
  WHERE state_code='VA'
    AND source_url='https://dwr.virginia.gov/fishing/regulations/'
    AND regulation_year=2026 AND verification_status='verified'
),
species(species_name,species_key) AS (
  VALUES
  ('Largemouth Bass','largemouth-bass'),
  ('Smallmouth Bass','smallmouth-bass'),
  ('Bluegill','bluegill'),
  ('Black Crappie','black-crappie'),
  ('Walleye','walleye'),
  ('Chain Pickerel','chain-pickerel'),
  ('Northern Pike','northern-pike')
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,
 rule_scope,season_open,season_close,special_restrictions,rule_details,
 official_reference,source_id,effective_from,verification_status,verified_at)
SELECT 'VA',species.species_name,species.species_key,
 'Statewide inland waters','statewide-inland-waters','freshwater','statewide',
 'Open year-round except designated trout waters and other specific closures',
 NULL,
 'Species-specific creel and length limits apply; consult the 2026 DWR digest and water-specific regulations.',
 jsonb_build_object('general_season','Continuous year-round season, subject to special closures',
                    'limits','See official species and waterbody tables'),
 'Virginia DWR 2026 Freshwater Fishing Digest - General Freshwater Regulations',src.id,
 '2026-01-01','verified',now()
FROM src CROSS JOIN species
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules r
  WHERE r.state_code='VA' AND r.species_key=species.species_key
    AND r.waterbody_key='statewide-inland-waters' AND r.source_id=src.id
);

-- Final audit for this batch: source registrations and verified rule rows by state.
SELECT
  s.state_code,
  s.state_name,
  COUNT(DISTINCT rs.id) AS official_source_rows_for_2026,
  COUNT(DISTINCT rr.id) FILTER (WHERE rr.verification_status='verified') AS verified_rule_rows
FROM public.regulation_states s
LEFT JOIN public.regulation_sources rs
  ON rs.state_code=s.state_code
 AND rs.regulation_year IN (2025,2026)
 AND rs.source_url IN (SELECT source_url FROM public.fishbound_17_state_sources)
LEFT JOIN public.regulation_rules rr
  ON rr.state_code=s.state_code
 AND rr.source_id=rs.id
WHERE s.state_code IN ('AR','CT','DE','HI','IA','KS','LA','MT','NV','OH','OR','PA','RI','SC','VT','VA','WA')
GROUP BY s.state_code,s.state_name
ORDER BY s.state_name;

-- Keep this small staging table so the audit can be rerun independently.
COMMIT;
