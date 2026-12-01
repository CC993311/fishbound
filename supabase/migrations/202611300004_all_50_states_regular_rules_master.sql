-- FishBound 2026 MASTER: VERIFIED REGULAR / STATEWIDE RULES
-- One consolidated SQL file. Run AFTER the FishBound regulations schema migrations.
-- This file preserves and consolidates the existing verified California, Alabama,
-- Arizona, and Michigan statewide/general rule batches. It does NOT claim that
-- all 50 states or all 116 guide species have complete rule coverage.
-- Other states remain without verified rule rows until their current official
-- publications are transcribed and checked. Do not infer missing limits.
-- Alaska's rules are region/water-specific and are in the separate special/region master.
-- Safe to rerun: included batches use source reuse and/or duplicate checks.
--
-- Existing starter migration 202611300002 is included below; do not run it separately
-- if you run this master file.
--
-- Official publication years: California 2026, Alabama 2026, Arizona 2025-2026
-- (January 2026 amendment), Michigan 2026-2027.
--
-- IMPORTANT: Emergency orders and named-water exceptions can override these baselines.

do $$
declare
  v_state_count integer;
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulations schema migrations first.';
  end if;
  select count(*) into v_state_count from public.regulation_states;
  if v_state_count <> 50 then
    raise exception 'Expected 50 states in regulation_states; found %.', v_state_count;
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260003_california_largemouth_baseline.sql
-- ============================================================================

-- FishBound: California largemouth bass statewide baseline
-- Source: CDFW 2026 Freshwater Sport Fishing Regulations booklet.
-- This inserts only the statewide baseline. Water-specific exceptions still need
-- their own verified records and must be checked in the official booklet.
-- Run once in Supabase SQL Editor.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = '2026 Freshwater Sport Fishing Regulations'
    and regulation_year = 2026
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      '2026 Freshwater Sport Fishing Regulations',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW 2026 freshwater regulations booklet. This source record supports the general statewide black bass baseline only; special-water exceptions must be checked separately.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code = 'CA'
      and species_key = 'largemouth-bass'
      and rule_scope = 'statewide'
      and source_id = v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, season_close, daily_bag_limit,
      minimum_length, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Largemouth Bass',
      'largemouth-bass',
      'statewide',
      'Open all year',
      null,
      '5 fish per day',
      '12 inches total length in lakes, reservoirs and the Sacramento–San Joaquin Delta; no general minimum in rivers, streams, canals and private ponds.',
      'Special regulations, closures, county/district rules and water-specific exceptions may override the statewide baseline. Check the exact water in the current CDFW booklet before keeping fish.',
      jsonb_build_object(
        'applies_under', 'California black bass regulations (includes largemouth bass)',
        'lakes_reservoirs_delta', jsonb_build_object(
          'season', 'Open all year unless a special closure applies',
          'daily_bag_limit', '5 fish',
          'minimum_length', '12 inches total length'
        ),
        'rivers_streams_canals_private_ponds', jsonb_build_object(
          'season', 'Open all year unless a special closure applies',
          'daily_bag_limit', '5 fish',
          'minimum_length', 'No general minimum size'
        ),
        'important', 'This is the statewide baseline only. Special waters and local exceptions can have different seasons, bag limits or size limits.'
      ),
      'California Code of Regulations, Title 14, Section 5.00; CDFW 2026 Freshwater Sport Fishing Regulations booklet.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260004_california_rainbow_trout.sql
-- ============================================================================

-- FishBound: California rainbow trout statewide guidance baseline
-- Source: official CDFW 2026 trout-season announcement.
-- This is general guidance only; seasons, size limits and exceptions vary by water.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW: Get Hooked — Trout Season 2026'
    and regulation_year = 2026
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW: Get Hooked — Trout Season 2026',
      'https://wildlife.ca.gov/News/Archive/get-hooked-trout-season-2026',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW announcement says most lakes, rivers and streams have a 5-trout daily limit and 10-trout possession limit. It explicitly warns that seasons, size limits, bag limits and gear restrictions differ by water and anglers should check the 2026 Freshwater Sport Fishing Regulations.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1
    from public.regulation_rules
    where state_code = 'CA'
      and species_key = 'rainbow-trout'
      and rule_scope = 'statewide'
      and source_id = v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      minimum_length, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Rainbow Trout',
      'rainbow-trout',
      'statewide',
      'Varies by waterbody; check local regulations',
      'Most lakes, rivers and streams: 5 trout per day; exceptions apply',
      'Most lakes, rivers and streams: 10 trout; exceptions apply',
      'Varies by waterbody',
      'CDFW states that seasons, daily bag limits, possession limits, minimum and maximum size limits, and gear restrictions can differ by water. Check the exact waterbody in the current CDFW Freshwater Sport Fishing Regulations before fishing.',
      jsonb_build_object(
        'coverage_note', 'General trout guidance for most California lakes, rivers and streams; not a guarantee for every water.',
        'daily_bag_limit_note', '5 trout per day on most waters; exceptions apply.',
        'possession_limit_note', '10 trout on most waters; exceptions apply.',
        'season_note', 'Opening and closing dates vary by waterbody.',
        'size_note', 'Minimum and maximum size limits vary by waterbody.'
      ),
      'CDFW 2026 trout-season announcement; see the current Freshwater Sport Fishing Regulations for water-specific rules.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260005_california_species_batch_1.sql
-- ============================================================================

