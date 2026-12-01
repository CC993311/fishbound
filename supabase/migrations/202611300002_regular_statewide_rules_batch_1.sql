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
