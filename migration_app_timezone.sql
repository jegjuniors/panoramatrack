-- v49.21: company time zone (admin setting).
-- Every device shows times, applies pay rules and works out days / pay periods in this zone,
-- regardless of the phone's own time-zone setting. Stored on the existing pt_settings row (id=1).
-- pt_settings already exists, so no new GRANTs are needed (see HANDOFF.md → Supabase Data API grants).
-- Safe to run more than once.

alter table public.pt_settings
  add column if not exists app_timezone text not null default 'America/Edmonton';

-- Make sure the existing settings row picks up the default (Calgary / Mountain Time).
update public.pt_settings set app_timezone = 'America/Edmonton'
  where id = 1 and (app_timezone is null or app_timezone = '');
