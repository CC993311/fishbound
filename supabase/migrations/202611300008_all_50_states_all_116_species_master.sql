-- FishBound all-states / all-species consolidated master SQL
-- Run once in Supabase SQL Editor after the regulation schema and read-permission migrations.
-- Includes current verified rule batches already assembled in FishBound, the separate
-- freshwater and saltwater official-source catalogs, and an 11,600-row species coverage
-- checklist (50 states x 116 guide species x freshwater/saltwater).
--
-- IMPORTANT:
-- The checklist is NOT a substitute for actual regulations. It does not invent seasons,
-- daily bag limits, possession limits, minimum sizes, or applicability. Rows remain
-- needs_review until supported by current official state/federal publications.
-- Some states publish separate freshwater and marine guides; federal ocean rules,
-- emergency orders, and named-water/region exceptions may also apply.
--
-- Consolidated components:
-- 202611300004_all_50_states_regular_rules_master.sql
-- 202611300005_all_50_states_special_region_rules_master.sql
-- 202611300006_freshwater_50_state_master.sql
-- 202611300007_saltwater_50_state_master.sql
--
-- This file is intentionally rerunnable. Do not separately run the four component
-- masters if you are using this consolidated file.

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


-- FishBound 2026 MASTER: VERIFIED SPECIAL-WATER / REGIONAL RULES
-- One consolidated SQL file. Run AFTER the FishBound regulations schema migrations.
-- Consolidates verified Alaska regional/water rules plus Arizona and Michigan
-- special-water exceptions already transcribed from official agency publications.
-- This does NOT mean every special water in every state has been catalogued.
-- Coverage is incomplete; emergency orders and exact-water rules may override.
-- Alaska records are region/water-specific, NOT statewide rules.
-- Existing starter migration 202611300003 is included below; do not run separately
-- if you run this master file.
-- The two early Alaska batches have batch-level duplicate guards for safe reruns.

do $$
declare v_state_count integer;
begin
  if to_regclass('public.regulation_states') is null or to_regclass('public.regulation_sources') is null or to_regclass('public.regulation_rules') is null then
    raise exception 'Run the FishBound regulations schema migrations first.';
  end if;
  select count(*) into v_state_count from public.regulation_states;
  if v_state_count <> 50 then raise exception 'Expected 50 states in regulation_states; found %.', v_state_count; end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260013_alaska_species_batch_2.sql
-- ============================================================================
-- FishBound Alaska regulations — Batch 2
-- 2026 Southeast Alaska regional rules only.
-- Alaska regulations are region-, water-, residency-, and sometimes emergency-order-specific.
-- These records are explicitly scoped to Southeast Alaska and must not be treated as statewide Alaska rules.
-- Species without a directly supported entry in this source are intentionally not assigned guessed limits.
-- Official source: Alaska Department of Fish and Game, 2026 Southeast Sport Fishing Regulations Summary Book.
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf
-- Emergency Orders: https://www.adfg.alaska.gov/sf/EONR

do $$
declare
  v_source_id uuid;
  r record;
  v_salmon jsonb := '[
    ["Chinook Salmon","chinook-salmon"],
    ["Coho Salmon","coho-salmon"],
    ["Chum Salmon","chum-salmon"],
    ["Pink Salmon","pink-salmon"],
    ["Sockeye Salmon","sockeye-salmon"]
  ]'::jsonb;
