-- FishBound 2026 multi-state freshwater batch
-- States: North Carolina, North Dakota, Ohio, Oklahoma, Oregon.
-- NC, ND and OK include verified statewide baseline records from current official sources.
-- Ohio and Oregon sources are registered for review only: current statewide rules have
-- significant site/zone exceptions and were not flattened into potentially misleading rows.
-- Oregon rules are zone- and waterbody-specific; check current emergency updates.
-- Safe to rerun: existing matching source/rule rows are skipped.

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
  ('NC','North Carolina Wildlife Resources Commission','2026-2027 North Carolina Inland Fishing Regulations Digest','https://www.ncwildlife.gov/hunt/fishing-hunting-trapping-regulations','verified','Official digest effective August 1, 2026-July 31, 2027. Statewide inland baselines only; named waters and inland/joint/coastal jurisdiction distinctions apply.'),
  ('ND','North Dakota Game and Fish Department','2026-2028 North Dakota Fishing Proclamation','https://gf.nd.gov/regulations/fishing','verified','Official proclamation effective April 1, 2026-March 31, 2028. Statewide daily and possession limits; border rivers, named waters and size exceptions apply.'),
  ('OH','Ohio Department of Natural Resources, Division of Wildlife','2026-2027 Ohio Fishing Regulations','https://ohiodnr.gov/buy-and-apply/hunting-fishing-boating/fishing-resources/fishing-regulations','needs_review','Official 2026-27 booklet located. Current statewide species table and site-specific Lake Erie, Ohio River and inland exceptions require a dedicated extraction/review before inserting rules.'),
  ('OK','Oklahoma Department of Wildlife Conservation','2026-2027 Oklahoma Fishing Regulations and Statewide Daily & Size Limits','https://www.wildlifedepartment.com/fishing/regs','verified','Official 2026-27 regulations. Statewide baselines for public waters; public fishing area special rules, rivers/streams and private ponds differ.'),
  ('OR','Oregon Department of Fish and Wildlife','2026 Oregon Sport Fishing Regulations and current regulation updates','https://myodfw.com/fishing/regulations','needs_review','Official 2026 guide plus live updates. Freshwater limits are zone- and waterbody-specific; current November 2026 updates can supersede the printed guide. No generalized statewide species limits inserted.')
) as v(state_code,agency_name,source_title,source_url,verification_status,notes)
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
  -- NORTH CAROLINA: 2026-27 inland warmwater statewide limits.
  ('NC','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'5; no more than 2 may be under 14 inches',null::text,'14 inches (up to 2 under 14 inches)',null::text,'Applies to public waters except listed special waters. Smallmouth and largemouth have separate entries in the digest but several waters use combined limits.',jsonb_build_object('daily_limit','5','size_rule','14-inch minimum; up to 2 may be under 14 inches'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'5; no more than 2 may be under 14 inches',null::text,'14 inches (up to 2 under 14 inches)',null::text,'Applies to public waters except listed special waters. New River and Lake Santeetlah have separate combined rules.',jsonb_build_object('daily_limit','5','size_rule','14-inch minimum; up to 2 may be under 14 inches'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Crappie','crappie','statewide',null::text,null::text,'No statewide daily creel limit',null::text,null::text,null::text,'Numerous waters have special limits and minimum lengths, including 20 fish and 8-inch minimum in many listed waters. Verify the individual water before relying on statewide baseline.',jsonb_build_object('statewide_daily_limit','No limit','special_water_limits','Apply at listed waters'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Walleye','walleye','statewide',null::text,null::text,'8',null::text,null::text,null::text,'Linville River upstream of NC 126 bridge limit is 4; Lake James has 15-inch minimum; Lake Gaston has 18-inch minimum and 5-fish limit.',jsonb_build_object('daily_limit','8','special_water_exceptions','Linville River 4; Lake James 15-inch minimum; Lake Gaston 18-inch minimum and 5 daily'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Muskellunge','muskellunge','statewide',null::text,null::text,'1',null::text,'42 inches',null::text,'Applies to all public fishing waters; check current local closures.',jsonb_build_object('daily_limit','1','minimum_length','42 inches'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  ('NC','Striped Bass','striped-bass','statewide',null::text,null::text,'Varies by management area; some inland/joint waters closed to possession',null::text,null::text,null::text,'No single statewide limit. Management-area seasons, size limits and proclamations apply; record retained only as a review placeholder is intentionally omitted.',jsonb_build_object('note','Management-area rules vary'),'2026-27 NC Inland Fishing Digest, Warmwater Game Fish Regulations'),
  
  -- NORTH DAKOTA: statewide limits from 2026-2028 proclamation.
  ('ND','Walleye','walleye','statewide','April 1, 2026','March 31, 2028','5 combined walleye, sauger and saugeye','10 combined',null::text,null::text,'Red and Bois de Sioux rivers have a combined daily and possession limit of 3. Some waters have a 14-inch minimum.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined','exceptions','Red and Bois de Sioux rivers: 3; specified waters 14-inch minimum'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Sauger','sauger','statewide','April 1, 2026','March 31, 2028','5 combined walleye, sauger and saugeye','10 combined',null::text,null::text,'Shares combined limit with walleye and saugeye. Red and Bois de Sioux rivers limit is 3 combined.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Northern Pike','northern-pike','statewide','April 1, 2026','March 31, 2028','5','10',null::text,null::text,'Red and Bois de Sioux rivers daily and possession limit is 3.',jsonb_build_object('daily_limit','5','possession_limit','10','exception','Red and Bois de Sioux rivers: 3'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Largemouth Bass','largemouth-bass','statewide','April 1, 2026','March 31, 2028','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit with smallmouth bass.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Smallmouth Bass','smallmouth-bass','statewide','April 1, 2026','March 31, 2028','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit with largemouth bass.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Rainbow Trout','rainbow-trout','statewide','April 1, 2026','March 31, 2028','3 combined trout species','6 combined',null::text,null::text,'Combined with brown, cutthroat, lake and tiger hybrid trout.',jsonb_build_object('daily_limit','3 combined trout','possession_limit','6 combined trout'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Brown Trout','brown-trout','statewide','April 1, 2026','March 31, 2028','3 combined trout species','6 combined',null::text,null::text,'Combined with rainbow, cutthroat, lake and tiger hybrid trout.',jsonb_build_object('daily_limit','3 combined trout','possession_limit','6 combined trout'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Muskellunge','muskellunge','statewide','April 1, 2026','March 31, 2028','1','1','48 inches',null::text,'Minimum size applies statewide.',jsonb_build_object('daily_limit','1','possession_limit','1','minimum_length','48 inches'),'2026-2028 ND Fishing Proclamation, Section 4-3'),
  ('ND','Bluegill','bluegill','statewide','April 1, 2026','March 31, 2028','10','20',null::text,null::text,'Some waters have special regulations.',jsonb_build_object('daily_limit','10','possession_limit','20'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Crappie','crappie','statewide','April 1, 2026','March 31, 2028','10','20',null::text,null::text,'Some waters have special regulations.',jsonb_build_object('daily_limit','10','possession_limit','20'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Yellow Perch','yellow-perch','statewide','April 1, 2026','March 31, 2028','20','40',null::text,null::text,'Some waters have special regulations.',jsonb_build_object('daily_limit','20','possession_limit','40'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','White Bass','white-bass','statewide','April 1, 2026','March 31, 2028','30','60',null::text,null::text,'Limit increased for 2026-2028 proclamation; some waters have special regulations.',jsonb_build_object('daily_limit','30','possession_limit','60'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  ('ND','Channel Catfish','channel-catfish','statewide','April 1, 2026','March 31, 2028','5 east of ND Highway 1; 20 west of ND Highway 1','5 east; 40 west',null::text,null::text,'Red and Bois de Sioux rivers: daily and possession limit 5; only one catfish over 24 inches.',jsonb_build_object('east_of_highway_1','5 daily and 5 possession','west_of_highway_1','20 daily and 40 possession','border_river_exception','5; only one over 24 inches'),'2026-2028 ND Fishing Proclamation, Section 4-2'),
  
  -- OKLAHOMA: statewide public-water limits, excluding special waters.
  ('OK','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined','One fish over 16 inches required in daily catch',null::text,'Rivers and streams: 6 combined black bass, only one smallmouth; largemouth and smallmouth minimum 14 inches. Spotted bass no statewide limit. Special waters differ.',jsonb_build_object('daily_limit','6 combined largemouth/smallmouth','size_rule','One over 16 inches in statewide public-water rule; river/stream-specific bass rules apply'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'6 combined largemouth and smallmouth bass','6 combined','One fish over 16 inches required in daily catch',null::text,'Rivers and streams: 6 combined black bass, only one smallmouth; largemouth and smallmouth minimum 14 inches. Special waters differ.',jsonb_build_object('daily_limit','6 combined largemouth/smallmouth','size_rule','One over 16 inches in statewide public-water rule'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Channel Catfish','channel-catfish','statewide',null::text,null::text,'15 combined channel and blue catfish','15 combined',null::text,null::text,'Combined with blue catfish. No channel catfish size limit. Public fishing area exceptions apply.',jsonb_build_object('daily_limit','15 combined channel/blue catfish','size_rule','No channel catfish size limit'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Blue Catfish','blue-catfish','statewide',null::text,null::text,'15 combined channel and blue catfish','15 combined',null::text,'Only 1 over 30 inches','Combined with channel catfish; only one blue catfish may exceed 30 inches. Public fishing area exceptions apply.',jsonb_build_object('daily_limit','15 combined channel/blue catfish','size_rule','Only one blue catfish over 30 inches'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Flathead Catfish','flathead-catfish','statewide',null::text,null::text,'5','5',null::text,null::text,'Public fishing area exceptions apply.',jsonb_build_object('daily_limit','5'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Black Crappie','black-crappie','statewide',null::text,null::text,'37 combined black and white crappie','37 combined',null::text,null::text,'Several public waters have special limits: Eufaula and Atoka 20; Boomer, Dahlgren, Holdenville, Purcell, Shell, Wewoka and Close To Home waters no daily limit.',jsonb_build_object('daily_limit','37 combined','special_water_exceptions','Eufaula and Atoka 20; named Close To Home and other listed waters no daily limit'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Walleye','walleye','statewide',null::text,null::text,'6 combined walleye, sauger and saugeye','6 combined','14 inches',null::text,'Public fishing area exceptions apply. Shell and Bluestem Lakes 18-inch special limit reverted to statewide 14-inch rule for 2026-27.',jsonb_build_object('daily_limit','6 combined','minimum_length','14 inches'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'3 combined rainbow and brown trout','3 combined',null::text,null::text,'Check trout regulations for seasonal and area-specific rules; culling prohibited.',jsonb_build_object('daily_limit','3 combined rainbow/brown trout','culling','Prohibited'),'2026-27 Oklahoma Statewide Daily & Size Limits'),
  ('OK','Brown Trout','brown-trout','statewide',null::text,null::text,'3 combined rainbow and brown trout','3 combined',null::text,null::text,'Check trout regulations for seasonal and area-specific rules; culling prohibited.',jsonb_build_object('daily_limit','3 combined rainbow/brown trout','culling','Prohibited'),'2026-27 Oklahoma Statewide Daily & Size Limits')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code=r.state_code and s.regulation_year=2026
 and s.verification_status='verified'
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
where state_code in ('NC','ND','OH','OK','OR')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('NC','ND','OH','OK','OR') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;
