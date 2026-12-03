-- FishBound SQL 025: additional 2026/2027 freshwater rules for MT, OH, SC, WA
-- Plus current official source registrations for NV and OR. Rules are limited to the
-- exact district, waterbody, or statewide scope stated by the official source.
-- Safe to rerun: source/rule inserts check for matching existing rows.

WITH src(state_code, agency_name, source_title, source_url, regulation_year, status, notes) AS (
 VALUES
 ('MT','Montana Fish, Wildlife & Parks','2026 Montana Fishing Regulations - official PDF','https://fwp.mt.gov/binaries/content/assets/fwp/fish/regulations/2026-fishing-regulations-final-for-web.pdf',2026,'verified','Official 2026 regulations. Entries in this batch are Western District standard limits only; Western District exceptions and individual-water rules override.'),
 ('OH','Ohio Department of Natural Resources Division of Wildlife','2026 Lake Erie Walleye and Yellow Perch Daily Limits','https://ohiodnr.gov/discover-and-learn/safety-conservation/about-ODNR/news/lake-erie-daily-limits-announced-for-2026-fishing-season',2026,'verified','Official ODNR 2026 Lake Erie seasonal limits, May 1 2026-April 30 2027.'),
 ('SC','South Carolina Department of Natural Resources','South Carolina Freshwater Fish Size and Possession Limits - 2026','https://www.eregulations.com/southcarolina/fishing/freshwater-fish-size-possession-limits/',2026,'verified','Official SCDNR regulations presented through eRegulations; managed lakes and listed-water exceptions override statewide limits.'),
 ('WA','Washington Department of Fish and Wildlife','2026-2027 Washington State Sport Fishing Rules - statewide freshwater species rules','https://www.eregulations.com/assets/docs/resources/WA/26WAFW_LR2.pdf',2026,'verified','Official 2026-2027 rules pamphlet. Statewide baseline applies unless a Special Rule lists the water.'),
 ('NV','Nevada Department of Wildlife','2026-2027 Fishing Seasons CR 25-16 Amendment 1 - official Commission regulation','https://www.ndow.org/wp-content/uploads/2026/09/CR-25-16-Amendment-1-Notice-of-Hearing-for-Adoption-September-2026.pdf',2026,'verified','Official Commission amendment document; Nevada limits are region- and water-specific. No species limits inserted in this batch.'),
 ('OR','Oregon Department of Fish and Wildlife','2026 Oregon Sport Fishing Regulations - official PDF','https://myodfw.com/sites/default/files/2025-11/26_Fish_regs.pdf',2026,'verified','Official 2026 booklet. Oregon rules vary by zone, waterbody, and in-season update; no statewide species limits inserted here.')
)
INSERT INTO public.regulation_sources
(state_code,agency_name,source_title,source_url,regulation_year,checked_at,source_type,verification_status,notes)
SELECT x.state_code,x.agency_name,x.source_title,x.source_url,x.regulation_year,now(),'official',x.status,x.notes
FROM src x
WHERE NOT EXISTS (
 SELECT 1 FROM public.regulation_sources s
 WHERE s.state_code=x.state_code AND s.source_title=x.source_title AND s.regulation_year=x.regulation_year
);