begin
  if exists (
    select 1 from public.regulation_rules rr
    join public.regulation_sources ss on ss.id = rr.source_id
    where ss.state_code = 'AK'
      and ss.source_url = 'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf'
      and rr.rule_scope = 'region'
  ) then
    raise notice 'Alaska Southeast batch already exists; skipping to avoid duplicate rows.';
  else
  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AK',
    'Alaska Department of Fish and Game',
    '2026 Southeast Alaska Sport Fishing Regulations Summary Book',
    'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf',
    2026, now(), 'official', 'verified',
    'Regional summary only. Rules differ by management area, water type, residency, and emergency order. Check current ADF&G emergency orders and the exact drainage or marine management area. Checked November 26, 2026.'
  ) returning id into v_source_id;

  -- Freshwater salmon: region-wide rules, with king salmon closed outside named exceptions.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, minimum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  values (
    'AK','Chinook Salmon','chinook-salmon','region','Southeast Alaska freshwater (outside Yakutat)',
    'southeast-alaska-freshwater','freshwater',
    'Closed unless a listed management-area exception or emergency order opens the fishery.',
    'No general retention limit while closed.',
    'No general retention limit while closed.',
    null,
    'Closed to king salmon fishing in Southeast Alaska freshwater outside the Yakutat Area, except listed Juneau/Glacier Bay, Sitka, Petersburg/Wrangell, and Ketchikan management-area exceptions. Yakutat has separate resident/nonresident limits.',
    jsonb_build_object(
      'region','Southeast Alaska freshwater outside Yakutat.',
      'season','Closed to king salmon fishing except management-area exceptions.',
      'exceptions','Juneau/Glacier Bay, Sitka, Petersburg/Wrangell, and Ketchikan Management Areas have separate rules.',
      'yakutat','Yakutat Area has separate rules: residents 1 per day/1 in possession at 20 inches or longer; under 20 inches 10 per day/10 in possession. Nonresidents have annual limit of 1 fish at 20 inches or longer; under 20 inches 10 per day/10 in possession.',
      'important','Check the exact management area and current emergency orders.'
    ),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, King Salmon.',
    v_source_id,'verified',now()
  );

  for r in
    select value->>0 as species_name, value->>1 as species_key
    from jsonb_array_elements(v_salmon)
    where value->>1 <> 'chinook-salmon'
  loop
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,waterbody_name,
      waterbody_key,waterbody_type,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'AK',r.species_name,r.species_key,'region',
      'Southeast Alaska freshwater outside Yakutat','southeast-alaska-freshwater','freshwater',
      'Open year-round unless a special regulation or emergency order applies.',
      case when r.species_key='coho-salmon'
        then '6 per day in Southeast Alaska at 16 inches or longer; fish under 16 inches are included in a 10-per-day combined limit with chum, coho, pink, and sockeye.'
        else '6 per day of this species at 16 inches or longer; fish under 16 inches are included in a 10-per-day combined limit with chum, coho, pink, and sockeye.'
      end,
      case when r.species_key='coho-salmon'
        then '12 in possession at 16 inches or longer; under-16-inch salmon are included in a 10-fish combined possession limit.'
        else '12 in possession of this species at 16 inches or longer; under-16-inch salmon are included in a 10-fish combined possession limit.'
      end,
      '16 inches for the species-specific limit; under-16-inch fish have a separate combined limit.',
      'Area-specific exceptions and emergency orders may change these limits.',
      jsonb_build_object(
        'region','Southeast Alaska freshwater outside Yakutat.',
        'size_16_inches_or_longer','6 of each species per day and 12 of each species in possession.',
        'under_16_inches','10 per day and 10 in possession combined for chum, coho, pink, and sockeye salmon, including kokanee.',
        'important','Special management-area rules and emergency orders override this general summary.'
      ),
      '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Salmon.',
      v_source_id,'verified',now()
    );
  end loop;

  -- Kokanee is expressly included with sockeye in the under-16-inch combination and the 16-inch sockeye group.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,season_open,daily_bag_limit,
    possession_limit,special_restrictions,rule_details,official_reference,
    source_id,verification_status,verified_at
  ) values (
    'AK','Kokanee Salmon','kokanee-salmon','region',
    'Southeast Alaska freshwater','southeast-alaska-freshwater','freshwater',
    'Open year-round unless a special regulation or emergency order applies.',
    'Included with sockeye salmon: 6 per day at 16 inches or longer; under-16-inch fish are part of the 10-per-day combined salmon limit.',
    '12 in possession at 16 inches or longer; under-16-inch fish are part of the 10-fish combined possession limit.',
    'Kokanee is expressly included in the sockeye salmon group for these summary limits.',
    jsonb_build_object('16_inches_or_longer','Included with sockeye salmon: 6 per day and 12 in possession.','under_16_inches','Included in the 10 per day / 10 in possession combined limit for chum, coho, pink, and sockeye salmon, including kokanee.','important','Check special area rules and emergency orders.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Salmon.',
    v_source_id,'verified',now()
  );

  -- Trout and char rules in freshwater.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,daily_bag_limit,possession_limit,
    minimum_length,maximum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Rainbow Trout','rainbow-trout','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '2 per day combined with cutthroat trout','2 combined',
    '11 inches minimum','22 inches maximum',
    'Rainbow and cutthroat trout share one combined limit.',
    jsonb_build_object('combined_species','Rainbow Trout and Cutthroat Trout.','daily_limit','2 per day combined.','possession_limit','2 combined.','size_limit','11-inch minimum and 22-inch maximum.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Cutthroat and Rainbow Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Steelhead','steelhead','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '1 per day at 36 inches or longer','2 in possession',
    '36 inches minimum',null,
    'Annual limit of 2 fish; harvest record required.',
    jsonb_build_object('daily_limit','1 per day at 36 inches or longer.','possession_limit','2.','annual_limit','2 fish.','harvest_record','Required.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Steelhead Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Dolly Varden','dolly-varden','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '10 per day','10 in possession',null,null,
    'No size limit stated in the regional general rule; special waters may differ.',
    jsonb_build_object('daily_limit','10 per day.','possession_limit','10.','size_limit','No size limit in the regional general rule.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Dolly Varden.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Brook Trout','brook-trout','region','Southeast Alaska freshwater',
    'southeast-alaska-freshwater','freshwater',
    '10 per day','10 in possession',null,null,
    'No size limit stated in the regional general rule; special waters may differ.',
    jsonb_build_object('daily_limit','10 per day.','possession_limit','10.','size_limit','No size limit in the regional general rule.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Freshwater, Brook Trout.',
    v_source_id,'verified',now()
  );

  -- Saltwater salmon and steelhead rules. King salmon limits are emergency-order driven.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,season_open,daily_bag_limit,
    possession_limit,minimum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Chinook Salmon','chinook-salmon','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'Limits for 2026 are established by emergency order under the Southeast Alaska King Salmon Management Plan.',
    'Check current emergency order; no fixed general number in the summary.',
    'Check current emergency order.',
    '28 inches minimum; fish under 28 inches may not be retained.',
    'Nonresidents require a harvest record. Charter operators and crew may not keep king salmon while clients are aboard.',
    jsonb_build_object('minimum_size','28 inches.','under_28_inches','Retention prohibited.','bag_and_possession','Established annually by emergency order.','nonresident','Harvest record required.','charter_crew','Charter operators and crew may not retain king salmon while clients are aboard.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, King Salmon.',
    v_source_id,'verified',now()
  );

  for r in
    select value->>0 as species_name, value->>1 as species_key
    from jsonb_array_elements(v_salmon)
    where value->>1 <> 'chinook-salmon'
  loop
    insert into public.regulation_rules (
      state_code,species_name,species_key,rule_scope,waterbody_name,
      waterbody_key,waterbody_type,season_open,daily_bag_limit,
      possession_limit,minimum_length,special_restrictions,rule_details,
      official_reference,source_id,verification_status,verified_at
    ) values (
      'AK',r.species_name,r.species_key,'region',
      'Southeast Alaska saltwater','southeast-alaska-saltwater','saltwater',
      'Open year-round unless a special regulation or emergency order applies.',
      '6 per day of each species at 16 inches or longer; under-16-inch salmon are included in a 10-per-day combined limit.',
      '12 in possession of each species at 16 inches or longer; under-16-inch salmon are included in a 10-fish combined possession limit.',
      '16 inches for the species-specific limit; under-16-inch fish have a separate combined limit.',
      'Management-area rules and emergency orders may modify these limits.',
      jsonb_build_object('16_inches_or_longer','6 of each species per day and 12 of each species in possession.','under_16_inches','10 per day and 10 in possession combined for chum, coho, pink, and sockeye salmon.','important','Check the current management-area rules and emergency orders.'),
      '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Salmon.',
      v_source_id,'verified',now()
    );
  end loop;

  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,daily_bag_limit,possession_limit,
    minimum_length,maximum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Steelhead','steelhead','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    '1 per day at 36 inches or longer','2 in possession',
    '36 inches minimum',null,
    'Annual limit of 2 fish; harvest record required.',
    jsonb_build_object('daily_limit','1 per day at 36 inches or longer.','possession_limit','2.','annual_limit','2 fish.','harvest_record','Required.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Steelhead Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Rainbow Trout','rainbow-trout','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    '2 per day combined with cutthroat trout','2 combined',
    '11 inches minimum','22 inches maximum',
    'Rainbow and cutthroat trout share one combined limit.',
    jsonb_build_object('combined_species','Rainbow Trout and Cutthroat Trout.','daily_limit','2 per day combined.','possession_limit','2 combined.','size_limit','11-inch minimum and 22-inch maximum.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Cutthroat and Rainbow Trout.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Dolly Varden','dolly-varden','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    '10 per day','10 in possession',null,null,
    'No size limit stated in the regional general rule; special waters may differ.',
    jsonb_build_object('daily_limit','10 per day.','possession_limit','10.','size_limit','No size limit in the regional general rule.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Dolly Varden.',
    v_source_id,'verified',now()
  );

  -- Marine species with species-specific general regional provisions.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,
    waterbody_key,waterbody_type,season_open,daily_bag_limit,
    possession_limit,minimum_length,special_restrictions,rule_details,
    official_reference,source_id,verification_status,verified_at
  ) values
  (
    'AK','Lingcod','lingcod','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'May 16-November 30 for Alaska residents; area-specific seasonal openings apply.',
    'Residents: 1 per day. Nonresidents: 1 per day.',
    'Residents: 2. Nonresidents: 1.',
    null,
    'Nonresidents outside Yakutat have an annual limit of 2: one fish of any size and one fish 55 inches or longer. Yakutat has a separate nonresident annual rule. Charter operators and crew may not retain lingcod while clients are aboard.',
    jsonb_build_object('resident_season','May 16-November 30.','resident_limit','1 per day, 2 in possession, no size limit.','nonresident_limit','1 per day, 1 in possession.','nonresident_annual','Outside Yakutat: 2 annually, one of any size and one 55 inches or longer; harvest record required.','area_seasons','Northern Southeast May 16-June 14 and September 1-November 30; Central Southeast Outside May 16-June 30 and September 1-November 30; Southern Southeast Outer Coast May 16-July 31 and September 1-November 30; Southern Southeast Inside Waters May 16-November 30; Yakutat May 16-November 30.','charter_crew','Charter operators and crew may not retain lingcod while clients are aboard.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Lingcod.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Pacific Halibut','pacific-halibut','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'February 1-December 31; closed January 1-31.',
    'Unguided anglers: 2 per day.',
    'Unguided anglers: 4.',
    null,
    'Federal rules govern halibut. Guided/charter bag, possession, size, landing, and in-season rules must be checked with NOAA. Proxy fishing is prohibited. Special onboard filleting requirements apply.',
    jsonb_build_object('season','February 1-December 31; closed January 1-31.','unguided_limit','2 per day, 4 in possession, no size limit in this state summary.','federal_management','Pacific halibut is federally managed under international treaty.','guided_anglers','Consult current federal rules for guided anglers.','proxy_fishing','Not allowed.','filleting','Federal/state onboard filleting and skin-identification requirements apply.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Halibut.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Sablefish','sablefish','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'Open year-round unless a special regulation or emergency order applies.',
    'Residents: 6 per day. Nonresidents: 4 per day.',
    'Residents: 6. Nonresidents: 4.',
    null,
    'Nonresidents have an 8-fish annual limit and must keep a harvest record.',
    jsonb_build_object('resident_limit','6 per day, 6 in possession, no size limit.','nonresident_limit','4 per day, 4 in possession, no size limit.','nonresident_annual','8 fish; harvest record required.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, Sablefish.',
    v_source_id,'verified',now()
  ),
  (
    'AK','Rockfish','rockfish','region','Southeast Alaska saltwater',
    'southeast-alaska-saltwater','saltwater',
    'Open year-round unless a species-group or management-area closure applies.',
    'Pelagic: 3 per day. Slope: 1 per day. Demersal shelf: residents 1 per day; nonresidents 1 annually during July 1-August 25.',
    'Pelagic: 6. Slope: 2. Demersal shelf: residents 2; nonresidents 1.',
    null,
    'All sport fishing vessels must carry a functional deepwater release device. Released rockfish must be returned to depth of capture or 100 feet, whichever is shallower. Species-group definitions and area exceptions apply.',
    jsonb_build_object('pelagic_group','3 per day, 6 in possession; no size limit, except Sitka Area (CSEO).','slope_group','1 per day, 2 in possession; no size limit.','demersal_shelf_residents','1 per day, 2 in possession; no size limit.','demersal_shelf_nonresidents','July 1-August 25: 1 per day, 1 in possession, annual limit 1; harvest record required.','release_device','All vessels must carry a functional deepwater release device. Non-retained rockfish must be released at depth caught or 100 feet, whichever is shallower.','species_groups','Pelagic, slope, and demersal shelf groups have different species membership.'),
    '2026 Southeast Sport Fishing Regulations Summary Book, General Regulations — Saltwater, All Rockfish.',
    v_source_id,'verified',now()
  );

  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260014_alaska_southcentral_west_cook_inlet.sql
-- ============================================================================
-- FishBound Alaska regulations — Batch 3
-- 2026 Southcentral Alaska: West Cook Inlet only.
-- These records are NOT statewide Alaska rules and do not cover the rest of Southcentral.
-- Exact drainage-specific exceptions and current emergency orders must be checked before relying on a rule.
-- Official source: Alaska Department of Fish and Game, 2026 Southcentral Sport Fishing Regulations Summary,
-- West Cook Inlet, pages 11-13.
-- https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf
-- Emergency Orders: https://www.adfg.alaska.gov/sf/EONR

do $$
declare
  v_source_id uuid;
begin
  if exists (
    select 1 from public.regulation_rules rr
    join public.regulation_sources ss on ss.id = rr.source_id
    where ss.state_code = 'AK'
      and ss.source_url = 'https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf'
      and rr.waterbody_key = 'southcentral-west-cook-inlet'
  ) then
    raise notice 'Alaska West Cook Inlet batch already exists; skipping to avoid duplicate rows.';
  else
  insert into public.regulation_sources (
    state_code, agency_name, source_title, source_url, regulation_year,
    checked_at, source_type, verification_status, notes
  ) values (
    'AK',
    'Alaska Department of Fish and Game',
    '2026 Southcentral Alaska Sport Fishing Regulations Summary — West Cook Inlet',
    'https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf',
    2026, now(), 'official', 'verified',
    'West Cook Inlet general regulations only, 2026 summary pages 11-13. Not statewide and not a complete Southcentral rule set. Special drainage regulations and emergency orders override these general rules. Checked November 26, 2026.'
  ) returning id into v_source_id;

  -- Salmon species share one combined limit in West Cook Inlet.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, minimum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select
    'AK', s.species_name, s.species_key, 'region',
    'Southcentral Alaska — West Cook Inlet',
    'southcentral-west-cook-inlet', 'freshwater',
    'January 1-September 30 open; October 1-December 31 closed to all salmon fishing.',
    '16 inches or longer: 3 per day combined for chum, coho, pink, and sockeye salmon. Under 16 inches: 10 per day combined.',
    '16 inches or longer: 6 in possession combined for chum, coho, pink, and sockeye salmon. Under 16 inches: 10 in possession combined.',
    '16 inches separates the large-fish limit from the under-16-inch combined limit.',
    'These four species share the stated combined limit; special drainage rules and emergency orders may be stricter. A coho 16 inches or longer that is removed from the water must be retained and counts toward the angler’s bag limit. After taking a daily bag limit of coho 16 inches or longer from a West Cook Inlet drainage, fishing may not continue in West Cook Inlet waters that day.',
    jsonb_build_object(
      'combined_species','Chum Salmon, Coho Salmon, Pink Salmon, and Sockeye Salmon.',
      'season','January 1-September 30 open; October 1-December 31 closed to all salmon fishing.',
      '16_inches_or_longer','3 per day and 6 in possession combined for the four listed species.',
      'under_16_inches','10 per day and 10 in possession combined for the four listed species.',
      'coho_handling','A coho 16 inches or longer removed from the water must be retained and counts toward the bag limit of the angler who hooked it.',
      'coho_after_limit','After taking a daily bag limit of coho 16 inches or longer from a West Cook Inlet drainage, fishing may not continue in West Cook Inlet waters that day.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id, 'verified', now()
  from (values
    ('Chum Salmon','chum-salmon'),
    ('Coho Salmon','coho-salmon'),
    ('Pink Salmon','pink-salmon'),
    ('Sockeye Salmon','sockeye-salmon')
  ) as s(species_name,species_key);

  -- 2026 emergency-order closure for king salmon in West Cook Inlet.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  ) values (
    'AK','Chinook Salmon','chinook-salmon','region',
    'Southcentral Alaska — West Cook Inlet','southcentral-west-cook-inlet','freshwater',
    'Closed to king salmon fishing in 2026 by emergency order.',
    'No retention; fishing is closed.',
    'No retention while the fishery is closed.',
    'The 2026 West Cook Inlet summary identifies a closure by emergency order. This is a 2026 emergency-order status, not a permanent statewide rule; check current ADF&G emergency orders for later changes.',
    jsonb_build_object(
      '2026_status','King salmon fishing is closed in West Cook Inlet by emergency order.',
      'scope','West Cook Inlet only.',
      'important','Emergency orders can change during the season. Confirm current orders.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  );

  -- Rainbow trout and steelhead share one combined rule.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, maximum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select
    'AK', s.species_name, s.species_key, 'region',
    'Southcentral Alaska — West Cook Inlet',
    'southcentral-west-cook-inlet','freshwater',
    'Flowing waters: April 15-June 14 catch-and-release only; June 15-April 14 open. Lakes: open year-round.',
    '2 per day combined for rainbow/steelhead trout.',
    '2 in possession combined for rainbow/steelhead trout.',
    null,
    'Annual limit of 2 rainbow/steelhead trout 20 inches or longer taken north of the latitude of Point Adam from the listed Southcentral areas; harvest must be recorded immediately. Special drainage rules and emergency orders may differ.',
    jsonb_build_object(
      'combined_species','Rainbow Trout and Steelhead.',
      'flowing_waters_season','April 15-June 14: catch-and-release only; June 15-April 14: open.',
      'lake_season','Open year-round.',
      'daily_limit','2 per day combined.',
      'possession_limit','2 in possession combined.',
      'large_fish_limit','Only 1 fish may be 20 inches or longer.',
      'annual_limit','2 rainbow/steelhead trout 20 inches or longer taken north of the latitude of Point Adam from West Cook Inlet, Susitna River Drainage, Knik Arm, Anchorage Bowl, Kenai Lake drainages, Kenai River tributaries, and Kenai Peninsula.',
      'harvest_record','Immediately record any retained rainbow/steelhead trout 20 inches or longer.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  from (values
    ('Rainbow Trout','rainbow-trout'),
    ('Steelhead','steelhead')
  ) as s(species_name,species_key);

  -- Arctic char and Dolly Varden share a combined rule.
  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, maximum_length, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  )
  select
    'AK', s.species_name, s.species_key, 'region',
    'Southcentral Alaska — West Cook Inlet',
    'southcentral-west-cook-inlet','freshwater',
    'Open year-round unless special regulations or an emergency order apply.',
    '5 per day combined for Arctic Char and Dolly Varden.',
    '5 in possession combined for Arctic Char and Dolly Varden.',
    'Only 1 of the 5 may be 12 inches or longer.',
    'Arctic Char and Dolly Varden share one combined limit.',
    jsonb_build_object(
      'combined_species','Arctic Char and Dolly Varden.',
      'season','Open year-round unless special regulations or an emergency order apply.',
      'daily_limit','5 per day combined.',
      'possession_limit','5 in possession combined.',
      'size_restriction','Only 1 fish may be 12 inches or longer.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  from (values
    ('Arctic Char','arctic-char'),
    ('Dolly Varden','dolly-varden')
  ) as s(species_name,species_key);

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  ) values (
    'AK','Lake Trout','lake-trout','region',
    'Southcentral Alaska — West Cook Inlet','southcentral-west-cook-inlet','freshwater',
    'Open year-round unless special regulations or an emergency order apply.',
    '2 per day.',
    '2 in possession.',
    'No size limit is listed in the West Cook Inlet general species table. Special drainage regulations and emergency orders may differ.',
    jsonb_build_object(
      'season','Open year-round unless special regulations or an emergency order apply.',
      'daily_limit','2 per day.',
      'possession_limit','2 in possession.',
      'size_limit','No size limit listed in the West Cook Inlet general species table.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 12.',
    v_source_id,'verified',now()
  );

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope, waterbody_name,
    waterbody_key, waterbody_type, season_open, daily_bag_limit,
    possession_limit, special_restrictions, rule_details,
    official_reference, source_id, verification_status, verified_at
  ) values (
    'AK','Northern Pike','northern-pike','region',
    'Southcentral Alaska — West Cook Inlet','southcentral-west-cook-inlet','freshwater',
    'Open year-round unless special regulations or an emergency order apply.',
    'No limit.',
    'No limit.',
    'Live release is prohibited. Any northern pike caught may not be released alive back into the water. Special ice-fishing line allowances apply only in named waters.',
    jsonb_build_object(
      'season','Open year-round unless special regulations or an emergency order apply.',
      'daily_limit','No limit.',
      'possession_limit','No limit.',
      'live_release','Prohibited. Northern pike may not be released alive.',
      'special_gear_note','Special ice-fishing line allowances are limited to named waters in the official booklet.',
      'exceptions','Special drainage regulations and emergency orders override these general rules.'
    ),
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, West Cook Inlet, page 13.',
    v_source_id,'verified',now()
  );
  end if;
end $$;


-- ============================================================================
-- Consolidated from 202611260015_alaska_all_regions_master.sql
-- ============================================================================
-- FishBound Alaska master regional coverage — 2026
-- One-time add-on for the four ADF&G sport-fishing regions.
-- Existing Alaska records from migrations 013 and 014 are retained; this script adds
-- verified general rules for additional Northern, Southcentral, and Southwest subregions.
-- Southeast records already exist from migration 013.
--
-- IMPORTANT:
-- Alaska rules vary by drainage, lake, marine management area, residency, and emergency order.
-- This file records only the exact general rules identified in the cited 2026 official summaries.
-- It does NOT replace checking the exact named water and current emergency orders.
-- Do not interpret a regional/subregional record as statewide.
--
-- Official sources:
-- Northern 2026 booklet:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/northern/2026northern_sfregs_complete.pdf
-- Southcentral 2026 booklet:
-- https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf
-- Southwest 2026 booklet:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/Southwest/2026sw_sfregs_complete.pdf
-- Southeast 2026 general freshwater/saltwater rules already inserted in migration 013:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southeast/2026se_sfregs_general_freshwater_saltwater.pdf
-- Emergency Orders (override published summaries):
-- https://www.adfg.alaska.gov/sf/EONR

do $$
declare
  v_north_id uuid;
  v_sc_id uuid;
  v_sw_id uuid;
begin
  -- Reuse existing source rows if this script is run more than once.
  select id into v_north_id from public.regulation_sources
  where state_code='AK' and source_title='2026 Northern Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;
  if v_north_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'AK','Alaska Department of Fish and Game',
      '2026 Northern Alaska Sport Fishing Regulations Summary Book',
      'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/northern/2026northern_sfregs_complete.pdf',
      2026,now(),'official','verified',
      'Northern drainage-specific general rules transcribed from the 2026 ADF&G booklet. Special waters and emergency orders override these records.'
    ) returning id into v_north_id;
  end if;

  select id into v_sc_id from public.regulation_sources
  where state_code='AK' and source_title='2026 Southcentral Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;
  if v_sc_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'AK','Alaska Department of Fish and Game',
      '2026 Southcentral Alaska Sport Fishing Regulations Summary Book',
      'https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf',
      2026,now(),'official','verified',
      'Susitna River Drainage Unit 1 general rules from the 2026 ADF&G booklet. Other Southcentral areas have separate rules.'
    ) returning id into v_sc_id;
  end if;

  select id into v_sw_id from public.regulation_sources
  where state_code='AK' and source_title='2026 Southwest Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;
  if v_sw_id is null then
    insert into public.regulation_sources (
      state_code,agency_name,source_title,source_url,regulation_year,
      checked_at,source_type,verification_status,notes
    ) values (
      'AK','Alaska Department of Fish and Game',
      '2026 Southwest Alaska Sport Fishing Regulations Summary Book',
      'https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/Southwest/2026sw_sfregs_complete.pdf',
      2026,now(),'official','verified',
      'Alaska Peninsula and Aleutian Islands freshwater general rules from the 2026 ADF&G booklet. Bristol Bay and Kodiak have distinct rules.'
    ) returning id into v_sw_id;
  end if;

  -- NORTHERN: Northwestern drainages (not all Northern Alaska waters).
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Northern Alaska — Northwestern Drainages','northern-northwestern-drainages',
    x.water_type,x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Northern Alaska Sport Fishing Regulations Summary, Northwestern Drainages, General Regulations.',
    v_north_id,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','20 inches or longer: 1 per day. Under 20 inches: 10 per day.','20 inches or longer: 1 in possession. Under 20 inches: 10 in possession.','20 inches separates the two limit groups.','A king salmon removed from the water must be retained and counts toward the angler’s limit. Check special waters and emergency orders.','{"20_inches_or_longer":"1 per day, 1 in possession.","under_20_inches":"10 per day, 10 in possession.","exceptions":"Special drainage rules and emergency orders may override."}'::jsonb),
    ('Chum Salmon','chum-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with coho, pink, and sockeye salmon.','10 in possession combined with coho, pink, and sockeye salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Coho Salmon','coho-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with chum, pink, and sockeye salmon.','10 in possession combined with chum, pink, and sockeye salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Pink Salmon','pink-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with chum, coho, and sockeye salmon.','10 in possession combined with chum, coho, and sockeye salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day combined with chum, coho, and pink salmon.','10 in possession combined with chum, coho, and pink salmon.',null,'The four listed salmon species share one combined limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"10 combined per day.","possession_limit":"10 combined in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Arctic Char','arctic-char','freshwater','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Dolly Varden and Lake Trout. Flowing and salt waters: 10 per day combined with Dolly Varden and Lake Trout.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Dolly Varden and Lake Trout; flowing/saltwater group may include no more than 2 Lake Trout.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession combined; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Dolly Varden','dolly-varden','freshwater','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Lake Trout. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Lake Trout; flowing/saltwater group may include no more than 2 Lake Trout.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession combined; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Lake Trout','lake-trout','freshwater','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Dolly Varden. Flowing and salt waters: included in 10-fish combined limit.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Dolly Varden; no more than 2 Lake Trout may be retained in the flowing/saltwater group.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession combined; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Northern Pike','northern-pike','freshwater','Open year-round unless special regulations or an emergency order apply.','10 per day.','10 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Burbot','burbot','freshwater','Open year-round unless special regulations or an emergency order apply.','15 per day.','15 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"15 per day.","possession_limit":"15 in possession.","size_limit":"No size limit in the Northwestern general rule."}'::jsonb),
    ('Pacific Halibut','pacific-halibut','saltwater','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federal rules govern Pacific Halibut. Guided anglers must check current federal limits; special filleting/identification requirements apply.','{"season":"February 1-December 31 open; January 1-31 closed.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits and in-season changes are federal."}'::jsonb)
  ) as x(species_name,species_key,water_type,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='northern-northwestern-drainages'
      and q.verification_status='verified'
  );

  -- NORTHERN: Kuskokwim and Goodnews drainages.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Northern Alaska — Kuskokwim and Goodnews Drainages','northern-kuskokwim-goodnews',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Northern Alaska Sport Fishing Regulations Summary, Kuskokwim and Goodnews Drainages, page 10.',
    v_north_id,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','May 1-July 25 open; otherwise closed unless a special regulation or emergency order applies.','20 inches or longer: 3 per day; only 2 may be 28 inches or longer. Under 20 inches: 10 per day.','20 inches or longer: 3 in possession; only 2 may be 28 inches or longer. Under 20 inches: 10 in possession.','20 inches; maximum 2 fish at least 28 inches.','King salmon season is specifically May 1-July 25 in the 2026 general rule. Check current emergency orders.','{"season":"May 1-July 25 open.","20_inches_or_longer":"3 per day, 3 in possession; only 2 may be 28 inches or longer.","under_20_inches":"10 per day, 10 in possession."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Coho, Pink, and Sockeye Salmon.','5 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Chum, Pink, and Sockeye Salmon.','5 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Chum, Coho, and Sockeye Salmon.','5 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Chum, Coho, and Pink Salmon.','5 in possession combined with Chum, Coho, and Pink Salmon.',null,'Combined salmon limit applies to the four species.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"5 combined per day.","possession_limit":"5 combined in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Dolly Varden and Lake Trout. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Dolly Varden and Lake Trout; no more than 2 Lake Trout may be included.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Lake Trout. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Lake Trout; no more than 2 Lake Trout may be included.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations or an emergency order apply.','Lakes: 2 per day combined with Arctic Char and Dolly Varden. Flowing and salt waters: 10 per day combined.','Lakes: 2 combined. Flowing and salt waters: 10 combined.','In flowing and salt waters, only 2 of the combined fish may be 20 inches or longer.','Shares a combined limit with Arctic Char and Dolly Varden; no more than 2 Lake Trout may be included.','{"combined_species":"Arctic Char, Dolly Varden, and Lake Trout.","lakes":"2 per day, 2 in possession combined; no size limit.","flowing_and_salt_waters":"10 per day, 10 in possession; only 2 may be 20 inches or longer and only 2 may be Lake Trout."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations or an emergency order apply.','2 per day.','2 in possession.','Only 1 may be 20 inches or longer.','Check special drainage rules and emergency orders.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","large_fish_limit":"Only 1 may be 20 inches or longer."}'::jsonb),
    ('Northern Pike','northern-pike','Open year-round unless special regulations or an emergency order apply.','10 per day.','10 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit in the general rule."}'::jsonb),
    ('Burbot','burbot','Open year-round unless special regulations or an emergency order apply.','15 per day.','15 in possession.',null,'Check special drainage rules and emergency orders.','{"daily_limit":"15 per day.","possession_limit":"15 in possession.","size_limit":"No size limit in the general rule."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='northern-kuskokwim-goodnews'
      and q.verification_status='verified'
  );

  -- SOUTHWEST: Alaska Peninsula and Aleutian Islands freshwater.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southwest Alaska — Alaska Peninsula and Aleutian Islands Freshwater',
    'southwest-alaska-peninsula-aleutians','freshwater',x.season_text,
    x.daily_text,x.possession_text,x.minimum_text,x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Alaska Peninsula and Aleutian Islands Freshwater, page 19.',
    v_sw_id,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','January 1-July 25 open; closed outside this season unless a special regulation or emergency order applies.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 2 in possession. Under 20 inches: 10 in possession.','20 inches minimum for the 2-fish limit.','Annual limit of 5 Chinook Salmon 20 inches or longer; harvest record required. Chignik River drainage was closed by 2026 emergency order.','{"season":"January 1-July 25 open.","20_inches_or_longer":"2 per day, 2 in possession.","under_20_inches":"10 per day, 10 in possession.","annual_limit":"5 Chinook Salmon 20 inches or longer; harvest record required.","closure":"Chignik River drainage closed by 2026 emergency order."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Coho, Pink, and Sockeye at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit: 5 per day and 5 in possession at 20 inches or longer, with species-specific sublimits for coho and sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Chum, Pink, and Sockeye at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit: 5 per day and 5 in possession at 20 inches or longer, with no more than 2 Coho.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Chum, Coho, and Sockeye at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit and named species sublimits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order apply.','Remote Zone: 5 per day combined with Chum, Coho, and Pink at 20 inches or longer; under 20 inches: 10 combined.','Remote Zone: 10 in possession combined at 20 inches or longer; under 20 inches: 10 combined.','20 inches separates the size groups.','Unalaska Bay Drainages have a separate combined limit and named species sublimits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","remote_zone":"20 inches or longer: 5 per day, 10 in possession combined; under 20 inches: 10 per day, 10 in possession combined.","unalaska_bay":"20 inches or longer: 5 per day, 5 in possession; only 2 may be Coho and only 2 may be Sockeye. Under 20 inches: 10 per day, 10 in possession."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations or an emergency order apply.','2 per day combined with Steelhead.','2 in possession combined with Steelhead.',null,'Only 1 may be 20 inches or longer. Annual limit of 2 fish 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","daily_limit":"2 per day, 2 in possession combined.","large_fish_limit":"Only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Steelhead','steelhead','Open year-round unless special regulations or an emergency order apply.','2 per day combined with Rainbow Trout.','2 in possession combined with Rainbow Trout.',null,'Only 1 may be 20 inches or longer. Annual limit of 2 fish 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","daily_limit":"2 per day, 2 in possession combined.","large_fish_limit":"Only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations or an emergency order apply.','10 per day.','10 in possession.',null,'No size limit in the Alaska Peninsula/Aleutian Islands freshwater general rule; special waters may differ.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit in the general rule."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='southwest-alaska-peninsula-aleutians'
      and q.verification_status='verified'
  );

  -- SOUTHCENTRAL: Susitna River Drainage Unit 1.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — Susitna River Drainage Unit 1','southcentral-susitna-unit-1',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Susitna River Drainage, Unit 1, page 17.',
    v_sc_id,'2026-01-01','verified',now()
  from (values
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order apply.','16 inches or longer: 3 per day combined with Coho and Sockeye. Under 16 inches: 10 per day combined.','16 inches or longer: 6 in possession combined with Coho and Sockeye. Under 16 inches: 10 in possession combined.','16 inches separates the size groups.','The 3-fish large salmon limit is shared with Coho and Sockeye.','{"combined_species":"Chum, Coho, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 6 in possession combined.","under_16_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order apply.','16 inches or longer: 3 per day combined with Chum and Sockeye. Under 16 inches: 10 per day combined.','16 inches or longer: 6 in possession combined with Chum and Sockeye. Under 16 inches: 10 in possession combined.','16 inches separates the size groups.','The 3-fish large salmon limit is shared with Chum and Sockeye. Area-specific coho handling and after-limit restrictions may apply.','{"combined_species":"Chum, Coho, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 6 in possession combined.","under_16_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order apply.','16 inches or longer: 3 per day combined with Chum and Coho. Under 16 inches: 10 per day combined.','16 inches or longer: 6 in possession combined with Chum and Coho. Under 16 inches: 10 in possession combined.','16 inches separates the size groups.','The 3-fish large salmon limit is shared with Chum and Coho.','{"combined_species":"Chum, Coho, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 6 in possession combined.","under_16_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order apply.','6 per day.','6 in possession.',null,'No size limit in this Unit 1 general rule.','{"daily_limit":"6 per day.","possession_limit":"6 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Flowing waters: April 15-June 14 catch-and-release only; June 15-April 14 open. Lakes: open year-round.','Flowing and unstocked lakes: 2 per day combined with Steelhead. Stocked lakes: 5 per day combined with Steelhead.','Flowing and unstocked lakes: 2 combined. Stocked lakes: 5 combined.','Only 1 may be 20 inches or longer.','Rainbow Trout and Steelhead share a combined limit. Specific stocked-lake and drainage rules may differ.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"April 15-June 14: catch-and-release only. June 15-April 14: 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","unstocked_lakes":"Open year-round; 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","stocked_lakes":"Open year-round; 5 per day, 5 in possession combined; only 1 may be 20 inches or longer."}'::jsonb),
    ('Steelhead','steelhead','Flowing waters: April 15-June 14 catch-and-release only; June 15-April 14 open. Lakes: open year-round.','Flowing and unstocked lakes: 2 per day combined with Rainbow Trout. Stocked lakes: 5 per day combined.','Flowing and unstocked lakes: 2 combined. Stocked lakes: 5 combined.','Only 1 may be 20 inches or longer.','Rainbow Trout and Steelhead share a combined limit. Specific stocked-lake and drainage rules may differ.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"April 15-June 14: catch-and-release only. June 15-April 14: 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","unstocked_lakes":"Open year-round; 2 per day, 2 in possession combined; only 1 may be 20 inches or longer.","stocked_lakes":"Open year-round; 5 per day, 5 in possession combined; only 1 may be 20 inches or longer."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Dolly Varden in unstocked lakes and flowing waters; stocked lakes also have a 5-fish combined limit.','5 in possession combined with Dolly Varden.','In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.','Arctic Char and Dolly Varden share a combined limit; stocked lakes may have separate details.','{"combined_species":"Arctic Char and Dolly Varden.","unstocked_lakes_and_flowing_waters":"5 per day, 5 in possession combined; only 1 may be 12 inches or longer.","stocked_lakes":"5 per day, 5 in possession combined; check stocked-lake exceptions."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations or an emergency order apply.','5 per day combined with Arctic Char in unstocked lakes and flowing waters; stocked lakes also have a 5-fish combined limit.','5 in possession combined with Arctic Char.','In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.','Arctic Char and Dolly Varden share a combined limit; stocked lakes may have separate details.','{"combined_species":"Arctic Char and Dolly Varden.","unstocked_lakes_and_flowing_waters":"5 per day, 5 in possession combined; only 1 may be 12 inches or longer.","stocked_lakes":"5 per day, 5 in possession combined; check stocked-lake exceptions."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations or an emergency order apply.','2 per day.','2 in possession.',null,'No size limit in the Unit 1 general table; special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit in the Unit 1 general table."}'::jsonb),
    ('Burbot','burbot','Open year-round unless special regulations or an emergency order apply.','5 per day.','5 in possession.',null,'No size limit in the Unit 1 general table; special waters and set-line rules may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","size_limit":"No size limit in the Unit 1 general table."}'::jsonb),
    ('Northern Pike','northern-pike','Open year-round unless special regulations or an emergency order apply.','No limit.','No limit.',null,'Live release is prohibited in the Susitna River Drainage. Pike must not be released alive.','{"daily_limit":"No limit.","possession_limit":"No limit.","live_release":"Prohibited; live northern pike may not be released."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key and q.waterbody_key='southcentral-susitna-unit-1'
      and q.verification_status='verified'
  );

end $$;

-- This is a single add-on script for all four ADF&G regions when combined with
-- the already-run Southeast and West Cook Inlet records. It intentionally does
-- not invent missing rules for every lake, river, or marine management area.
-- Check the exact location and current emergency orders before using any limit.


-- ============================================================================
-- Consolidated from 202611260016_alaska_remaining_regions_batch.sql
-- ============================================================================
-- FishBound Alaska remaining regional rules — 2026
-- Adds verified general rules for Bristol Bay, Kodiak, Kenai Peninsula,
-- North Gulf Coast, and Prince William Sound.
-- This is additive and safe to run again: it skips an existing verified
-- record with the same state/species/waterbody key.
--
-- These are regional/general summaries, NOT a complete list of every special
-- stream, lake, marine statistical area, or emergency order. Exact-water rules
-- take precedence. ADF&G emergency orders can change limits during the season.
--
-- Official sources:
-- Southwest 2026 booklet:
-- https://www.adfg.alaska.gov/static/regulations/fishregulations/PDFs/Southwest/2026sw_sfregs_complete.pdf
-- Southcentral 2026 booklet:
-- https://newsrelease.adfg.alaska.gov/static/regulations/fishregulations/PDFs/southcentral/2026sc_sfregs_complete.pdf
-- ADF&G emergency orders:
-- https://www.adfg.alaska.gov/sf/EONR
--
-- Relevant 2026 updates incorporated:
-- Bristol Bay: Naknek king salmon update; Nushagak and Wood River sockeye limits 10/day and 10 possession through Dec. 31.
-- Kodiak: Buskin sockeye closure; Ayakulik sockeye limit 10; Kodiak/Afognak rockfish and northern Afognak/Shuyak lingcod restrictions.
-- PWS: 2026 king salmon saltwater emergency limit April 1-Sept. 15.

do $$
declare
  v_sw uuid;
  v_sc uuid;
begin
  select id into v_sw from public.regulation_sources
  where state_code='AK'
    and source_title='2026 Southwest Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;

  select id into v_sc from public.regulation_sources
  where state_code='AK'
    and source_title='2026 Southcentral Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc limit 1;

  if v_sw is null or v_sc is null then
    raise exception 'FishBound Alaska 2026 source rows are missing. Run the Alaska master migration 202611260015 first.';
  end if;

  -- BRISTOL BAY: general fresh and salt waters.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southwest Alaska — Bristol Bay General Fresh and Salt Waters',
    'bristol-bay-general',x.water_type,x.season_text,x.daily_text,x.possession_text,
    x.minimum_text,x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Bristol Bay, pages 10-11.',
    v_sw,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','freshwater','May 1-July 31 for king salmon; check exact drainage rules.','20 inches or longer: 3 per day; only 1 may be 28 inches or longer. Under 20 inches: 10 per day.','20 inches or longer: 3 in possession; under 20 inches: 10 in possession.','20 inches; only 1 fish 28 inches or longer in the daily/possession group.','Annual limit 5 fish 20 inches or longer across Bristol Bay fresh and salt waters. Nushagak/Mulchatna maximum 4; Wood River maximum 2. Naknek drainage has its own 2026 annual sublimit. A fish removed from water must be retained.','{"season":"May 1-July 31.","freshwater_20_inches_or_longer":"3 per day, 3 in possession; only 1 may be 28 inches or longer.","freshwater_under_20_inches":"10 per day, 10 in possession.","annual_limit":"5 fish 20 inches or longer across Bristol Bay fresh and salt waters; max 4 from Nushagak/Mulchatna and max 2 from Wood River. Check Naknek drainage annual sublimit separately.","handling":"A king salmon removed from the water must be retained."}'::jsonb),
    ('Chinook Salmon','chinook-salmon','saltwater','May 1-July 31 for king salmon; check exact management area rules.','3 per day; only 2 may be 28 inches or longer.','3 in possession; only 2 may be 28 inches or longer.','Only 2 may be 28 inches or longer.','Annual limit 5 fish 20 inches or longer across Bristol Bay fresh and salt waters. Exact drainage/area rules may be more restrictive. A fish removed from water must be retained.','{"season":"May 1-July 31.","daily_limit":"3 per day, 3 in possession; only 2 may be 28 inches or longer.","annual_limit":"5 fish 20 inches or longer across Bristol Bay fresh and salt waters; drainage sublimits apply.","handling":"A king salmon removed from the water must be retained."}'::jsonb),
    ('Chum Salmon','chum-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Coho, Pink, and Sockeye Salmon.','5 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Nushagak/Mulchatna and Wood River sockeye emergency limits are 10 per day and 10 in possession through Dec. 31, 2026; those sockeye limits are in combination with the 5-fish limit for other salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","emergency_order_note":"Nushagak/Mulchatna and Wood River sockeye limits are 10 per day and 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Coho Salmon','coho-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Chum, Pink, and Sockeye Salmon.','5 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Nushagak/Mulchatna and Wood River sockeye emergency limits are 10 per day and 10 in possession through Dec. 31, 2026; other salmon remain 5 combined.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","emergency_order_note":"Nushagak/Mulchatna and Wood River sockeye limits are 10 per day and 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Pink Salmon','pink-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Chum, Coho, and Sockeye Salmon.','5 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Nushagak/Mulchatna and Wood River sockeye emergency limits are 10 per day and 10 in possession through Dec. 31, 2026; other salmon remain 5 combined.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","emergency_order_note":"Nushagak/Mulchatna and Wood River sockeye limits are 10 per day and 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','freshwater','Open year-round unless a special regulation or emergency order applies.','5 per day combined with Chum, Coho, and Pink Salmon in general Bristol Bay waters.','5 in possession combined in general Bristol Bay waters.',null,'Nushagak/Mulchatna and Wood River drainages have a 2026 emergency limit of 10 sockeye per day and 10 in possession through Dec. 31, 2026.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"5 per day, 5 in possession combined.","nushagak_mulchatna_eo":"Sockeye: 10 per day, 10 in possession through 2026-12-31; other salmon remain 5 combined.","wood_river_eo":"Sockeye: 10 per day, 10 in possession through 2026-12-31; other salmon remain 5 combined."}'::jsonb),
    ('Arctic Char','arctic-char','freshwater','June 8-October 31 and November 1-June 7; see seasonal limits.','June 8-October 31: 3 per day combined with Dolly Varden. November 1-June 7: 10 per day combined.','June 8-October 31: 3 in possession combined. November 1-June 7: 10 in possession combined.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","june_8_october_31":"3 per day, 3 in possession combined.","november_1_june_7":"10 per day, 10 in possession combined."}'::jsonb),
    ('Dolly Varden','dolly-varden','freshwater','June 8-October 31 and November 1-June 7; see seasonal limits.','June 8-October 31: 3 per day combined with Arctic Char. November 1-June 7: 10 per day combined.','June 8-October 31: 3 in possession combined. November 1-June 7: 10 in possession combined.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","june_8_october_31":"3 per day, 3 in possession combined.","november_1_june_7":"10 per day, 10 in possession combined."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','freshwater','Open year-round; seasonal bag limits apply.','June 8-October 31: 2 per day. November 1-June 7: 5 per day.','June 8-October 31: 2 in possession. November 1-June 7: 5 in possession.','Only 1 may be 20 inches or longer.','Bristol Bay general freshwater rule. Special waters may differ.','{"june_8_october_31":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","november_1_june_7":"5 per day, 5 in possession; only 1 may be 20 inches or longer."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','freshwater','Open year-round unless a special regulation applies.','2 per day.','2 in possession.',null,'Special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','freshwater','Open year-round unless a special regulation applies.','4 per day.','4 in possession.',null,'Special waters may differ.','{"daily_limit":"4 per day.","possession_limit":"4 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Northern Pike','northern-pike','freshwater','Open year-round unless a special regulation applies.','5 per day.','5 in possession.','Only 1 may be 30 inches or longer.','Special waters may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","large_fish_limit":"Only 1 may be 30 inches or longer."}'::jsonb),
    ('Burbot','burbot','freshwater','Open year-round unless a special regulation applies.','15 per day.','15 in possession.',null,'Special waters may differ.','{"daily_limit":"15 per day.","possession_limit":"15 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Pacific Halibut','pacific-halibut','saltwater','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federally managed. Guided angler limits are set by federal regulations.','{"season":"February 1-December 31 open.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits are federal."}'::jsonb)
  ) as x(species_name,species_key,water_type,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='bristol-bay-general' and q.verification_status='verified'
  );

  -- BRISTOL BAY: current 2026 sockeye emergency-order areas.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,special_restrictions,
    rule_details,official_reference,source_id,effective_from,effective_to,
    verification_status,verified_at
  )
  select 'AK','Sockeye Salmon','sockeye-salmon','waterbody',x.area_name,x.area_key,
    'freshwater','June 30-December 31, 2026','10 per day','10 in possession',
    '2026 ADF&G emergency order: limit increased to 10 sockeye per day and 10 in possession. Other salmon, except king and sockeye, remain 5 combined.',
    x.details,x.reference,v_sw,'2026-06-30','2026-12-31','verified',now()
  from (values
    ('Nushagak-Mulchatna River Drainage','bristol-bay-nushagak-mulchatna','{"emergency_order":"2-RS-2-37-26","sockeye_limit":"10 per day, 10 in possession through 2026-12-31.","other_salmon":"Other salmon, excluding king and sockeye, remain 5 combined."}'::jsonb,'ADF&G EO 2-RS-2-37-26, released June 29, 2026.'),
    ('Wood River Drainage','bristol-bay-wood-river','{"emergency_order":"2-RS-2-36-26","sockeye_limit":"10 per day, 10 in possession through 2026-12-31; no size limit.","other_salmon":"Other salmon, excluding king and sockeye, remain 5 combined."}'::jsonb,'ADF&G EO 2-RS-2-36-26, released June 29, 2026.')
  ) as x(area_name,area_key,details,reference)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key='sockeye-salmon'
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- KODIAK ISLAND FRESH WATER: road zone and remote zone.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',x.area_name,x.area_key,
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Kodiak Island Fresh Water, page 24; 2026 emergency orders where noted.',
    v_sw,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','Kodiak Island — General Freshwater','kodiak-freshwater-general','Open year-round except where closed by emergency order or special regulation.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 2 in possession. Under 20 inches: 10 in possession.',null,'Annual limit 5 fish. Karluk and Ayakulik River drainages closed to king salmon fishing in 2026.','{"20_inches_or_longer":"2 per day, 2 in possession.","under_20_inches":"10 per day, 10 in possession.","annual_limit":"5 fish; harvest record required.","closures":"Karluk and Ayakulik River drainages closed to king salmon fishing in 2026."}'::jsonb),
    ('Chum Salmon','chum-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Coho, Pink, and Sockeye. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Combined salmon limits apply to Chum, Coho, Pink, and Sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined.","under_20_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Coho Salmon','coho-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Chum, Pink, and Sockeye. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Combined salmon limits apply to Chum, Coho, Pink, and Sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined.","under_20_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Pink Salmon','pink-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Chum, Coho, and Sockeye. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Combined salmon limits apply to Chum, Coho, Pink, and Sockeye.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined.","under_20_inches":"10 per day, 10 in possession combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations or an emergency order applies.','20 inches or longer: 5 per day combined with Chum, Coho, and Pink. Under 20 inches: 10 per day combined.','20 inches or longer: 10 in possession combined. Under 20 inches: 10 in possession combined.','20 inches separates the size groups.','Ayakulik River has a 2026 sockeye limit of 10 per day; Buskin River is closed to sockeye sport fishing through Dec. 31, 2026.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","20_inches_or_longer":"5 per day, 10 in possession combined in the general remote zone.","under_20_inches":"10 per day, 10 in possession combined.","ayakulik_eo":"Sockeye 10 per day, 10 in possession through 2026-12-31; king salmon fishing closed.","buskin_eo":"Sport fishing for sockeye salmon, including catch-and-release, closed through 2026-12-31."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations apply.','2 per day combined with Steelhead.','2 in possession combined with Steelhead.','Only 1 may be 20 inches or longer.','Annual limit of 2 rainbow/steelhead trout 20 inches or longer; harvest record required. Road Zone is catch-and-release except listed stocked lakes.','{"daily_limit":"2 per day, 2 in possession combined with Steelhead; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required.","road_zone":"Catch-and-release only in Road Zone except listed stocked lakes, where rainbow trout are 10 per day and 10 in possession, only 1 may be 20 inches or longer."}'::jsonb),
    ('Steelhead','steelhead','Kodiak Island — Remote Zone Freshwater','kodiak-remote-freshwater','Open year-round unless special regulations apply.','2 per day combined with Rainbow Trout.','2 in possession combined with Rainbow Trout.','Only 1 may be 20 inches or longer.','Annual limit of 2 rainbow/steelhead trout 20 inches or longer; harvest record required. Road Zone is catch-and-release except listed stocked lakes.','{"daily_limit":"2 per day, 2 in possession combined with Rainbow Trout; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required.","road_zone":"Catch-and-release only except listed stocked lakes."}'::jsonb),
    ('Arctic Char','arctic-char','Kodiak Island — General Freshwater','kodiak-freshwater-general','Open year-round unless special regulations apply.','10 per day combined with Dolly Varden.','10 in possession combined with Dolly Varden.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','Kodiak Island — General Freshwater','kodiak-freshwater-general','Open year-round unless special regulations apply.','10 per day combined with Arctic Char.','10 in possession combined with Arctic Char.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb)
  ) as x(species_name,species_key,area_name,area_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- KODIAK: Ayakulik and Buskin current sockeye emergency orders.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,special_restrictions,
    rule_details,official_reference,source_id,effective_from,effective_to,
    verification_status,verified_at
  )
  select 'AK','Sockeye Salmon','sockeye-salmon','waterbody',x.area_name,x.area_key,
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.special_text,
    x.details,x.reference,v_sw,x.start_date,'2026-12-31','verified',now()
  from (values
    ('Ayakulik River Drainage','kodiak-ayakulik-sockeye','June 26-December 31, 2026','10 per day','10 in possession','King salmon fishing remains closed; incidental king salmon must be immediately returned to the water.','{"emergency_order":"2-RS-4-30-26","sockeye_limit":"10 per day; 10 in possession through 2026-12-31.","king_salmon":"Sport fishing for king salmon remains closed; incidentally caught kings must be immediately returned to the water."}'::jsonb,'ADF&G EO 2-RS-4-30-26, released June 24, 2026.','2026-06-26'::date),
    ('Buskin River Drainage','kodiak-buskin-sockeye','June 24-December 31, 2026','Closed to sport fishing','No retention or possession','Sport fishing for sockeye salmon is closed, including catch-and-release; incidentally caught sockeye must be released immediately without removing them from the water.','{"emergency_order":"2-RS-4-27-26","closure":"Sport fishing for sockeye salmon, including catch-and-release, is closed through 2026-12-31.","incidental_catch":"Do not target, possess, retain, or remove incidentally caught sockeye from the water."}'::jsonb,'ADF&G EO 2-RS-4-27-26, released June 22, 2026.','2026-06-24'::date)
  ) as x(area_name,area_key,season_text,daily_text,possession_text,special_text,details,reference,start_date)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key='sockeye-salmon'
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- KODIAK / ALASKA PENINSULA / ALEUTIANS SALT WATER.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',x.area_name,x.area_key,
    'saltwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southwest Alaska Sport Fishing Regulations Summary, Alaska Peninsula, Aleutian Islands, and Kodiak Island Salt Waters, pages 21-23; 2026 ADF&G emergency orders.',
    v_sw,'2026-01-01','verified',now()
  from (values
    ('Pacific Halibut','pacific-halibut','Alaska Peninsula, Aleutian Islands, and Kodiak — Salt Water','sw-kodiak-peninsula-halibut','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federally managed. Guided angler limits are federal.','{"season":"February 1-December 31 open.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits are federal."}'::jsonb),
    ('Lingcod','lingcod','Alaska Peninsula, Aleutian Islands, and Kodiak — Salt Water','sw-kodiak-peninsula-lingcod','July 1-December 31 open; January 1-June 30 closed.','Remainder of area: 2 per day. Northern Afognak/Shuyak special area: 1 per day.','Remainder of area: 4 in possession. Northern Afognak/Shuyak special area: 2 in possession.','Northern Afognak/Shuyak special area: 35 inches or longer.','Northern Afognak and Shuyak Islands north of Tonki Cape/Black Cape: 1 per day, 2 in possession, 35 inches or longer through Dec. 31, 2026.','{"general_season":"July 1-December 31.","general_limit":"2 per day, 4 in possession; no size limit.","afognak_shuyak_eo":"1 per day, 2 in possession, 35 inches or longer through 2026-12-31."}'::jsonb),
    ('Rockfish','rockfish','Alaska Peninsula and Aleutian Islands — Salt Water','sw-peninsula-aleutian-rockfish','Open year-round unless a special regulation or emergency order applies.','10 per day.','20 in possession.',null,'Kodiak and Afognak have separate limits.','{"daily_limit":"10 per day, 20 in possession.","kodiak_exception":"Kodiak and Afognak waters have separate limits; see separate Kodiak entries."}'::jsonb),
    ('Rockfish','rockfish','Kodiak Island — General Salt Water','sw-kodiak-rockfish-general','Open year-round unless a special regulation or emergency order applies.','5 per day.','10 in possession.',null,'Remainder of Kodiak Island: only 2 per day and 4 in possession may be nonpelagic; only 1 per day and 2 in possession may be Yelloweye Rockfish. 2026 EO zones have separate species-specific limits.','{"general_kodiak":"5 per day, 10 in possession; only 2 per day and 4 in possession may be nonpelagic; only 1 per day and 2 in possession may be Yelloweye Rockfish.","cape_ikolik_dangerous_cape_eo":"5 per day, 10 in possession; no more than 2 per day and 4 in possession of one rockfish species; max 1 per day and 2 in possession Yelloweye; max 1 per day and 2 in possession Black Rockfish.","north_afognak_shuyak_eo":"3 per day, 3 in possession; only 1 may be a single rockfish species."}'::jsonb),
    ('Rockfish','rockfish','Kodiak and Afognak — Cape Ikolik/Dangerous Cape EO Area','sw-kodiak-rockfish-eo-cape-ikolik','June 1-December 31, 2026','5 per day.','10 in possession.',null,'No more than 2 per day and 4 in possession may be one rockfish species; max 1 per day and 2 in possession Yelloweye; max 1 per day and 2 in possession Black Rockfish.','{"emergency_order":"2-RF-4-23-26","daily_limit":"5 per day, 10 in possession.","single_species_cap":"No more than 2 per day, 4 in possession of one species.","yelloweye_cap":"1 per day, 2 in possession.","black_rockfish_cap":"1 per day, 2 in possession."}'::jsonb),
    ('Rockfish','rockfish','Northern Afognak and Shuyak Islands — Salt Water','sw-north-afognak-shuyak-rockfish-eo','June 1-December 31, 2026','3 per day.','3 in possession.',null,'Only 1 may be a single rockfish species.','{"emergency_order":"2-RF-4-23-26","daily_limit":"3 per day, 3 in possession.","single_species_cap":"Only 1 may be a single rockfish species."}'::jsonb)
  ) as x(species_name,species_key,area_name,area_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key=x.area_key and q.verification_status='verified'
  );

  -- SOUTHCENTRAL: Kenai Peninsula fresh waters (excluding Kenai River and North Gulf Coast).
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — Kenai Peninsula Fresh Waters','southcentral-kenai-peninsula-fresh',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Kenai Peninsula Fresh Waters, pages 60-61.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','Closed to king salmon fishing in 2026 except Kasilof River and Ninilchik River.','Closed in all other Kenai Peninsula fresh waters.','No retention in closed waters.',null,'Kasilof and Ninilchik have separate 2026 emergency orders and rules. The combined annual limit of 5 king salmon 20 inches or longer applies across listed Southcentral areas where retention is allowed.','{"general_status":"King salmon fishing closed in 2026 except Kasilof River and Ninilchik River.","exceptions":"Kasilof River and Ninilchik River have separate rules and emergency orders.","annual_limit":"Combined annual limit of 5 fish 20 inches or longer across designated Southcentral areas."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Coho, Pink, and Sockeye; only 2 may be Coho. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','Combined salmon limits apply in unstocked lakes and flowing waters. Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Chum, Pink, and Sockeye; only 2 may be Coho. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','A Coho 16 inches or longer removed from the water must be retained and counts toward the angler’s limit. Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","handling":"A Coho 16 inches or longer removed from the water must be retained.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Chum, Coho, and Sockeye. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round unless special regulations or an emergency order applies.','16 inches or longer: 3 per day combined with Chum, Coho, and Pink. Under 16 inches: 10 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined.','16 inches separates size groups.','Stocked lakes have separate combined salmon limits.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","16_inches_or_longer":"3 per day, 3 in possession combined; only 2 may be Coho.","under_16_inches":"10 per day, 10 in possession combined.","stocked_lakes":"10 per day, 10 in possession in combination with King Salmon."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Steelhead. Lakes: 5 per day combined with Steelhead.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Combined with Steelhead. Total annual limit of 2 fish 20 inches or longer north of Point Adam across designated Southcentral areas.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer across designated Southcentral areas north of Point Adam; harvest record required."}'::jsonb),
    ('Steelhead','steelhead','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Rainbow Trout. Lakes: 5 per day combined with Rainbow Trout.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Combined with Rainbow Trout. Total annual limit of 2 fish 20 inches or longer north of Point Adam across designated Southcentral areas.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer across designated Southcentral areas north of Point Adam; harvest record required."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Dolly Varden. Lakes: 5 per day combined with Dolly Varden.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Arctic Char. Lakes: 5 per day combined with Arctic Char.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','Open year-round unless special regulations apply.','5 per day.','5 in possession.',null,'Special waters may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations apply.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 2 in possession. Under 20 inches: 10 in possession.','20 inches separates size groups.','Special waters may differ.','{"20_inches_or_longer":"2 per day, 2 in possession.","under_20_inches":"10 per day, 10 in possession."}'::jsonb),
    ('Burbot','burbot','Open year-round unless special regulations apply.','2 per day.','2 in possession.',null,'Special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='southcentral-kenai-peninsula-fresh'
      and q.verification_status='verified'
  );

  -- SOUTHCENTRAL: North Gulf Coast freshwaters.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — North Gulf Coast Freshwaters','southcentral-north-gulf-fresh',
    'freshwater',x.season_text,x.daily_text,x.possession_text,x.minimum_text,
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, North Gulf Coast Freshwater, pages 70-73.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','Closed year-round to king salmon fishing, except youth-only fisheries specifically announced by ADF&G.','Closed.','No retention.',null,'2026 North Gulf Coast general rule. Check any current youth-only fishery announcement.','{"status":"Closed year-round to king salmon fishing; youth-only fisheries may be separately announced."}'::jsonb),
    ('Chum Salmon','chum-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Coho, Pink, and Sockeye; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Coho, Pink, and Sockeye. Only 2 of the 3 large salmon may be Coho.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined, only 2 may be Coho; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined; only 2 may be Coho."}'::jsonb),
    ('Coho Salmon','coho-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Chum, Pink, and Sockeye; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Chum, Pink, and Sockeye. Only 2 of the 3 salmon may be Coho.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined, only 2 may be Coho; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined; only 2 may be Coho."}'::jsonb),
    ('Pink Salmon','pink-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Chum, Coho, and Sockeye; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Chum, Coho, and Sockeye.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Open year-round outside Resurrection Bay; Resurrection Bay freshwater salmon season has area-specific dates.','Outside Resurrection Bay: 16 inches or longer, 3 per day combined with Chum, Coho, and Pink; under 16 inches, 10 per day combined. Resurrection Bay downstream of Seward Highway/Nash Road markers: June 16-December 31, 3 per day combined.','16 inches or longer: 3 in possession combined. Under 16 inches: 10 in possession combined. Resurrection Bay downstream marker area: 3 combined.','16 inches separates size groups outside Resurrection Bay.','Combined with Chum, Coho, and Pink.','{"outside_resurrection_bay":"16 inches or longer: 3 per day, 3 in possession combined; under 16 inches: 10 per day, 10 in possession.","resurrection_bay":"Jan 1-June 15 closed to salmon fishing. June 16-Dec 31 downstream of Seward Highway and Nash Road markers: 3 per day, 3 in possession combined."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Steelhead. Lakes: 5 per day combined with Steelhead.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Annual limit 2 rainbow/steelhead trout 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Steelhead','steelhead','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Rainbow Trout. Lakes: 5 per day combined with Rainbow Trout.','Flowing waters: 2 in possession. Lakes: 5 in possession.','Only 1 may be 20 inches or longer.','Annual limit 2 rainbow/steelhead trout 20 inches or longer; harvest record required.','{"combined_species":"Rainbow Trout and Steelhead.","flowing_waters":"2 per day, 2 in possession; only 1 may be 20 inches or longer.","lakes":"5 per day, 5 in possession; only 1 may be 20 inches or longer.","annual_limit":"2 fish 20 inches or longer; harvest record required."}'::jsonb),
    ('Arctic Char','arctic-char','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Dolly Varden. Lakes: 5 per day combined with Dolly Varden.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','Open year-round unless special regulations apply.','Flowing waters: 2 per day combined with Arctic Char. Lakes: 5 per day combined with Arctic Char.','Flowing waters: 2 in possession. Lakes: 5 in possession.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","flowing_waters":"2 per day, 2 in possession.","lakes":"5 per day, 5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','Open year-round unless special regulations apply.','5 per day.','5 in possession.',null,'Special waters may differ.','{"daily_limit":"5 per day.","possession_limit":"5 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','Open year-round unless special regulations apply.','2 per day.','2 in possession.',null,'No size limit in North Gulf Coast freshwater general rule.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb)
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='southcentral-north-gulf-fresh'
      and q.verification_status='verified'
  );

  -- PRINCE WILLIAM SOUND: general fresh and salt water.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,minimum_length,
    special_restrictions,rule_details,official_reference,source_id,
    effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'region',
    'Southcentral Alaska — Prince William Sound General Fresh and Salt Waters',
    'southcentral-prince-william-sound',x.water_type,x.season_text,x.daily_text,
    x.possession_text,x.minimum_text,x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Prince William Sound, pages 74-75.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chinook Salmon','chinook-salmon','freshwater','Open year-round unless a special regulation applies.','20 inches or longer: 2 per day. Under 20 inches: 10 per day.','20 inches or longer: 4 in possession. Under 20 inches: 10 in possession.',null,'No annual limit or harvest recording requirement; king salmon stamp is required. Charter operators and crew may not retain king salmon while clients are on board.','{"freshwater_20_inches_or_longer":"2 per day, 4 in possession.","freshwater_under_20_inches":"10 per day, 10 in possession.","annual_limit":"No annual limit or recording requirement; king stamp required."}'::jsonb),
    ('Chinook Salmon','chinook-salmon','saltwater','April 1-September 15: 1 per day, 1 in possession, any size by 2026 emergency order. September 16-March 31: 2 per day, 4 in possession, no size limit.','April 1-September 15: 1 per day. September 16-March 31: 2 per day.','April 1-September 15: 1 in possession. September 16-March 31: 4 in possession.',null,'Terminal Harvest Areas have separate year-round limits. Charter operators and crew may not retain king salmon while clients are on board.','{"saltwater_april_1_september_15":"1 per day, 1 in possession, any size by 2026 emergency order.","saltwater_september_16_march_31":"2 per day, 4 in possession, no size limit.","terminal_harvest_areas":"Whittier, Cordova, Valdez, and Chenega Terminal Harvest Areas: 2 per day, 4 in possession, year-round.","annual_limit":"No annual limit or recording requirement; king stamp required."}'::jsonb),
    ('Chum Salmon','chum-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Coho, Pink, and Sockeye Salmon.','12 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Coho Salmon','coho-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Pink, and Sockeye Salmon.','12 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Pink Salmon','pink-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Sockeye Salmon.','12 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','freshwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Pink Salmon.','12 in possession combined with Chum, Coho, and Pink Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Chum Salmon','chum-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Coho, Pink, and Sockeye Salmon.','12 in possession combined with Coho, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon. Pink and Chum taken in sport fisheries may be used as bait but count toward the bag limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho.","bait_note":"Pink and Chum sport-caught salmon used as bait count toward the bag limit and must not be alive."}'::jsonb),
    ('Coho Salmon','coho-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Pink, and Sockeye Salmon.','12 in possession combined with Chum, Pink, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Pink Salmon','pink-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Sockeye Salmon.','12 in possession combined with Chum, Coho, and Sockeye Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon. Pink and Chum used as bait count toward bag limit.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho.","bait_note":"Pink and Chum sport-caught salmon used as bait count toward the bag limit and must not be alive."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','saltwater','Open year-round unless a special regulation applies.','6 per day combined with Chum, Coho, and Pink Salmon.','12 in possession combined with Chum, Coho, and Pink Salmon.',null,'Only 3 per day and 3 in possession may be Coho Salmon.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","daily_limit":"6 per day, 12 in possession combined; only 3 per day and 3 in possession may be Coho."}'::jsonb),
    ('Rainbow Trout','rainbow-trout','freshwater','June 15-April 14 open for unstocked lakes and flowing waters; stocked lakes open year-round.','Unstocked lakes and flowing waters: 2 per day. Stocked lakes: 10 per day.','Unstocked lakes and flowing waters: 2 in possession. Stocked lakes: 10 in possession.','Unstocked lakes, flowing waters, and salt waters: 11-inch minimum and 16-inch maximum during June 15-April 14.','Combined with Steelhead and Cutthroat Trout. Stocked lakes have separate limits.','{"unstocked_lakes_flowing_and_salt":"June 15-April 14: 2 per day, 2 in possession, 11-inch minimum and 16-inch maximum, combined with Steelhead and Cutthroat.","stocked_lakes":"10 per day, 10 in possession, no size limit."}'::jsonb),
    ('Steelhead','steelhead','freshwater','June 15-April 14 open for unstocked lakes and flowing waters; stocked lakes open year-round.','Unstocked lakes and flowing waters: 2 per day. Stocked lakes: 10 per day.','Unstocked lakes and flowing waters: 2 in possession. Stocked lakes: 10 in possession.','Unstocked lakes, flowing waters, and salt waters: 11-inch minimum and 16-inch maximum during June 15-April 14.','Combined with Rainbow Trout and Cutthroat Trout.','{"unstocked_lakes_flowing_and_salt":"June 15-April 14: 2 per day, 2 in possession, 11-inch minimum and 16-inch maximum, combined with Rainbow Trout and Cutthroat.","stocked_lakes":"10 per day, 10 in possession, no size limit."}'::jsonb),
    ('Arctic Char','arctic-char','freshwater','Open year-round unless a special regulation applies.','10 per day combined with Dolly Varden.','10 in possession combined with Dolly Varden.',null,'Combined with Dolly Varden.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb),
    ('Dolly Varden','dolly-varden','freshwater','Open year-round unless a special regulation applies.','10 per day combined with Arctic Char.','10 in possession combined with Arctic Char.',null,'Combined with Arctic Char.','{"combined_species":"Arctic Char and Dolly Varden.","daily_limit":"10 per day, 10 in possession combined.","size_limit":"No size limit."}'::jsonb),
    ('Arctic Grayling','arctic-grayling','freshwater','Open year-round unless a special regulation applies.','10 per day.','10 in possession.',null,'Special waters may differ.','{"daily_limit":"10 per day.","possession_limit":"10 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lake Trout','lake-trout','freshwater','Open year-round unless a special regulation applies.','2 per day.','2 in possession.',null,'Special waters may differ.','{"daily_limit":"2 per day.","possession_limit":"2 in possession.","size_limit":"No size limit."}'::jsonb),
    ('Lingcod','lingcod','saltwater','July 1-December 31 open; January 1-June 30 closed.','1 per day.','1 in possession.','Minimum 35 inches with head attached, or 28 inches with head removed.','Deepwater release device required when sport fishing in salt water.','{"season":"July 1-December 31.","daily_limit":"1 per day, 1 in possession.","minimum_size":"35 inches with head attached, or 28 inches with head removed."}'::jsonb),
    ('Rockfish','rockfish','saltwater','Open year-round unless a special regulation applies.','3 per day.','6 in possession.',null,'Only 1 per day and 1 in possession may be a nonpelagic rockfish. January 1-June 30: no retention of Yelloweye Rockfish. Deepwater release device required.','{"daily_limit":"3 per day, 6 in possession.","nonpelagic_limit":"Only 1 per day, 1 in possession may be nonpelagic.","yelloweye":"No retention January 1-June 30.","release_device":"Deepwater release device required."}'::jsonb),
    ('Pacific Halibut','pacific-halibut','saltwater','February 1-December 31 open; January 1-31 closed.','Unguided anglers: 2 per day.','Unguided anglers: 4 in possession.',null,'Federally managed. Guided angler limits are federal.','{"season":"February 1-December 31 open.","unguided_limit":"2 per day, 4 in possession.","management":"Federally managed; guided angler limits are federal."}'::jsonb)
  ) as x(species_name,species_key,water_type,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='southcentral-prince-william-sound'
      and q.waterbody_type=x.water_type and q.verification_status='verified'
  );

  -- PRINCE WILLIAM SOUND: selected Copper River Highway streams special area.
  insert into public.regulation_rules (
    state_code,species_name,species_key,rule_scope,waterbody_name,waterbody_key,
    waterbody_type,season_open,daily_bag_limit,possession_limit,special_restrictions,
    rule_details,official_reference,source_id,effective_from,verification_status,verified_at
  )
  select 'AK',x.species_name,x.species_key,'waterbody',
    'Prince William Sound — Copper River Highway Streams','pws-copper-river-highway-streams',
    'freshwater','Open year-round unless a stream-specific closure applies.',
    '3 per day combined with the other listed salmon species.',
    '3 in possession combined with the other listed salmon species.',
    x.special_text,x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Prince William Sound, page 75.',
    v_sc,'2026-01-01','verified',now()
  from (values
    ('Chum Salmon','chum-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","coho_handling":"A Coho removed from the water must be retained and counts toward the daily limit.","special_areas":"Eyak Lake, Eccles Creek, and Hartney Creek have year-round salmon closures; other named streams have separate limits."}'::jsonb),
    ('Coho Salmon','coho-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","coho_handling":"A Coho removed from the water must be retained and counts toward the daily limit.","special_areas":"Eyak Lake, Eccles Creek, and Hartney Creek have year-round salmon closures; other named streams have separate limits."}'::jsonb),
    ('Pink Salmon','pink-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","special_areas":"Eyak Lake, Eccles Creek, and Hartney Creek have year-round salmon closures; other named streams have separate limits."}'::jsonb),
    ('Sockeye Salmon','sockeye-salmon','Chum, Coho, Pink, and Sockeye Salmon share a combined limit of 3 per day and 3 in possession. Some named streams have additional species sublimits or closures.','{"combined_species":"Chum, Coho, Pink, and Sockeye Salmon.","general_limit":"3 per day, 3 in possession combined.","special_areas":"Johnstone Bay fresh waters: only 2 per day and 2 in possession may be Coho. Robe River downstream section: only 1 per day and 1 in possession may be Sockeye and only 1 Coho."}'::jsonb)
  ) as x(species_name,species_key,special_text,details)
  where not exists (
    select 1 from public.regulation_rules q
    where q.state_code='AK' and q.species_key=x.species_key
      and q.waterbody_key='pws-copper-river-highway-streams'
      and q.verification_status='verified'
  );

end $$;

-- Reminder: Alaska's published summaries are not a complete digest of all rules.
-- Check the exact drainage/management area and current ADF&G emergency orders.


-- ============================================================================
-- Consolidated from 202611260017_alaska_naknek_king_salmon_correction.sql
-- ============================================================================
-- FishBound Alaska named-water correction batch — November 2026
-- Adds the current, drainage-specific Naknek River king salmon rule.
-- ADF&G announced this rule became effective July 12, 2026.
-- This script is additive and safe to rerun.

do $$
declare
  v_source uuid;
begin
  select id into v_source
  from public.regulation_sources
  where state_code = 'AK'
    and source_title = '2026 Southwest Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc
  limit 1;

  if v_source is null then
    raise exception 'Missing Alaska Southwest 2026 regulation source. Run the Alaska regional batch first.';
  end if;

  insert into public.regulation_rules (
    state_code,
    species_name,
    species_key,
    rule_scope,
    waterbody_name,
    waterbody_key,
    waterbody_type,
    season_open,
    daily_bag_limit,
    possession_limit,
    minimum_length,
    special_restrictions,
    rule_details,
    official_reference,
    source_id,
    effective_from,
    verification_status,
    verified_at
  )
  select
    'AK',
    'Chinook Salmon',
    'chinook-salmon',
    'waterbody',
    'Naknek River Drainage',
    'bristol-bay-naknek-king',
    'freshwater',
    'May 1-July 31',
    '20 inches or longer: 3 per day; under 20 inches: 10 per day.',
    '20 inches or longer: 3 in possession; under 20 inches: 10 in possession.',
    '20 inches separates the size groups; among fish 28 inches or longer, only 1 may be retained per day.',
    'Annual limit: 5 Chinook Salmon 20 inches or longer from the Naknek River Drainage; no more than 2 of those may be 28 inches or longer. Harvested fish 20 inches or longer must be recorded immediately. Only designated waters are open; check the official drainage map and current emergency orders.',
    jsonb_build_object(
      'season', 'May 1-July 31.',
      'fish_20_inches_or_longer', '3 per day, 3 in possession; only 1 may be 28 inches or longer.',
      'fish_under_20_inches', '10 per day, 10 in possession; no annual limit.',
      'annual_limit', '5 fish 20 inches or longer from the entire Naknek River Drainage; only 2 may be 28 inches or longer.',
      'harvest_record', 'Immediately record each harvested Chinook Salmon 20 inches or longer.',
      'effective_date', '2026-07-12',
      'water_access_note', 'King salmon fishing is open only in designated waters; closed waters and markers still apply.'
    ),
    'ADF&G 2026 Bristol Bay Sport Fishing Regulation notice, released July 14, 2026; effective July 12, 2026. See also 2026 Southwest Alaska Sport Fishing Regulations Summary, Bristol Bay section.',
    v_source,
    '2026-07-12',
    'verified',
    now()
  where not exists (
    select 1
    from public.regulation_rules r
    where r.state_code = 'AK'
      and r.species_key = 'chinook-salmon'
      and r.waterbody_key = 'bristol-bay-naknek-king'
      and r.verification_status = 'verified'
  );
end $$;


-- ============================================================================
-- Consolidated from 202611260018_alaska_anchorage_bowl_general_rules.sql
-- ============================================================================
-- FishBound Alaska Southcentral — Anchorage Bowl general freshwater rules
-- 2026 official ADF&G summary. Additive and safe to rerun.
-- Covers the Anchorage Bowl inclusive waters only; it does not replace
-- individual creek, lake, stocked-water, or emergency-order exceptions.

do $$
declare
  v_source uuid;
begin
  select id into v_source
  from public.regulation_sources
  where state_code = 'AK'
    and source_title = '2026 Southcentral Alaska Sport Fishing Regulations Summary Book'
  order by created_at desc
  limit 1;

  if v_source is null then
    raise exception 'Missing 2026 Southcentral Alaska source row. Run the prior Alaska regional batches first.';
  end if;

  insert into public.regulation_rules (
    state_code, species_name, species_key, rule_scope,
    waterbody_name, waterbody_key, waterbody_type,
    season_open, daily_bag_limit, possession_limit, minimum_length,
    special_restrictions, rule_details, official_reference,
    source_id, effective_from, verification_status, verified_at
  )
  select
    'AK', x.species_name, x.species_key, 'region',
    'Southcentral Alaska — Anchorage Bowl General Fresh Waters',
    'southcentral-anchorage-bowl-general',
    'freshwater',
    x.season_text, x.daily_text, x.possession_text, x.minimum_text,
    x.special_text, x.details,
    '2026 Southcentral Alaska Sport Fishing Regulations Summary, Anchorage Bowl, pages 38-39.',
    v_source, '2026-01-01', 'verified', now()
  from (values
    (
      'Chinook Salmon','chinook-salmon',
      'Closed in 2026 except for the designated Ship Creek fishery.',
      'Closed to king salmon fishing in 2026 by emergency order.',
      'No retention under this Anchorage Bowl general rule.',
      null,
      'Ship Creek has a separate designated fishery and separate limits; do not apply this general closure to the open Ship Creek section.',
      jsonb_build_object(
        'general_rule','King salmon fishing is closed in the Anchorage Bowl in 2026 by emergency order.',
        'exception','See the separate Ship Creek drainage rules; other local exceptions must be checked against the current ADF&G emergency orders.'
      )
    ),
    (
      'Chum Salmon','chum-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Coho, Pink, and Sockeye Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      null,
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with King, Coho, Pink, and Sockeye Salmon.'
      )
    ),
    (
      'Coho Salmon','coho-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Chum, Pink, and Sockeye Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      'A Coho Salmon 16 inches or longer removed from the water must be retained and counts toward the angler’s bag limit.',
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with other salmon.',
        'handling','A Coho Salmon 16 inches or longer removed from the water must be retained and counts toward the original angler’s bag limit.'
      )
    ),
    (
      'Pink Salmon','pink-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Chum, Coho, and Sockeye Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      null,
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with other salmon.'
      )
    ),
    (
      'Sockeye Salmon','sockeye-salmon',
      'Open year-round only where salmon fishing is allowed by special regulation.',
      'In unstocked lakes and flowing waters: closed to all salmon fishing unless special regulations allow it. In stocked lakes: 5 per day, 5 in possession, combined with King, Chum, Coho, and Pink Salmon.',
      'In stocked lakes: 5 in possession combined with other salmon.',
      null,
      'In unstocked lakes and flowing waters, salmon fishing is closed unless a specific drainage rule opens it. Stocked-water exceptions apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','Closed to salmon fishing unless allowed under special regulations.',
        'stocked_lakes','5 per day, 5 in possession, in combination with other salmon.'
      )
    ),
    (
      'Rainbow Trout','rainbow-trout',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 2 per day, 2 in possession. In stocked lakes: 5 per day, 5 in possession.',
      'Same as daily limit.',
      'Only 1 may be 20 inches or longer.',
      'Rainbow Trout and Steelhead share the combined limit. Total annual limit of 2 Rainbow Trout/Steelhead 20 inches or longer taken north of Point Adam across the listed Southcentral areas, including Anchorage Bowl. Harvest record required for retained fish 20 inches or longer.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','2 per day, 2 in possession; only 1 may be 20 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession; only 1 may be 20 inches or longer.',
        'combined_species','Rainbow Trout and Steelhead.',
        'annual_limit','2 Rainbow Trout/Steelhead 20 inches or longer total north of Point Adam across the listed Southcentral management areas.',
        'harvest_record','Immediately record retained Rainbow Trout/Steelhead 20 inches or longer.'
      )
    ),
    (
      'Steelhead','steelhead',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 2 per day, 2 in possession. In stocked lakes: 5 per day, 5 in possession.',
      'Same as daily limit.',
      'Only 1 may be 20 inches or longer.',
      'Rainbow Trout and Steelhead share the combined limit. Total annual limit of 2 Rainbow Trout/Steelhead 20 inches or longer taken north of Point Adam across the listed Southcentral areas, including Anchorage Bowl. Harvest record required for retained fish 20 inches or longer.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','2 per day, 2 in possession; only 1 may be 20 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession; only 1 may be 20 inches or longer.',
        'combined_species','Rainbow Trout and Steelhead.',
        'annual_limit','2 Rainbow Trout/Steelhead 20 inches or longer total north of Point Adam across the listed Southcentral management areas.',
        'harvest_record','Immediately record retained Rainbow Trout/Steelhead 20 inches or longer.'
      )
    ),
    (
      'Arctic Char','arctic-char',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 5 per day, 5 in possession. In stocked lakes: 5 per day, 5 in possession.',
      '5 in possession, combined with Dolly Varden.',
      'In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.',
      'Arctic Char and Dolly Varden share a combined limit. Stocked-water exceptions may apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','5 per day, 5 in possession combined with Dolly Varden; only 1 may be 12 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession combined with Dolly Varden.',
        'combined_species','Arctic Char and Dolly Varden.'
      )
    ),
    (
      'Dolly Varden','dolly-varden',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 5 per day, 5 in possession. In stocked lakes: 5 per day, 5 in possession.',
      '5 in possession, combined with Arctic Char.',
      'In unstocked lakes and flowing waters, only 1 may be 12 inches or longer.',
      'Dolly Varden and Arctic Char share a combined limit. Stocked-water exceptions may apply.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','5 per day, 5 in possession combined with Arctic Char; only 1 may be 12 inches or longer.',
        'stocked_lakes','5 per day, 5 in possession combined with Arctic Char.',
        'combined_species','Dolly Varden and Arctic Char.'
      )
    ),
    (
      'Arctic Grayling','arctic-grayling',
      'Open year-round.',
      'In unstocked lakes and flowing waters: 2 per day, 2 in possession. In stocked lakes: 5 per day, 5 in possession.',
      'Same as daily limit.',
      null,
      'Symphony Lake has a special regulation: 2 Rainbow Trout per day and 5 Arctic Grayling per day, with only 1 Grayling 12 inches or longer.',
      jsonb_build_object(
        'unstocked_lakes_and_flowing_waters','2 per day, 2 in possession.',
        'stocked_lakes','5 per day, 5 in possession.',
        'symphony_lake_exception','5 Arctic Grayling per day, 5 in possession; only 1 may be 12 inches or longer.'
      )
    ),
    (
      'Lake Trout','lake-trout',
      'Open year-round.',
      '2 per day.',
      '2 in possession.',
      'No size limit.',
      'General Anchorage Bowl rule. Check specific waterbody regulations before fishing.',
      jsonb_build_object('daily_limit','2 per day.','possession_limit','2 in possession.','size_limit','No size limit.')
    ),
    (
      'Northern Pike','northern-pike',
      'Open year-round.',
      'No limit.',
      'No limit.',
      null,
      'Invasive species. Live release is prohibited; live Northern Pike may not be returned to the water. Follow applicable lawful handling and disposal rules.',
      jsonb_build_object(
        'daily_limit','No limit.',
        'possession_limit','No limit.',
        'live_release','Prohibited; live Northern Pike may not be released.'
      )
    )
  ) as x(species_name,species_key,season_text,daily_text,possession_text,minimum_text,special_text,details)
  where not exists (
    select 1 from public.regulation_rules r
    where r.state_code='AK'
      and r.species_key=x.species_key
      and r.waterbody_key='southcentral-anchorage-bowl-general'
      and r.verification_status='verified'
  );
