-- FishBound: 10-state freshwater source and verified-rule batch
-- Official 2026/2027 sources; only rules explicitly supported by the cited materials are inserted.
-- Idempotent: source and rule inserts skip existing matching records.

WITH source_rows(state_code, agency_name, source_title, source_url, regulation_year, verification_status, notes) AS (
  VALUES
  ('DE','Delaware DNREC Division of Fish and Wildlife','2026 Delaware Fishing Guide - Seasons, Size and Creel Limits','https://www.eregulations.com/assets/docs/resources/DE/26DEFW_LR3.pdf',2026,'verified','Official DNREC partner guide. General non-tidal rules; named-water and trout-specific rules may differ.'),
  ('IA','Iowa Department of Natural Resources','2026 Iowa Fishing Regulations','https://www.iowadnr.gov/things-do/fishing/regulations-laws',2026,'verified','Official Iowa DNR regulations page and 2026 booklet.'),
  ('LA','Louisiana Department of Wildlife and Fisheries','2026 Louisiana Freshwater Creel and Size Limits','https://www.eregulations.com/louisiana/fishing/freshwater-creel-size-limits/',2026,'verified','Official LDWF partner regulations; waterbody-specific exceptions apply.'),
  ('MT','Montana Fish, Wildlife & Parks','2026 Montana Fishing Regulations','https://fwp.mt.gov/fish/licensing-basics',2026,'verified','Official FWP regulations index; district standard regulations and water-specific exceptions must be checked.'),
  ('NV','Nevada Department of Wildlife','2026-2027 Fishing Seasons and Regulations (CR 25-16)','https://www.ndow.org/wp-content/uploads/2025/09/24-A-CR-25-16-Fishing-Seasons-and-Regulations-for-January-1-2026-through-December-31-2027.pdf',2026,'verified','Official Commission regulation. Limits vary by region and individual water.'),
  ('OH','Ohio Department of Natural Resources Division of Wildlife','2026-2027 Ohio Fishing Regulations','https://ohiodnr.gov/buy-and-apply/hunting-fishing-boating/fishing-resources/fishing-regulations',2026,'verified','Official ODNR regulations page; water-specific exceptions apply.'),
  ('OR','Oregon Department of Fish and Wildlife','2026 Oregon Sport Fishing Regulations and Updates','https://myodfw.com/fishing/regulations',2026,'verified','Official ODFW regulation index; zone and in-season updates may supersede booklet rules.'),
  ('SC','South Carolina Department of Natural Resources','South Carolina Freshwater Fishing Regulations - official regulations portal','https://www.dnr.sc.gov/fishing.html',2026,'needs_review','Official agency portal registered; verify the current rule text and applicable waters before adding limits.'),
  ('VT','Vermont Fish & Wildlife Department','2026 Vermont Fishing Regulations and Updates','https://vtfishandwildlife.com/fish/fishing-regulations',2026,'verified','Official regulations portal and 2026 updates; water-specific exceptions apply.'),
  ('WA','Washington Department of Fish & Wildlife','2026-2027 Washington Sport Fishing Rules','https://wdfw.wa.gov/fishing/regulations',2026,'verified','Official 2026-2027 pamphlet index; area/species special rules and emergency updates apply.')
)
INSERT INTO public.regulation_sources
(state_code, agency_name, source_title, source_url, regulation_year, checked_at, source_type, verification_status, notes)
SELECT s.state_code, s.agency_name, s.source_title, s.source_url, s.regulation_year, now(), 'official', s.verification_status, s.notes
FROM source_rows s
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_sources x
  WHERE x.state_code = s.state_code
    AND x.source_title = s.source_title
    AND x.regulation_year = s.regulation_year
);

-- Delaware non-tidal statewide baseline rules from the 2026 guide.
WITH rules(species_name,species_key,daily_bag_limit,minimum_length,special_restrictions,details) AS (
  VALUES
  ('Largemouth Bass','largemouth-bass','6','12 inches','Becks Pond exception: 15-inch minimum and 2 fish daily. Check water-specific rules.','{"scope":"non-tidal waters","season":"all year","Becks Pond":{"daily_limit":2,"minimum_length":"15 inches"}}'::jsonb),
  ('Smallmouth Bass','smallmouth-bass','6','No harvest of fish from 12 through 17 inches; no more than 1 fish over 17 inches','Delaware non-tidal waters; check water-specific rules.','{"scope":"non-tidal waters","season":"all year","slot":"12-17 inches protected","over_17_limit":1}'::jsonb),
  ('Panfish','panfish','50','No size limit','Aggregate includes white perch, yellow perch, crappie, bluegill and pumpkinseed; no more than 25 of one species.','{"scope":"non-tidal waters","season":"all year","aggregate_species":["white perch","yellow perch","crappie","bluegill","pumpkinseed"],"single_species_max":25}'::jsonb),
  ('Trout','trout','6','No size limit','Streams open first Saturday in April; ponds open first Saturday in March. Fly-fishing-only waters have a 4-fish daily limit. Special trout rules apply.','{"scope":"non-tidal waters","stream_open":"first Saturday in April","pond_open":"first Saturday in March","fly_fishing_only_daily_limit":4,"special_trout_rules":true}'::jsonb)
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'DE',r.species_name,r.species_key,'statewide','All year',r.daily_bag_limit,r.minimum_length,r.special_restrictions,r.details,s.source_url,s.id,DATE '2026-01-01',DATE '2026-12-31','verified',now()
FROM rules r
JOIN public.regulation_sources s ON s.state_code='DE' AND s.source_title='2026 Delaware Fishing Guide - Seasons, Size and Creel Limits' AND s.regulation_year=2026 AND s.verification_status='verified'
WHERE NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='DE' AND x.species_key=r.species_key AND x.rule_scope='statewide' AND x.effective_from=DATE '2026-01-01' AND x.source_id=s.id
);

