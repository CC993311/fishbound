-- FishBound 2026 multi-state freshwater batch
-- States: Wisconsin and Wyoming.
-- Both states use current official 2026-2027 / 2026 sources.
-- These are statewide baseline rules only; named waters, drainage areas, zones,
-- and special regulations can override them. Safe to rerun.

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
       now(), 'official', 'verified', v.notes
from (values
  ('WI','Wisconsin Department of Natural Resources','2026-2027 Guide to Wisconsin Hook and Line Fishing Regulations','https://dnr.wisconsin.gov/topic/fishing/regulations','Official 2026-2027 hook-and-line guide and current daily-bag-limit tables. Statewide/general inland-water baselines only; county, lake, river, Great Lakes and other special regulations can override them.'),
  ('WY','Wyoming Game and Fish Department','2026 Wyoming Fishing Regulations','https://wgfd.wyo.gov/Regulations/Fish/Fishing-Regulation','Official 2026 regulation summary effective Jan. 1, 2026. Statewide creel limits only; drainage-area and individual-water exceptions are extensive and take precedence.')
) as v(state_code,agency_name,source_title,source_url,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code=v.state_code and s.source_url=v.source_url
    and s.regulation_year=2026
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope,
  season_open, season_close, daily_bag_limit, possession_limit,
  minimum_length, maximum_length, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code,r.species_name,r.species_key,r.rule_scope,
  r.season_open,r.season_close,r.daily_bag_limit,r.possession_limit,
  r.minimum_length,r.maximum_length,r.special_restrictions,r.rule_details,
  r.official_reference,s.id,'verified',now()
from (values
  -- WISCONSIN: general inland-water statewide baselines.
  ('WI','Largemouth Bass','largemouth-bass','statewide', 'May 2, 2026','March 7, 2027','5 combined largemouth and smallmouth bass',null::text,'14 inches',null::text,'Combined daily limit with smallmouth bass. Northern-zone smallmouth harvest season differs; special waters may have different size and bag limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','minimum_length','14 inches','season_note','Smallmouth bass northern-zone season differs'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Smallmouth Bass','smallmouth-bass','statewide','June 20, 2026','March 7, 2027','5 combined largemouth and smallmouth bass',null::text,'14 inches',null::text,'Combined daily limit with largemouth bass. Season dates differ by zone and water; special waters may have different size and bag limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','minimum_length','14 inches','season_note','Season varies by zone and water'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Bluegill','bluegill','statewide','January 1, 2026','December 31, 2026','25 combined panfish',null::text,null::text,null::text,'Combined with pumpkinseed, sunfish, crappie and yellow perch under the general inland-water limit. Individual waters may have lower or species-specific limits.',jsonb_build_object('daily_limit','25 combined panfish','includes','Bluegill, pumpkinseed, sunfish, crappie and yellow perch'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Crappie','crappie','statewide','January 1, 2026','December 31, 2026','25 combined panfish',null::text,null::text,null::text,'Combined with bluegill, pumpkinseed, sunfish and yellow perch under the general inland-water limit. Individual waters may have lower or species-specific limits.',jsonb_build_object('daily_limit','25 combined panfish'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Channel Catfish','channel-catfish','statewide','January 1, 2026','December 31, 2026','10 combined channel and flathead catfish',null::text,null::text,null::text,'General inland-water limit. Total daily bag limit across waters is 25 catfish; individual waters may have lower limits.',jsonb_build_object('daily_limit','10 combined channel and flathead catfish','total_daily_bag_limit','25 catfish'),'2026-2027 Wisconsin Hook and Line Fishing Regulations, General Inland Waters'),
  ('WI','Muskellunge','muskellunge','statewide','May 2, 2026','December 31, 2026','1',null::text,null::text,null::text,'Open-water season statewide baseline. Check special water and regional regulations before fishing.',jsonb_build_object('daily_limit','1','season','May 2-December 31, 2026'),'Wisconsin DNR, New Regulations for the 2026-2027 Fishing Season'),
  -- WYOMING: statewide creel limits; drainage and water exceptions apply.
  ('WY','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'3 in streams; 6 in lakes; 6 total streams and lakes combined', '6 total streams and lakes combined',null::text,'One trout over 16 inches maximum','Combined with brown, cutthroat, grayling, golden, salmon, tiger trout and other trout hybrids; excludes brook trout, lake trout and splake. Drainage and water exceptions apply.',jsonb_build_object('stream_limit','3','lake_limit','6','combined_limit','6','length_rule','No more than 1 over 16 inches'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Brown Trout','brown-trout','statewide',null::text,null::text,'3 in streams; 6 in lakes; 6 total streams and lakes combined','6 total streams and lakes combined',null::text,'One trout over 16 inches maximum','Combined with rainbow, cutthroat, grayling, golden, salmon, tiger trout and other trout hybrids; excludes brook trout, lake trout and splake. Drainage and water exceptions apply.',jsonb_build_object('stream_limit','3','lake_limit','6','combined_limit','6','length_rule','No more than 1 over 16 inches'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Brook Trout','brook-trout','statewide',null::text,null::text,'16', '16',null::text,null::text,'Separate statewide category; drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','16','possession_limit','16'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Lake Trout','lake-trout','statewide',null::text,null::text,'6 combined lake trout and splake','6 combined lake trout and splake',null::text,'One over 24 inches maximum','Combined with splake. No more than one may exceed 24 inches; drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6 combined lake trout and splake','length_rule','No more than 1 over 24 inches'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Channel Catfish','channel-catfish','statewide',null::text,null::text,'6','6',null::text,null::text,'Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6','possession_limit','6'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined largemouth and smallmouth bass',null::text,null::text,'Combined with smallmouth bass. Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass','possession_limit','6 combined largemouth and smallmouth bass'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined largemouth and smallmouth bass',null::text,null::text,'Combined with largemouth bass. Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass','possession_limit','6 combined largemouth and smallmouth bass'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Walleye','walleye','statewide',null::text,null::text,'6','6',null::text,null::text,'Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','6','possession_limit','6'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3'),
  ('WY','Yellow Perch','yellow-perch','statewide',null::text,null::text,'50 combined panfish species','50 combined panfish species',null::text,null::text,'Combined with black bullhead, stonecat, crappie, rock bass, bluegill, pumpkinseed, green sunfish, green sunfish-bluegill hybrid and freshwater drum. Drainage and individual-water exceptions apply.',jsonb_build_object('daily_limit','50 combined listed species','possession_limit','50 combined listed species'),'2026 Wyoming Fishing Regulations, Statewide Creel Limits, p. 3')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code=r.state_code and s.regulation_year=2026
 and s.verification_status='verified'
 and s.source_url = case r.state_code
   when 'WI' then 'https://dnr.wisconsin.gov/topic/fishing/regulations'
   when 'WY' then 'https://wgfd.wyo.gov/Regulations/Fish/Fishing-Regulation'
 end
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code=r.state_code
    and existing.species_key=r.species_key
    and existing.rule_scope=r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id=s.id
);

-- Batch results.
select state_code, verification_status, count(*) as rule_count,
       count(distinct species_key) as species_count
from public.regulation_rules
where state_code in ('WI','WY')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('WI','WY') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;