end $$;


-- ============================================================================
-- Consolidated from 202611300003_special_water_rules_batch_1.sql
-- ============================================================================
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


-- FishBound 2026: 50-STATE FRESHWATER SOURCE MASTER
-- Registers one official state-agency freshwater research source for every state.
-- IMPORTANT: This is a source-registration master, NOT a complete rules dataset.
-- It does not invent seasons, bag limits, size limits, or gear restrictions.
-- Sources are marked needs_review until current freshwater regulations are checked
-- and species/waterbody-specific rules are transcribed into regulation_rules.
-- Existing verified rule rows are preserved. Safe to rerun.
-- Run after 202611260001_fishbound_regulations.sql and source-catalog setup.

do $$
declare n integer;
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run FishBound regulation schema migrations first.';
  end if;
  select count(*) into n from public.regulation_states;
  if n <> 50 then raise exception 'Expected 50 states; found %.', n; end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select
  s.state_code,
  s.agency_name,
  '2026-2027 Freshwater Fishing Regulations - official agency source (review required)',
  s.agency_url,
  2026,
  now(),
  'official',
  'needs_review',
  'Agency landing page registered for freshwater research. Confirm the current freshwater guide, effective dates, species limits, regional/district rules, named-water exceptions, and emergency orders before inserting verified rule rows. Great Lakes rules are freshwater.'
