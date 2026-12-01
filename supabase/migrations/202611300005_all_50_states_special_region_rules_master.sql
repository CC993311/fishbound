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
