-- FishBound migration 020: Florida 2026 saltwater regional rules
-- Official FWC recreational rules checked 2026-11-30.
-- Scope: red drum, snook, and spotted seatrout by FWC management region.
-- Rerunnable: source and rule inserts are guarded against duplicates.
-- Other Florida species, local park rules, and additional exceptions are not covered here.

do $$
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run FishBound regulation migrations 001 and 019 first.';
  end if;
  if not exists (select 1 from public.regulation_states where state_code='FL') then
    raise exception 'Florida (FL) is missing from public.regulation_states.';
  end if;
  if not exists (
    select 1 from information_schema.columns
    where table_schema='public' and table_name='regulation_rules' and column_name='water_type'
  ) then
    raise exception 'Run migration 019 first to add regulation_rules.water_type.';
  end if;
end $$;

insert into public.regulation_sources
  (state_code,agency_name,source_title,source_url,regulation_year,checked_at,
   source_type,verification_status,notes)
select 'FL','Florida Fish and Wildlife Conservation Commission',
       v.source_title,v.source_url,2026,now(),'official','verified',v.notes
from (values
  ('2026 FWC recreational saltwater rules — red drum',
   'https://myfwc.com/fishing/saltwater/recreational/red-drum/',
   'Official FWC red drum page; regional harvest status, slot, person and vessel limits, and gear restrictions checked 2026-11-30.'),
  ('2026 FWC recreational saltwater rules — snook',
   'https://myfwc.com/fishing/saltwater/recreational/snook/',
   'Official FWC snook page; regional closed seasons, slot limits, bag limits, permit and gear requirements checked 2026-11-30.'),
  ('2026 FWC recreational saltwater rules — spotted seatrout',
   'https://myfwc.com/fishing/saltwater/recreational/spotted-seatrout/',
   'Official FWC spotted seatrout page; regional seasons, slot limits, over-slot allowance and bag limits checked 2026-11-30.')
) as v(source_title,source_url,notes)
where not exists (
  select 1 from public.regulation_sources s
  where s.state_code='FL' and s.regulation_year=2026
    and s.source_title=v.source_title and s.source_url=v.source_url
);