from public.regulation_states s
where not exists (
  select 1
  from public.regulation_sources x
  where x.state_code = s.state_code
    and x.regulation_year = 2026
    and x.source_title = '2026-2027 Freshwater Fishing Regulations - official agency source (review required)'
);

select
  count(*) as freshwater_sources_registered,
  count(*) filter (where verification_status = 'verified') as verified_freshwater_sources,
  (select count(*) from public.regulation_rules where verification_status = 'verified') as existing_verified_rules
from public.regulation_sources
where regulation_year = 2026
  and source_title = '2026-2027 Freshwater Fishing Regulations - official agency source (review required)';


-- FishBound 2026: 50-STATE SALTWATER SOURCE MASTER
-- Registers an official state-agency research starting point for all 50 states.
-- IMPORTANT: This is a source-registration master, NOT a complete rules dataset.
-- It does not invent marine seasons, bag limits, size limits, or gear restrictions.
-- Sources are marked needs_review until marine applicability and current rules
-- are checked. Landlocked states may have no state ocean-saltwater jurisdiction;
-- Great Lakes fishing is freshwater, not saltwater. Federal waters are separate.
-- Existing verified rule rows are preserved. Safe to rerun.
-- Run after 202611260001_fishbound_regulations.sql and source-catalog setup.

