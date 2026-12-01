-- FishBound 2026 multi-state freshwater batch
-- States: Pennsylvania, Rhode Island, South Carolina, South Dakota, Tennessee.
-- South Dakota and Tennessee have verified statewide baseline rows from current official sources.
-- Pennsylvania, Rhode Island and South Carolina sources are registered for review only;
-- their current season/waterbody details require extraction before inserting generalized rules.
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
  ('PA','Pennsylvania Fish and Boat Commission','Pennsylvania Fishing Summary and 2027 Seasons, Sizes and Daily Limits','https://www.pa.gov/agencies/fishandboat/fishing/regulations','needs_review','Official 2027 season information is published, but the 2026-27 effective dates and the complete current summary/water exceptions must be reconciled before statewide rules are inserted.'),
  ('RI','Rhode Island Department of Environmental Management','Rhode Island Freshwater Fishing Regulations and 2026-2027 Season Updates','https://dem.ri.gov/natural-resources-bureau/fish-wildlife/rules-regulations','needs_review','Official season update confirms April 11, 2026-February 28, 2027 for freshwater fishing; the posted sizes/limits table shows a 2022 revision and needs confirmation against current rule text and special-water exceptions.'),
  ('SC','South Carolina Department of Natural Resources','2026-2027 South Carolina Hunting and Fishing Laws and Regulations','https://www.dnr.sc.gov/regulations.html','needs_review','Official 2026-27 guide is available; statewide freshwater size/possession tables and managed-water exceptions require current-guide extraction before inserting rules.'),
  ('SD','South Dakota Game, Fish and Parks','2026 South Dakota Fishing Handbook and Statewide Harvest and Length Limits','https://gfp.sd.gov/regulations/','verified','Official 2026 handbook. Statewide baseline only; fish management area, border-water and water-specific exceptions apply.'),
  ('TN','Tennessee Wildlife Resources Agency','2026-2027 Tennessee Fishing Guide and Statewide Creel and Length Limits','https://www.tn.gov/twra/fishing-regs.html','verified','Official 2026-27 guide and current statewide limits. Many waters have special exceptions; consult the named-water rules before relying on statewide baselines.')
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
  -- SOUTH DAKOTA: statewide harvest/length limits, 2026 handbook.
  ('SD','Walleye','walleye','statewide','2026 handbook year','2026 handbook year','4 (only 1 may be 20 inches or longer)','8',null::text,null::text,'Includes walleye, sauger and saugeye. Fisheries-area and border-water exceptions apply.',jsonb_build_object('daily_limit','4','possession_limit','8','length_rule','Only one 20 inches or longer'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Northern Pike','northern-pike','statewide','2026 handbook year','2026 handbook year','6','12',null::text,null::text,'Fisheries-area and border-water exceptions apply.',jsonb_build_object('daily_limit','6','possession_limit','12'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Rainbow Trout','rainbow-trout','statewide','2026 handbook year','2026 handbook year','5 combined trout, salmon and splake','10 combined',null::text,null::text,'Combined limit includes trout, salmon and splake. Water-specific exceptions apply.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Largemouth Bass','largemouth-bass','statewide','2026 handbook year','2026 handbook year','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit; water-specific exceptions apply.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Smallmouth Bass','smallmouth-bass','statewide','2026 handbook year','2026 handbook year','5 combined largemouth and smallmouth bass','10 combined',null::text,null::text,'Combined statewide limit; water-specific exceptions apply.',jsonb_build_object('daily_limit','5 combined','possession_limit','10 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Yellow Perch','yellow-perch','statewide','2026 handbook year','2026 handbook year','15','30',null::text,null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','15','possession_limit','30'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Crappie','crappie','statewide','2026 handbook year','2026 handbook year','15','30',null::text,null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','15','possession_limit','30'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Bluegill','bluegill','statewide','2026 handbook year','2026 handbook year','15 combined sunfish','30 combined',null::text,null::text,'Combined with green, pumpkinseed, redear and orangespotted sunfish. Water-specific exceptions apply.',jsonb_build_object('daily_limit','15 combined sunfish','possession_limit','30 combined'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Channel Catfish','channel-catfish','statewide','2026 handbook year','2026 handbook year','10 combined catfish; only 1 flathead may be 30 inches or longer','20 combined',null::text,null::text,'Combined catfish limit. Flathead length restriction and water-specific exceptions apply.',jsonb_build_object('daily_limit','10 combined catfish','possession_limit','20 combined','flathead_exception','Only one flathead catfish 30 inches or longer'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),
  ('SD','Muskellunge','muskellunge','statewide','2026 handbook year','2026 handbook year','Catch and release only',null::text,null::text,null::text,'Muskellunge and tiger muskie are catch-and-release only.',jsonb_build_object('harvest','Catch and release only'),'2026 South Dakota Fishing Handbook, Statewide Harvest and Length Limits'),

  -- TENNESSEE: 2026-27 statewide creel/length limits; named waters may differ.
  ('TN','Largemouth Bass','largemouth-bass','statewide','2026-2027 guide year','2026-2027 guide year','5 combined black bass',null::text,null::text,null::text,'Combined with smallmouth, spotted, Alabama and Coosa bass and hybrids. Numerous named-water exceptions apply.',jsonb_build_object('daily_limit','5 combined black bass'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Smallmouth Bass','smallmouth-bass','statewide','2026-2027 guide year','2026-2027 guide year','5 combined black bass',null::text,null::text,null::text,'Combined with largemouth, spotted, Alabama and Coosa bass and hybrids. Numerous named-water exceptions apply.',jsonb_build_object('daily_limit','5 combined black bass'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Crappie','crappie','statewide','2026-2027 guide year','2026-2027 guide year','15','30','10 inches',null::text,'Region 1 has a 30-fish daily limit with no statewide minimum length unless a specific water rule applies.',jsonb_build_object('daily_limit','15','possession_limit','30','minimum_length','10 inches','region_1_exception','30 daily; no minimum length unless water-specific rule'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Walleye','walleye','statewide','2026-2027 guide year','2026-2027 guide year','5','10','16 inches',null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','5','possession_limit','10','minimum_length','16 inches'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Sauger','sauger','statewide','2026-2027 guide year','2026-2027 guide year','10','20','15 inches',null::text,'Sauger/walleye hybrids share the limit. Water-specific exceptions apply.',jsonb_build_object('daily_limit','10','possession_limit','20','minimum_length','15 inches'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Rainbow Trout','rainbow-trout','statewide','2026-2027 guide year','2026-2027 guide year','7 combined trout species','14 combined',null::text,null::text,'All trout species combined; no statewide minimum length. Only 2 of the 7 may be lake trout. Special trout waters have separate rules.',jsonb_build_object('daily_limit','7 combined trout','possession_limit','14 combined','lake_trout_limit','Only 2 of 7 may be lake trout'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Muskellunge','muskellunge','statewide','2026-2027 guide year','2026-2027 guide year','1','2','36 inches',null::text,'Water-specific exceptions apply.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','36 inches'),'2026-27 TWRA Statewide Creel and Length Limits'),
  ('TN','Channel Catfish','channel-catfish','statewide','2026-2027 guide year','2026-2027 guide year','No harvest limit below 34 inches; only 1 catfish over 34 inches','No harvest limit below 34 inches; only 1 over 34 inches',null::text,'34 inches','Statewide rule covers catfish; local waters may have exceptions.',jsonb_build_object('daily_limit','No harvest limit below 34 inches','large_fish_limit','Only one catfish over 34 inches'),'2026-27 TWRA Statewide Creel and Length Limits')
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
where state_code in ('PA','RI','SC','SD','TN')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('PA','RI','SC','SD','TN') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;
