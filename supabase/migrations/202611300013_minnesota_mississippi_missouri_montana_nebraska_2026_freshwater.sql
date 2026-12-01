-- FishBound 2026 multi-state freshwater rules batch
-- States: Minnesota, Mississippi, Missouri, Montana, Nebraska.
-- Statewide baselines only. Named waters, district/region rules, boundary waters,
-- federal waters, and emergency orders may override these records.
-- Montana's 2026 guide is registered for review only: its rules are district- and
-- water-specific, so this batch deliberately adds no Montana statewide limits.
-- Safe to rerun: source rows and matching rule rows are skipped when already present.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select v.state_code, v.agency_name, v.source_title, v.source_url, 2026,
       now(), 'official', v.verification_status, v.notes
from (values
  ('MN','Minnesota Department of Natural Resources','2026 Minnesota Fishing Regulations (updated June 4, 2026)','https://files.dnr.state.mn.us/rlp/regulations/fishing/fishing_regs.pdf?v=2026.06.11-09.32.46','verified','Official 2026-27 regulations. Inland statewide baseline only; special waters, zones, Lake Superior, and border waters have separate rules.'),
  ('MS','Mississippi Department of Wildlife, Fisheries, and Parks','Statewide Creel Limits - Rule 1.4, revised April 2026','https://www.mdwfp.com/sites/default/files/2026-05/40%20Miss%20Admin%20Code%20Part%203%20Rule%201.4%20Statewide%20Creel%20Limits%20Rev%2004-2026%20FINAL.pdf','verified','Official statewide creel limits revised April 2026. Named lakes, border waters, and specific waterbody exceptions apply.'),
  ('MO','Missouri Department of Conservation','2026 Missouri Fishing Regulations and Seasons','https://mdc.mo.gov/fishing/regulations','verified','Official 2026 fishing regulations and seasons. Area-specific regulations and special waters override statewide baselines.'),
  ('MT','Montana Fish, Wildlife & Parks','2026 Montana Fishing Regulations','https://fwp.mt.gov/fish/regulations','needs_review','Official 2026 regulations located. District standard regulations and water-specific exceptions must be entered separately; no statewide species limits are inferred in this batch.'),
  ('NE','Nebraska Game and Parks Commission','2026 Nebraska Fishing Guide','https://outdoornebraska.gov/guides-maps/fishing-guides-reports/fishing-guide/','verified','Official 2026 guide. Statewide inland baselines only; listed public waters, border waters, and special regulations may differ.')
) as v(state_code,agency_name,source_title,source_url,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code = v.state_code
    and s.source_url = v.source_url
    and s.regulation_year = 2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code, r.species_name, r.species_key, r.rule_scope,
  r.season_open, r.season_close, r.daily_bag_limit, r.possession_limit,
  r.minimum_length, r.maximum_length, r.special_restrictions, r.rule_details,
  r.official_reference, s.id, 'verified', now()
from (values
  -- MINNESOTA: 2026 inland statewide seasons and possession limits.
  ('MN','Walleye','walleye','statewide','May 9, 2026','February 28, 2027','6 combined walleye and sauger','6 combined; only 1 walleye over 20 inches in possession',null::text,null::text,'Special waters and border waters have different rules.',jsonb_build_object('daily_and_possession_limit','6 combined walleye and sauger','over_20_inches','Only 1 walleye over 20 inches in possession'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Sauger','sauger','statewide','May 9, 2026','February 28, 2027','6 combined walleye and sauger','6 combined with walleye',null::text,null::text,'Shares the combined statewide limit with walleye; special and border waters differ.',jsonb_build_object('daily_and_possession_limit','6 combined walleye and sauger'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Muskellunge','muskellunge','statewide','June 6, 2026','November 30, 2026','1','1','54 inches',null::text,'Special waters and border waters may differ.',jsonb_build_object('daily_and_possession_limit','1','minimum_length','54 inches'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Tiger Muskellunge','tiger-muskellunge','statewide','June 6, 2026','November 30, 2026','1','1','40 inches',null::text,'Special waters and border waters may differ.',jsonb_build_object('daily_and_possession_limit','1','minimum_length','40 inches'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Largemouth Bass','largemouth-bass','statewide','March 1, 2026','February 28, 2027','6 combined largemouth and smallmouth bass during open harvest period','6 combined during open harvest period',null::text,null::text,'Catch-and-release only March 1-May 22. Harvest season May 23-February 28. Shares the combined limit with smallmouth bass when smallmouth season is open. Special waters differ.',jsonb_build_object('catch_and_release_period','March 1-May 22, 2026','harvest_period','May 23, 2026-February 28, 2027','combined_limit','6 largemouth and smallmouth bass'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),
  ('MN','Smallmouth Bass','smallmouth-bass','statewide','March 1, 2026','February 28, 2027','6 combined largemouth and smallmouth bass during open harvest period','6 combined during open harvest period',null::text,null::text,'Catch-and-release only March 1-May 22 and September 14-February 28. Harvest season May 23-September 13. Shares combined limit with largemouth bass. Special waters differ.',jsonb_build_object('catch_and_release_periods','March 1-May 22, 2026; September 14, 2026-February 28, 2027','harvest_period','May 23-September 13, 2026','combined_limit','6 largemouth and smallmouth bass'),'2026 Minnesota Fishing Regulations, inland seasons and limits'),

  -- MISSISSIPPI: statewide daily creel limits in Rule 1.4, April 2026.
  ('MS','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'10 combined black bass','10 combined black bass',null::text,null::text,'Combined limit includes largemouth, spotted, and smallmouth bass. Named waters have special length and creel limits.',jsonb_build_object('combined_species','Largemouth, spotted, and smallmouth bass','daily_creel','10'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'10 combined black bass','10 combined black bass',null::text,null::text,'Combined limit includes largemouth, spotted, and smallmouth bass. Named waters have special length and creel limits.',jsonb_build_object('combined_species','Largemouth, spotted, and smallmouth bass','daily_creel','10'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Spotted Bass','spotted-bass','statewide',null::text,null::text,'10 combined black bass','10 combined black bass',null::text,null::text,'Combined limit includes largemouth, spotted, and smallmouth bass. Named waters have special length and creel limits.',jsonb_build_object('combined_species','Largemouth, spotted, and smallmouth bass','daily_creel','10'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Walleye','walleye','statewide',null::text,null::text,'3','3',null::text,null::text,'Harvest and possession prohibited in the Old Tombigbee River and tributaries north of Highway 278.',jsonb_build_object('daily_creel','3','closed_area','Old Tombigbee River and tributaries north of Highway 278'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Crappie','crappie','statewide',null::text,null::text,'30 combined black and white crappie','30 combined black and white crappie',null::text,null::text,'Named lakes have special minimum lengths and lower creel limits.',jsonb_build_object('combined_species','Black and white crappie','daily_creel','30'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Bluegill','bluegill','statewide',null::text,null::text,'100 combined bream','100 combined bream',null::text,null::text,'Combined bream limit includes bluegill, redear, and other sunfish. Certain state lakes have specific limits.',jsonb_build_object('combined_species','Bluegill, redear, and other sunfish','daily_creel','100'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Alligator Gar','alligator-gar','statewide',null::text,null::text,'2','2',null::text,null::text,'No alligator gar harvest on Bee Lake in Holmes County.',jsonb_build_object('daily_creel','2','closed_area','Bee Lake, Holmes County'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Paddlefish','paddlefish','statewide',null::text,null::text,'2','2','Less than 30 inches',null::text,'Paddlefish greater than 30 inches must be released. No harvest in the Tenn-Tom Waterway, Tombigbee River or tributaries, and Pickwick Lake.',jsonb_build_object('daily_creel','2','length_rule','Must be less than 30 inches','closed_areas','Tenn-Tom Waterway, Tombigbee River and tributaries, Pickwick Lake'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Striped Bass','striped-bass','statewide',null::text,null::text,'6 combined striped bass and hybrids','6 combined striped bass and hybrids','15 inches',null::text,'Combined with striped bass hybrids. Border waters and Pearl River special rules apply.',jsonb_build_object('combined_species','Striped bass and hybrids','minimum_length','15 inches','daily_creel','6'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),
  ('MS','Shovelnose Sturgeon','shovelnose-sturgeon','statewide',null::text,null::text,'0','0',null::text,null::text,'Harvest and possession of all sturgeon species are prohibited in Mississippi waters.',jsonb_build_object('harvest','Prohibited','possession','Prohibited'),'Mississippi Rule 1.4 Statewide Creel Limits, revised April 2026'),

  -- MISSOURI: statewide 2026 seasonal tables; impoundment bass rule is explicit.
  ('MO','Largemouth Bass','largemouth-bass','statewide','January 1, 2026','December 31, 2026','6 combined black bass from impoundments','12 combined black bass from impoundments',null::text,null::text,'For impoundments: combined largemouth, smallmouth, and spotted bass. Stream seasons and length limits vary; check area-specific rules.',jsonb_build_object('water_type','Impoundments','combined_species','Largemouth, smallmouth, and spotted bass','daily_limit','6','possession_limit','12'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','Channel Catfish','channel-catfish','statewide','January 1, 2026','December 31, 2026','10','20',null::text,null::text,'Special area regulations may apply.',jsonb_build_object('daily_limit','10','possession_limit','20'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','Flathead Catfish','flathead-catfish','statewide','January 1, 2026','December 31, 2026','5','10',null::text,null::text,'Special area regulations may apply.',jsonb_build_object('daily_limit','5','possession_limit','10'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','Black Crappie','black-crappie','statewide','January 1, 2026','December 31, 2026','30 combined black and white crappie','60 combined black and white crappie',null::text,null::text,'Combined daily and possession limits for black and white crappie; special waters may differ.',jsonb_build_object('combined_species','Black and white crappie','daily_limit','30','possession_limit','60'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),
  ('MO','White Bass','white-bass','statewide','January 1, 2026','December 31, 2026','15 combined white, yellow, striped bass and hybrids','30 combined white, yellow, striped bass and hybrids',null::text,null::text,'Combined limits include white bass, yellow bass, striped bass, and their hybrids. Up to four fish longer than 18 inches may be kept per day.',jsonb_build_object('combined_species','White bass, yellow bass, striped bass and hybrids','daily_limit','15','possession_limit','30','over_18_inches','Maximum 4 per day'),'Missouri Department of Conservation, 2026 fishing seasons and regulations'),

  -- NEBRASKA: 2026 statewide inland limits; special waters are excluded.
  ('NE','Walleye','walleye','statewide',null::text,null::text,'4','8','15 inches minimum; only one 22 inches or longer',null::text,'Special reservoirs and border waters have modified length limits.',jsonb_build_object('daily_bag','4','possession','8','length_rule','15-inch minimum; one 22 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Flathead Catfish','flathead-catfish','statewide',null::text,null::text,'5','10','No minimum; only one 30 inches or longer',null::text,'Branched Oak Lake is catch-and-release only.',jsonb_build_object('daily_bag','5','possession','10','length_rule','No minimum; one 30 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Black Crappie','black-crappie','statewide',null::text,null::text,'15 combined panfish','30 combined panfish',null::text,null::text,'Panfish aggregate includes crappie, bluegill, redear sunfish, yellow perch, rock bass, and sunfish; selected waters have different size limits.',jsonb_build_object('aggregate_group','Panfish','daily_bag','15 aggregate','possession','30 aggregate'),'2026 Nebraska Fishing Guide, panfish limits'),
  ('NE','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'5','12','No minimum; only one 16 inches or longer',null::text,'Includes rainbow, tiger, and cutbow trout. Soldier Creek Wilderness Area and Two Rivers SRA have exceptions.',jsonb_build_object('combined_species','Rainbow, tiger, and cutbow trout','daily_bag','5','possession','12','length_rule','No minimum; one 16 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Brown Trout','brown-trout','statewide',null::text,null::text,'5','10','No minimum; only one 16 inches or longer',null::text,'Special waters may have different limits.',jsonb_build_object('daily_bag','5','possession','10','length_rule','No minimum; one 16 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Northern Pike','northern-pike','statewide',null::text,null::text,'3','10','No minimum; only one 34 inches or longer',null::text,'Several named lakes have special slot and minimum-length rules.',jsonb_build_object('daily_bag','3','possession','10','length_rule','No minimum; one 34 inches or longer'),'2026 Nebraska Fishing Guide, statewide length and bag limits'),
  ('NE','Muskellunge','muskellunge','statewide',null::text,null::text,'1','2','40 inches minimum',null::text,'Merritt Reservoir has a 50-inch minimum.',jsonb_build_object('daily_bag','1','possession','2','minimum_length','40 inches','Merritt_Reservoir_exception','50-inch minimum'),'2026 Nebraska Fishing Guide, statewide length and bag limits')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code = r.state_code
 and s.regulation_year = 2026
 and s.verification_status = 'verified'
 and s.source_url = case r.state_code
   when 'MN' then 'https://files.dnr.state.mn.us/rlp/regulations/fishing/fishing_regs.pdf?v=2026.06.11-09.32.46'
   when 'MS' then 'https://www.mdwfp.com/sites/default/files/2026-05/40%20Miss%20Admin%20Code%20Part%203%20Rule%201.4%20Statewide%20Creel%20Limits%20Rev%2004-2026%20FINAL.pdf'
   when 'MO' then 'https://mdc.mo.gov/fishing/regulations'
   when 'NE' then 'https://outdoornebraska.gov/guides-maps/fishing-guides-reports/fishing-guide/'
 end
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code = r.state_code
    and existing.species_key = r.species_key
    and existing.rule_scope = r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id = s.id
    and existing.season_open is not distinct from r.season_open
    and existing.season_close is not distinct from r.season_close
);

-- Coverage note: Montana is intentionally not given invented statewide rules.
-- The official 2026 Montana source remains needs_review pending district and
-- waterbody-specific extraction and verification.
select
  state_code,
  count(*) filter (where verification_status = 'verified') as verified_rules
from public.regulation_rules
where state_code in ('MN','MS','MO','MT','NE')
group by state_code
order by state_code;