do $$
declare n integer;
begin
  if to_regclass('public.regulation_states') is null
     or to_regclass('public.regulation_sources') is null
     or to_regclass('public.regulation_rules') is null then
    raise exception 'Run FishBound regulation schema migrations first.';
  end if;
  select count(*) into n from public.regulation_states;
  if n <> 50 then raise exception 'Expected 50 states; found %.', n; end if;
end $$;

insert into public.regulation_sources (
  state_code, agency_name, source_title, source_url, regulation_year,
  checked_at, source_type, verification_status, notes
)
select
  s.state_code,
  s.agency_name,
  '2026-2027 Saltwater / Marine Recreational Fishing Regulations - applicability review required',
  s.agency_url,
  2026,
  now(),
  'official',
  'needs_review',
  'Official state agency starting point only. Confirm whether the state has coastal/marine recreational jurisdiction and locate its current marine guide. Landlocked states generally have no state ocean-saltwater rules; Great Lakes waters are freshwater. Check state waters, federal waters, interstate/federal management measures, species rules, effective dates, and emergency actions before inserting verified rules.'
from public.regulation_states s
where not exists (
  select 1
  from public.regulation_sources x
  where x.state_code = s.state_code
    and x.regulation_year = 2026
    and x.source_title = '2026-2027 Saltwater / Marine Recreational Fishing Regulations - applicability review required'
);