-- FishBound: California freshwater species batch 1
-- Source: CDFW 2026 Freshwater Sport Fishing Regulations, updated 2026-07-10.
-- Covers statewide baselines only. Water/district exceptions are called out in each record.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = '2026 Freshwater Sport Fishing Regulations'
    and regulation_year = 2026
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      '2026 Freshwater Sport Fishing Regulations',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW 2026 freshwater regulations booklet, updated July 10, 2026. This batch contains statewide species baselines and notes known district/water exceptions.'
    )
    returning id into v_source_id;
  end if;

  -- Smallmouth and spotted bass are included in California's black bass rules.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='smallmouth-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Smallmouth Bass','smallmouth-bass','statewide','Open all year','5 fish per day',
      '12 inches total length in lakes, reservoirs and the Sacramento–San Joaquin Delta; no general minimum in rivers, streams, canals and private ponds.',
      'California black bass rules include smallmouth bass. Special waters may have different size limits, catch-and-release rules, or closures.',
      jsonb_build_object(
        'lakes_reservoirs_delta',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','12 inches total length'),
        'rivers_streams_canals_private_ponds',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','No general minimum size'),
        'important','Special black bass regulations and water-specific exceptions may override this statewide baseline. Check the exact water in the current CDFW booklet.'
      ),
      'California Code of Regulations, Title 14, Section 5.00; 2026 CDFW Freshwater Sport Fishing Regulations, page 26.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='spotted-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Spotted Bass','spotted-bass','statewide','Open all year','5 fish per day',
      '12 inches total length in lakes, reservoirs and the Sacramento–San Joaquin Delta; no general minimum in rivers, streams, canals and private ponds.',
      'California black bass rules include spotted bass. Special waters may have different size limits, catch-and-release rules, or closures.',
      jsonb_build_object(
        'lakes_reservoirs_delta',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','12 inches total length'),
        'rivers_streams_canals_private_ponds',jsonb_build_object('season','Open all year unless a special closure applies','daily_bag_limit','5 fish','minimum_length','No general minimum size'),
        'important','Special black bass regulations and water-specific exceptions may override this statewide baseline. Check the exact water in the current CDFW booklet.'
      ),
      'California Code of Regulations, Title 14, Section 5.00; 2026 CDFW Freshwater Sport Fishing Regulations, page 26.',
      v_source_id,'verified',now()
    );
  end if;

  -- Channel and blue catfish are covered by the same Catfish and Bullheads rule.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='channel-catfish' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      special_restrictions,rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Channel Catfish','channel-catfish','statewide','Open all year except special closures',
      'No statewide numeric limit; district and water exceptions apply',
      'Some districts and named waters have specific limits. Examples include a 10-fish limit in the Colorado River District and Southern District, with lower limits on certain named lakes.',
      jsonb_build_object(
        'general_rule','Open all year except closures; no general numeric limit for catfish.',
        'regional_exceptions','The Colorado River District and Southern District have 10-fish limits in specified waters. Multiple named lakes and counties have different limits.',
        'important','The exact waterbody and district must be checked before relying on a limit.'
      ),
      'California Code of Regulations, Title 14, Section 5.15; 2026 CDFW Freshwater Sport Fishing Regulations, pages 27–28.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='blue-catfish' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      special_restrictions,rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Blue Catfish','blue-catfish','statewide','Open all year except special closures',
      'No statewide numeric limit; district and water exceptions apply',
      'Blue catfish are included in California''s Catfish and Bullheads rule. Some districts and named waters have specific limits.',
      jsonb_build_object(
        'general_rule','Open all year except closures; no general numeric limit for catfish.',
        'regional_exceptions','The Colorado River District and Southern District have 10-fish limits in specified waters. Multiple named lakes and counties have different limits.',
        'important','The exact waterbody and district must be checked before relying on a limit.'
      ),
      'California Code of Regulations, Title 14, Section 5.15; 2026 CDFW Freshwater Sport Fishing Regulations, pages 27–28.',
      v_source_id,'verified',now()
    );
  end if;

  -- Crappie and bluegill share one combined bag limit with all sunfish and crappie.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='black-crappie' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Black Crappie','black-crappie','statewide','Open all year except district or special closures',
      '25 sunfish and crappie combined per day',
      'No general size limit',
      'The 25-fish limit is shared across all sunfish and crappie species, not 25 of each species. Barrett and Upper Otay Lakes have a zero bag limit; Hodges and El Capitan Lakes have a 10-inch minimum for crappie.',
      jsonb_build_object('combined_limit','25 sunfish and crappie of all species combined','size_limit','No general size limit','exceptions','Barrett and Upper Otay Lakes: zero bag limit for all species. Hodges and El Capitan Lakes: crappie minimum 10 inches total length.','season','All year except district or special closures.'),
      'California Code of Regulations, Title 14, Section 5.82; 2026 CDFW Freshwater Sport Fishing Regulations, page 33.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='white-crappie' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','White Crappie','white-crappie','statewide','Open all year except district or special closures',
      '25 sunfish and crappie combined per day',
      'No general size limit',
      'The 25-fish limit is shared across all sunfish and crappie species, not 25 of each species. Barrett and Upper Otay Lakes have a zero bag limit; Hodges and El Capitan Lakes have a 10-inch minimum for crappie.',
      jsonb_build_object('combined_limit','25 sunfish and crappie of all species combined','size_limit','No general size limit','exceptions','Barrett and Upper Otay Lakes: zero bag limit for all species. Hodges and El Capitan Lakes: crappie minimum 10 inches total length.','season','All year except district or special closures.'),
      'California Code of Regulations, Title 14, Section 5.82; 2026 CDFW Freshwater Sport Fishing Regulations, page 33.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='bluegill' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Bluegill','bluegill','statewide','Open all year except district or special closures',
      '25 sunfish and crappie combined per day',
      'No general size limit',
      'Bluegill share the combined 25-fish limit with all sunfish and crappie species. Barrett and Upper Otay Lakes have a zero bag limit.',
      jsonb_build_object('combined_limit','25 sunfish and crappie of all species combined','size_limit','No general size limit','exceptions','Barrett and Upper Otay Lakes: zero bag limit for all species.','season','All year except district or special closures.'),
      'California Code of Regulations, Title 14, Section 5.82; 2026 CDFW Freshwater Sport Fishing Regulations, page 33.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='striped-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Striped Bass','striped-bass','statewide','Open all year except special closures',
      '2 fish per day',
      '18 inches total length',
      'The Colorado River District, Southern District, and New Hogan, San Antonio, and Santa Margarita Lakes have a 10-fish limit with no minimum size. Striped bass hybrids with white bass are treated as striped bass.',
      jsonb_build_object('general_rule','2 fish per day; 18-inch minimum total length.','exceptions','Colorado River District, Southern District, New Hogan Lake, San Antonio Lake, and Santa Margarita Lake: 10 fish per day with no size limit.','hybrids','Striped bass hybrids with white bass are regulated as striped bass.'),
      'California Code of Regulations, Title 14, Section 5.75; 2026 CDFW Freshwater Sport Fishing Regulations, page 31.',
      v_source_id,'verified',now()
    );
  end if;

  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='hybrid-striped-bass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      minimum_length,special_restrictions,rule_details,official_reference,
      source_id,verification_status,verified_at
    ) values (
      'CA','Hybrid Striped Bass','hybrid-striped-bass','statewide','Open all year except special closures',
      '2 fish per day',
      '18 inches total length',
      'California treats striped bass hybrids with white bass as striped bass. The Colorado River District, Southern District, and New Hogan, San Antonio, and Santa Margarita Lakes have a 10-fish limit with no minimum size.',
      jsonb_build_object('general_rule','2 fish per day; 18-inch minimum total length.','exceptions','Colorado River District, Southern District, New Hogan Lake, San Antonio Lake, and Santa Margarita Lake: 10 fish per day with no size limit.','classification','Striped bass hybrids with white bass are regulated as striped bass.'),
      'California Code of Regulations, Title 14, Section 5.75; 2026 CDFW Freshwater Sport Fishing Regulations, page 31.',
      v_source_id,'verified',now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260006_california_species_batch_2.sql
-- ============================================================================

-- FishBound: California freshwater species batch 2
-- Based on current California Code of Regulations, Title 14, §§ 1.77, 5.15, 5.65, 5.82 and 5.90.
-- Rules below are statewide category rules; named-water and district exceptions are called out.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
  v_species text;
  v_key text;
  v_names text[] := array[
    'Pumpkinseed','pumpkinseed',
    'Redear Sunfish','redear-sunfish',
    'Green Sunfish','green-sunfish',
    'Warmouth','warmouth',
    'Black Bullhead','black-bullhead',
    'Brown Bullhead','brown-bullhead',
    'Flathead Catfish','flathead-catfish',
    'Yellow Bullhead','yellow-bullhead',
    'American Shad','american-shad',
    'White Bass','white-bass'
  ];
  i integer;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'California Code of Regulations, Title 14 — Inland Species Rules (2026)'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Fish and Game Commission / California Department of Fish and Wildlife',
      'California Code of Regulations, Title 14 — Inland Species Rules (2026)',
      'https://wildlife.ca.gov/Regulations/Fishing',
      2026,
      now(),
      'official',
      'verified',
      'Current California inland species provisions: §§ 1.77, 5.15, 5.65, 5.82 and 5.90. Rules are statewide baselines and do not replace district or water-specific exceptions.'
    )
    returning id into v_source_id;
  end if;

  -- Sunfish are expressly defined to include pumpkinseed, redear sunfish,
  -- green sunfish and warmouth; § 5.82 gives one combined limit for sunfish
  -- and crappie of all species.
  for i in 1..4 loop
    v_species := v_names[(i * 2) - 1];
    v_key := v_names[i * 2];
    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA' and species_key=v_key
        and rule_scope='statewide' and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,minimum_length,special_restrictions,
        rule_details,official_reference,source_id,verification_status,verified_at
      ) values (
        'CA',v_species,v_key,'statewide',
        'Open all year except closures listed under district or special regulations',
        '25 sunfish and crappie combined per day',
        'No general size limit',
        'The 25-fish limit is combined across all sunfish and crappie species, not 25 of each species. Barrett and Upper Otay Lakes in San Diego County have a zero bag limit for all species. Hodges and El Capitan Lakes have a 10-inch total-length minimum for crappie.',
        jsonb_build_object(
          'combined_daily_limit','25 sunfish and crappie of all species combined',
          'general_size_limit','No size limit',
          'water_exceptions','Barrett and Upper Otay Lakes (San Diego County): zero bag limit for all species. Hodges and El Capitan Lakes (San Diego County): crappie minimum 10 inches total length.',
          'season','Open all year except closures listed under district or special regulations.',
          'classification','California defines sunfish to include bluegill, green sunfish, redear sunfish, pumpkinseed, warmouth and Sacramento perch.'
        ),
        'California Code of Regulations, Title 14, §§ 1.77 and 5.82.',
        v_source_id,'verified',now()
      );
    end if;
  end loop;

  -- Catfish and bullheads: statewide open season with no general numeric
  -- limit, subject to the extensive exceptions listed in § 5.15.
  for i in 5..8 loop
    v_species := v_names[(i * 2) - 1];
    v_key := v_names[i * 2];
    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA' and species_key=v_key
        and rule_scope='statewide' and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,special_restrictions,rule_details,
        official_reference,source_id,verification_status,verified_at
      ) values (
        'CA',v_species,v_key,'statewide',
        'Open all year except closures listed under special regulations',
        'No statewide numeric limit; district and water exceptions apply',
        'California § 5.15 sets no general numeric limit for bullheads or other catfish, but lists many district and named-water exceptions. Check the exact waterbody before keeping fish.',
        jsonb_build_object(
          'general_rule','Bullheads: no limit. Other catfish: no limit except the waters and bag limits listed in § 5.15.',
          'water_exceptions','The regulation lists district-wide and named-water limits, including 10-fish and 5-fish limits in specified waters. This statewide entry does not replace those exceptions.',
          'season','Open all year except closures listed under special regulations.',
          'important','Check the complete current § 5.15 table for the exact waterbody.'
        ),
        'California Code of Regulations, Title 14, § 5.15.',
        v_source_id,'verified',now()
      );
    end if;
  end loop;

  -- American shad.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='american-shad'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,
      daily_bag_limit,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','American Shad','american-shad','statewide',
      'Open all year except closures listed under special regulations',
      '25 fish per day',
      'Shad may be taken only by angling, except that a dip net may be used in the Valley District.',
      jsonb_build_object(
        'daily_limit','25 fish',
        'methods_of_take','Angling only, except a dip net may be used in the Valley District.',
        'season','Open all year except closures listed under special regulations.'
      ),
      'California Code of Regulations, Title 14, § 5.65.',
      v_source_id,'verified',now()
    );
  end if;

  -- White bass.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='white-bass'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,
      daily_bag_limit,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','White Bass','white-bass','statewide',
      'Open all year',
      'No limit',
      'Live white bass may not be possessed or transported. Except at Lake Nacimiento, any white bass taken must immediately be killed by removing the head or cutting through the gills. At Lake Nacimiento, fish must immediately be released into the water or killed in that manner.',
      jsonb_build_object(
        'daily_limit','No limit',
        'live_fish_rule','No live white bass may be possessed or transported.',
        'general_handling_rule','Any white bass taken must immediately be killed by removing the head or cutting through the gills.',
        'lake_nacimiento_exception','At Lake Nacimiento (San Luis Obispo County), any white bass taken must immediately be released into the water or killed by removing the head or cutting through the gills.',
        'season','Open all year.'
      ),
      'California Code of Regulations, Title 14, § 5.90.',
      v_source_id,'verified',now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260007_california_sturgeon_rules.sql
-- ============================================================================

-- FishBound: California sturgeon regulations batch
-- Source: California Department of Fish and Wildlife, Sturgeon Report Card and Regulations.
-- White Sturgeon is catch-and-release only. Green Sturgeon take is prohibited.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW Sturgeon Report Card and Regulations (2026)'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW Sturgeon Report Card and Regulations (2026)',
      'https://wildlife.ca.gov/Conservation/Fishes/Sturgeon/Report-Card',
      2026,
      now(),
      'official',
      'verified',
      'Official CDFW sturgeon rules: White Sturgeon catch-and-release only; Green Sturgeon take prohibited. Check current area closures and report-card requirements before fishing.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='white-sturgeon'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      gear_restrictions, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'White Sturgeon',
      'white-sturgeon',
      'statewide',
      'Catch-and-release only; subject to area closures and other restrictions',
      'No harvest — all White Sturgeon must be released',
      'No sturgeon may be kept',
      'Only one single-point, single-shank, barbless hook may be used. No trolling, snagging, gaffing, or snaring. Hook-gap restrictions apply in some inland waters.',
      'A Sturgeon Fishing Report Card is required. White Sturgeon larger than 60 inches fork length must not be removed from the water. White Sturgeon must voluntarily take bait or lure inside the mouth. Area closures apply.',
      jsonb_build_object(
        'harvest','Catch-and-release only. No White Sturgeon may be kept.',
        'report_card','A Sturgeon Fishing Report Card is required for anyone fishing for White Sturgeon in California waters.',
        'handling','White Sturgeon larger than 60 inches fork length must not be removed from the water.',
        'hook_rule','Only one single-point, single-shank, barbless hook may be used.',
        'other_gear_rules','No trolling, snagging, gaffing, or snaring. Hook-gap restrictions apply in some inland waters.',
        'area_restrictions','Area closures apply. Consult current CDFW sturgeon regulations and maps before fishing.'
      ),
      'California Department of Fish and Wildlife, Sturgeon Report Card — Regulations at a glance.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='green-sturgeon'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Green Sturgeon',
      'green-sturgeon',
      'statewide',
      'Take is prohibited year-round',
      'Zero — take is prohibited',
      'Zero — possession is prohibited',
      'Green Sturgeon are federally listed as threatened. Any Green Sturgeon caught must remain in the water and be released immediately. It is illegal to fish for Green Sturgeon in California.',
      jsonb_build_object(
        'take','Take is prohibited. It is illegal to fish for Green Sturgeon in California.',
        'handling','Any Green Sturgeon caught must be kept in the water and released immediately.',
        'daily_limit','Zero. No Green Sturgeon may be kept.',
        'possession','Possession is prohibited.'
      ),
      'California Department of Fish and Wildlife, Sturgeon Report Card — Species Restrictions.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260008_california_species_batch_3.sql
-- ============================================================================

