-- FishBound: Florida 2026-2027 statewide freshwater rules
-- Official source: Florida Fish and Wildlife Conservation Commission (FWC).
-- Current 2026-2027 guide; statewide freshwater baselines only.
-- Special waters, Fish Management Areas, Wildlife Management Areas, and emergency
-- changes may override these rules. Check the exact waterbody before fishing.
-- Safe to rerun: source is reused and duplicate rules are skipped.

do $$
declare
  v_source_id uuid;
begin
  if to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulation schema migrations first.';
  end if;

  select id into v_source_id
  from public.regulation_sources
  where state_code = 'FL'
    and source_url = 'https://myfwc.com/fishing/freshwater/regulations/general/'
    and regulation_year = 2027
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      effective_from, effective_to, checked_at, source_type,
      verification_status, notes
    ) values (
      'FL',
      'Florida Fish and Wildlife Conservation Commission',
      '2026-2027 Freshwater Fishing Regulations: General Statewide Bag and Length Limits',
      'https://myfwc.com/fishing/freshwater/regulations/general/',
      2027,
      '2026-07-01',
      '2027-06-30',
      now(),
      'official',
      'verified',
      'Official FWC 2026-2027 freshwater regulations. General statewide limits only; special waterbody, Fish Management Area, Wildlife Management Area, river-specific and emergency rules can override. General possession cap is two days bag limit.'
    )
    returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope,
    daily_bag_limit, possession_limit, minimum_length,
    maximum_length, special_restrictions, rule_details,
    official_reference, source_id, effective_from, effective_to,
    verification_status, verified_at
  )
  select
    'FL', r.species_name, r.species_key, 'statewide',
    r.daily_bag_limit, r.possession_limit, r.minimum_length,
    r.maximum_length, r.special_restrictions, r.rule_details,
    r.official_reference, v_source_id, '2026-07-01', '2027-06-30',
    'verified', now()
  from (values
    (
      'Largemouth Bass','largemouth-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      'No minimum length for largemouth bass',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish aggregate with Florida, Suwannee, spotted, Choctaw and shoal bass. Special river rules prohibit harvest of Suwannee bass in the specified Wakulla River reach and shoal bass in the Chipola River and its tributaries.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','length_rule','Only one fish may be 16 inches or longer; no minimum length for Florida or largemouth bass','special_waters','Wakulla River: Suwannee bass catch-and-release only. Chipola River and tributaries: shoal bass catch-and-release only.'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry and river-specific notes.'
    ),
    (
      'Spotted Bass','spotted-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      '12 inches',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish aggregate with Florida, largemouth, Suwannee, Choctaw and shoal bass. No spotted bass under 12 inches may be killed or possessed.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','minimum_length','12 inches','length_rule','Only one fish in the aggregate may be 16 inches or longer'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry.'
    ),
    (
      'Suwannee Bass','suwannee-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      '12 inches',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish black bass aggregate. No Suwannee bass under 12 inches may be killed or possessed. Wakulla River from Wakulla Springs headsprings downstream to the St. Marks River confluence is catch-and-release only.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','minimum_length','12 inches','Wakulla_River','No kill or possession; immediately release all Suwannee bass caught in the described reach'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry and Suwannee bass Wakulla River rule.'
    ),
    (
      'Shoal Bass','shoal-bass',
      '5 black bass per day in any combination',
      'No more than two days bag limit in possession',
      '12 inches',
      'Only one black bass in the daily aggregate may be 16 inches or longer',
      'Shares the five-fish black bass aggregate. No shoal bass under 12 inches may be killed or possessed. Chipola River and its tributaries are catch-and-release only for shoal bass.',
      jsonb_build_object('combined_group','Black bass: Florida, largemouth, Suwannee, spotted, Choctaw and shoal bass','daily_limit','5 total in any combination','minimum_length','12 inches','Chipola_River','No kill or possession in the Chipola River and its tributaries; immediately release all shoal bass caught'),
      'FWC General Statewide Bag and Length Limits; Black Bass entry and Shoal Bass Chipola River rule.'
    ),
    (
      'Bluegill','bluegill',
      '50 panfish per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'Shares the 50-fish aggregate with redear sunfish, flier, longear sunfish, mud sunfish, shadow bass, spotted sunfish, warmouth and redbreast sunfish. Special waters may differ.',
      jsonb_build_object('combined_group','Panfish including bluegill, redear sunfish, flier, longear, mud sunfish, shadow bass, spotted sunfish, warmouth and redbreast sunfish','daily_limit','50 total in aggregate','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Panfish entry.'
    ),
    (
      'Redear Sunfish','redear-sunfish',
      '50 panfish per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'Shares the 50-fish panfish aggregate with bluegill and the other listed panfish species. Special waters may differ.',
      jsonb_build_object('combined_group','Panfish including bluegill, redear sunfish, flier, longear, mud sunfish, shadow bass, spotted sunfish, warmouth and redbreast sunfish','daily_limit','50 total in aggregate','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Panfish entry.'
    ),
    (
      'Black Crappie','black-crappie',
      '25 crappie per day',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'The 25-fish statewide limit is for crappie (speckled perch); special waters may have different limits.',
      jsonb_build_object('daily_limit','25 crappie','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Crappie entry.'
    ),
    (
      'White Crappie','white-crappie',
      '25 crappie per day',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      null::text,
      'The 25-fish statewide limit is for crappie (speckled perch); special waters may have different limits.',
      jsonb_build_object('daily_limit','25 crappie','minimum_length','No statewide minimum'),
      'FWC General Statewide Bag and Length Limits; Crappie entry.'
    ),
    (
      'Striped Bass','striped-bass',
      '20 striped bass, white bass and sunshine bass per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length except specified river areas',
      'Only 6 fish in the aggregate may be 24 inches or longer',
      'Shares the 20-fish aggregate with white bass and sunshine bass. In the Suwannee River system north and west of the river and its tributaries, striped bass limit is 3 and each must be at least 18 inches. In the lower Ochlockonee River, limit is 3, only one may be 24 inches or longer, with no minimum length.',
      jsonb_build_object('combined_group','Striped bass, white bass and sunshine bass','daily_limit','20 total in aggregate','large_fish_limit','Only 6 may be 24 inches or longer','Suwannee_River','Striped bass: 3 daily, each at least 18 inches','lower_Ochlockonee_River','3 daily; only one may be 24 inches or longer; no minimum length'),
      'FWC General Statewide Bag and Length Limits; Striped Bass, White Bass and Sunshine Bass entry and river exceptions.'
    ),
    (
      'White Bass','white-bass',
      '20 striped bass, white bass and sunshine bass per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      'Only 6 fish in the aggregate may be 24 inches or longer',
      'Shares the 20-fish aggregate with striped bass and sunshine bass. River-specific striped bass restrictions apply to striped bass.',
      jsonb_build_object('combined_group','Striped bass, white bass and sunshine bass','daily_limit','20 total in aggregate','large_fish_limit','Only 6 may be 24 inches or longer'),
      'FWC General Statewide Bag and Length Limits; Striped Bass, White Bass and Sunshine Bass entry.'
    ),
    (
      'Sunshine Bass','sunshine-bass',
      '20 striped bass, white bass and sunshine bass per day in aggregate',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      'Only 6 fish in the aggregate may be 24 inches or longer',
      'Hybrid striped bass shares the 20-fish aggregate with striped bass and white bass.',
      jsonb_build_object('combined_group','Striped bass, white bass and sunshine bass','daily_limit','20 total in aggregate','large_fish_limit','Only 6 may be 24 inches or longer'),
      'FWC General Statewide Bag and Length Limits; Striped Bass, White Bass and Sunshine Bass entry.'
    ),
    (
      'Butterfly Peacock Bass','butterfly-peacock-bass',
      '2 per day',
      'No more than two days bag limit in possession',
      'No statewide minimum length',
      'Only one may be greater than 17 inches total length',
      'No person may kill or possess speckled peacock bass. Special waters may differ.',
      jsonb_build_object('daily_limit','2','maximum_size_sub_limit','Only one may be greater than 17 inches total length','speckled_peacock_bass','No kill or possession'),
      'FWC General Statewide Bag and Length Limits; Butterfly Peacock Bass entry.'
    ),
    (
      'American Eel','american-eel',
      '25 per day',
      'No more than two days bag limit in possession',
      '9 inches',
      null::text,
      'Recreational harvest minimum is 9 inches total length. Purchased bait eels from a licensed dealer are subject to a documented purchase exemption.',
      jsonb_build_object('daily_limit','25','minimum_length','9 inches total length','bait_exception','Purchased bait eels from a licensed dealer may be possessed above the recreational bag limit when purchase documentation is available'),
      'FWC General Statewide Bag and Length Limits; American Eel entry.'
    ),
    (
      'Alligator Gar','alligator-gar',
      'No recreational harvest; permit required for possession',
      'No recreational harvest; permit required for possession',
      'Not applicable',
      null::text,
      'Possession is prohibited without a scientific collector permit; fish must be released immediately.',
      jsonb_build_object('retention','Prohibited without a scientific collector permit','handling','Release immediately'),
      'FWC General Statewide Bag and Length Limits; Alligator Gar note.'
    ),
    (
      'Grass Carp','grass-carp',
      'No harvest without a permit',
      'No possession without a permit',
      'Not applicable',
      null::text,
      'Triploid grass carp may not be stocked or harvested without a permit.',
      jsonb_build_object('retention','Harvest prohibited without permit','stocking','Stocking prohibited without permit'),
      'FWC General Statewide Bag and Length Limits; Triploid Grass Carp note.'
    ),
    (
      'Gulf Sturgeon','gulf-sturgeon',
      'Protected; no recreational harvest',
      'Protected; no recreational possession',
      'Not applicable',
      null::text,
      'Florida sturgeon species are protected. Do not take or possess sturgeon; any inadvertently caught sturgeon must be released alive immediately.',
      jsonb_build_object('retention','Protected; no take or possession','handling','Immediately release alive if inadvertently caught'),
      'FWC General Statewide Bag and Length Limits; Sturgeon protection note.'
    ),
    (
      'Shortnose Sturgeon','shortnose-sturgeon',
      'Protected; no recreational harvest',
      'Protected; no recreational possession',
      'Not applicable',
      null::text,
      'Florida sturgeon species are protected. Do not take or possess sturgeon; any inadvertently caught sturgeon must be released alive immediately.',
      jsonb_build_object('retention','Protected; no take or possession','handling','Immediately release alive if inadvertently caught'),
      'FWC General Statewide Bag and Length Limits; Sturgeon protection note.'
    )
  ) as r(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,maximum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1
    from public.regulation_rules existing
    where existing.state_code = 'FL'
      and existing.species_key = r.species_key
      and existing.rule_scope = 'statewide'
      and existing.source_id = v_source_id
  );
end $$;

-- Validation: Florida freshwater rules inserted by this source.
select
  count(*) as florida_freshwater_rules,
  count(distinct species_key) as species_covered
from public.regulation_rules
where state_code = 'FL'
  and source_id = (
    select id from public.regulation_sources
    where state_code = 'FL'
      and source_url = 'https://myfwc.com/fishing/freshwater/regulations/general/'
      and regulation_year = 2027
    order by created_at desc
    limit 1
  )
  and verification_status = 'verified';