select
  count(*) as saltwater_sources_registered,
  count(*) filter (where verification_status = 'verified') as verified_saltwater_sources,
  (select count(*) from public.regulation_rules where verification_status = 'verified') as existing_verified_rules
from public.regulation_sources
where regulation_year = 2026
  and source_title = '2026-2027 Saltwater / Marine Recreational Fishing Regulations - applicability review required';



-- ============================================================================
-- FISHBOUND SPECIES COVERAGE MATRIX
-- Creates a review checklist for every guide species in every state and water type.
-- These are NOT fishing-rule records and do NOT create seasons, bag limits, or sizes.
-- A coverage row stays needs_review until the exact official rule and applicability
-- have been researched. This prevents unknown limits from appearing as real rules.
-- ============================================================================
create table if not exists public.regulation_species_coverage (
  state_code text not null references public.regulation_states(state_code) on delete cascade,
  species_key text not null,
  species_name text not null,
  species_category text not null,
  water_type text not null check (water_type in ('freshwater','saltwater')),
  review_status text not null default 'needs_review'
    check (review_status in ('needs_review','covered','not_applicable')),
  notes text not null default 'Check official current regulations, species applicability, waterbody/region exceptions, and emergency orders. No limits are inferred.',
  updated_at timestamptz not null default now(),
  primary key (state_code, species_key, water_type)
);

