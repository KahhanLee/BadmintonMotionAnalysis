-- ShuttleSense: table privileges for public.profiles.
-- New Supabase projects no longer grant API roles access to tables created in
-- SQL, so RLS policies alone are not enough: the role also needs a GRANT.
-- RLS (previous migration) still limits every query to the user's own row.

-- Signed-in users may read their row...
grant select on public.profiles to authenticated;

-- ...and update only the editable profile fields (not id or timestamps).
grant update (display_name, handedness, height_cm, skill_level, speed_unit)
  on public.profiles to authenticated;

-- Signed-out (anon) users get no access at all.
revoke all on public.profiles from anon;