-- Montana Western District standard limits only. Water-specific exceptions supersede these.
WITH rules(species_name,species_key,waterbody_name,waterbody_key,daily,possession,minlen,maxlen,season,details) AS (
 VALUES
 ('Brook Trout','brook-trout','Western District','western-district','20','20',NULL,NULL,'District season applies','Western District standard limit; check listed-water exceptions.'),
 ('Combined Trout - Lakes and Reservoirs','trout','Western District Lakes and Reservoirs','western-district-lakes','5','10',NULL,'Only 1 over 22 inches',NULL,'Combined brown, rainbow, golden trout and Arctic grayling; Western District standard limit.'),
 ('Combined Trout - Rivers and Streams','trout','Western District Rivers and Streams','western-district-rivers','3','3',NULL,'Only 1 over 14 inches',NULL,'Combined brown, rainbow, golden trout and Arctic grayling; Western District standard limit.'),
 ('Cutthroat Trout - Lakes and Reservoirs','cutthroat-trout','Western District Lakes and Reservoirs','western-district-lakes','3','3',NULL,NULL,NULL,'Western District standard limit; check listed-water exceptions.'),
 ('Cutthroat Trout - Rivers and Streams','cutthroat-trout','Western District Rivers and Streams','western-district-rivers','3','3',NULL,'None over 12 inches',NULL,'Western District standard limit; check listed-water exceptions.'),
 ('Lake Trout','lake-trout','Western District','western-district','20','40',NULL,NULL,NULL,'Western District standard limit; check listed-water exceptions.'),
 ('Largemouth Bass','largemouth-bass','Western District','western-district','5','5',NULL,'Only 1 greater than 12 inches may be retained',NULL,'From the third Saturday in May through June 30: 1 daily and in possession, must be over 22 inches. Western District exceptions override.'),
 ('Smallmouth Bass','smallmouth-bass','Western District','western-district','15','15',NULL,NULL,NULL,'Western District standard limit; check listed-water exceptions.'),
 ('Burbot (Ling)','burbot','Western District','western-district','2','2',NULL,NULL,NULL,'Western District standard limit; check listed-water exceptions.'),
 ('Crappie','crappie','Western District','western-district','No limit','No limit',NULL,NULL,NULL,'No numeric limit under Western District standard regulations; check listed-water exceptions.'),
 ('Kokanee Salmon','kokanee','Western District','western-district','20','40',NULL,NULL,NULL,'Western District standard limit; check listed-water exceptions.'),
 ('Northern Pike','northern-pike','Western District','western-district','15','No possession limit',NULL,NULL,NULL,'Western District standard limit; check listed-water exceptions.'),
 ('Sturgeon','sturgeon','Western District','western-district','0','0',NULL,NULL,NULL,'All waters closed to angling for sturgeon; immediately release captured sturgeon.'),
 ('Whitefish','whitefish','Western District','western-district','20','40',NULL,NULL,NULL,'Western District standard limit; check listed-water exceptions.')
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,daily_bag_limit,possession_limit,minimum_length,maximum_length,season_open,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'MT',r.species_name,r.species_key,'region',r.waterbody_name,r.waterbody_key,r.daily,r.possession,r.minlen,r.maxlen,r.season,r.details,
jsonb_build_object('district','Western District','standard_regulation',true,'exceptions_override',true),
s.source_url,s.id,DATE '2026-01-01',DATE '2026-12-31','verified',now()
FROM rules r
JOIN public.regulation_sources s ON s.state_code='MT' AND s.source_title='2026 Montana Fishing Regulations - official PDF' AND s.regulation_year=2026 AND s.verification_status='verified'
WHERE NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='MT' AND x.species_key=r.species_key AND x.rule_scope='region'
 AND x.waterbody_key=r.waterbody_key AND x.species_name=r.species_name
 AND x.effective_from=DATE '2026-01-01' AND x.source_id=s.id
);

-- Ohio Lake Erie walleye and perch limits, effective May 1, 2026-April 30, 2027.
WITH rules(species_name,species_key,zone,zone_key,daily,minlen,details) AS (
 VALUES
 ('Walleye','walleye','Lake Erie','lake-erie','6','15 inches','Lake Erie daily limit announced by ODNR for May 1, 2026-April 30, 2027.'),
 ('Yellow Perch','yellow-perch','Lake Erie West Zone','lake-erie-west','30',NULL,'West zone: approximately Toledo to Huron; May 1, 2026-April 30, 2027.'),
 ('Yellow Perch','yellow-perch','Lake Erie Central Zone','lake-erie-central','10',NULL,'Central zone: approximately Huron to Fairport Harbor; May 1, 2026-April 30, 2027.'),
 ('Yellow Perch','yellow-perch','Lake Erie East Zone','lake-erie-east','20',NULL,'East zone: approximately Fairport Harbor to Conneaut; May 1, 2026-April 30, 2027.')
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'OH',r.species_name,r.species_key,'region',r.zone,r.zone_key,r.daily,r.minlen,r.details,
jsonb_build_object('waterbody','Lake Erie','period','2026-05-01 through 2027-04-30'),
s.source_url,s.id,DATE '2026-05-01',DATE '2027-04-30','verified',now()
FROM rules r
JOIN public.regulation_sources s ON s.state_code='OH' AND s.source_title='2026 Lake Erie Walleye and Yellow Perch Daily Limits' AND s.regulation_year=2026 AND s.verification_status='verified'
WHERE NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='OH' AND x.species_key=r.species_key AND x.rule_scope='region'
 AND x.waterbody_key=r.zone_key AND x.effective_from=DATE '2026-05-01' AND x.source_id=s.id
);

-- South Carolina statewide freshwater baseline; managed-water exceptions apply.
WITH rules(species_name,species_key,daily,minlen,details) AS (
 VALUES
 ('American Eel','american-eel','25','9 inches','Statewide freshwater nongame limit.'),
 ('Bream','bream','30','No size limit','Includes bluegill, flier, warmouth, pumpkinseed, green sunfish, redear and spotted sunfish.'),
 ('Redbreast Sunfish','redbreast-sunfish','15','No size limit','Statewide freshwater limit.'),
 ('Crappie','crappie','20','8 inches','Statewide freshwater limit; managed-water exceptions apply.'),
 ('Walleye and Sauger','walleye-sauger','8 combined','No size limit','Combined statewide limit.'),
 ('Chain Pickerel','chain-pickerel','30','No size limit','Statewide freshwater limit.'),
 ('Redfin Pickerel','redfin-pickerel','30','No size limit','Statewide freshwater limit.'),
 ('Yellow Perch','yellow-perch','30','No size limit','Statewide freshwater limit.')
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'SC',r.species_name,r.species_key,'statewide',r.daily,r.minlen,r.details,
jsonb_build_object('statewide_baseline',true,'managed_lake_and_named_water_exceptions_apply',true),
s.source_url,s.id,DATE '2026-08-15',DATE '2027-08-14','verified',now()
FROM rules r
JOIN public.regulation_sources s ON s.state_code='SC' AND s.source_title='South Carolina Freshwater Fish Size and Possession Limits - 2026' AND s.regulation_year=2026 AND s.verification_status='verified'
WHERE NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='SC' AND x.species_key=r.species_key AND x.rule_scope='statewide'
 AND x.effective_from=DATE '2026-08-15' AND x.source_id=s.id
);

