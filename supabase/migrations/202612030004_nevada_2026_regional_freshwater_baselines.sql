-- FishBound SQL 027: Nevada 2026 regional freshwater baseline limits
-- These are regional aggregate limits from the official 2026 Nevada Fishing Regulations.
-- Individual-water special regulations override these baselines.
-- Rules are effective only for the 2026 booklet period; this does not encode 2027 changes.
-- Safe to rerun.

INSERT INTO public.regulation_sources
(state_code,agency_name,source_title,source_url,regulation_year,checked_at,source_type,verification_status,notes)
SELECT
  'NV',
  'Nevada Department of Wildlife',
  '2026 Nevada Fishing Regulations - official regional limits',
  'https://www.eregulations.com/assets/docs/resources/NV/26NVFW-LR4.pdf',
  2026,
  now(),
  'official',
  'verified',
  'Official 2026 Nevada Fishing Regulations. Regional general limits only; individual-water special regulations override. 2026 booklet states rules effective January 1 through December 31, 2026.'
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_sources s
  WHERE s.state_code='NV'
    AND s.source_title='2026 Nevada Fishing Regulations - official regional limits'
    AND s.regulation_year=2026
);

WITH rules(region_name,region_key,daily_limit,details,rule_data) AS (
  VALUES
  ('Western Region','western-region',
   '5 trout; 5 mountain whitefish; 15 warmwater game fish',
   'Applies to Carson City, Churchill, Douglas, Humboldt, Lyon, Mineral, Pershing, Storey and Washoe counties. Of the 15 warmwater game fish, no more than 5 may be black bass and 5 may be walleye. Water-specific special regulations override.',
   '{"region":"Western","counties":["Carson City","Churchill","Douglas","Humboldt","Lyon","Mineral","Pershing","Storey","Washoe"],"trout_daily_limit":5,"mountain_whitefish_daily_limit":5,"warmwater_game_fish_daily_limit":15,"black_bass_max":5,"walleye_max":5,"special_water_rules_override":true}'::jsonb),
  ('Eastern Region','eastern-region',
   '5 trout; 5 mountain whitefish; 15 warmwater game fish',
   'Applies to Elko, Eureka, Lander and White Pine counties. Of the 15 warmwater game fish, no more than 10 may be black bass. Northern pike and yellow perch have no limit; bull trout may not be possessed. Water-specific special regulations override.',
   '{"region":"Eastern","counties":["Elko","Eureka","Lander","White Pine"],"trout_daily_limit":5,"mountain_whitefish_daily_limit":5,"warmwater_game_fish_daily_limit":15,"black_bass_max":10,"northern_pike_limit":"unlimited","yellow_perch_limit":"unlimited","bull_trout_possession":0,"special_water_rules_override":true}'::jsonb),
  ('Southern Region','southern-region',
   '10 trout; 15 warmwater game fish',
   'Applies to Clark, Esmeralda, Lincoln and Nye counties. Of the 15 warmwater game fish, no more than 10 may be black bass. Water-specific special regulations override.',
   '{"region":"Southern","counties":["Clark","Esmeralda","Lincoln","Nye"],"trout_daily_limit":10,"warmwater_game_fish_daily_limit":15,"black_bass_max":10,"special_water_rules_override":true}'::jsonb)
)
INSERT INTO public.regulation_rules
(state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
 daily_bag_limit,special_restrictions,rule_details,official_reference,source_id,
 effective_from,effective_to,verification_status,verified_at)
SELECT
  'NV',
  'Regional Game Fish Aggregate',
  'regional-game-fish-aggregate',
  'region',
  r.region_name,
  r.region_key,
  r.daily_limit,
  r.details,
  r.rule_data,
  s.source_url,
  s.id,
  DATE '2026-01-01',
  DATE '2026-12-31',
  'verified',
  now()
FROM rules r
JOIN public.regulation_sources s
  ON s.state_code='NV'
 AND s.source_title='2026 Nevada Fishing Regulations - official regional limits'
 AND s.regulation_year=2026
 AND s.verification_status='verified'
WHERE NOT EXISTS (
  SELECT 1 FROM public.regulation_rules x
  WHERE x.state_code='NV'
    AND x.species_key='regional-game-fish-aggregate'
    AND x.rule_scope='region'
    AND x.waterbody_key=r.region_key
    AND x.effective_from=DATE '2026-01-01'
    AND x.source_id=s.id
);