with rule_rows as (
  select *
  from (values
    -- RED DRUM (REDFISH): 9 FWC management regions
    ('red-drum','Red Drum','Panhandle Region','panhandle','Open year-round',null::text,'1 fish per person per day; 4 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Big Bend Region','big-bend','Open year-round',null::text,'1 fish per person per day; 4 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Tampa Bay Region','tampa-bay','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Sarasota Bay Region','sarasota-bay','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Charlotte Harbor Region','charlotte-harbor','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Southwest Region','southwest','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),
    ('red-drum','Red Drum','Southeast Region','southeast','Open year-round',null::text,'1 fish per person per day; 2 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Special Biscayne National Park rules apply. Spearing, snatch hooking, and multiple hooks with natural bait are prohibited.'),
    ('red-drum','Red Drum','Indian River Lagoon Region','indian-river-lagoon','Catch-and-release only',null::text,'0 retained; catch and release only',null::text,null::text,null::text,null::text,'Catch-and-release only','Harvest is prohibited in this management region.'),
    ('red-drum','Red Drum','Northeast Region','northeast','Open year-round',null::text,'1 fish per person per day; 4 fish vessel limit',null::text,'18 inches total length','27 inches total length','18–27 inches total length','Hook and line; cast nets','Spearing, snatch hooking, and multiple hooks with live or dead natural bait are prohibited. Fish must remain whole until landed ashore.'),

    -- SNOOK: rules apply in inland, state, and adjacent federal waters
    ('snook','Snook','Panhandle Region','panhandle','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Big Bend Region','big-bend','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Tampa Bay Region','tampa-bay','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Sarasota Bay Region','sarasota-bay','Open outside closed seasons','Closed Dec 1–end of February and May 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Charlotte Harbor Region','charlotte-harbor','Open outside closed seasons','Closed Dec 1–end of February and May 1–Sep 30','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Southwest Region','southwest','Open outside closed seasons','Closed Dec 1–end of February and May 1–Sep 30','1 fish per person per day',null::text,'28 inches total length','33 inches total length','28–33 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Southeast Region','southeast','Open outside closed seasons','Closed Dec 15–Jan 31 and Jun 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','32 inches total length','28–32 inches total length','Hook and line only','Snook permit and recreational fishing license required; special Biscayne National Park rules apply; no commercial harvest or sale.'),
    ('snook','Snook','Indian River Lagoon Region','indian-river-lagoon','Open outside closed seasons','Closed Dec 15–Jan 31 and Jun 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','32 inches total length','28–32 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),
    ('snook','Snook','Northeast Region','northeast','Open outside closed seasons','Closed Dec 15–Jan 31 and Jun 1–Aug 31','1 fish per person per day',null::text,'28 inches total length','32 inches total length','28–32 inches total length','Hook and line only','Snook permit and recreational fishing license required; no commercial harvest or sale; captain and crew may not retain a bag limit on a for-hire trip.'),

    -- SPOTTED SEATROUT: 9 FWC management regions
    ('spotted-seatrout','Spotted Seatrout','Panhandle Region','panhandle','Mar 1–Jan 31','Closed February','3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Big Bend Region','big-bend','Open year-round',null::text,'5 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Tampa Bay Region','tampa-bay','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Sarasota Bay Region','sarasota-bay','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Charlotte Harbor Region','charlotte-harbor','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Southwest Region','southwest','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Southeast Region','southeast','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','One fish over 19 inches may be included in the bag per vessel, or per shore angler. Special Biscayne National Park rules apply. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Indian River Lagoon Region','indian-river-lagoon','Jan 1–Oct 31','Closed Nov 1–Dec 31','2 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','No fish over 19 inches may be possessed. Multiple hooks with natural bait and snatching are prohibited.'),
    ('spotted-seatrout','Spotted Seatrout','Northeast Region','northeast','Open year-round',null::text,'3 fish per person per day',null::text,'15 inches total length','19 inches total length','15–19 inches total length','Hook and line; cast nets','No fish over 19 inches may be possessed. Multiple hooks with natural bait and snatching are prohibited.')
  ) as x(species_key,species_name,region_name,region_key,season_open,season_close,
         daily_bag_limit,possession_limit,minimum_length,maximum_length,slot_limit,
         gear_restrictions,special_restrictions)
)
insert into public.regulation_rules (
  state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,
  rule_scope,season_open,season_close,daily_bag_limit,possession_limit,
  minimum_length,maximum_length,slot_limit,gear_restrictions,special_restrictions,
  rule_details,official_reference,source_id,effective_from,effective_to,
  verification_status,verified_at,water_type
)
select
  'FL',r.species_name,r.species_key,r.region_name,r.region_key,'FWC management region',
  'region',r.season_open,r.season_close,r.daily_bag_limit,r.possession_limit,
  r.minimum_length,r.maximum_length,r.slot_limit,r.gear_restrictions,r.special_restrictions,
  jsonb_build_object(
    'management_region',r.region_name,
    'checked_on','2026-11-30',
    'jurisdiction_note',case when r.species_key='snook'
      then 'FWC states these snook rules apply in inland, state, and adjacent federal waters.'
      when r.species_key='spotted-seatrout'
      then 'FWC states these spotted seatrout rules apply in inland, state, and adjacent federal waters.'
      else 'Use FWC management-region boundaries; special park rules may also apply.'
    end
  ),
  case r.species_key
    when 'red-drum' then 'https://myfwc.com/fishing/saltwater/recreational/red-drum/'
    when 'snook' then 'https://myfwc.com/fishing/saltwater/recreational/snook/'
    else 'https://myfwc.com/fishing/saltwater/recreational/spotted-seatrout/'
  end,
  s.id,null::date,null::date,'verified',now(),'saltwater'
from rule_rows r
join public.regulation_sources s
  on s.state_code='FL' and s.regulation_year=2026
 and s.verification_status='verified'
 and s.source_url=case r.species_key
    when 'red-drum' then 'https://myfwc.com/fishing/saltwater/recreational/red-drum/'
    when 'snook' then 'https://myfwc.com/fishing/saltwater/recreational/snook/'
    else 'https://myfwc.com/fishing/saltwater/recreational/spotted-seatrout/'
 end
where not exists (
  select 1 from public.regulation_rules old
  where old.state_code='FL'
    and old.species_key=r.species_key
    and old.water_type='saltwater'
    and old.rule_scope='region'
    and old.waterbody_key=r.region_key
    and old.source_id=s.id
);

update public.regulation_program_coverage
set review_status='partially_verified',
    notes='Verified 2026 FWC regional saltwater rules entered for red drum, snook, and spotted seatrout. Other marine species, special park rules, and remaining exceptions still need coverage.',
    updated_at=now()
where jurisdiction_type='state' and jurisdiction_code='FL' and water_type='saltwater';

select
  state_code,water_type,verification_status,count(*) as rule_rows,
  count(distinct species_key) as species_covered,
  count(distinct waterbody_key) as management_regions
from public.regulation_rules
where state_code='FL' and water_type='saltwater'
group by state_code,water_type,verification_status
order by verification_status;

select species_name,count(*) as verified_region_rules
from public.regulation_rules
where state_code='FL' and water_type='saltwater'
  and verification_status='verified'
  and species_key in ('red-drum','snook','spotted-seatrout')
group by species_name
order by species_name;
