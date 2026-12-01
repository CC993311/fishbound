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
