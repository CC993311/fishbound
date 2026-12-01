-- FishBound 2026 special-water rules: verified starter coverage
-- Official special-water exceptions transcribed for Arizona and Michigan only.
-- This is NOT yet complete coverage of all 50 states or all named waters.
-- Safe to rerun: source records are reused and rule rows are checked before insert.
-- Sources:
-- Arizona: https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf
-- Michigan: https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf

do $$
declare
  v_source_id uuid;
begin
  -- ARIZONA special waters: limits and restrictions listed in the 2025-2026 booklet.
  select id into v_source_id
  from public.regulation_sources
  where state_code='AZ'
    and source_url='https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf'
    and regulation_year=2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,effective_from,effective_to,
      checked_at,source_type,verification_status,notes
    ) values (
      'AZ','Arizona Game and Fish Department','2025 & 2026 Fishing Regulations (January 2026 amendment)',
      'https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf',
      2026,'2025-01-01','2026-12-31',now(),'official','verified',
      'Official AZGFD special-water rules. Emergency and in-season updates may supersede the printed booklet.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,rule_scope,
    season_open,season_close,daily_bag_limit,minimum_length,gear_restrictions,special_restrictions,
    rule_details,official_reference,source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'AZ',r.species_name,r.species_key,r.waterbody_name,r.waterbody_key,r.waterbody_type,'waterbody',
    r.season_open,r.season_close,r.daily_bag_limit,r.minimum_length,r.gear_restrictions,r.special_restrictions,
    r.rule_details,r.reference,v_source_id,r.effective_from,r.effective_to,'verified',now()
  from (values
    ('Rainbow Trout','rainbow-trout','Chevelon Creek','chevelon-creek','creek',
      'Open year-round unless otherwise closed',null::text,'2 trout per day','No size limit listed',
      'Artificial flies and lures only',
      'Applies from the confluence with Willow Springs Creek to Chevelon Crossing, including Chevelon Canyon Lake.',
      jsonb_build_object('reach','From confluence with Willow Springs Creek to Chevelon Crossing, including Chevelon Canyon Lake','daily_limit','2 trout','gear','Artificial fly and lure only'),
      '2025 & 2026 Arizona Fishing Regulations, Special Regulations, Chevelon Creek entry, p. 10',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Brown Trout','brown-trout','Chevelon Creek','chevelon-creek','creek',
      'September 1 through March 31 for unlimited trout in the downstream reach',null::text,'Unlimited from Chevelon Crossing to the Little Colorado River during Sept. 1–March 31','No size limit listed',
      null::text,
      'The unlimited seasonal rule applies only from Chevelon Crossing to the Little Colorado River. Statewide trout bag limits apply there from April 1 through August 31.',
      jsonb_build_object('reach','From Chevelon Crossing to the Little Colorado River','seasonal_limit','Unlimited rainbow and brown trout Sept. 1–March 31','other_dates','Statewide trout daily bag limit applies April 1–August 31'),
      '2025 & 2026 Arizona Fishing Regulations, Special Regulations, Chevelon Creek entry, p. 10',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Rainbow Trout','rainbow-trout','Frye Mesa Reservoir','frye-mesa-reservoir','reservoir',
      'Open year-round unless otherwise closed',null::text,'2 trout per day in any combination','No size limit listed',
      null::text,'Special-water trout limit is two fish.',
      jsonb_build_object('daily_limit','2 trout in any combination'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Channel Catfish','channel-catfish','Dankworth Pond','dankworth-pond','pond',
      'Open year-round unless otherwise closed',null::text,'4 catfish per day in any combination','No size limit listed',
      null::text,'Special-water catfish limit is four fish.',
      jsonb_build_object('daily_limit','4 catfish in any combination'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Channel Catfish','channel-catfish','Parker Canyon Lake','parker-canyon-lake','lake',
      'Open year-round unless otherwise closed',null::text,'4 channel catfish per day','No size limit listed',
      null::text,'Special-water channel catfish limit is four fish.',
      jsonb_build_object('daily_limit','4 channel catfish'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date),
    ('Channel Catfish','channel-catfish','Roper Lake','roper-lake','lake',
      'Open year-round unless otherwise closed',null::text,'4 catfish per day in any combination','No size limit listed',
      null::text,'Special-water catfish limit is four fish.',
      jsonb_build_object('daily_limit','4 catfish in any combination'),
      '2025 & 2026 Arizona Fishing Regulations, Region 5 Special Water Regulations, p. 18',
      '2025-01-01'::date,'2026-12-31'::date)
  ) as r(species_name,species_key,waterbody_name,waterbody_key,waterbody_type,season_open,season_close,daily_bag_limit,minimum_length,gear_restrictions,special_restrictions,rule_details,reference,effective_from,effective_to)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='AZ' and x.species_key=r.species_key
      and x.rule_scope='waterbody' and x.waterbody_key=r.waterbody_key
      and x.source_id=v_source_id
  );

  -- MICHIGAN: Saginaw Bay / lower Saginaw River Walleye exception.
  select id into v_source_id
  from public.regulation_sources
  where state_code='MI'
    and source_url='https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf'
    and regulation_year=2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,effective_from,effective_to,
      checked_at,source_type,verification_status,notes
    ) values (
      'MI','Michigan Department of Natural Resources','2026 Michigan Fishing Regulations',
      'https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf',
      2026,'2026-04-01','2027-03-31',now(),'official','verified',
      'Official Michigan DNR 2026 digest; county, lake, and river exceptions may override general statewide rules.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,waterbody_name,waterbody_key,waterbody_type,rule_scope,
    season_open,daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,
    source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'MI',r.species_name,r.species_key,r.waterbody_name,r.waterbody_key,r.waterbody_type,'waterbody',
    r.season_open,r.daily_bag_limit,r.minimum_length,r.special_restrictions,r.rule_details,r.reference,
    v_source_id,'2026-04-01','2027-03-31','verified',now()
  from (values
    ('Walleye','walleye','Saginaw Bay and lower Saginaw River','saginaw-bay-lower-saginaw-river','bay/river',
      'Open all year','8 per day','13 inches',
      'Applies to Lake Huron waters of MH-4 including Saginaw Bay and lower Saginaw River, including tributaries, from the river mouth upstream to the West Center Street (Douglas G. Schenk) Bridge.',
      jsonb_build_object('area','Lake Huron waters of MH-4 including Saginaw Bay and lower Saginaw River and tributaries, from the river mouth upstream to West Center Street (Douglas G. Schenk) Bridge','daily_limit','8 walleye','minimum_length','13 inches','season','Open all year'),
      '2026 Michigan Fishing Regulations, Walleye Note 3, p. 13')
  ) as r(species_name,species_key,waterbody_name,waterbody_key,waterbody_type,season_open,daily_bag_limit,minimum_length,special_restrictions,rule_details,reference)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='MI' and x.species_key=r.species_key
      and x.rule_scope='waterbody' and x.waterbody_key=r.waterbody_key
      and x.source_id=v_source_id
  );
end $$;
