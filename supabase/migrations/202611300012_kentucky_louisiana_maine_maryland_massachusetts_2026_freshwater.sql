-- FishBound five-state freshwater batch 012
-- States: Kentucky, Louisiana, Maine, Maryland, Massachusetts.
-- Verified records are based on current official agency regulations available
-- on 2026-11-30. Louisiana's surfaced booklet is the 2025 edition, so its
-- source is registered as needs_review and NO Louisiana rules are marked verified.
-- Maine has separate North/South zones; zone-specific limits are recorded as
-- region rows where needed. Waterbody-specific rules can always override.
-- Safe to rerun: source rows are reused and duplicate rules are skipped.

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
select v.state_code, v.agency_name, v.source_title, v.source_url,
       v.regulation_year, now(), 'official', v.verification_status, v.notes
from (values
  ('KY','Kentucky Department of Fish and Wildlife Resources','2026-2027 Kentucky Fishing and Boating Guide - Statewide Size and Daily Limits','https://fw.ky.gov/Fish/Pages/Species-Sizes-and-Limits.aspx',2027,'verified','Current KDFWR statewide limits page, checked against the 2026-2027 guide and October 2026 amendment notice. Special-regulation waters may differ.'),
  ('LA','Louisiana Department of Wildlife and Fisheries','2025 Louisiana Recreational Fishing Regulations - Freshwater','https://www.wlf.louisiana.gov/assets/Resources/Publications/Regulations/25LAFW.pdf',2025,'needs_review','This is the 2025 booklet surfaced by the official site, not confirmed as the current 2026 edition. Source registered for tracking only; no rules from this source are verified in this batch.'),
  ('ME','Maine Department of Inland Fisheries and Wildlife','2026 Open Water and Ice Fishing Laws - Statewide General Fishing Laws','https://www.maine.gov/ifw/docs/25-MDIFW-23-FISHING-LAWBOOK-2026.pdf',2026,'verified','Official 2026 lawbook. North and South zones have different seasons and bass limits; individual waters may have special laws.'),
  ('MD','Maryland Department of Natural Resources','2026 Freshwater Seasons, Sizes and Limits','https://www.eregulations.com/maryland/fishing/freshwater-seasons-sizes-limits/',2026,'verified','Official Maryland DNR regulation index links this 2026 summary. Last updated September 16, 2026. Summary is abridged; COMAR controls.'),
  ('MA','Massachusetts Division of Fisheries and Wildlife','2026 Freshwater Fishing Regulations','https://www.mass.gov/info-details/freshwater-fishing-regulations',2026,'verified','Current MassWildlife freshwater limits page checked 2026-11-30. Waterbody-specific and reservoir rules can differ.')
) as v(state_code,agency_name,source_title,source_url,regulation_year,verification_status,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code = v.state_code
    and s.source_url = v.source_url
    and s.regulation_year = v.regulation_year
);

insert into public.regulation_rules (
  state_code, species_name, species_key, rule_scope, waterbody_name,
  daily_bag_limit, possession_limit, minimum_length, maximum_length,
  season_open, season_close, special_restrictions, rule_details,
  official_reference, source_id, verification_status, verified_at
)
select
  r.state_code, r.species_name, r.species_key, r.rule_scope, r.waterbody_name,
  r.daily_bag_limit, r.possession_limit, r.minimum_length, r.maximum_length,
  r.season_open, r.season_close, r.special_restrictions, r.rule_details,
  r.official_reference, s.id, 'verified', now()