-- Iowa trout aggregate rules; posted-stream and named-water exceptions remain in the notes.
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,possession_limit,minimum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'IA','All Trout Species','trout','statewide','Continuous','5 combined','10 combined','No minimum, except 14 inches in posted portions of Spring Branch and Bloody Run Creek','Posted catch-and-release stream sections and artificial-lure-only areas apply.',
'{"season":"all waters continuous","daily_limit":5,"possession_limit":10,"posted_14_inch_minimum":"Spring Branch, spring source to County Hwy D5X; brown trout only in posted portions of Bloody Run Creek","catch_and_release_stream_exceptions":true,"artificial_lure_only_streams":true}'::jsonb,
s.source_url,s.id,DATE '2026-01-01',DATE '2026-12-31','verified',now()
FROM public.regulation_sources s
WHERE s.state_code='IA' AND s.source_title='2026 Iowa Fishing Regulations' AND s.regulation_year=2026 AND s.verification_status='verified'
AND NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='IA' AND x.species_key='trout' AND x.rule_scope='statewide' AND x.effective_from=DATE '2026-01-01' AND x.source_id=s.id
);

-- Louisiana statewide black bass baseline; listed special-water exceptions supersede it.
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'LA','Black Bass','black-bass','statewide','10','No statewide minimum length','Special limits apply at named waters, including Bussey Brake, the Lower Atchafalaya Basin/Grassy Lake/Lake Palourde/Lake Verret complex, and the Saline-Larto Complex.',
'{"scope":"statewide baseline","special_water_rules_override":true}'::jsonb,
s.source_url,s.id,DATE '2026-01-01',DATE '2026-12-31','verified',now()
FROM public.regulation_sources s
WHERE s.state_code='LA' AND s.source_title='2026 Louisiana Freshwater Creel and Size Limits' AND s.regulation_year=2026 AND s.verification_status='verified'
AND NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='LA' AND x.species_key='black-bass' AND x.rule_scope='statewide' AND x.effective_from=DATE '2026-01-01' AND x.source_id=s.id
);

-- Vermont 2026 statewide panfish aggregate and Lake Memphremagog lake trout rule.
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'VT','Panfish','panfish','statewide',NULL,NULL,'50 total; no more than 25 crappie','No general minimum','Applies to inland waters other than Lake Champlain and Connecticut River waters; aggregate includes bluegill, bullhead, black/white crappie, pumpkinseed, rock bass and yellow perch.',
'{"scope":"most inland waters","aggregate_species":["bluegill","bullhead","black crappie","white crappie","pumpkinseed","rock bass","yellow perch"],"crappie_max":25,"Lake Champlain_exception":true,"Connecticut_River_NH_rules_apply":true}'::jsonb,
s.source_url,s.id,DATE '2026-01-01',DATE '2026-12-31','verified',now()
FROM public.regulation_sources s
WHERE s.state_code='VT' AND s.source_title='2026 Vermont Fishing Regulations and Updates' AND s.regulation_year=2026 AND s.verification_status='verified'
AND NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='VT' AND x.species_key='panfish' AND x.rule_scope='statewide' AND x.effective_from=DATE '2026-01-01' AND x.source_id=s.id
);

INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'VT','Lake Trout','lake-trout','waterbody','Lake Memphremagog','lake-memphremagog','1','24 inches','2026 rule: one lake trout per day, minimum 24 inches.',
'{"daily_limit":1,"minimum_length_inches":24,"waterbody_specific":true}'::jsonb,
s.source_url,s.id,DATE '2026-01-01',DATE '2026-12-31','verified',now()
FROM public.regulation_sources s
WHERE s.state_code='VT' AND s.source_title='2026 Vermont Fishing Regulations and Updates' AND s.regulation_year=2026 AND s.verification_status='verified'
AND NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='VT' AND x.species_key='lake-trout' AND x.rule_scope='waterbody' AND x.waterbody_key='lake-memphremagog' AND x.effective_from=DATE '2026-01-01' AND x.source_id=s.id
);

-- The other registered states remain source-only until their district/zone/water-specific
-- rules are transcribed and verified. This script intentionally does not invent limits.