insert into public.regulation_species_coverage
  (state_code, species_key, species_name, species_category, water_type, review_status, notes)
select
  st.state_code,
  sp.species_key,
  sp.species_name,
  sp.species_category,
  wt.water_type,
  'needs_review',
  'Review official state and, where applicable, federal regulations. This is a coverage checklist only; it does not assert the species occurs here or supply a fishing limit.'
from public.regulation_states st
cross join (values
    ('Largemouth Bass', 'largemouth-bass', 'FRESHWATER · BASS'),
    ('Smallmouth Bass', 'smallmouth-bass', 'FRESHWATER · BASS'),
    ('Rainbow Trout', 'rainbow-trout', 'FRESHWATER · TROUT'),
    ('Brown Trout', 'brown-trout', 'FRESHWATER · TROUT'),
    ('Channel Catfish', 'channel-catfish', 'FRESHWATER · CATFISH'),
    ('Blue Catfish', 'blue-catfish', 'FRESHWATER · CATFISH'),
    ('Black Crappie', 'black-crappie', 'FRESHWATER · PANFISH'),
    ('Bluegill', 'bluegill', 'FRESHWATER · SUNFISH'),
    ('Striped Bass', 'striped-bass', 'FRESHWATER & SALTWATER'),
    ('California Halibut', 'california-halibut', 'SALTWATER · FLATFISH'),
    ('Red Drum', 'red-drum', 'SALTWATER · DRUM'),
    ('Surfperch', 'surfperch', 'SALTWATER · SURFPERCH'),
    ('Northern Pike', 'northern-pike', 'FRESHWATER · PIKE'),
    ('Walleye', 'walleye', 'FRESHWATER · PERCH FAMILY'),
    ('Yellow Perch', 'yellow-perch', 'FRESHWATER · PERCH'),
    ('Kokanee Salmon', 'kokanee-salmon', 'FRESHWATER · SALMON'),
    ('Lake Trout', 'lake-trout', 'FRESHWATER · CHAR'),
    ('White Crappie', 'white-crappie', 'FRESHWATER · PANFISH'),
    ('Yellowtail Amberjack', 'yellowtail-amberjack', 'SALTWATER · JACK'),
    ('Lingcod', 'lingcod', 'SALTWATER · GREENLING'),
    ('Rockfish', 'rockfish', 'SALTWATER · ROCKFISH'),
    ('Chinook Salmon', 'chinook-salmon', 'MIGRATORY · SALMON'),
    ('Jacksmelt', 'jacksmelt', 'SALTWATER · SILVERSIDE'),
    ('White Sturgeon', 'white-sturgeon', 'FRESHWATER · STURGEON'),
    ('Spotted Bass', 'spotted-bass', 'FRESHWATER · BASS'),
    ('White Bass', 'white-bass', 'FRESHWATER · BASS'),
    ('Hybrid Striped Bass', 'hybrid-striped-bass', 'FRESHWATER · HYBRID BASS'),
    ('Shoal Bass', 'shoal-bass', 'FRESHWATER · BASS'),
    ('Redeye Bass', 'redeye-bass', 'FRESHWATER · BASS'),
    ('Pumpkinseed', 'pumpkinseed', 'FRESHWATER · SUNFISH'),
    ('Redear Sunfish', 'redear-sunfish', 'FRESHWATER · SUNFISH'),
    ('Green Sunfish', 'green-sunfish', 'FRESHWATER · SUNFISH'),
    ('Longear Sunfish', 'longear-sunfish', 'FRESHWATER · SUNFISH'),
    ('Warmouth', 'warmouth', 'FRESHWATER · SUNFISH'),
    ('Rock Bass', 'rock-bass', 'FRESHWATER · SUNFISH'),
    ('Black Bullhead', 'black-bullhead', 'FRESHWATER · CATFISH'),
    ('Brown Bullhead', 'brown-bullhead', 'FRESHWATER · CATFISH'),
    ('Flathead Catfish', 'flathead-catfish', 'FRESHWATER · CATFISH'),
    ('Yellow Bullhead', 'yellow-bullhead', 'FRESHWATER · CATFISH'),
    ('Common Carp', 'common-carp', 'FRESHWATER · CARP'),
    ('Grass Carp', 'grass-carp', 'FRESHWATER · CARP'),
    ('Bighead Carp', 'bighead-carp', 'FRESHWATER · CARP'),
    ('Black Carp', 'black-carp', 'FRESHWATER · CARP'),
    ('Freshwater Drum', 'freshwater-drum', 'FRESHWATER · DRUM'),
    ('Bowfin', 'bowfin', 'FRESHWATER · BOWFIN'),
    ('Longnose Gar', 'longnose-gar', 'FRESHWATER · GAR'),
    ('Paddlefish', 'paddlefish', 'FRESHWATER · PADDLEFISH'),
    ('American Shad', 'american-shad', 'MIGRATORY · HERRING'),
    ('Alewife', 'alewife', 'MIGRATORY · HERRING'),
    ('Blueback Herring', 'blueback-herring', 'MIGRATORY · HERRING'),
    ('American Eel', 'american-eel', 'MIGRATORY · EEL'),
    ('Brook Trout', 'brook-trout', 'FRESHWATER · CHAR'),
    ('Cutthroat Trout', 'cutthroat-trout', 'FRESHWATER · TROUT'),
    ('Golden Trout', 'golden-trout', 'FRESHWATER · TROUT'),
    ('Bull Trout', 'bull-trout', 'FRESHWATER · CHAR'),
    ('Arctic Char', 'arctic-char', 'FRESHWATER · CHAR'),
    ('Dolly Varden', 'dolly-varden', 'FRESHWATER · CHAR'),
    ('Atlantic Salmon', 'atlantic-salmon', 'MIGRATORY · SALMON'),
    ('Sockeye Salmon', 'sockeye-salmon', 'MIGRATORY · SALMON'),
    ('Coho Salmon', 'coho-salmon', 'MIGRATORY · SALMON'),
    ('Chum Salmon', 'chum-salmon', 'MIGRATORY · SALMON'),
    ('Pink Salmon', 'pink-salmon', 'MIGRATORY · SALMON'),
    ('Steelhead', 'steelhead', 'MIGRATORY · TROUT'),
    ('Lake Whitefish', 'lake-whitefish', 'FRESHWATER · WHITEFISH'),
    ('Mountain Whitefish', 'mountain-whitefish', 'FRESHWATER · WHITEFISH'),
    ('Burbot', 'burbot', 'FRESHWATER · COD FAMILY'),
    ('Sauger', 'sauger', 'FRESHWATER · PERCH FAMILY'),
    ('Saugeye', 'saugeye', 'FRESHWATER · HYBRID'),
    ('Muskellunge', 'muskellunge', 'FRESHWATER · PIKE'),
    ('Chain Pickerel', 'chain-pickerel', 'FRESHWATER · PIKE'),
    ('Grass Pickerel', 'grass-pickerel', 'FRESHWATER · PIKE'),
    ('White Perch', 'white-perch', 'FRESHWATER & COASTAL · PERCH'),
    ('Black Sea Bass', 'black-sea-bass', 'SALTWATER · SEA BASS'),
    ('California Sheephead', 'california-sheephead', 'SALTWATER · WRASSE'),
    ('Tautog', 'tautog', 'SALTWATER · WRASSE'),
    ('California Corbina', 'california-corbina', 'SALTWATER · CROAKER'),
    ('Spotfin Croaker', 'spotfin-croaker', 'SALTWATER · CROAKER'),
    ('Pacific Cod', 'pacific-cod', 'SALTWATER · COD'),
    ('Atlantic Cod', 'atlantic-cod', 'SALTWATER · COD'),
    ('Haddock', 'haddock', 'SALTWATER · COD'),
    ('Pollock', 'pollock', 'SALTWATER · COD'),
    ('Pacific Halibut', 'pacific-halibut', 'SALTWATER · FLATFISH'),
    ('Sablefish', 'sablefish', 'SALTWATER · DEEPWATER FISH'),
    ('Albacore Tuna', 'albacore-tuna', 'SALTWATER · TUNA'),
    ('Yellowfin Tuna', 'yellowfin-tuna', 'SALTWATER · TUNA'),
    ('Atlantic Bluefin Tuna', 'atlantic-bluefin-tuna', 'SALTWATER · TUNA'),
    ('Mahi-Mahi', 'mahi-mahi', 'SALTWATER · DOLPHINFISH'),
    ('Wahoo', 'wahoo', 'SALTWATER · MACKEREL FAMILY'),
    ('Swordfish', 'swordfish', 'SALTWATER · BILLFISH'),
    ('Blue Marlin', 'blue-marlin', 'SALTWATER · BILLFISH'),
    ('Striped Marlin', 'striped-marlin', 'SALTWATER · BILLFISH'),
    ('Sailfish', 'sailfish', 'SALTWATER · BILLFISH'),
    ('Bluefish', 'bluefish', 'SALTWATER · PREDATOR'),
    ('Atlantic Mackerel', 'atlantic-mackerel', 'SALTWATER · MACKEREL'),
    ('Pacific Mackerel', 'pacific-mackerel', 'SALTWATER · MACKEREL'),
    ('Pacific Bonito', 'pacific-bonito', 'SALTWATER · TUNA FAMILY'),
    ('California Barracuda', 'california-barracuda', 'SALTWATER · BARRACUDA'),
    ('Leopard Shark', 'leopard-shark', 'SALTWATER · SHARK'),
    ('Horn Shark', 'horn-shark', 'SALTWATER · SHARK'),
    ('Cabezon', 'cabezon', 'SALTWATER · SCULPIN'),
    ('Kelp Greenling', 'kelp-greenling', 'SALTWATER · GREENLING'),
    ('Pacific Sanddab', 'pacific-sanddab', 'SALTWATER · FLATFISH'),
    ('English Sole', 'english-sole', 'SALTWATER · FLATFISH'),
    ('Pacific Sardine', 'pacific-sardine', 'SALTWATER · SARDINE'),
    ('Northern Anchovy', 'northern-anchovy', 'SALTWATER · ANCHOVY'),
    ('Pacific Herring', 'pacific-herring', 'SALTWATER · HERRING'),
    ('Opaleye', 'opaleye', 'SALTWATER · SURFPERCH FAMILY'),
    ('Black Perch', 'black-perch', 'SALTWATER · SURFPERCH'),
    ('Barred Surfperch', 'barred-surfperch', 'SALTWATER · SURFPERCH'),
    ('Shiner Perch', 'shiner-perch', 'SALTWATER · SURFPERCH'),
    ('White Seabass', 'white-seabass', 'SALTWATER · CROAKER'),
    ('Queenfish', 'queenfish', 'SALTWATER · CROAKER'),
    ('California Grunion', 'california-grunion', 'SALTWATER · SILVERSIDE'),
    ('Pacific Staghorn Sculpin', 'pacific-staghorn-sculpin', 'SALTWATER · SCULPIN'),
    ('Pacific Tomcod', 'pacific-tomcod', 'SALTWATER · COD FAMILY'),
    ('Green Sturgeon', 'green-sturgeon', 'MIGRATORY · STURGEON')
) as sp(species_name, species_key, species_category)
cross join (values ('freshwater'), ('saltwater')) as wt(water_type)
where not exists (
  select 1
  from public.regulation_species_coverage c
  where c.state_code = st.state_code
    and c.species_key = sp.species_key
    and c.water_type = wt.water_type
);

-- Validation: expected 50 states x 116 species x 2 water types = 11,600 checklist rows.
select
  water_type,
  count(distinct state_code) as states_registered,
  count(distinct species_key) as species_registered,
  count(*) as coverage_rows,
  count(*) filter (where review_status = 'needs_review') as needing_official_review
from public.regulation_species_coverage
group by water_type
order by water_type;