from (values
  -- KENTUCKY: general statewide limits. Black bass slot-water amendment
  -- effective Sept. 3, 2026 increases the aggregate daily limit on listed
  -- slot-limit lakes/streams; those water-specific rows are not generalized here.
  ('KY','Largemouth Bass','largemouth-bass','statewide',null::text,'6 black bass in aggregate','12 black bass in aggregate','12 inches',null::text,null::text,null::text,'Shares daily and possession limits with smallmouth, Kentucky spotted and Coosa bass. KDFWR October 2026 amendment increases black bass daily limit to 10 on designated slot-limit lakes/streams; consult current special-water rules.',jsonb_build_object('aggregate_group','Largemouth, smallmouth, Kentucky spotted and Coosa bass','daily_bag','6 in aggregate under statewide general table','possession','12 in aggregate','minimum_length','12 inches for largemouth','2026_amendment','10 daily on designated slot-limit waters effective 2026-09-03'),'KDFWR Statewide Size and Daily Limits; 2026 October regulation amendment'),
  ('KY','Smallmouth Bass','smallmouth-bass','statewide',null::text,'6 black bass in aggregate','12 black bass in aggregate','12 inches',null::text,null::text,null::text,'Shares daily and possession limits with largemouth, Kentucky spotted and Coosa bass. Special waters may set a higher minimum or slot limit.',jsonb_build_object('aggregate_group','Largemouth, smallmouth, Kentucky spotted and Coosa bass','daily_bag','6 in aggregate under statewide general table','possession','12 in aggregate','minimum_length','12 inches','2026_amendment','10 daily on designated slot-limit waters effective 2026-09-03'),'KDFWR Statewide Size and Daily Limits; 2026 October regulation amendment'),
  ('KY','Black Crappie','black-crappie','statewide',null::text,'20 black and white crappie in aggregate','40 black and white crappie in aggregate',null::text,null::text,null::text,null::text,'Some lakes have 10-inch minimum size limits or other special regulations.',jsonb_build_object('aggregate_group','Black and white crappie','daily_bag','20 in aggregate','possession','40 in aggregate','special_waters','Some lakes have 10-inch minimum size'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Walleye','walleye','statewide',null::text,'6 walleye, sauger and hybrids in aggregate','12 in aggregate','14 inches',null::text,null::text,null::text,'Some waters have slot limits or reduced daily limits.',jsonb_build_object('aggregate_group','Walleye, sauger and hybrids','daily_bag','6 in aggregate','possession','12 in aggregate','minimum_length','14 inches','special_waters','Some waters have slot limits and reduced limits'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Rainbow Trout','rainbow-trout','statewide',null::text,'8','16',null::text,null::text,null::text,null::text,'Cumberland River and other trout waters may have special regulations.',jsonb_build_object('daily_bag','8','possession','16','special_waters','Check special trout-water rules'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Brown Trout','brown-trout','statewide',null::text,'1','2','16 inches',null::text,null::text,null::text,'Special trout-water rules may differ.',jsonb_build_object('daily_bag','1','possession','2','minimum_length','16 inches'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Alligator Gar','alligator-gar','statewide',null::text,'Catch and release only','No harvest or possession',null::text,null::text,null::text,null::text,'Catch and release only.',jsonb_build_object('retention','Catch and release only'),'KDFWR Statewide Size and Daily Limits'),
  ('KY','Lake Sturgeon','lake-sturgeon','statewide',null::text,'Catch and release only','No harvest or possession',null::text,null::text,null::text,null::text,'Catch and release only.',jsonb_build_object('retention','Catch and release only'),'KDFWR Statewide Size and Daily Limits'),

  -- MAINE: statewide general-law lake/pond and river/stream limits are
  -- different; preserve the differences in the JSON rather than flattening.
  ('ME','Brook Trout','brook-trout','statewide',null::text,'5; South Zone lakes and ponds: 2','5; South Zone lakes and ponds: 2','6 inches',null::text,null::text,null::text,'Includes splake and Arctic char. North/South zones and individual waters have different seasons and special laws.',jsonb_build_object('daily_bag','5; only 2 from South Zone lakes and ponds','possession','Daily bag and possession same','minimum_length','6 inches','season_lakes_ponds','North Zone season varies; South Zone open year-round','season_rivers_streams','April 1-August 15 open water; August 16-September 30 artificial lures or flies only; October 1-March 31 closed','zones','North and South'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Brown Trout','brown-trout','statewide',null::text,'2','2','Lakes/ponds: 14 inches; rivers/streams: 6 inches','Rivers/streams: 25 inches',null::text,null::text,'Different minimum/maximum length rules apply between lakes/ponds and rivers/streams.',jsonb_build_object('daily_bag','2','possession','2','lake_pond_length','14 inches minimum','river_stream_length','6 inches minimum; 25 inches maximum','zones','General laws apply except special waters'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Rainbow Trout','rainbow-trout','statewide',null::text,'2','2','Lakes/ponds: 12 inches; rivers/streams: 6 inches',null::text,null::text,null::text,'Different minimum length rules apply between lakes/ponds and rivers/streams.',jsonb_build_object('daily_bag','2','possession','2','lake_pond_minimum','12 inches','river_stream_minimum','6 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Landlocked Salmon','landlocked-salmon','statewide',null::text,'2','2','14 inches','Rivers/streams: 25 inches maximum',null::text,null::text,'River/stream maximum length is 25 inches; some waters have special laws.',jsonb_build_object('daily_bag','2','possession','2','minimum_length','14 inches','river_stream_maximum','25 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Lake Trout','lake-trout','statewide',null::text,'2','2','18 inches',null::text,null::text,null::text,'Called togue in Maine. Individual waters may have special laws.',jsonb_build_object('daily_bag','2','possession','2','minimum_length','18 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Largemouth Bass','largemouth-bass','region','North Zone','Unlimited','Unlimited',null::text,null::text,null::text,null::text,'North Zone general-law lakes and ponds: unlimited bass. Special waters may differ.',jsonb_build_object('zone','North Zone','daily_bag','Unlimited','possession','Unlimited'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Smallmouth Bass','smallmouth-bass','region','North Zone','Unlimited','Unlimited',null::text,null::text,null::text,null::text,'North Zone general-law lakes and ponds: unlimited bass. Special waters may differ.',jsonb_build_object('zone','North Zone','daily_bag','Unlimited','possession','Unlimited'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Largemouth Bass','largemouth-bass','region','South Zone','2 largemouth and smallmouth bass in aggregate','2 largemouth and smallmouth bass in aggregate',null::text,null::text,null::text,null::text,'South Zone general-law lakes and ponds: 2 bass in aggregate; no minimum length, only one may exceed 14 inches.',jsonb_build_object('zone','South Zone','daily_bag','2 in aggregate','possession','2 in aggregate','length_rule','No minimum; only one may exceed 14 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),
  ('ME','Smallmouth Bass','smallmouth-bass','region','South Zone','2 largemouth and smallmouth bass in aggregate','2 largemouth and smallmouth bass in aggregate',null::text,null::text,null::text,null::text,'South Zone general-law lakes and ponds: 2 bass in aggregate; no minimum length, only one may exceed 14 inches.',jsonb_build_object('zone','South Zone','daily_bag','2 in aggregate','possession','2 in aggregate','length_rule','No minimum; only one may exceed 14 inches'),'Maine 2026 Open Water and Ice Fishing Laws, Statewide General Fishing Laws'),

  -- MARYLAND: 2026 nontidal freshwater summary updated September 16, 2026.
  ('MD','Largemouth Bass','largemouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','10 in aggregate','12 inches unless special regulations apply',null::text,'June 16','Last day of February','Nontidal waters. Catch and release permitted year-round. Special management areas may differ.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','possession','10 in aggregate','minimum_length','12 inches unless special regulations apply','open_season','June 16 through last day of February','catch_release','Permitted year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Smallmouth Bass','smallmouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','10 in aggregate','12 inches unless special regulations apply',null::text,'June 16','Last day of February','Nontidal waters. Catch and release permitted year-round. Special management areas may differ.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','possession','10 in aggregate','minimum_length','12 inches unless special regulations apply','open_season','June 16 through last day of February','catch_release','Permitted year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Channel Catfish','channel-catfish','statewide',null::text,'5','10',null::text,null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','5','possession','10','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Black Crappie','black-crappie','statewide',null::text,'15 black and white crappie in aggregate','30 in aggregate',null::text,null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Black and white crappie','daily_bag','15 in aggregate','possession','30 in aggregate','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Bluegill','bluegill','statewide',null::text,'15 sunfish in aggregate','30 in aggregate',null::text,null::text,'Year-round',null::text,'Includes bluegill and rock bass (commonly called redeye or goggle-eye) in the listed sunfish aggregate.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','Sunfish including bluegill and rock bass','daily_bag','15 in aggregate','possession','30 in aggregate','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Rainbow Trout','rainbow-trout','statewide',null::text,'2 trout of all species in aggregate','4 trout in aggregate',null::text,null::text,'Year-round',null::text,'Statewide nontidal limit; put-and-take and special trout management areas have different rules.',jsonb_build_object('water_type','Nontidal freshwater','aggregate_group','All trout species','daily_bag','2 in aggregate','possession','4 in aggregate','season','Year-round','special_waters','Put-and-take and special trout management areas differ'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Northern Pike','northern-pike','statewide',null::text,'2','4','30 inches',null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','2','possession','4','minimum_length','30 inches','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Chain Pickerel','chain-pickerel','statewide',null::text,'5','10','14 inches',null::text,'Year-round',null::text,'Nontidal waters.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','5','possession','10','minimum_length','14 inches','season','Year-round'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Walleye','walleye','statewide',null::text,'5','10','15 inches',null::text,'Year-round',null::text,'Deep Creek Lake and Youghiogheny River have seasonal closures and additional size/slot restrictions.',jsonb_build_object('water_type','Nontidal freshwater','daily_bag','5','possession','10','minimum_length','15 inches','special_waters','Deep Creek Lake: protected 18-21 inch slot; seasonal closures apply to Deep Creek Lake and a Youghiogheny River reach'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Yellow Perch','yellow-perch','region','Nontidal rivers and streams','5','10','9 inches',null::text,'Year-round',null::text,'2026 rule effective as shown in the September 16, 2026 update.',jsonb_build_object('water_type','Nontidal rivers and streams','daily_bag','5','possession','10','minimum_length','9 inches'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),
  ('MD','Yellow Perch','yellow-perch','region','Nontidal lakes and ponds','10','20',null::text,null::text,'Year-round',null::text,'2026 rule effective as shown in the September 16, 2026 update.',jsonb_build_object('water_type','Nontidal lakes and ponds','daily_bag','10','possession','20'),'Maryland 2026 Freshwater Seasons, Sizes and Limits'),

  -- MASSACHUSETTS: current MassWildlife statewide freshwater page.
  ('MA','Rainbow Trout','rainbow-trout','statewide',null::text,'6 trout in aggregate; no more than 3 brook, brown and tiger trout combined','No separate statewide possession limit stated on summary page',null::text,null::text,'January 1','December 31','Trout aggregate includes brook, brown, rainbow and tiger trout. Special waters have separate limits.',jsonb_build_object('aggregate_group','Brook, brown, rainbow and tiger trout','daily_bag','6 total','sub_limit','No more than 3 brook, brown and tiger trout combined','season','Year-round','special_waters','Housatonic River, South Pond, Quabbin and Wachusett have separate rules'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Brown Trout','brown-trout','statewide',null::text,'6 trout in aggregate; no more than 3 brook, brown and tiger trout combined','No separate statewide possession limit stated on summary page',null::text,null::text,'January 1','December 31','Shares statewide trout aggregate; no more than 3 brook, brown and tiger trout combined.',jsonb_build_object('aggregate_group','Brook, brown, rainbow and tiger trout','daily_bag','6 total','sub_limit','No more than 3 brook, brown and tiger trout combined','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Largemouth Bass','largemouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','No separate statewide possession limit stated on summary page','12 inches',null::text,'January 1','December 31','Shares black bass daily limit with smallmouth bass.',jsonb_build_object('aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','minimum_length','12 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Smallmouth Bass','smallmouth-bass','statewide',null::text,'5 largemouth and smallmouth bass in aggregate','No separate statewide possession limit stated on summary page','12 inches',null::text,'January 1','December 31','Shares black bass daily limit with largemouth bass.',jsonb_build_object('aggregate_group','Largemouth and smallmouth bass','daily_bag','5 in aggregate','minimum_length','12 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Chain Pickerel','chain-pickerel','statewide',null::text,'5','No separate statewide possession limit stated on summary page','15 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','5','minimum_length','15 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Northern Pike','northern-pike','statewide',null::text,'1','No separate statewide possession limit stated on summary page','28 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','1','minimum_length','28 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Walleye','walleye','statewide',null::text,'5','No separate statewide possession limit stated on summary page','14 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','5','minimum_length','14 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','American Eel','american-eel','statewide',null::text,'25','No separate statewide possession limit stated on summary page','9 inches',null::text,'January 1','December 31',null::text,jsonb_build_object('daily_bag','25','minimum_length','9 inches','season','Year-round'),'MassWildlife Freshwater Fishing Regulations'),
  ('MA','Sturgeon','sturgeon','statewide',null::text,'No possession; release immediately','No possession',null::text,null::text,'Year-round',null::text,'All sturgeon species are protected from possession; any caught must be immediately released.',jsonb_build_object('retention','No possession; immediate release required'),'MassWildlife Freshwater Fishing Regulations')
) as r(state_code,species_name,species_key,rule_scope,waterbody_name,daily_bag_limit,possession_limit,minimum_length,maximum_length,season_open,season_close,special_restrictions,rule_details,official_reference)
join public.regulation_sources s
  on s.state_code = r.state_code
 and s.verification_status = 'verified'
 and s.source_url = case r.state_code
   when 'KY' then 'https://fw.ky.gov/Fish/Pages/Species-Sizes-and-Limits.aspx'
   when 'ME' then 'https://www.maine.gov/ifw/docs/25-MDIFW-23-FISHING-LAWBOOK-2026.pdf'
   when 'MD' then 'https://www.eregulations.com/maryland/fishing/freshwater-seasons-sizes-limits/'
   when 'MA' then 'https://www.mass.gov/info-details/freshwater-fishing-regulations'
 end
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code = r.state_code
    and existing.species_key = r.species_key
    and existing.rule_scope = r.rule_scope
    and existing.waterbody_name is not distinct from r.waterbody_name
    and existing.source_id = s.id
);

-- Summary: Louisiana intentionally has no verified rules until a current
-- 2026-2027 official booklet is confirmed. Review its source status separately.
select
  s.state_code,
  s.verification_status as source_status,
  count(r.id) filter (where r.verification_status = 'verified') as verified_rules,
  count(distinct r.species_key) filter (where r.verification_status = 'verified') as species_covered
from public.regulation_sources s
left join public.regulation_rules r on r.source_id = s.id
where s.state_code in ('KY','LA','ME','MD','MA')
  and s.source_url in (
    'https://fw.ky.gov/Fish/Pages/Species-Sizes-and-Limits.aspx',
    'https://www.wlf.louisiana.gov/assets/Resources/Publications/Regulations/25LAFW.pdf',
    'https://www.maine.gov/ifw/docs/25-MDIFW-23-FISHING-LAWBOOK-2026.pdf',
    'https://www.eregulations.com/maryland/fishing/freshwater-seasons-sizes-limits/',
    'https://www.mass.gov/info-details/freshwater-fishing-regulations'
  )
group by s.state_code, s.verification_status
order by s.state_code;