-- FishBound: California freshwater species batch 3
-- Source: CDFW 2026 Freshwater Sport Fishing Regulations, updated July 10, 2026.
-- Sections 5.37, 5.50 and 5.51. Water-specific and district exceptions remain applicable.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026,
      now(),
      'official',
      'verified',
      'Official 2026 California Freshwater Sport Fishing Regulations booklet, updated July 10, 2026. Species provisions in Title 14 CCR §§ 5.37, 5.50 and 5.51.'
    )
    returning id into v_source_id;
  end if;

  -- Grass Carp: prohibited from take and possession except for the
  -- specifically described Sacramento River drainage exception.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='grass-carp'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Grass Carp',
      'grass-carp',
      'statewide',
      'No take or possession at any time, except for the specific Siskiyou and Shasta County exception',
      'Zero, except under the specific Siskiyou and Shasta County exception',
      'Possession prohibited except under the specific Siskiyou and Shasta County exception',
      'In any waters within the Sacramento River drainage above and including Lake Shasta in Siskiyou and Shasta Counties, any grass carp taken must be killed immediately by removing the head and retained by the angler. The angler must notify CDFW as soon as possible and no later than 24 hours after taking the fish.',
      jsonb_build_object(
        'general_rule','No grass carp may be taken or possessed at any time. Any grass carp inadvertently taken must be immediately returned unharmed to the water.',
        'specific_exception','In Siskiyou and Shasta Counties, in any waters within the Sacramento River drainage above and including Lake Shasta, all grass carp taken must be killed immediately by removing the head and retained by the angler.',
        'notification','For the stated Siskiyou and Shasta County exception, notify CDFW at 1-530-225-2278 as soon as possible and no later than 24 hours after taking and possessing a grass carp.',
        'scope_note','This is a narrow geographic exception. Confirm the exact waterbody and current CDFW instructions before relying on it.'
      ),
      'California Code of Regulations, Title 14, § 5.37(a)-(b), 2026 Freshwater Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  -- Mountain Whitefish: only open when trout may be taken in that water;
  -- five-fish limit.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='mountain-whitefish'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Mountain Whitefish',
      'mountain-whitefish',
      'statewide',
      'May be taken only in waters and during periods when trout may be taken',
      '5 fish',
      '5 fish',
      'Mountain whitefish may not be taken in any water except when trout may be taken in that water. Check the exact waterbody for trout season and special restrictions.',
      jsonb_build_object(
        'season','No mountain whitefish may be taken in any water except when trout may be taken in that water.',
        'daily_limit','5 fish',
        'possession_limit','5 fish',
        'water_specific_rules','The applicable trout season and any special waterbody restrictions determine when mountain whitefish may be taken.'
      ),
      'California Code of Regulations, Title 14, § 5.50, 2026 Freshwater Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  -- Northern Pike: all fish taken must be killed, retained and reported.
  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='northern-pike'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit,
      special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Northern Pike',
      'northern-pike',
      'statewide',
      'Any northern pike taken is subject to mandatory removal and reporting requirements',
      'No numeric bag limit stated in § 5.51; mandatory kill, retain and report rules apply',
      'No numeric possession limit stated in § 5.51; fish taken must be retained for CDFW',
      'No northern pike, dead or alive, may be released into any water. All northern pike taken must be killed immediately by removing the head and retained by the angler. Notify CDFW as soon as possible and no later than 24 hours after taking the fish. Maintain the head and body refrigerated or frozen whenever possible until CDFW collects it.',
      jsonb_build_object(
        'release_rule','No northern pike, dead or alive, may be released into any water at any time.',
        'required_action','All northern pike taken must be killed immediately by removing the head and retained by the angler.',
        'notification','Notify CDFW through CalTIP at 1-888-DFW-CALTIP as soon as possible and no later than 24 hours after taking and possessing a northern pike.',
        'storage','Keep the head and body refrigerated or frozen whenever possible until CDFW collects the fish.',
        'limit_note','Section 5.51 states mandatory handling, retention and reporting requirements; it does not state a numeric daily bag or possession limit.'
      ),
      'California Code of Regulations, Title 14, § 5.51, 2026 Freshwater Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;

-- ============================================================================
-- Consolidated from 202611260009_california_ocean_species_batch_1.sql
-- ============================================================================

-- FishBound: California ocean species batch 1
-- Source: CDFW 2026 Ocean Sport Fishing Regulations, updated July 17, 2026.
-- Safe to run more than once. Regional seasons and limits are stated explicitly.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'CA'
    and source_title = 'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 1'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 1',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=239985',
      2026,
      now(),
      'official',
      'verified',
      'Official 2026 California Ocean Sport Fishing Regulations booklet, last updated July 17, 2026. California Halibut and Pacific Halibut rules include regional season or bag-limit differences.'
    )
    returning id into v_source_id;
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='california-halibut'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit, minimum_length,
      special_restrictions, rule_details, official_reference,
      source_id, verification_status, verified_at
    ) values (
      'CA',
      'California Halibut',
      'california-halibut',
      'statewide',
      'Open year-round',
      'North of Point Sur: 2 fish. South of Point Sur: 5 fish.',
      'North of Point Sur: 2 fish. South of Point Sur: 5 fish.',
      '22 inches total length',
      'Bag and possession limits differ at Point Sur, Monterey County. Check current local closures and marine protected area restrictions.',
      jsonb_build_object(
        'season','Open year-round.',
        'daily_bag_limit','North of Point Sur, Monterey County: 2 fish. South of Point Sur: 5 fish.',
        'possession_limit','North of Point Sur: 2 fish. South of Point Sur: 5 fish.',
        'minimum_size','22 inches total length.',
        'regional_note','Point Sur is the boundary between the northern and southern bag-limit areas. Marine protected area and local restrictions still apply.'
      ),
      'CDFW 2026 Ocean Sport Fishing Regulations; current regional ocean regulation summaries.',
      v_source_id,
      'verified',
      now()
    );
  end if;

  if not exists (
    select 1 from public.regulation_rules
    where state_code='CA' and species_key='pacific-halibut'
      and rule_scope='statewide' and source_id=v_source_id
  ) then
    insert into public.regulation_rules (
      state_code, species_name, species_key, rule_scope,
      season_open, daily_bag_limit, possession_limit, minimum_length,
      gear_restrictions, special_restrictions, rule_details,
      official_reference, source_id, verification_status, verified_at
    ) values (
      'CA',
      'Pacific Halibut',
      'pacific-halibut',
      'statewide',
      '2026 season: April 1-November 15 north of Point Arena; April 1-December 31 south of Point Arena, or until the quota is reached, whichever occurs first.',
      '1 fish',
      '1 fish',
      'No minimum size limit',
      'When angling, no more than one line with two hooks attached may be used. A harpoon, gaff, or net may assist with a fish legally caught by angling, subject to additional restrictions.',
      'Season dates differ north and south of Point Arena, Mendocino County. The southern season may close earlier if the quota is reached. Check CDFW for in-season closure notices before fishing.',
      jsonb_build_object(
        'season','North of Point Arena: April 1 through November 15, 2026. South of Point Arena: April 1 through December 31, 2026, or until the quota is reached, whichever occurs first.',
        'daily_bag_limit','1 fish.',
        'possession_limit','1 fish.',
        'minimum_size','No minimum size limit.',
        'gear','When angling, no more than one line with two hooks attached may be used.',
        'regional_note','Point Arena, Mendocino County, separates the northern and southern season areas. Check current CDFW in-season closure notices.'
      ),
      'CDFW Pacific Halibut Regulations and 2026 Ocean Sport Fishing Regulations.',
      v_source_id,
      'verified',
      now()
    );
  end if;
end $$;

-- ============================================================================
-- Consolidated from 202611260010_california_ocean_species_batch_2.sql
-- ============================================================================

-- FishBound: California ocean species batch 2
-- Official sources: CDFW 2026 Ocean Sport Fishing Regulations and current groundfish/regional summaries.
-- Groundfish rules are subject to in-season changes, management-area seasons, depth restrictions,
-- marine protected areas, and species-specific exceptions. Check the current CDFW map before fishing.
-- Safe to run more than once.

