-- FishBound 2026 multi-state freshwater batch
-- States: Utah, Vermont, Virginia, Washington, West Virginia.
-- Utah, Virginia and West Virginia include verified statewide baseline rules from current official sources.
-- Vermont and Washington sources are registered for review only; their current waterbody/zone-specific
-- rules and live amendments require detailed extraction before generalized rules are inserted.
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
  ('UT','Utah Division of Wildlife Resources','2026 Utah Fishing Guidebook and current revisions','https://wildlife.utah.gov/guidebooks','verified','Official 2026.1 guidebook effective Jan. 1-Dec. 31, 2026, plus agency-posted revisions/emergency changes. Statewide limits are baselines; specific-water rules override them.'),
  ('VT','Vermont Fish and Wildlife Department','2026 Vermont Fishing Guide and updated fishing regulations','https://vtfishandwildlife.com/fish/fishing-regulations','needs_review','Official regulation portal and 2026 updates located. Online waterbody tool and water-specific exceptions need complete extraction before statewide species limits are entered.'),
  ('VA','Virginia Department of Wildlife Resources','2026 Freshwater Fishing in Virginia Digest and Creel/Length Limits','https://dwr.virginia.gov/fishing/regulations/','verified','Official 2026 freshwater digest and current creel/length tables. Statewide baselines only; listed rivers, lakes and trout waters have exceptions. Tidal/saltwater rules are managed separately.'),
  ('WA','Washington Department of Fish and Wildlife','2026-2027 Washington State Recreational Fishing Seasons and Regulations','https://wdfw.wa.gov/fishing/regulations','needs_review','Official pamphlet effective July 1, 2026-June 30, 2027. Freshwater rules are area/species specific and emergency updates can supersede the printed pamphlet; no generalized statewide species rules inserted.'),
  ('WV','West Virginia Division of Natural Resources','2026 West Virginia Fishing Regulations Summary','https://wvdnr.gov/fishing/fishing-regulations/','verified','Official 2026 summary effective Jan. 1, 2026. Statewide creel/size baselines only; special regulation waters and reciprocal border waters override or modify them.')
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
  -- UTAH: statewide daily limits from 2026 guidebook; specific-water rules override.
  ('UT','Black Crappie','black-crappie','statewide','January 1, 2026','December 31, 2026','50 combined black and white crappie',null::text,null::text,null::text,'Combined total with white crappie. Specific waters may have different limits.',jsonb_build_object('daily_limit','50 combined black and white crappie'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','White Crappie','white-crappie','statewide','January 1, 2026','December 31, 2026','50 combined black and white crappie',null::text,null::text,null::text,'Combined total with black crappie. Specific waters may have different limits.',jsonb_build_object('daily_limit','50 combined black and white crappie'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Bluegill','bluegill','statewide','January 1, 2026','December 31, 2026','50 combined bluegill and green sunfish',null::text,null::text,null::text,'Combined total with green sunfish. Specific waters may have different limits.',jsonb_build_object('daily_limit','50 combined bluegill and green sunfish'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Channel Catfish','channel-catfish','statewide','January 1, 2026','December 31, 2026','8',null::text,null::text,null::text,'Specific waters may have different limits.',jsonb_build_object('daily_limit','8'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Largemouth Bass','largemouth-bass','statewide','January 1, 2026','December 31, 2026','6 combined largemouth and smallmouth bass',null::text,null::text,null::text,'Combined total with smallmouth bass. Specific waters may have different limits.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Smallmouth Bass','smallmouth-bass','statewide','January 1, 2026','December 31, 2026','6 combined largemouth and smallmouth bass',null::text,null::text,null::text,'Combined total with largemouth bass. Specific waters may have different limits.',jsonb_build_object('daily_limit','6 combined largemouth and smallmouth bass'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Northern Pike','northern-pike','statewide','January 1, 2026','December 31, 2026','20; only 1 may be over 36 inches',null::text,null::text,null::text,'Only one may exceed 36 inches. Specific waters may have different limits.',jsonb_build_object('daily_limit','20','length_rule','Only 1 over 36 inches'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Rainbow Trout','rainbow-trout','statewide','January 1, 2026','December 31, 2026','4 combined trout, kokanee salmon and Arctic grayling',null::text,null::text,null::text,'Combined total includes trout, kokanee salmon and Arctic grayling. Kokanee may not be possessed statewide Sept. 10-Nov. 30. Specific waters may have different limits.',jsonb_build_object('daily_limit','4 combined trout/kokanee/Arctic grayling','kokanee_closure','No kokanee possession Sept. 10-Nov. 30'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),
  ('UT','Walleye','walleye','statewide','January 1, 2026','December 31, 2026','10; only 1 may be over 24 inches',null::text,null::text,null::text,'Only one may exceed 24 inches. Specific waters may have different limits.',jsonb_build_object('daily_limit','10','length_rule','Only 1 over 24 inches'),'2026 Utah Fishing Guidebook, Daily Limits, p. 7'),

  -- VIRGINIA: statewide freshwater creel/length baselines from 2026 digest.
  ('VA','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'5 combined largemouth and smallmouth bass',null::text,null::text,null::text,'No statewide length limit. Numerous listed lakes and rivers have special size/slot limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','statewide_length_limit','None'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'5 combined largemouth and smallmouth bass',null::text,null::text,null::text,'No statewide length limit. Numerous listed lakes and rivers have special size/slot limits.',jsonb_build_object('daily_limit','5 combined largemouth and smallmouth bass','statewide_length_limit','None'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Bluegill','bluegill','statewide',null::text,null::text,'50 combined bluegill and other sunfish',null::text,null::text,null::text,'Aggregate limit excludes crappie, rock bass and Roanoke bass. Some named waters have no daily limit.',jsonb_build_object('daily_limit','50 combined sunfish'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Crappie','crappie','statewide',null::text,null::text,'25 combined black and white crappie',null::text,null::text,null::text,'No statewide length limit. Some named waters have 9- or 10-inch minimums or different daily limits.',jsonb_build_object('daily_limit','25 combined black and white crappie','statewide_length_limit','None'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'6 combined trout',null::text,'7 inches',null::text,'Special stocked trout, heritage trout and other designated waters have separate seasons and limits.',jsonb_build_object('daily_limit','6 combined trout','minimum_length','7 inches','special_waters','Separate rules apply'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Channel Catfish','channel-catfish','statewide',null::text,null::text,'20 combined channel, white and flathead catfish',null::text,null::text,null::text,'Aggregate limit with white and flathead catfish. Rivers below the fall line may have no daily limit.',jsonb_build_object('daily_limit','20 combined channel/white/flathead catfish'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),
  ('VA','Walleye','walleye','statewide',null::text,null::text,'5 combined walleye and saugeye',null::text,'18 inches',null::text,'Claytor Lake and New River upstream to Fries Dam have a 2-fish limit and protected slot. Other waters may have exceptions.',jsonb_build_object('daily_limit','5 combined walleye and saugeye','minimum_length','18 inches','special_water_exception','Claytor Lake/New River upstream to Fries Dam: 2 daily; no fish 19-28 inches'),'2026 Virginia Freshwater Fishing & Boating Digest, Creel and Length Limits'),

  -- WEST VIRGINIA: statewide creel/size limits from 2026 official summary.
  ('WV','Largemouth Bass','largemouth-bass','statewide',null::text,null::text,'6 combined black bass', '12 combined black bass',null::text,null::text,'Combined with smallmouth and spotted bass. Special regulation waters include catch-and-release, slot and minimum-size areas.',jsonb_build_object('daily_limit','6 combined black bass','possession_limit','12 combined black bass'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Smallmouth Bass','smallmouth-bass','statewide',null::text,null::text,'6 combined black bass','12 combined black bass',null::text,null::text,'Combined with largemouth and spotted bass. Special regulation waters include catch-and-release, slot and minimum-size areas.',jsonb_build_object('daily_limit','6 combined black bass','possession_limit','12 combined black bass'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Rainbow Trout','rainbow-trout','statewide',null::text,null::text,'6 combined trout species','12 combined trout species',null::text,null::text,'Combined with golden rainbow, brook, tiger and brown trout. Special trout waters and reciprocal border waters may differ.',jsonb_build_object('daily_limit','6 combined trout','possession_limit','12 combined trout'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Brown Trout','brown-trout','statewide',null::text,null::text,'6 combined trout species','12 combined trout species',null::text,null::text,'Combined with rainbow, golden rainbow, brook and tiger trout. Special trout waters and reciprocal border waters may differ.',jsonb_build_object('daily_limit','6 combined trout','possession_limit','12 combined trout'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Muskellunge','muskellunge','statewide',null::text,null::text,'1','2','30 inches',null::text,'Special regulations may apply on listed waters.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','30 inches'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Northern Pike','northern-pike','statewide',null::text,null::text,'1','2','30 inches',null::text,'Special regulations may apply on listed waters.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','30 inches'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Chain Pickerel','chain-pickerel','statewide',null::text,null::text,'1','2',null::text,null::text,'Jennings Randolph Lake follows Maryland regulations.',jsonb_build_object('daily_limit','1','possession_limit','2'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1'),
  ('WV','Yellow Perch','yellow-perch','statewide',null::text,null::text,'30','60',null::text,null::text,'Cheat Lake daily creel limit is 15. Jennings Randolph Lake follows Maryland regulations.',jsonb_build_object('daily_limit','30','possession_limit','60','Cheat_Lake_exception','15 daily'),'2026 West Virginia Fishing Regulations Summary, Regulations Summary, p. 1')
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
where state_code in ('UT','VT','VA','WA','WV')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as source_count
from public.regulation_sources
where state_code in ('UT','VT','VA','WA','WV') and regulation_year=2026
group by state_code, verification_status
order by state_code, verification_status;
