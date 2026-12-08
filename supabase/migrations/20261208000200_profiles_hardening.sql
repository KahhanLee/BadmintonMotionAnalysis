-- ShuttleSense: profiles hardening (S1 code review).

-- Cap display_name on UPDATE too (the sign-up trigger already trims to 80).
alter table public.profiles
  add constraint profiles_display_name_length
  check (char_length(display_name) <= 80);

-- Trigger functions are never meant to be called directly via the API.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.touch_updated_at() from public, anon, authenticated;

-- IMPORTANT (review M6): skill_level is a UI preference that users can set
-- themselves (it only picks the tab bar). Never use it in an RLS policy or
-- any other access check. Coach access to athletes' data (v1.1) must come
-- from a separate, server-controlled coach-athlete link table.
comment on column public.profiles.skill_level is
  'UI preference only (tab bar). User-editable: never use for access control.';