do $$
declare
  v_source_id uuid;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 2'
  order by created_at desc
  limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 2',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=239985',
      2026,
      now(),
      'official',
      'verified',
      'Official 2026 Ocean Sport Fishing Regulations, last updated July 17, 2026, supplemented by CDFW groundfish and regional summaries current in November 2026. Groundfish seasons and depth restrictions vary by management area and may change in-season.'
    )
    returning id into v_source_id;
  end if;

  -- Lingcod: statewide bag and size limits; season/depth rules vary by area.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='lingcod' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Lingcod','lingcod','statewide',
      'Season and depth restrictions vary by Groundfish Management Area. In 2026, many areas are closed January 1-March 31; the Southern Management Area has additional quarterly depth restrictions.',
      '2 fish',
      '2 fish',
      '22 inches total length',
      'When lingcod are aboard or in possession, only one line with no more than two hooks may be used. Vessel anglers must have a descending device when taking or possessing federal groundfish.',
      'Groundfish Management Area seasons, depth boundaries, and marine protected area closures apply. Check the current CDFW groundfish summary and interactive map for the exact fishing location. Lingcod fillets must retain the entire skin and be at least 14 inches long.',
      jsonb_build_object(
        'daily_bag_limit','2 fish',
        'possession_limit','2 fish',
        'minimum_size','22 inches total length',
        'season_and_depth','Varies by Groundfish Management Area. In 2026 many areas are closed January 1-March 31. Southern Management Area has additional seasonal depth restrictions.',
        'gear','Only one line with no more than two hooks when lingcod are aboard or in possession. Descending device required for federal groundfish from a vessel.',
        'fillet_rule','Fillets must be at least 14 inches long and retain the entire skin.',
        'check_before_fishing','Consult current CDFW groundfish area summary and interactive map for in-season changes, depth boundaries and MPAs.'
      ),
      'Title 14 CCR §§ 27.20, 27.25-27.50, 27.65, 28.27; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- Rockfish: combined RCG complex daily limit and species exceptions.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='rockfish' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Rockfish','rockfish','statewide',
      'Season and depth restrictions vary by Groundfish Management Area and species group; closures and in-season changes apply.',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      'No general minimum size limit',
      'Only one line with no more than two hooks when rockfish are aboard or in possession. A descending device is required when taking or possessing federal groundfish from a vessel.',
      'RCG means rockfish, cabezon and greenlings combined. Copper rockfish: 1 fish. Vermilion/sunset rockfish: 4 combined in the Northern Management Area and 2 combined elsewhere. Canary rockfish: 2. Bronzespotted, cowcod, quillback and yelloweye rockfish may not be retained. Groundfish seasons, depth boundaries and MPAs apply.',
      jsonb_build_object(
        'combined_daily_limit','10 rockfish, cabezon and greenlings combined, subject to species exceptions',
        'special_limits','Copper rockfish: 1. Vermilion/sunset rockfish: 4 combined in Northern Management Area; 2 combined in all other areas. Canary rockfish: 2.',
        'prohibited_species','Bronzespotted rockfish, cowcod, quillback rockfish and yelloweye rockfish: zero retention; may not be taken or possessed.',
        'minimum_size','No general minimum size for rockfish.',
        'season_and_depth','Varies by Groundfish Management Area, species group, depth and in-season changes.',
        'gear','Only one line with no more than two hooks when rockfish are aboard or in possession. Descending device required from a vessel.',
        'important','RCG limit is shared with cabezon and greenlings; it is not a separate 10-fish allowance for each group.'
      ),
      'Title 14 CCR §§ 1.91, 27.20, 27.25-27.50, 28.55; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- Cabezon: included in RCG combined limit.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='cabezon' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Cabezon','cabezon','statewide',
      'Season and depth restrictions vary by Groundfish Management Area; shore-based anglers and divers have specified exemptions.',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      'No general minimum size limit',
      'Only one line with no more than two hooks when cabezon are aboard or in possession. Descending device requirements apply to vessel fishing for federal groundfish.',
      'Cabezon shares the RCG limit with all rockfish and greenlings. Regional season/depth rules and MPAs apply. Fillets must retain the entire skin.',
      jsonb_build_object(
        'combined_daily_limit','10 rockfish, cabezon and greenlings combined, subject to species exceptions',
        'minimum_size','No general minimum size limit.',
        'season_and_depth','Varies by Groundfish Management Area; check current CDFW summary and interactive map.',
        'gear','Only one line with no more than two hooks when cabezon are aboard or in possession.',
        'fillet_rule','Fillets must retain the entire skin.',
        'important','The RCG limit is shared with rockfish and greenlings.'
      ),
      'Title 14 CCR §§ 27.20, 27.25-27.50, 28.28; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- Kelp Greenling: included in RCG combined limit.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='kelp-greenling' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,gear_restrictions,special_restrictions,
      rule_details,official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Kelp Greenling','kelp-greenling','statewide',
      'Season and depth restrictions vary by Groundfish Management Area; check current CDFW area rules.',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      '10 RCG fish combined per person, subject to species-specific exceptions',
      'No general minimum size limit',
      'Only one line with no more than two hooks when greenlings of genus Hexagrammos are aboard or in possession. Descending device requirements apply to vessel fishing for federal groundfish.',
      'Kelp greenling shares the RCG limit with rockfish and cabezon. Regional season/depth rules and MPAs apply. Fillets must retain the entire skin.',
      jsonb_build_object(
        'combined_daily_limit','10 rockfish, cabezon and greenlings combined, subject to species exceptions',
        'minimum_size','No general minimum size limit.',
        'season_and_depth','Varies by Groundfish Management Area; check current CDFW summary and interactive map.',
        'gear','Only one line with no more than two hooks when greenlings of genus Hexagrammos are aboard or in possession.',
        'fillet_rule','Fillets must retain the entire skin.',
        'important','The RCG limit is shared with rockfish and cabezon.'
      ),
      'Title 14 CCR §§ 27.20, 27.25-27.50, 28.29; CDFW 2026 Groundfish Summary.',
      v_source_id,'verified',now()
    );
  end if;

  -- White Seabass.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='white-seabass' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','White Seabass','white-seabass','statewide',
      'Open year-round',
      '3 fish; only 1 fish south of Point Conception from March 15 through June 15',
      '3 fish; only 1 fish south of Point Conception from March 15 through June 15',
      '28 inches total length or 20.5 inches alternate length',
      'The reduced one-fish limit applies south of Point Conception between March 15 and June 15. Fillets must be at least 19 inches long and retain a one-inch square patch of silver skin.',
      jsonb_build_object(
        'season','Open year-round.',
        'daily_bag_limit','3 fish, except only 1 fish may be taken south of Point Conception from March 15 through June 15.',
        'possession_limit','Same as daily bag limit.',
        'minimum_size','28 inches total length or 20.5 inches alternate length.',
        'fillet_rule','Fillets at least 19 inches long with a one-inch square patch of silver skin.'
      ),
      'Title 14 CCR § 28.35 and § 27.65; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- California Sheephead.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='california-sheephead' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','California Sheephead','california-sheephead','statewide',
      '2026: Open year-round for divers and shore-based anglers. Boat-based fishery open March 1 through December 31.',
      '2 fish',
      '2 fish',
      '12 inches total length',
      'Boat-based fishing is closed January 1 through February 28, 2026. Divers and shore-based anglers may fish year-round. Fillets must be at least 6.75 inches long and retain the entire skin.',
      jsonb_build_object(
        'season','2026: Divers and shore-based anglers: year-round. Boat-based anglers: March 1 through December 31.',
        'daily_bag_limit','2 fish.',
        'possession_limit','2 fish.',
        'minimum_size','12 inches total length.',
        'fillet_rule','Fillets at least 6.75 inches long with the entire skin attached.',
        'important','The season differs by fishing method. Confirm current CDFW updates before fishing.'
      ),
      'Title 14 CCR § 28.29 and § 27.65; CDFW 2026 Central and Southern Region summaries.',
      v_source_id,'verified',now()
    );
  end if;

  -- Pacific Sanddab: no individual daily bag limit; no limit species exception.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='pacific-sanddab' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Pacific Sanddab','pacific-sanddab','statewide',
      'Open year-round at all depths, subject to area closures and marine protected areas.',
      'No species-specific daily bag limit',
      'No species-specific possession limit',
      'No minimum size limit stated',
      'Pacific sanddab is listed among species with no individual daily bag limit. Marine protected areas and other location closures still apply.',
      jsonb_build_object(
        'season','Open year-round at all depths, subject to area closures and MPAs.',
        'daily_bag_limit','No species-specific daily bag limit.',
        'possession_limit','No species-specific possession limit.',
        'minimum_size','No minimum size limit stated.',
        'general_note','Species with no daily bag limit are not counted toward the general boat limit.'
      ),
      'Title 14 CCR §§ 27.56 and 27.60(b); CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- English Sole: default ocean finfish limits apply; no special species limit shown.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='english-sole' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','English Sole','english-sole','statewide',
      'No species-specific closed season listed; groundfish area restrictions and closures apply.',
      'Included in the general limit of 20 finfish combined, with no more than 10 of any one species',
      'Included in the general limit of 20 finfish combined, with no more than 10 of any one species',
      'No species-specific minimum size limit listed',
      'English sole is a groundfish species. Check current groundfish management area seasons, depth restrictions, marine protected areas and any in-season changes.',
      jsonb_build_object(
        'daily_bag_limit','General ocean finfish limit: 20 finfish combined, with no more than 10 of any one species.',
        'possession_limit','General ocean finfish limit: 20 finfish combined, with no more than 10 of any one species.',
        'minimum_size','No species-specific minimum size limit listed in the CDFW summary.',
        'season_and_depth','Groundfish management area seasons and depth restrictions apply; check current CDFW map.',
        'classification','English sole is included in the federally managed groundfish complex.'
      ),
      'Title 14 CCR §§ 27.20, 27.60 and 27.65; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- California Barracuda.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='california-barracuda' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','California Barracuda','california-barracuda','statewide',
      'Open year-round',
      '10 fish, included within the general 20-finfish combined limit',
      '10 fish, included within the general 20-finfish combined limit',
      '28 inches total length',
      'Barracuda fillets must be at least 17 inches long and retain a one-inch square patch of silver skin.',
      jsonb_build_object(
        'season','Open year-round.',
        'daily_bag_limit','10 fish as part of the 20-finfish general bag limit.',
        'possession_limit','10 fish as part of the 20-finfish general bag limit.',
        'minimum_size','28 inches total length.',
        'fillet_rule','Fillets at least 17 inches long with a one-inch square patch of silver skin.'
      ),
      'Title 14 CCR §§ 27.60 and 28.25; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;

  -- Leopard Shark.
  if not exists (select 1 from public.regulation_rules where state_code='CA' and species_key='leopard-shark' and rule_scope='statewide' and source_id=v_source_id) then
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'CA','Leopard Shark','leopard-shark','statewide',
      'Open year-round at all depths, except Groundfish Exclusion Areas where take and possession are prohibited.',
      '3 fish',
      '3 fish',
      '36 inches total length',
      'Take and possession are prohibited in Groundfish Exclusion Areas. In-season changes may occur. Check the current CDFW interactive map.',
      jsonb_build_object(
        'season','Open year-round at all depths except Groundfish Exclusion Areas.',
        'daily_bag_limit','3 fish.',
        'possession_limit','3 fish.',
        'minimum_size','36 inches total length.',
        'area_restrictions','No take or possession in Groundfish Exclusion Areas.',
        'in_season_changes','CDFW may change these rules in-season; check current regulations before fishing.'
      ),
      'Title 14 CCR § 28.56; CDFW 2026 Ocean Sport Fishing Regulations.',
      v_source_id,'verified',now()
    );
  end if;
end $$;

-- ============================================================================
-- Consolidated from 202611260011_california_ocean_species_batch_3.sql
-- ============================================================================

-- FishBound: California ocean species batch 3 (30 species)
-- Source: CDFW 2026 Ocean Sport Fishing Regulations, Title 14 CCR §§27.56 and 27.60.
-- General ocean rules apply only in California's Ocean/San Francisco Bay District.
-- Species with specific exceptions, in-season changes, or special regional rules must be checked
-- against the linked CDFW regulations before fishing. This batch intentionally does not invent
-- species-specific size limits or seasons.
do $$
declare
  v_source_id uuid;
  r record;
  v_unlimited text[] := array[
    'jacksmelt','northern-anchovy','pacific-mackerel','pacific-sardine',
    'queenfish','pacific-staghorn-sculpin'
  ];
  v_species jsonb := '[
    ["Jacksmelt","jacksmelt"],
    ["Northern Anchovy","northern-anchovy"],
    ["Pacific Mackerel","pacific-mackerel"],
    ["Pacific Sardine","pacific-sardine"],
    ["Queenfish","queenfish"],
    ["Pacific Staghorn Sculpin","pacific-staghorn-sculpin"],
    ["Opaleye","opaleye"],
    ["Black Perch","black-perch"],
    ["California Corbina","california-corbina"],
    ["Spotfin Croaker","spotfin-croaker"],
    ["Bluefish","bluefish"],
    ["Atlantic Mackerel","atlantic-mackerel"],
    ["Atlantic Cod","atlantic-cod"],
    ["Haddock","haddock"],
    ["Pollock","pollock"],
    ["Wahoo","wahoo"],
    ["Mahi-Mahi","mahi-mahi"],
    ["Pacific Tomcod","pacific-tomcod"],
    ["Albacore Tuna","albacore-tuna"],
    ["Yellowfin Tuna","yellowfin-tuna"],
    ["Atlantic Bluefin Tuna","atlantic-bluefin-tuna"],
    ["Pacific Bonito","pacific-bonito"],
    ["Yellowtail Amberjack","yellowtail-amberjack"],
    ["Swordfish","swordfish"],
    ["Blue Marlin","blue-marlin"],
    ["Striped Marlin","striped-marlin"],
    ["Sailfish","sailfish"],
    ["Pacific Herring","pacific-herring"],
    ["Sablefish","sablefish"],
    ["Pacific Cod","pacific-cod"]
  ]'::jsonb;
