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
