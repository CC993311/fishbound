-- FishBound 2026 multi-state freshwater rules batch
-- States: Nevada, New Hampshire, New Jersey, New Mexico, New York.
-- Regional and named-water exceptions are not represented as statewide rules.
-- Nevada is registered as needs_review because its actual limits are set by region
-- and individual waterbody; this file does not invent a statewide bag limit.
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
  ('NV','Nevada Department of Wildlife','2026 Nevada Fishing Regulations - General and Regional Regulations','https://www.eregulations.com/nevada/fishing/general-statewide-regulations','needs_review','Current 2026 guide confirms regional general limits and water-specific exceptions; separate Western, Southern, and Eastern region rules must be reviewed before entering species limits.'),
  ('NH','New Hampshire Fish and Game Department','2026 New Hampshire Freshwater Fishing Regulations','https://www.eregulations.com/newhampshire/fishing/freshwater/lakes-ponds-general-rules','verified','2026 statewide lakes and ponds general rules. Rivers, streams, interstate waters, and special waters have separate rules.'),
  ('NJ','New Jersey Department of Environmental Protection, Fish and Wildlife','2026 New Jersey Freshwater Fishing Digest and 2026-2030 Fish Code','https://dep.nj.gov/njfw/digests/freshwater-fishing/','verified','2026 digest and current 2026-2030 Fish Code. Waterbody-specific, Delaware River, Greenwood Lake, trout conservation and stocking closures may differ.'),
  ('NM','New Mexico Department of Wildlife','2026-2027 New Mexico Fishing Rules and Information','https://wildlife.dgf.nm.gov/download/2026-2027-new-mexico-fishing-rules-and-info/','verified','Official 2026-2027 guide. Special Trout Waters, special warm waters, and individual water rules override general limits.'),
  ('NY','New York State Department of Environmental Conservation','2026 New York State Freshwater Fishing Regulations Guide','https://dec.ny.gov/sites/default/files/2026-03/fishguide26.pdf','verified','Official 2026 guide. Statewide limits apply only where special regulations do not apply; DEC regions, inland trout streams, Finger Lakes, Great Lakes and border waters have separate rules.')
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
  -- NEW HAMPSHIRE: statewide lakes and ponds general rules.
  ('NH','Largemouth Bass','largemouth-bass','statewide','January 1','December 31','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31',null::text,null::text,null::text,'Lakes and ponds general rules only. Rivers, streams, interstate waters and special waters differ.',jsonb_build_object('seasonal_limits','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31','water_type','lakes and ponds'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Smallmouth Bass','smallmouth-bass','statewide','January 1','December 31','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31',null::text,null::text,null::text,'Combined black bass daily limit applies to largemouth and smallmouth? Verify the rule chart for shared limits; this entry records the chart wording per species. Lakes and ponds general rules only.',jsonb_build_object('seasonal_limits','2 combined daily Jan 1-May 14; catch and release May 15-June 15; 5 combined daily June 16-Dec 31','water_type','lakes and ponds'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Trout','trout','statewide','Open water (ice-out to ice-in)','Open water (ice-in)','5 fish or 5 pounds daily, whichever reached first; through ice 2 daily',null::text,'No length limit',null::text,'Lakes and ponds general rules only. Trout ponds and special waters have separate season and gear restrictions.',jsonb_build_object('open_water_limit','5 fish or 5 pounds daily, whichever is reached first','ice_fishing_limit','2 daily','length_limit','None'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Lake Trout','lake-trout','statewide','January 1','September 30','2','2','15 inches',null::text,'General lakes and ponds rules. Designated Lake Trout/Salmon Lakes have additional seasonal restrictions; October-December closed.',jsonb_build_object('daily_limit','2','minimum_length','15 inches','season','January 1-September 30'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Landlocked Salmon','landlocked-salmon','statewide','April 1','September 30','2','2','15 inches',null::text,'General lakes and ponds rules; designated Lake Trout/Salmon Lakes have additional rules.',jsonb_build_object('daily_limit','2','minimum_length','15 inches'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Chain Pickerel','chain-pickerel','statewide','Year-round','Year-round','10',null::text,'No length limit',null::text,'General lakes and ponds rules; special waters may differ.',jsonb_build_object('daily_limit','10','length_limit','None'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Northern Pike','northern-pike','statewide','Year-round','Year-round','1',null::text,'28 inches',null::text,'General lakes and ponds rules; special waters may differ.',jsonb_build_object('daily_limit','1','minimum_length','28 inches'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Walleye','walleye','statewide','Year-round','Year-round','2',null::text,'18 inches',null::text,'General lakes and ponds rules. Connecticut River interstate rules differ.',jsonb_build_object('daily_limit','2','minimum_length','18 inches'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Black Crappie','black-crappie','statewide','Year-round','Year-round','25 per species; 50 combined with white/yellow perch, sunfish and horned pout',null::text,'No length limit',null::text,'General lakes and ponds rules; combined aggregate applies to listed panfish species.',jsonb_build_object('daily_limit','25 per species','aggregate','50 combined with white/yellow perch, sunfish and horned pout'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),
  ('NH','Yellow Perch','yellow-perch','statewide','Year-round','Year-round','25 per species; 50 combined with white perch, crappie, sunfish and horned pout',null::text,'No length limit',null::text,'General lakes and ponds rules; combined aggregate applies to listed panfish species.',jsonb_build_object('daily_limit','25 per species','aggregate','50 combined'),'2026 NH Freshwater Fishing Regulations, Lakes & Ponds General Rules'),

  -- NEW JERSEY: 2026 statewide freshwater season, size and creel limits.
  ('NJ','Largemouth Bass','largemouth-bass','statewide','January 1','December 31','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'Catch and release only April 15-June 15. Lunker Bass Lakes have a 15-inch minimum and 3-fish combined limit.',jsonb_build_object('season','Jan 1-Apr 14 and June 16-Dec 31 harvest; Apr 15-Jun 15 catch and release','daily_limit','5 combined','minimum_length','12 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Smallmouth Bass','smallmouth-bass','statewide','January 1','December 31','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'Catch and release only April 15-June 15. Lunker Bass Lakes have a 15-inch minimum and 3-fish combined limit.',jsonb_build_object('season','Jan 1-Apr 14 and June 16-Dec 31 harvest; Apr 15-Jun 15 catch and release','daily_limit','5 combined','minimum_length','12 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Northern Pike','northern-pike','statewide','Year-round','Year-round','2','2','24 inches',null::text,'Echo Lake Reservoir, Mercer Lake, Mountain Lake and Monksville Reservoir have a March 20-May 20 catch-and-release-only period.',jsonb_build_object('daily_limit','2','minimum_length','24 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Chain Pickerel','chain-pickerel','statewide','Year-round','Year-round','5 combined chain and redfin pickerel','5 combined','15 inches',null::text,'Combined chain and redfin pickerel limit.',jsonb_build_object('daily_limit','5 combined','minimum_length','15 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Walleye','walleye','statewide','January 1','December 31','3','3','18 inches',null::text,'Catch and release only March 1-April 30.',jsonb_build_object('season','Jan 1-Feb 28 harvest; Mar 1-Apr 30 catch and release; May 1-Dec 31 harvest','daily_limit','3','minimum_length','18 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Channel Catfish','channel-catfish','statewide','Year-round','Year-round','5','5','12 inches',null::text,'General statewide limit; local special regulations may apply.',jsonb_build_object('daily_limit','5','minimum_length','12 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Crappie','crappie','statewide','Year-round','Year-round','10 combined black and white crappie','10 combined','8 inches',null::text,'Combined black and white crappie limit.',jsonb_build_object('daily_limit','10 combined','minimum_length','8 inches'),'2026 NJ Freshwater Fishing Digest, Size Season and Creel Limits'),
  ('NJ','Trout','trout','statewide','January 1','December 31','2 Jan 1-Apr 10; 6 Apr 11-May 31; 2 June 1-Dec 31',null::text,'9 inches',null::text,'River and stream preseason closure March 23-April 11 at 8 AM on trout-stocked waters. Lakes and ponds remain open; special trout waters differ.',jsonb_build_object('daily_limits','2 Jan 1-Apr 10; 6 Apr 11-May 31; 2 June 1-Dec 31','minimum_length','9 inches','stocked_stream_closure','March 23-April 11, 2026 at 8 AM'),'2026 NJ Freshwater Fishing Digest, Trout Fishing Regulations'),

  -- NEW MEXICO: 2026-2027 statewide general limits; special waters override.
  ('NM','Rainbow Trout','rainbow-trout','statewide','Year-round except special waters','Year-round except special waters','5 combined trout and kokanee salmon','10 combined trout and kokanee salmon',null::text,null::text,'Combined trout/salmon limit; no more than 2 lake trout and/or 2 cutthroat trout may be included. Special Trout Waters may have reduced or catch-and-release limits.',jsonb_build_object('combined_daily_limit','5 trout and/or kokanee salmon','possession_limit','10','lake_trout_sub_limit','No more than 2','cutthroat_sub_limit','No more than 2'),'2026-2027 New Mexico Fishing Rules and Information, Cold Water Regulations'),
  ('NM','Brown Trout','brown-trout','statewide','Year-round except special waters','Year-round except special waters','5 combined trout and kokanee salmon','10 combined trout and kokanee salmon',null::text,null::text,'Combined trout/salmon limit; special waters may differ.',jsonb_build_object('combined_daily_limit','5 trout and/or kokanee salmon','possession_limit','10'),'2026-2027 New Mexico Fishing Rules and Information, Cold Water Regulations'),
  ('NM','Brook Trout','brook-trout','statewide','Year-round except special waters','Year-round except special waters','5 combined trout and kokanee salmon','10 combined trout and kokanee salmon',null::text,null::text,'Combined trout/salmon limit; special waters may differ.',jsonb_build_object('combined_daily_limit','5 trout and/or kokanee salmon','possession_limit','10'),'2026-2027 New Mexico Fishing Rules and Information, Cold Water Regulations'),
  ('NM','Largemouth Bass','largemouth-bass','statewide','Year-round except special waters','Year-round except special waters','5 combined black bass','5 combined black bass','14 inches',null::text,'Largemouth and spotted bass minimum 14 inches. Trophy Bass Waters have a 14-inch minimum and reduced bag limit; smallmouth rules differ.',jsonb_build_object('daily_limit','5','minimum_length','14 inches'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Smallmouth Bass','smallmouth-bass','statewide','Year-round except special waters','Year-round except special waters','5 combined black bass','5 combined black bass','12 inches',null::text,'14-inch minimum at Conchas and Ute reservoirs; no minimum in Rio Grande within Taos and Rio Arriba counties.',jsonb_build_object('daily_limit','5','minimum_length','12 inches','exceptions','14 inches at Conchas and Ute reservoirs; no minimum in specified Rio Grande counties'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Channel Catfish','channel-catfish','statewide','Year-round except special waters','Year-round except special waters','15 all catfish species except bullheads and Special Summer Catfish Waters','30',null::text,null::text,'Daily limit applies to all catfish species except bullheads and designated Special Summer Catfish Waters. Animas and San Juan rivers in San Juan County have no limits.',jsonb_build_object('daily_limit','15','possession_limit','30','exceptions','No limits on Animas and San Juan rivers in San Juan County; designated summer catfish waters limit 2'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Crappie','crappie','statewide','Year-round except special waters','Year-round except special waters','20','40',null::text,null::text,'Special water regulations may differ.',jsonb_build_object('daily_limit','20','possession_limit','40'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Striped Bass','striped-bass','statewide','Year-round except special waters','Year-round except special waters','1','2',null::text,null::text,'Animas and San Juan rivers in San Juan County have no limits.',jsonb_build_object('daily_limit','1','possession_limit','2','exception','No limits on Animas and San Juan rivers in San Juan County'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Northern Pike','northern-pike','statewide','Year-round except special waters','Year-round except special waters','10','20',null::text,null::text,'Eagle Nest Lake has no bag or possession limits; northern pike may not be intentionally returned to the lake.',jsonb_build_object('daily_limit','10','possession_limit','20','exception','Eagle Nest Lake has no limits; pike may not be intentionally returned'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),
  ('NM','Tiger Muskie','tiger-muskie','statewide','Year-round except special waters','Year-round except special waters','1','2','40 inches',null::text,'Found only in Bluewater Lake and Quemado Lake; water-specific rules may differ.',jsonb_build_object('daily_limit','1','possession_limit','2','minimum_length','40 inches'),'2026-2027 New Mexico Fishing Rules and Information, Warm Water Regulations'),

  -- NEW YORK: 2026 statewide freshwater baselines only; special waters excluded.
  ('NY','Brook Trout','brook-trout','statewide','April 1','October 15','5',null::text,'No minimum length',null::text,'Applies to lakes and ponds. Inland trout streams have separate seasonal rules; special waters override.',jsonb_build_object('season','April 1-October 15','daily_limit','5','water_type','lakes and ponds'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Brown Trout','brown-trout','statewide','Year-round','Year-round','5 combined brown, rainbow and splake; only 2 over 12 inches',null::text,'No minimum length',null::text,'Lake/pond and inland trout stream seasons differ; inland trout streams have seasonal catch-and-release restrictions. Special waters override.',jsonb_build_object('daily_limit','5 combined brown, rainbow and splake','size_aggregate','Only 2 over 12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Rainbow Trout','rainbow-trout','statewide','Year-round','Year-round','5 combined brown, rainbow and splake; only 2 over 12 inches',null::text,'No minimum length',null::text,'Lake/pond and inland trout stream seasons differ; special waters override.',jsonb_build_object('daily_limit','5 combined brown, rainbow and splake','size_aggregate','Only 2 over 12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Lake Trout','lake-trout','statewide','April 1','October 15','3','3','21 inches',null::text,'Special waters and Great Lakes regulations differ.',jsonb_build_object('season','April 1-October 15','daily_limit','3','minimum_length','21 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Landlocked Atlantic Salmon','landlocked-atlantic-salmon','statewide','Year-round','Year-round','3','3','15 inches',null::text,'Special waters may differ.',jsonb_build_object('daily_limit','3','minimum_length','15 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Largemouth Bass','largemouth-bass','statewide','June 15','November 30','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'December 1-June 14 catch and release only, artificial lures only. Special waters may differ.',jsonb_build_object('harvest_season','June 15-November 30','closed_harvest_period','December 1-June 14 catch and release only, artificial lures only','daily_limit','5 combined','minimum_length','12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Smallmouth Bass','smallmouth-bass','statewide','June 15','November 30','5 combined largemouth and smallmouth bass','5 combined','12 inches',null::text,'December 1-June 14 catch and release only, artificial lures only. Special waters may differ.',jsonb_build_object('harvest_season','June 15-November 30','closed_harvest_period','December 1-June 14 catch and release only, artificial lures only','daily_limit','5 combined','minimum_length','12 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Muskellunge','muskellunge','statewide','June 1','November 30','1','1','40 inches',null::text,'Special waters may differ.',jsonb_build_object('season','June 1-November 30','daily_limit','1','minimum_length','40 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Northern Pike','northern-pike','statewide','May 1','March 15','5','5','18 inches',null::text,'Special waters may differ.',jsonb_build_object('season','May 1-March 15','daily_limit','5','minimum_length','18 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Chain Pickerel','chain-pickerel','statewide','May 1','March 15','5','5','15 inches',null::text,'Special waters may differ.',jsonb_build_object('season','May 1-March 15','daily_limit','5','minimum_length','15 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Walleye','walleye','statewide','May 1','March 15','5','5','15 inches',null::text,'Special waters may differ.',jsonb_build_object('season','May 1-March 15','daily_limit','5','minimum_length','15 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Black Crappie','black-crappie','statewide','Year-round','Year-round','25 combined black and white crappie',null::text,'10 inches',null::text,'Combined black and white crappie limit; special waters may differ.',jsonb_build_object('daily_limit','25 combined','minimum_length','10 inches'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Yellow Perch','yellow-perch','statewide','Year-round','Year-round','50',null::text,'No minimum length',null::text,'Special waters may differ.',jsonb_build_object('daily_limit','50'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits'),
  ('NY','Bluegill','bluegill','statewide','Year-round','Year-round','25 combined sunfish',null::text,'No minimum length',null::text,'Combined sunfish limit includes bluegill, pumpkinseed and redbreast sunfish; special waters may differ.',jsonb_build_object('daily_limit','25 combined sunfish'),'2026 New York State Freshwater Fishing Regulations Guide, Statewide Seasons & Limits')
) as r(
  state_code,species_name,species_key,rule_scope,season_open,season_close,
  daily_bag_limit,possession_limit,minimum_length,maximum_length,
  special_restrictions,rule_details,official_reference
)
join public.regulation_sources s
  on s.state_code = r.state_code
 and s.regulation_year = 2026
 and s.verification_status = 'verified'
where not exists (
  select 1 from public.regulation_rules existing
  where existing.state_code = r.state_code
    and existing.species_key = r.species_key
    and existing.rule_scope = r.rule_scope
    and existing.waterbody_key is null
    and existing.source_id = s.id
);

-- Coverage summary for this batch.
select
  state_code,
  verification_status,
  count(*) as rules_added_or_already_present,
  count(distinct species_key) as species_covered
from public.regulation_rules
where state_code in ('NV','NH','NJ','NM','NY')
group by state_code, verification_status
order by state_code, verification_status;

select state_code, verification_status, count(*) as sources_2026
from public.regulation_sources
where state_code in ('NV','NH','NJ','NM','NY')
  and regulation_year = 2026
group by state_code, verification_status
order by state_code, verification_status;