begin
  select id into v_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3'
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'CA','California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3',
      'https://wildlife.ca.gov/Fishing/Ocean/Regulations/Sport-Fishing/General-Ocean-Fishing-Regs',
      2026,now(),'official','verified',
      'General ocean finfish provisions, Title 14 CCR §§27.56 and 27.60, checked November 26, 2026. Species-specific regulations and in-season changes override these general provisions. Confirm exact species and location on the current CDFW regulations page.'
    ) returning id into v_source_id;
  end if;

  for r in select value->>0 as species_name, value->>1 as species_key from jsonb_array_elements(v_species)
  loop
    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA' and species_key=r.species_key
        and rule_scope='statewide' and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,possession_limit,minimum_length,
        special_restrictions,rule_details,official_reference,
        source_id,verification_status,verified_at
      ) values (
        'CA',r.species_name,r.species_key,'statewide',
        'General ocean rule: open year-round unless a species-specific season, area closure, or in-season restriction applies.',
        case when r.species_key = any(v_unlimited)
          then 'No daily bag limit under Title 14 CCR §27.60(b).'
          else 'General limit: 20 finfish combined across all species, with no more than 10 of this species per person, unless a species-specific rule applies.'
        end,
        case when r.species_key = any(v_unlimited)
          then 'No daily bag limit under Title 14 CCR §27.60(b).'
          else 'General limit: 20 finfish combined across all species, with no more than 10 of this species per person, unless a species-specific rule applies.'
        end,
        'No general minimum size under §27.56; species-specific size limits may override.',
        'These are general ocean-district rules, not freshwater rules. Some species in this batch have additional federal, species-specific, seasonal, or regional restrictions. Check the current CDFW species page and location-based rules before fishing.',
        jsonb_build_object(
          'regulation_basis','California Title 14 CCR §§27.56 and 27.60.',
          'daily_bag_limit',case when r.species_key = any(v_unlimited)
            then 'No daily bag limit under §27.60(b).'
            else '20 finfish combined; no more than 10 of any one species, unless a specific rule applies.'
          end,
          'season_and_size','General rule: no closed season or minimum size unless a specific regulation provides otherwise.',
          'important','This record summarizes the general ocean rule only. Species-specific regulations, federal rules, marine protected areas, and in-season changes take precedence. Confirm the exact species and fishing location with CDFW.',
          'official_check','https://wildlife.ca.gov/Fishing/Ocean/Regulations/Sport-Fishing/General-Ocean-Fishing-Regs'
        ),
        'Title 14 CCR §§27.56 and 27.60; CDFW 2026 Ocean Sport Fishing Regulations.',
        v_source_id,'verified',now()
      );
    end if;
  end loop;
end $$;

-- ============================================================================
-- Consolidated from 202611260011_california_species_batch_3.sql
-- ============================================================================

-- FishBound: California species batch 3 (30 species)
-- Official sources: CDFW 2026 Freshwater Sport Fishing Regulations (updated July 10, 2026)
-- and 2026 Ocean Sport Fishing Regulations (updated July 17, 2026).
-- Water-specific exceptions and in-season changes still apply.
-- Safe to run more than once.

do $$
declare
  v_fresh_source_id uuid;
  v_ocean_source_id uuid;
  r record;
  v_source_id uuid;