-- Washington statewide freshwater baseline, unless a water's Special Rules say otherwise.
WITH rules(species_name,species_key,scope_key,daily,minlen,maxlen,details) AS (
 VALUES
 ('Largemouth Bass - Lakes, Ponds and Reservoirs','largemouth-bass','lakes','5','No minimum','Only fish under 12 inches, except 1 over 17 inches may be retained','Statewide rule; rivers, streams and beaver ponds have no size or daily limit.'),
 ('Smallmouth Bass - Lakes, Ponds and Reservoirs','smallmouth-bass','lakes','10','No minimum','Only 1 over 14 inches may be retained','Statewide rule; rivers, streams and beaver ponds have no size or daily limit.'),
 ('Walleye - Lakes, Ponds and Reservoirs','walleye','lakes','8','12 inches','Only 1 over 22 inches may be retained','Statewide rule; rivers, streams and beaver ponds have no size or daily limit.'),
 ('Channel Catfish - Lakes, Ponds and Reservoirs','channel-catfish','lakes','5','No minimum',NULL,'Statewide rule; rivers, streams and beaver ponds have no size or daily limit.'),
 ('Crappie and listed panfish','crappie-panfish','statewide','No daily limit','No minimum',NULL,'Includes crappie, northern pikeminnow, peamouth chub, perch, suckers, sunfish, catfish except channel catfish, rock bass and striped bass.'),
 ('Trout - Lakes, Ponds and Reservoirs','trout','lakes','5','No minimum',NULL,'Combined trout daily limit when also fishing rivers is 5; no more than 2 may be from rivers.'),
 ('Trout - Rivers, Streams and Beaver Ponds','trout','rivers','2','8 inches',NULL,'Combined trout daily limit when also fishing lakes is 5; no more than 2 may be from rivers.'),
 ('Kokanee','kokanee','statewide','10','No minimum',NULL,'When bait fishing, lawful kokanee at or above minimum size count toward the daily limit.'),
 ('Tiger Muskellunge','tiger-muskellunge','statewide','1','50 inches',NULL,'Statewide freshwater baseline.'),
 ('Whitefish','whitefish','statewide','15','No minimum',NULL,'Statewide freshwater baseline.')
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,daily_bag_limit,minimum_length,maximum_length,special_restrictions,rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at)
SELECT 'WA',r.species_name,r.species_key,
CASE WHEN r.scope_key='statewide' THEN 'statewide' ELSE 'region' END,
CASE WHEN r.scope_key='lakes' THEN 'Lakes, Ponds and Reservoirs' WHEN r.scope_key='rivers' THEN 'Rivers, Streams and Beaver Ponds' ELSE NULL END,
CASE WHEN r.scope_key='lakes' THEN 'lakes-ponds-reservoirs' WHEN r.scope_key='rivers' THEN 'rivers-streams-beaver-ponds' ELSE NULL END,
r.daily,r.minlen,r.maxlen,r.details,
jsonb_build_object('statewide_freshwater_baseline',true,'special_rules_override',true,'effective_period','2026-07-01 through 2027-06-30'),
s.source_url,s.id,DATE '2026-07-01',DATE '2027-06-30','verified',now()
FROM rules r
JOIN public.regulation_sources s ON s.state_code='WA' AND s.source_title='2026-2027 Washington State Sport Fishing Rules - statewide freshwater species rules' AND s.regulation_year=2026 AND s.verification_status='verified'
WHERE NOT EXISTS (
 SELECT 1 FROM public.regulation_rules x
 WHERE x.state_code='WA' AND x.species_key=r.species_key AND x.rule_scope=
 CASE WHEN r.scope_key='statewide' THEN 'statewide' ELSE 'region' END
 AND x.waterbody_key IS NOT DISTINCT FROM
 CASE WHEN r.scope_key='lakes' THEN 'lakes-ponds-reservoirs' WHEN r.scope_key='rivers' THEN 'rivers-streams-beaver-ponds' ELSE NULL END
 AND x.species_name=r.species_name AND x.effective_from=DATE '2026-07-01' AND x.source_id=s.id
);
