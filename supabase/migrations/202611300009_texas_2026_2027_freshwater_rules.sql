-- FishBound: Texas 2026-2027 statewide freshwater rules
-- Official source: Texas Parks & Wildlife Department (TPWD), Outdoor Annual.
-- Effective September 1, 2026 through August 31, 2027.
-- This batch contains statewide freshwater baselines only. Named-water exceptions,
-- emergency closures, border waters, and federal waters must be checked separately.
-- Saltwater rules are intentionally handled in a separate batch.
-- Safe to rerun: source is reused and rule rows are checked before insertion.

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
  where state_code = 'TX'
    and source_url = 'https://tpwd.texas.gov/regulations/outdoor-annual/fishing/freshwater-fishing/bag-length-limits'
    and regulation_year = 2027
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      effective_from, effective_to, checked_at, source_type,
      verification_status, notes
    ) values (
      'TX',
      'Texas Parks and Wildlife Department',
      '2026-2027 Outdoor Annual: Freshwater Bag and Length Limits',
      'https://tpwd.texas.gov/regulations/outdoor-annual/fishing/freshwater-fishing/bag-length-limits',
      2027,
      '2026-09-01',
      '2027-08-31',
      now(),
      'official',
      'verified',
      'Official TPWD statewide freshwater bag and length limits. Statewide baselines only; named-water exceptions and special restrictions may override. Saltwater finfish caught in brackish or fresh Texas waters follow the saltwater limits.'
    )
    returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope,
    daily_bag_limit, possession_limit, minimum_length,
    special_restrictions, rule_details, official_reference,
    source_id, effective_from, effective_to,
    verification_status, verified_at
  )
  select
    'TX', r.species_name, r.species_key, 'statewide',
    r.daily_bag_limit, r.possession_limit, r.minimum_length,
    r.special_restrictions, r.rule_details, r.official_reference,
    v_source_id, '2026-09-01', '2027-08-31',
    'verified', now()
  from (values
    (
      'Largemouth Bass','largemouth-bass',
      '5 fish per day in a combined black bass group',
      'Twice the daily bag limit unless a water-specific rule differs',
      '14 inches',
      'Shares the 5-fish daily aggregate with smallmouth, Alabama, Guadalupe, and spotted bass. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Largemouth, smallmouth, Alabama, Guadalupe, and spotted bass','daily_limit','5 total in any combination','minimum_length','14 inches for largemouth bass','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Largemouth Bass entry.'
    ),
    (
      'Smallmouth Bass','smallmouth-bass',
      '5 fish per day in a combined black bass group',
      'Twice the daily bag limit unless a water-specific rule differs',
      '14 inches',
      'Shares the 5-fish daily aggregate with largemouth, Alabama, Guadalupe, and spotted bass. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Largemouth, smallmouth, Alabama, Guadalupe, and spotted bass','daily_limit','5 total in any combination','minimum_length','14 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Smallmouth Bass entry.'
    ),
    (
      'Spotted Bass','spotted-bass',
      '5 fish per day in a combined black bass group',
      'Twice the daily bag limit unless a water-specific rule differs',
      'No minimum length',
      'Shares the 5-fish daily aggregate with largemouth, smallmouth, Alabama, and Guadalupe bass. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Largemouth, smallmouth, Alabama, Guadalupe, and spotted bass','daily_limit','5 total in any combination','minimum_length','No minimum length listed','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Spotted, Guadalupe and Alabama Bass entry.'
    ),
    (
      'Striped Bass','striped-bass',
      '5 per day in any combination with hybrid striped bass',
      'Special possession-limit exception for Lake Texoma; otherwise generally twice the daily bag limit',
      '18 inches',
      'Special-water regulations may apply. Lake Texoma has a possession-limit exception.',
      jsonb_build_object('combined_group','Striped and hybrid striped bass','daily_limit','5 in any combination','minimum_length','18 inches','exceptions','Lake Texoma possession-limit exception; check current site-specific regulations'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Striped and Hybrid Striped Bass entry.'
    ),
    (
      'White Bass','white-bass',
      '25 per day',
      '50 unless a water-specific rule differs',
      '10 inches',
      'Special-water regulations may apply.',
      jsonb_build_object('daily_limit','25','minimum_length','10 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; White Bass entry.'
    ),
    (
      'Yellow Bass','yellow-bass',
      'No statewide daily bag limit',
      'No statewide numeric possession limit listed',
      'No minimum length',
      'No statewide bag or length limit listed for yellow bass.',
      jsonb_build_object('daily_limit','No limit listed','minimum_length','None'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Yellow Bass entry.'
    ),
    (
      'Channel Catfish','channel-catfish',
      '25 per day in combination with blue catfish and their hybrids/subspecies; no more than 10 may be 20 inches or longer',
      'Twice the statewide daily bag limit unless a water-specific rule differs',
      'No minimum length',
      'Shares the daily bag with blue catfish, their hybrids, and subspecies. Only 10 fish in the combined 25-fish bag may be 20 inches or longer. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Channel catfish, blue catfish, their hybrids and subspecies','daily_limit','25 combined; no more than 10 may be 20 inches or longer','minimum_length','No limit','possession_limit','Twice the statewide daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Channel and Blue Catfish entry.'
    ),
    (
      'Blue Catfish','blue-catfish',
      '25 per day in combination with channel catfish and their hybrids/subspecies; no more than 10 may be 20 inches or longer',
      'Twice the statewide daily bag limit unless a water-specific rule differs',
      'No minimum length',
      'Shares the daily bag with channel catfish, their hybrids, and subspecies. Only 10 fish in the combined 25-fish bag may be 20 inches or longer. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','Channel catfish, blue catfish, their hybrids and subspecies','daily_limit','25 combined; no more than 10 may be 20 inches or longer','minimum_length','No limit','possession_limit','Twice the statewide daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Channel and Blue Catfish entry.'
    ),
    (
      'Flathead Catfish','flathead-catfish',
      '5 per day',
      '10 unless a water-specific rule differs',
      '18 inches',
      'Special-water exceptions may apply.',
      jsonb_build_object('daily_limit','5','minimum_length','18 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Flathead Catfish entry.'
    ),
    (
      'White Crappie','white-crappie',
      '25 per day in combination with black crappie, hybrids, and subspecies',
      '50 unless a water-specific rule differs',
      '10 inches',
      'Shares the daily bag with black crappie, their hybrids, and subspecies. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','White and black crappie, their hybrids and subspecies','daily_limit','25 combined','minimum_length','10 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; White and Black Crappie entry.'
    ),
    (
      'Black Crappie','black-crappie',
      '25 per day in combination with white crappie, hybrids, and subspecies',
      '50 unless a water-specific rule differs',
      '10 inches',
      'Shares the daily bag with white crappie, their hybrids, and subspecies. Special-water exceptions may apply.',
      jsonb_build_object('combined_group','White and black crappie, their hybrids and subspecies','daily_limit','25 combined','minimum_length','10 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; White and Black Crappie entry.'
    ),
    (
      'Alligator Gar','alligator-gar',
      '1 per day',
      'Special possession-limit exception for Falcon International Reservoir; check current TPWD rule',
      'No minimum length',
      'Harvest must be reported to TPWD within 24 hours, except fish harvested from Falcon International Reservoir. Special spawning-area closures may apply. Fish taken with lawful archery equipment may not be released back into the water.',
      jsonb_build_object('daily_limit','1','minimum_length','None','reporting','Report harvest within 24 hours except Falcon International Reservoir','additional_restrictions','Temporary spawning-area closures may apply; fish taken with lawful archery equipment may not be released back into the water'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Alligator Gar special restrictions.'
    ),
    (
      'Paddlefish','paddlefish',
      'No harvest allowed',
      'No harvest allowed',
      'No harvest allowed',
      'No harvest is allowed.',
      jsonb_build_object('retention','No harvest allowed'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Paddlefish entry.'
    ),
    (
      'Rainbow Trout','rainbow-trout',
      '5 per day in combination with brown trout, their hybrids, and subspecies',
      '10 unless a water-specific rule differs',
      'No statewide minimum length',
      'Shares the daily bag with brown trout, their hybrids, and subspecies. Special-water regulations may apply.',
      jsonb_build_object('combined_group','Rainbow and brown trout, their hybrids and subspecies','daily_limit','5 combined','minimum_length','No statewide minimum','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Rainbow and Brown Trout entry.'
    ),
    (
      'Brown Trout','brown-trout',
      '5 per day in combination with rainbow trout, their hybrids, and subspecies',
      '10 unless a water-specific rule differs',
      'No statewide minimum length',
      'Shares the daily bag with rainbow trout, their hybrids, and subspecies. Special-water regulations may apply.',
      jsonb_build_object('combined_group','Rainbow and brown trout, their hybrids and subspecies','daily_limit','5 combined','minimum_length','No statewide minimum','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Rainbow and Brown Trout entry.'
    ),
    (
      'Walleye','walleye',
      '5 per day; only 2 may be shorter than 16 inches',
      '10 unless a water-specific rule differs',
      'No statewide minimum length; sublimit allows only 2 under 16 inches',
      'Special-water regulations may apply.',
      jsonb_build_object('daily_limit','5','under_16_inches','No more than 2 fish under 16 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Walleye entry.'
    ),
    (
      'Saugeye','saugeye',
      '5 per day; only 2 may be shorter than 16 inches',
      '10 unless a water-specific rule differs',
      'No statewide minimum length; sublimit allows only 2 under 16 inches',
      'Special-water regulations may apply.',
      jsonb_build_object('daily_limit','5','under_16_inches','No more than 2 fish under 16 inches','possession_limit','Twice the daily bag limit unless an exception applies'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Saugeye entry.'
    ),
    (
      'Bluegill','bluegill',
      'No statewide daily bag limit',
      'No statewide numeric possession limit listed',
      'No minimum length',
      'Included in the statewide sunfish group; no statewide bag or length limit is listed.',
      jsonb_build_object('daily_limit','No limit listed','minimum_length','None','group','Sunfish species including bluegill, redear, green, warmouth and longear'),
      'TPWD 2026-2027 Outdoor Annual, Freshwater Bag and Length Limits; Sunfish entry.'
    )
  ) as r(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1
    from public.regulation_rules existing
    where existing.state_code = 'TX'
      and existing.species_key = r.species_key
      and existing.rule_scope = 'statewide'
      and existing.source_id = v_source_id
  );
end $$;

-- Validation: Texas freshwater statewide rules inserted by this source.
select
  count(*) as texas_freshwater_rules,
  count(distinct species_key) as species_covered
from public.regulation_rules
where state_code = 'TX'
  and source_id = (
    select id from public.regulation_sources
    where state_code = 'TX'
      and source_url = 'https://tpwd.texas.gov/regulations/outdoor-annual/fishing/freshwater-fishing/bag-length-limits'
      and regulation_year = 2027
    order by created_at desc
    limit 1
  )
  and verification_status = 'verified';