begin
  select id into v_fresh_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3'
  order by created_at desc limit 1;

  if v_fresh_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Freshwater Sport Fishing Regulations — Species Batch 3',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=209090',
      2026, now(), 'official', 'verified',
      'Official 2026 Freshwater Sport Fishing Regulations, updated July 10, 2026. Water-specific regulations in Sections 7.40 and 7.50 and later in-season changes can override statewide summaries.'
    ) returning id into v_fresh_source_id;
  end if;

  select id into v_ocean_source_id
  from public.regulation_sources
  where state_code='CA'
    and source_title='CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3'
  order by created_at desc limit 1;

  if v_ocean_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      checked_at, source_type, verification_status, notes
    ) values (
      'CA',
      'California Department of Fish and Wildlife',
      'CDFW 2026 Ocean Sport Fishing Regulations — Species Batch 3',
      'https://nrm.dfg.ca.gov/FileHandler.ashx?DocumentID=239985',
      2026, now(), 'official', 'verified',
      'Official 2026 Ocean Sport Fishing Regulations, last updated July 17, 2026. Ocean rules may change in-season; groundfish management areas, marine protected areas and regional exceptions apply.'
    ) returning id into v_ocean_source_id;
  end if;

  for r in
    select * from (values
      ('fresh','Brown Trout','brown-trout','Open all year in inland lakes, reservoirs and ponds. Streams and rivers generally open from the last Saturday in April through November 15; November 16 through the Friday before opening has a zero-trout limit.','5 trout daily in lakes/reservoirs; 5 trout daily during the general stream season','10 trout in possession','No statewide minimum size in the general trout rule','Check Sections 7.40 and 7.50 for water-specific seasons, limits, size and gear rules. Brown trout count toward the combined trout limit with rainbow, golden and cutthroat trout.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily in lakes, reservoirs and ponds; 5 during the general stream season","possession_limit":"10 trout","season":"Lakes/reservoirs/ponds: year-round. General streams/rivers: last Saturday in April-November 15; zero-trout limit during the closed period.","minimum_size":"No general statewide minimum size in §5.85.","combined_limit":"Brown trout count toward the combined trout limit with other trout species.","waterbody_exceptions":"Sections 7.40 and 7.50 may set different rules for individual waters."}'::jsonb),
      ('fresh','Walleye','walleye','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific limit under §5.95.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Yellow Perch','yellow-perch','All year, except for closures listed under district or special regulations.','No limit','No limit','No size limit listed','Check district and water-specific closures.','T14 CCR §5.91.',
       '{"daily_bag_limit":"No limit.","possession_limit":"No limit specified.","season":"All year except district or special-regulation closures.","minimum_size":"No size limit listed."}'::jsonb),
      ('fresh','Kokanee Salmon','kokanee-salmon','All year.','5 fish daily; 10 fish in possession','10 fish','No size limit','Bucks Lake, New Bullards Bar Reservoir, Pardee Lake and Trinity Lake: 10 daily and 20 in possession.','T14 CCR §5.41.',
       '{"daily_bag_limit":"5 fish daily.","possession_limit":"10 fish.","minimum_size":"No size limit.","season":"All year.","waterbody_exceptions":"Bucks Lake, New Bullards Bar Reservoir, Pardee Lake and Trinity Lake: 10 daily and 20 in possession."}'::jsonb),
      ('fresh','Lake Trout','lake-trout','General trout seasons apply; lakes, reservoirs and ponds are generally open year-round.','Included in the general trout limit: 5 daily','10 trout in possession','No general statewide minimum size in the general trout rule','Lake trout are treated under the general trout rules; water-specific exceptions in Sections 7.40 and 7.50 may override.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily under the general lake/reservoir trout rule.","possession_limit":"10 trout.","season":"Inland lakes/reservoirs/ponds generally year-round; stream rules differ.","minimum_size":"No general statewide minimum size in §5.85.","waterbody_exceptions":"Check Sections 7.40 and 7.50 for the exact water."}'::jsonb),
      ('fresh','Shoal Bass','shoal-bass','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific limit under §5.95.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Redeye Bass','redeye-bass','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Common Carp','common-carp','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Bighead Carp','bighead-carp','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Freshwater Drum','freshwater-drum','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Bowfin','bowfin','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Longnose Gar','longnose-gar','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Alewife','alewife','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Blueback Herring','blueback-herring','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','American Eel','american-eel','All year, subject to district and water-specific closures.','No statewide species-specific limit under the other-species provision','No statewide species-specific possession limit under the other-species provision','No statewide species-specific minimum size listed','Other fish species may be taken by angling in any number and at any time unless a district or special-water regulation says otherwise.','T14 CCR §5.95.',
       '{"daily_bag_limit":"No statewide species-specific limit under §5.95.","possession_limit":"No statewide species-specific possession limit.","season":"Any time of year, except district or special-water closures.","methods":"Angling only under the §5.95 other-species provision.","important":"District and water-specific restrictions still apply."}'::jsonb),
      ('fresh','Brook Trout','brook-trout','All year, except Red Lake (Alpine County) and waters listed in Section 7.50 have exceptions.','10 brook trout under 10 inches, in addition to the statewide trout daily limit','10 brook trout under 10 inches, in addition to the statewide trout possession limit','Brook trout retained under the special allowance must be less than 10 inches total length','Brook trout limits are cumulative with the statewide trout limit; special-water exceptions apply.','T14 CCR §5.84 and §5.85; Section 7.50.',
       '{"daily_bag_limit":"10 brook trout less than 10 inches, in addition to the statewide trout daily bag limit.","possession_limit":"10 brook trout less than 10 inches, in addition to the statewide trout possession limit.","minimum_size":"The special brook trout allowance is for fish less than 10 inches total length.","season":"All year, subject to listed exceptions.","exceptions":"Red Lake (Alpine County) and all waters listed in Section 7.50 are exceptions.","combined_limit":"Brook trout limits are cumulative with statewide trout limits."}'::jsonb),
      ('fresh','Cutthroat Trout','cutthroat-trout','Open all year in inland lakes, reservoirs and ponds. General streams and rivers open from the last Saturday in April through November 15; zero-trout limit during the closed period.','5 trout daily under the general statewide trout rule','10 trout in possession','No general statewide minimum size in §5.85','Cutthroat trout count toward the combined trout limit. Water-specific rules can set different limits, minimum sizes or catch-and-release requirements.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily under the general statewide trout rule.","possession_limit":"10 trout.","season":"Lakes/reservoirs/ponds: year-round. General streams/rivers: last Saturday in April-November 15; zero-trout limit during the closed period.","minimum_size":"No general statewide minimum size in §5.85.","combined_limit":"Cutthroat trout count toward the combined trout limit.","waterbody_exceptions":"Sections 7.40 and 7.50 may set different limits, size rules or catch-and-release rules."}'::jsonb),
      ('fresh','Golden Trout','golden-trout','Open all year in inland lakes, reservoirs and ponds. General streams and rivers open from the last Saturday in April through November 15; zero-trout limit during the closed period.','5 trout daily under the general statewide trout rule','10 trout in possession','No general statewide minimum size in §5.85','Golden trout count toward the combined trout limit. Water-specific rules can set different limits, minimum sizes or catch-and-release requirements.','T14 CCR §5.85; Sections 7.40 and 7.50.',
       '{"daily_bag_limit":"5 trout daily under the general statewide trout rule.","possession_limit":"10 trout.","season":"Lakes/reservoirs/ponds: year-round. General streams/rivers: last Saturday in April-November 15; zero-trout limit during the closed period.","minimum_size":"No general statewide minimum size in §5.85.","combined_limit":"Golden trout count toward the combined trout limit.","waterbody_exceptions":"Sections 7.40 and 7.50 may set different limits, size rules or catch-and-release rules."}'::jsonb),
      ('fresh','Sockeye Salmon','sockeye-salmon','Salmon seasons and retention rules are waterbody-specific; consult the current Section 7.40 regulations for the exact river or lake.','Varies by waterbody and season; no single statewide daily limit','Varies by waterbody and season','Varies by waterbody and season','Do not rely on a statewide number for salmon. Check the exact waterbody in Section 7.40 and any in-season CDFW updates before fishing.','T14 CCR §§1.73, 5.89 and 7.40; CDFW 2026 Freshwater Sport Fishing Regulations.',
       '{"daily_bag_limit":"Varies by waterbody and season; no single statewide daily limit.","possession_limit":"Varies by waterbody and season.","season":"Waterbody-specific under Section 7.40 and district regulations.","minimum_size":"Waterbody-specific.","important":"Select the exact river or lake and check current CDFW in-season updates. Salmon rules must not be guessed from a statewide summary."}'::jsonb),
      ('fresh','Coho Salmon','coho-salmon','Inland salmon seasons and retention rules are waterbody-specific. Take of coho salmon is prohibited in ocean waters.','Varies by inland waterbody; prohibited in ocean waters','Varies by inland waterbody; prohibited in ocean waters','Varies by inland waterbody','Check the exact inland waterbody under Section 7.40 and current in-season updates. Coho salmon may not be taken or possessed in ocean waters.','T14 CCR §§1.73, 5.89 and 7.40; CDFW 2026 Ocean Sport Fishing Regulations.',
       '{"daily_bag_limit":"Inland: varies by waterbody and season. Ocean: zero; take prohibited.","possession_limit":"Inland: varies by waterbody and season. Ocean: zero; possession prohibited.","season":"Inland seasons are waterbody-specific. Coho salmon are prohibited in ocean waters.","important":"Check exact inland waterbody and current CDFW in-season updates."}'::jsonb),
      ('fresh','Chum Salmon','chum-salmon','Salmon seasons and retention rules are waterbody-specific; consult the current Section 7.40 regulations for the exact river or lake.','Varies by waterbody and season; no single statewide daily limit','Varies by waterbody and season','Varies by waterbody and season','Do not rely on a statewide number for salmon. Check the exact waterbody in Section 7.40 and any in-season CDFW updates before fishing.','T14 CCR §§1.73, 5.89 and 7.40.',
       '{"daily_bag_limit":"Varies by waterbody and season; no single statewide daily limit.","possession_limit":"Varies by waterbody and season.","season":"Waterbody-specific under Section 7.40 and district regulations.","minimum_size":"Waterbody-specific.","important":"Select the exact river or lake and check current CDFW in-season updates."}'::jsonb),
      ('fresh','Pink Salmon','pink-salmon','Salmon seasons and retention rules are waterbody-specific; consult the current Section 7.40 regulations for the exact river or lake.','Varies by waterbody and season; no single statewide daily limit','Varies by waterbody and season','Varies by waterbody and season','Do not rely on a statewide number for salmon. Check the exact waterbody in Section 7.40 and any in-season CDFW updates before fishing.','T14 CCR §§1.73, 5.89 and 7.40.',
       '{"daily_bag_limit":"Varies by waterbody and season; no single statewide daily limit.","possession_limit":"Varies by waterbody and season.","season":"Waterbody-specific under Section 7.40 and district regulations.","minimum_size":"Waterbody-specific.","important":"Select the exact river or lake and check current CDFW in-season updates."}'::jsonb),
      ('fresh','Steelhead','steelhead','Inland steelhead retention is controlled by water-specific regulations. Wild steelhead must be released unless a specific regulation allows retention of a hatchery fish.','Varies by waterbody; wild steelhead generally must be released','Varies by waterbody','Varies by waterbody','A Steelhead Fishing Report and Restoration Card is required while fishing for or taking steelhead in anadromous inland waters. In ocean waters, steelhead take is prohibited.','T14 CCR §§5.85, 5.88 and 7.40; CDFW 2026 Ocean Sport Fishing Regulations.',
       '{"daily_bag_limit":"Waterbody-specific; wild steelhead must be released unless a specific rule authorizes retention.","possession_limit":"Waterbody-specific.","season":"Waterbody-specific inland seasons. Steelhead take is prohibited in ocean waters.","report_card":"Steelhead Fishing Report and Restoration Card required in anadromous inland waters.","important":"Check the exact river and current Section 7.40 rules. Hatchery fish are identified by a healed adipose-fin clip."}'::jsonb),
      ('ocean','Pacific Cod','pacific-cod','Open year-round in all depths except Groundfish Exclusion Areas, where take and possession are prohibited. In-season changes may apply.','General ocean finfish limit: 20 fish combined, no more than 10 of any one species','General ocean finfish limit: 20 fish combined, no more than 10 of any one species','No species-specific minimum size listed','When angling, no more than two hooks and one line. Descending device must be available when taking or possessing federal groundfish from a vessel.','T14 CCR §§27.20, 27.60 and 28.49.',
       '{"daily_bag_limit":"20 finfish combined, with no more than 10 of any one species.","possession_limit":"20 finfish combined, with no more than 10 of any one species.","season":"Year-round in all depths except Groundfish Exclusion Areas.","minimum_size":"No species-specific minimum size listed.","gear":"No more than two hooks and one line when angling. Descending device required aboard vessels when taking or possessing federal groundfish.","important":"CDFW may change groundfish rules in-season; check current groundfish summaries and map."}'::jsonb),
      ('ocean','Yellowtail Amberjack','yellowtail-amberjack','Open year-round.','10 fish','10 fish','24 inches fork length; up to 5 fish under 24 inches may be retained','The allowance for undersized fish is limited to five fish. General ocean rules and area closures still apply.','T14 CCR §28.37.',
       '{"daily_bag_limit":"10 fish.","possession_limit":"10 fish.","minimum_size":"24 inches fork length; up to 5 fish under 24 inches may be retained.","season":"Year-round."}'::jsonb),
      ('ocean','Jacksmelt','jacksmelt','Open year-round.','No limit','No limit','No minimum size listed','Jacksmelt is specifically listed among ocean finfish species with no limit under the general limit provision.','T14 CCR §27.60(b).',
       '{"daily_bag_limit":"No limit.","possession_limit":"No limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb),
      ('ocean','Surfperch','surfperch','Open year-round except surfperch may not be taken or possessed in San Francisco Bay and San Pablo Bay from April 1 through July 31. Shiner perch are exempt from that closure.','20 surfperch combined outside San Francisco/San Pablo bays; 5 combined in those bays. No more than 10 of any one species. Shiner perch limit is 20.','Same as daily bag limit','Redtail surfperch: 10.5 inches total length. Other surfperch: no minimum size.','Surfperch limits are combined across species. Shiner perch have a separate limit of 20.','T14 CCR §28.59.',
       '{"daily_bag_limit":"20 surfperch combined outside San Francisco and San Pablo bays; 5 combined inside those bays. No more than 10 of any one species. Shiner perch limit: 20.","possession_limit":"Same as daily bag limit.","season":"Year-round except San Francisco Bay and San Pablo Bay closure April 1-July 31; shiner perch exempt.","minimum_size":"Redtail surfperch: 10.5 inches total length. All other surfperch: no minimum size.","important":"Surfperch bag limit is shared across species."}'::jsonb),
      ('ocean','Albacore Tuna','albacore-tuna','Open year-round.','South of Point Conception: 10 fish. North of Point Conception: 25 fish. These limits are in addition to the general 20-finfish limit.','Same as daily bag limit','No minimum size listed','Point Conception is the boundary for the two albacore limits.','T14 CCR §28.38(a).',
       '{"daily_bag_limit":"South of Point Conception: 10. North of Point Conception: 25. Albacore limits are in addition to the general 20-finfish limit.","possession_limit":"Same as daily bag limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb),
      ('ocean','Yellowfin Tuna','yellowfin-tuna','Open year-round.','10 fish; counts toward the general 20-finfish combined limit','10 fish; counts toward the general 20-finfish combined limit','No minimum size listed','Yellowfin tuna limit is included within, not added to, the general 20-finfish combined limit.','T14 CCR §§27.60 and 28.38(d).',
       '{"daily_bag_limit":"10 fish, included within the general 20-finfish combined limit.","possession_limit":"10 fish, included within the general 20-finfish combined limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb),
      ('ocean','Pacific Mackerel','pacific-mackerel','Open year-round.','No limit','No limit','No minimum size listed','Pacific mackerel is specifically listed among ocean finfish species with no limit under the general limit provision.','T14 CCR §27.60(b).',
       '{"daily_bag_limit":"No limit.","possession_limit":"No limit.","minimum_size":"No minimum size listed.","season":"Year-round."}'::jsonb)
    ) as species(source_group,species_name,species_key,season_open,daily_bag_limit,possession_limit,minimum_length,special_restrictions,official_reference,rule_details)
  loop
    v_source_id := case when r.source_group='ocean' then v_ocean_source_id else v_fresh_source_id end;

    if not exists (
      select 1 from public.regulation_rules
      where state_code='CA'
        and species_key=r.species_key
        and rule_scope='statewide'
        and source_id=v_source_id
    ) then
      insert into public.regulation_rules (
        state_code,species_name,species_key,rule_scope,season_open,
        daily_bag_limit,possession_limit,minimum_length,
        special_restrictions,rule_details,official_reference,
        source_id,verification_status,verified_at
      ) values (
        'CA',r.species_name,r.species_key,'statewide',r.season_open,
        r.daily_bag_limit,r.possession_limit,r.minimum_length,
        r.special_restrictions,r.rule_details,r.official_reference,
        v_source_id,'verified',now()
      );
    end if;
  end loop;
end $$;


-- ============================================================================
-- Consolidated from 202611260012_alabama_species_batch_1.sql
-- ============================================================================

-- FishBound Alabama regulations — Batch 1
-- Covers the species currently listed in guides.html (116 species).
-- Only species with an explicit rule in the linked Alabama agency sources are inserted as verified.
-- Species not represented below remain without a verified rule; no limits are inferred.
-- Sources checked November 26, 2026:
-- Freshwater: https://www.outdooralabama.com/fishing/freshwater-fishing-creel-and-size-limits
-- Saltwater: https://www.outdooralabama.com/fishing/saltwater-recreational-size-creel-limits
-- Official regulation index: https://www.outdooralabama.com/hunting/alabama-hunting-and-fishing-regulations

do $$
declare
  v_fresh_source uuid;
  v_salt_source uuid;
begin
  if exists (select 1 from public.regulation_rules where state_code = 'AL') then
    raise notice 'Alabama rules already exist; skipping to avoid duplicate source and rule rows.';
  else
  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AL',
    'Alabama Department of Conservation and Natural Resources',
    'Outdoor Alabama — Freshwater Fishing Creel and Size Limits',
    'https://www.outdooralabama.com/fishing/freshwater-fishing-creel-and-size-limits',
    2026, now(), 'official', 'verified',
    'Official agency page linking the Alabama Hunting and Fishing Digest and listing statewide freshwater creel and size rules plus named-water exceptions. Checked November 26, 2026. Confirm the latest digest and water-specific exceptions before fishing.'
  )
  returning id into v_fresh_source;

  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AL',
    'Alabama Department of Conservation and Natural Resources — Marine Resources Division',
    'Outdoor Alabama — Saltwater Recreational Size and Creel Limits',
    'https://www.outdooralabama.com/fishing/saltwater-recreational-size-creel-limits',
    2026, now(), 'official', 'verified',
    'Official agency page for Alabama state-water saltwater size and daily creel limits. Species with federal season or area controls must also be checked against current federal notices. Checked November 26, 2026.'
  )
  returning id into v_salt_source;

  -- Freshwater black bass aggregate: 10 black bass per day; no more than 5 smallmouth.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_type,
    daily_bag_limit, possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select 'AL', x.species_name, x.species_key, 'statewide', 'freshwater',
    '10 black bass combined per day',
    '10 black bass combined',
    x.special_restrictions,
    jsonb_build_object(
      'rule_group','Black Bass aggregate',
      'daily_limit','10 black bass combined per day.',
      'smallmouth_limit','No more than 5 of the 10 may be smallmouth bass.',
      'waterbody_exceptions','Special rules apply on named waters, including Guntersville, Harris, Lake Jackson, Lewis Smith, Pickwick, and Walter F. George (Lake Eufaula). Shoal bass possession is prohibited in Little Uchee, Uchee, Osanippa, Halawakee, and Wacoochee creeks.',
      'important','This is an aggregate limit shared with other black bass species, not a separate limit for each species.'
    ),
    'Alabama freshwater creel and size limits; Black Bass entry and Size Limits section.',
    v_fresh_source, 'verified', now()
  from (values
    ('Largemouth Bass','largemouth-bass','Check named-water slot and minimum-size exceptions.'),
    ('Smallmouth Bass','smallmouth-bass','No more than 5 smallmouth bass may be included in the 10-fish black bass aggregate; named-water size exceptions apply.'),
    ('Spotted Bass','spotted-bass','Check named-water size exceptions; Alabama bass/spotted bass naming varies by drainage.'),
    ('Shoal Bass','shoal-bass','Possession is prohibited in Little Uchee, Uchee, Osanippa, Halawakee, and Wacoochee creeks.'),
    ('Redeye Bass','redeye-bass','Alabama black bass aggregate includes the regional redeye bass group; identify the drainage-specific species correctly.')
  ) as x(species_name,species_key,special_restrictions)
  where not exists (
    select 1 from public.regulation_rules rr
    where rr.state_code='AL' and rr.species_key=x.species_key
      and rr.source_id=v_fresh_source and rr.rule_scope='statewide'
  );

  -- Other freshwater species with explicit entries in the agency table.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_type,
    daily_bag_limit, possession_limit, minimum_length, special_restrictions,
    rule_details, official_reference, source_id, verification_status, verified_at
  )
  select 'AL', x.species_name, x.species_key, 'statewide', 'freshwater',
    x.daily_bag_limit, x.possession_limit, x.minimum_length, x.special_restrictions,
    x.rule_details, x.official_reference, v_fresh_source, 'verified', now()
  from (values
    (
      'Walleye','walleye','2 per day','2',
      null::text,
      'Take or attempted take is prohibited in several named waters; any walleye caught there must be released immediately with least possible harm.',
      jsonb_build_object('daily_limit','2 per day.','closed_waters','Sweetwater Lake; White Plains Lake and upstream Shoal Creek; Lake Mitchell and listed tributaries; Walnut Creek; Hatchet Creek; Weogufka Creek; Mulberry Fork and Sipsey Fork and listed tributaries.','release_rule','Immediately release any walleye taken in those closed waters with least possible harm.'),
      'Alabama freshwater creel and size limits; Walleye entry.'
    ),
    (
      'White Bass','white-bass','15 per day','15',
      null::text,
      'Special aggregate rules apply on the Chattahoochee River, its impoundments, and tributaries.',
      jsonb_build_object('daily_limit','15 per day.','special_waters','Chattahoochee River and its impoundments and tributaries have a combined limit with striped bass and hybrids; see reciprocal-water rules.'),
      'Alabama freshwater creel and size limits; White Bass entry and Size Limits section.'
    ),
    (
      'Striped Bass','striped-bass','15 combined per day with hybrids and combinations','15 combined',
      null::text,
      'No more than 5 of the 15 combined fish may exceed 22 inches total length. Water-specific exceptions apply, including Chattahoochee River waters, Lewis Smith, Yates, Thurlow, and Lake Martin. Saltwater state-water rules are listed separately.',
      jsonb_build_object('daily_limit','15 striped bass, hybrids, and combinations combined.','over_22_inches','No more than 5 of the 15 may exceed 22 inches total length.','waterbody_exceptions','Chattahoochee River and its impoundments and tributaries; Lewis Smith, Yates, and Thurlow reservoirs; Lake Martin. Additional water-specific restrictions apply.'),
      'Alabama freshwater creel and size limits; Striped Bass and Hybrids entry.'
    ),
    (
      'Hybrid Striped Bass','hybrid-striped-bass','15 combined per day with striped bass and combinations','15 combined',
      null::text,
      'No more than 5 of the 15 combined fish may exceed 22 inches total length. Water-specific exceptions apply.',
      jsonb_build_object('daily_limit','15 striped bass, hybrids, and combinations combined.','over_22_inches','No more than 5 of the 15 may exceed 22 inches total length.','waterbody_exceptions','Chattahoochee River and its impoundments and tributaries; Lewis Smith, Yates, and Thurlow reservoirs; Lake Martin.'),
      'Alabama freshwater creel and size limits; Striped Bass and Hybrids entry.'
    ),
    (
      'Black Crappie','black-crappie','30 combined crappie per day','30 combined',
      '9 inches total length generally',
      'Nine-inch minimum has named-water and small-impoundment exceptions.',
      jsonb_build_object('daily_limit','30 crappie combined per day.','minimum_size','9 inches total length generally.','exceptions','Impoundments under 500 surface acres; reciprocal Chattahoochee waters; Bear Creek Reservoir; Lake Jackson at Florala; Weiss Reservoir (special exception applies).'),
      'Alabama freshwater creel and size limits; Crappie entry.'
    ),
    (
      'White Crappie','white-crappie','30 combined crappie per day','30 combined',
      '9 inches total length generally',
      'Nine-inch minimum has named-water and small-impoundment exceptions.',
      jsonb_build_object('daily_limit','30 crappie combined per day.','minimum_size','9 inches total length generally.','exceptions','Impoundments under 500 surface acres; reciprocal Chattahoochee waters; Bear Creek Reservoir; Lake Jackson at Florala; Weiss Reservoir (special exception applies).'),
      'Alabama freshwater creel and size limits; Crappie entry.'
    ),
    (
      'Yellow Perch','yellow-perch','No limit listed','No limit listed',
      null::text,
      'The statewide agency table lists no daily creel limit.',
      jsonb_build_object('daily_limit','No limit listed in the statewide freshwater table.','important','Water-specific rules may still apply.'),
      'Alabama freshwater creel and size limits; Yellow Perch entry.'
    ),
    (
      'Channel Catfish','channel-catfish','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Blue Catfish','blue-catfish','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Flathead Catfish','flathead-catfish','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Black Bullhead','black-bullhead','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Brown Bullhead','brown-bullhead','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Yellow Bullhead','yellow-bullhead','Under 34 inches: no limit; over 34 inches: 1 per day','Same as daily creel limit',
      null::text,
      'The over-34-inch rule does not apply in the named river basins. Live catfish 34 inches or greater may not be transported beyond Alabama.',
      jsonb_build_object('daily_limit','Under 34 inches: no limit. Over 34 inches: 1 per day.','basin_exceptions','Perdido, Conecuh, Blackwater, Yellow, Choctawhatchee, Chipola, and Chattahoochee river basins.','transport','Live catfish 34 inches or greater may not be transported beyond Alabama.','threshold_note','The agency page distinguishes under 34 inches from over 34 inches; check the current code for fish measuring exactly 34 inches.'),
      'Alabama freshwater creel and size limits; Catfish entry.'
    ),
    (
      'Rainbow Trout','rainbow-trout','5 per day','5',
      null::text,
      'On Sipsey Fork from Lewis Smith Dam downstream to the Mulberry Fork confluence, no more than two rods may be used and trout may not be culled from the creel.',
      jsonb_build_object('daily_limit','5 per day.','Sipsey_Fork','Maximum two rods; no culling from the creel on the specified Sipsey Fork reach.'),
      'Alabama freshwater creel and size limits; Rainbow Trout entry.'
    ),
    (
      'White Sturgeon','white-sturgeon','Catch and release only','0 retained',
      null::text,
      'All sturgeon must be immediately returned to the water with the least possible harm.',
      jsonb_build_object('retention','Prohibited; immediately return all sturgeon to the water with least possible harm.'),
      'Alabama freshwater creel and size limits; Sturgeon entry.'
    ),
    (
      'Green Sturgeon','green-sturgeon','Catch and release only','0 retained',
      null::text,
      'All sturgeon must be immediately returned to the water with the least possible harm.',
      jsonb_build_object('retention','Prohibited; immediately return all sturgeon to the water with least possible harm.'),
      'Alabama freshwater creel and size limits; Sturgeon entry.'
    ),
    (
      'Paddlefish','paddlefish','Catch and release only','0 retained',
      null::text,
      'All paddlefish must be immediately returned to the water with the least possible harm.',
      jsonb_build_object('retention','Prohibited; immediately return all paddlefish to the water with least possible harm.'),
      'Alabama freshwater creel and size limits; Paddlefish entry.'
    )
  ) as x(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1 from public.regulation_rules rr
    where rr.state_code='AL' and rr.species_key=x.species_key
      and rr.source_id=v_fresh_source and rr.rule_scope='statewide'
  );

  -- Saltwater state-water rules. These are separate from freshwater records.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, daily_bag_limit, possession_limit,
    minimum_length, maximum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select 'AL', x.species_name, x.species_key, 'region',
    'Alabama state saltwater waters', 'alabama-state-saltwater-waters', 'saltwater',
    x.daily_bag_limit, x.possession_limit, x.minimum_length, x.maximum_length,
    x.special_restrictions, x.rule_details, x.official_reference,
    v_salt_source, 'verified', now()
  from (values
    (
      'Red Drum','red-drum','3 per person per day','3 per person',
      '16 inches total length','26 inches total length',
      'Slot limit: fish must be 16–26 inches total length.',
      jsonb_build_object('daily_limit','3 per person.','slot_limit','16–26 inches total length.'),
      'Outdoor Alabama Saltwater Recreational Size and Creel Limits; Red Drum entry.'
    ),
    (
      'Yellowfin Tuna','yellowfin-tuna','3 per person per day','3 per person',
      '27 inches curved fork length','No maximum listed',
      'Federal and in-season requirements may apply; check current NOAA notices and federal rules.',
      jsonb_build_object('daily_limit','3 per person.','minimum_size','27 inches curved fork length.','federal_rules','Federal and in-season requirements may apply.'),
      'Outdoor Alabama Saltwater Recreational Size and Creel Limits; Yellowfin Tuna entry.'
    ),
    (
      'Striped Bass','striped-bass','2 per person per day in the listed saltwater state-water fishery','2 per person',
      '16 inches total length',null::text,
      'This saltwater entry is distinct from the freshwater striped bass and hybrid aggregate rule. The agency page notes that only two striped bass are allowed within Marine Resources Division jurisdiction.',
      jsonb_build_object('daily_limit','2 per person.','minimum_size','16 inches total length.','jurisdiction_note','Only two striped bass are allowed within Marine Resources Division jurisdiction.'),
      'Outdoor Alabama Saltwater Recreational Size and Creel Limits; Striped Bass entry and jurisdiction note.'
    )
  ) as x(species_name,species_key,daily_bag_limit,possession_limit,minimum_length,maximum_length,special_restrictions,rule_details,official_reference)
  where not exists (
    select 1 from public.regulation_rules rr
    where rr.state_code='AL' and rr.species_key=x.species_key
      and rr.source_id=v_salt_source and rr.rule_scope='region'
      and rr.waterbody_key='alabama-state-saltwater-waters'
  );

  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611300002_regular_statewide_rules_batch_1.sql
-- ============================================================================

-- FishBound 2026 regular statewide rules: verified starter coverage
-- Official 2026 publications transcribed for Arizona and Michigan only.
-- This is NOT yet complete coverage of all 50 states or all 116 guide species.
-- Existing California, Alabama, and Alaska migrations are left untouched.
-- Safe to rerun: source records are reused and rule rows are checked before insert.
-- Sources:
-- Arizona: https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf
-- Michigan: https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf

do $$
declare
  v_source_id uuid;
begin
  -- ARIZONA: 2025-2026 statewide general regulations, amended January 2026.
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'AZ'
    and source_url = 'https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf'
    and regulation_year = 2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code, agency_name, source_title, source_url, regulation_year,
      effective_from, effective_to, checked_at, source_type, verification_status, notes
    ) values (
      'AZ','Arizona Game and Fish Department','2025 & 2026 Fishing Regulations (January 2026 amendment)',
      'https://azgfd-live-portal-wordpress-pantheon.s3.us-west-2.amazonaws.com/wp-content/uploads/2026/01/20153801/2025-26-Fishing-Regulations_260130.pdf',
      2026,'2025-01-01','2026-12-31',now(),'official','verified',
      'Official AZGFD 2025-2026 regulations booklet amended January 2026. Statewide daily bag limits apply unless a listed special-water regulation overrides them.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,season_open,daily_bag_limit,
    possession_limit,minimum_length,special_restrictions,rule_details,official_reference,
    source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'AZ',r.species_name,r.species_key,'statewide','Open statewide Jan. 1, 2025 through Dec. 31, 2026',
    r.daily_bag_limit,'Twice the daily bag limit unless a water-specific rule says otherwise',
    r.minimum_length,r.special_restrictions,r.rule_details,r.reference,
    v_source_id,'2025-01-01','2026-12-31','verified',now()
  from (values
    ('Rainbow Trout','rainbow-trout','4 trout per day in any combination',null::text,'Special-water rules may reduce the limit or require catch-and-release.',
      jsonb_build_object('combined_group','Trout including rainbow, cutthroat, brown, brook, tiger, Gila and Apache trout, and grayling','daily_limit','4 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Brown Trout','brown-trout','4 trout per day in any combination',null::text,'Shares the statewide trout limit with other trout species; special-water rules may override.',
      jsonb_build_object('combined_group','Trout including rainbow, cutthroat, brown, brook, tiger, Gila and Apache trout, and grayling','daily_limit','4 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Brook Trout','brook-trout','4 trout per day in any combination',null::text,'Shares the statewide trout limit with other trout species; special-water rules may override.',
      jsonb_build_object('combined_group','Trout including rainbow, cutthroat, brown, brook, tiger, Gila and Apache trout, and grayling','daily_limit','4 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Largemouth Bass','largemouth-bass','6 bass per day in any combination',null::text,'Shares the statewide bass limit with smallmouth bass; check special-water rules.',
      jsonb_build_object('combined_group','Bass including largemouth and smallmouth','daily_limit','6 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Smallmouth Bass','smallmouth-bass','6 bass per day in any combination',null::text,'Shares the statewide bass limit with largemouth bass; check special-water rules.',
      jsonb_build_object('combined_group','Bass including largemouth and smallmouth','daily_limit','6 in any combination','possession_limit','Twice daily bag limit unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Striped Bass','striped-bass','10 per day',null::text,'Special-water regulations may set different limits.',
      jsonb_build_object('daily_limit','10','possession_limit','20 unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Walleye','walleye','6 per day',null::text,'Special-water regulations may set different limits.',
      jsonb_build_object('daily_limit','6','possession_limit','12 unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Northern Pike','northern-pike','Unlimited; fish must be immediately killed or released',null::text,'Immediate kill or release is required; check any special-water rules.',
      jsonb_build_object('daily_limit','Unlimited','handling_rule','Immediate kill or release'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Channel Catfish','channel-catfish','10 catfish per day in any combination',null::text,'Shares the statewide catfish limit with flathead catfish; special-water rules may reduce it.',
      jsonb_build_object('combined_group','Catfish including channel and flathead','daily_limit','10 in any combination','possession_limit','20 unless water-specific rule differs'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Black Crappie','black-crappie','Unlimited',null::text,'Shares the statewide crappie category with white crappie; special-water rules may reduce it.',
      jsonb_build_object('combined_group','Crappie, white and black','daily_limit','Unlimited'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4'),
    ('Bluegill','bluegill','Unlimited',null::text,'Included in the statewide sunfish group; special-water rules may reduce it.',
      jsonb_build_object('combined_group','Sunfishes including bluegill, redear, green and hybrid sunfish','daily_limit','Unlimited'),
      '2025 & 2026 Arizona Fishing Regulations, General Statewide Fishing Regulations, p. 4')
  ) as r(species_name,species_key,daily_bag_limit,minimum_length,special_restrictions,rule_details,reference)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='AZ' and x.species_key=r.species_key
      and x.rule_scope='statewide' and x.source_id=v_source_id
  );

  -- MICHIGAN: 2026 digest applies April 1, 2026 through March 31, 2027.
  select id into v_source_id
  from public.regulation_sources
  where state_code = 'MI'
    and source_url = 'https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf'
    and regulation_year = 2026
  order by created_at desc limit 1;

  if v_source_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      effective_from,effective_to,checked_at,source_type,verification_status,notes
    ) values (
      'MI','Michigan Department of Natural Resources','2026 Michigan Fishing Regulations',
      'https://www.michigan.gov/dnr/-/media/Project/Websites/dnr/Documents/LED/digests/2026-Michigan-Fishing-Regulations_web_accessible.pdf',
      2026,'2026-04-01','2027-03-31',now(),'official','verified',
      'Official 2026 Michigan DNR fishing regulations digest. General table is for statewide warmwater species; inland trout and salmon use separate regulations.'
    ) returning id into v_source_id;
  end if;

  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,season_open,season_close,
    daily_bag_limit,minimum_length,special_restrictions,rule_details,official_reference,
    source_id,effective_from,effective_to,verification_status,verified_at
  )
  select 'MI',r.species_name,r.species_key,'statewide',r.season_open,null,
    r.daily_bag_limit,r.minimum_length,r.special_restrictions,r.rule_details,r.reference,
    v_source_id,'2026-04-01','2027-03-31','verified',now()
  from (values
    ('Largemouth Bass','largemouth-bass','Saturday before Memorial Day','December 31','5 bass per day in combination with smallmouth bass','14 inches',
      'Catch-and-immediate-release fishing is allowed year-round unless the water is closed. Special waters may differ.',
      jsonb_build_object('combined_group','Largemouth and smallmouth bass','possession_season','Saturday before Memorial Day through Dec. 31 on most waters; special dates apply to Lake St. Clair and connecting waters','daily_limit','5 in any combination','minimum_length','14 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 2, pp. 12-13'),
    ('Smallmouth Bass','smallmouth-bass','Saturday before Memorial Day','December 31','5 bass per day in combination with largemouth bass','14 inches',
      'Catch-and-immediate-release fishing is allowed year-round unless the water is closed. Special waters may differ.',
      jsonb_build_object('combined_group','Largemouth and smallmouth bass','possession_season','Saturday before Memorial Day through Dec. 31 on most waters; special dates apply to Lake St. Clair and connecting waters','daily_limit','5 in any combination','minimum_length','14 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 2, pp. 12-13'),
    ('Walleye','walleye','See regional season dates','See regional season dates','5 per day','15 inches',
      'Season dates and special possession limits vary by water. Saginaw Bay and lower Saginaw River have a separate special rule.',
      jsonb_build_object('daily_limit','5','minimum_length','15 inches','seasons','Upper Peninsula Great Lakes and inland waters and St. Marys River: May 15–March 15; Lower Peninsula inland waters: last Saturday in April–March 15; Lower Peninsula Great Lakes, Lake St. Clair, St. Clair River and Detroit River: open all year'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Northern Pike','northern-pike','See regional season dates','See regional season dates','2 per day','24 inches',
      'Special waters have protected-slot or different size regulations.',
      jsonb_build_object('daily_limit','2','minimum_length','24 inches','seasons','Upper Peninsula Great Lakes and inland waters and St. Marys River: May 15–March 15; Lower Peninsula inland waters: last Saturday in April–March 15; Lower Peninsula Great Lakes, Lake St. Clair, St. Clair River and Detroit River: open all year'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Flathead Catfish','flathead-catfish','Open all year',null,'5 per day','15 inches',
      'Special waters may differ.',
      jsonb_build_object('daily_limit','5','minimum_length','15 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Channel Catfish','channel-catfish','Open all year',null,'10 per day','12 inches',
      'Special waters may differ.',
      jsonb_build_object('daily_limit','10','minimum_length','12 inches'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table, p. 12'),
    ('Yellow Perch','yellow-perch','Open all year',null,'25 per day','No size limit',
      'Lake Erie has a separate 50-fish daily possession limit; Lake Gogebic has a 25-fish limit with a 5-fish sublimit at 12 inches or greater.',
      jsonb_build_object('daily_limit','25','minimum_length','No size limit','exceptions','Lake Erie: 50 daily. Lake Gogebic: 25 daily, no more than 5 at least 12 inches.'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 5, pp. 12-14'),
    ('Bluegill','bluegill','Open all year',null,'25 sunfish in any combination','No size limit',
      'Shares the sunfish limit with black and white crappie, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth.',
      jsonb_build_object('combined_group','Sunfishes including black and white crappie, bluegill, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth','daily_limit','25 in any combination','minimum_length','No size limit'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 6, pp. 12-14'),
    ('Black Crappie','black-crappie','Open all year',null,'25 sunfish in any combination','No size limit',
      'Included in the shared sunfish and crappie limit.',
      jsonb_build_object('combined_group','Sunfishes including black and white crappie, bluegill, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth','daily_limit','25 in any combination','minimum_length','No size limit'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 6, pp. 12-14'),
    ('White Crappie','white-crappie','Open all year',null,'25 sunfish in any combination','No size limit',
      'Included in the shared sunfish and crappie limit.',
      jsonb_build_object('combined_group','Sunfishes including black and white crappie, bluegill, green and hybrid sunfish, longear, pumpkinseed, redear, rock bass and warmouth','daily_limit','25 in any combination','minimum_length','No size limit'),
      '2026 Michigan Fishing Regulations, General Fishing Regulations table and Note 6, pp. 12-14')
  ) as r(species_name,species_key,season_open,season_close,daily_bag_limit,minimum_length,special_restrictions,rule_details,reference)
  where not exists (
    select 1 from public.regulation_rules x
    where x.state_code='MI' and x.species_key=r.species_key
      and x.rule_scope='statewide' and x.source_id=v_source_id
  );
end $$;
