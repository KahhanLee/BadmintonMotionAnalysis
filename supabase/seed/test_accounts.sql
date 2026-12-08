-- ShuttleSense test accounts: one per role, matching the mock-up people.
-- Run in the Supabase SQL Editor AFTER creating these users under
-- Authentication → Users → Add user (tick "Auto Confirm User").
-- Passwords are NOT stored here; keep them in supabase/.env (gitignored).
--
-- example.com is a reserved domain (RFC 2606): it can't receive mail, so
-- these accounts can't test "Reset Password". Use a real inbox for that.

update public.profiles as p
set display_name = v.display_name,
    skill_level  = v.skill_level,
    handedness   = v.handedness,
    height_cm    = v.height_cm
from (
  values
    ('maya.beginner@example.com',  'Maya Lim',      'beginner', 'right', 160.0),
    ('marcus.club@example.com',    'Marcus Tan',    'club',     'right', 178.0),
    ('weiming.club@example.com',   'Wei Ming Lim',  'club',     'right', 173.0),
    ('aisyah.club@example.com',    'Aisyah Liyana', 'club',     'left',  165.0),
    ('kenji.coach@example.com',    'Coach Kenji',   'coach',    'right', 175.0)
) as v (email, display_name, skill_level, handedness, height_cm)
join auth.users as u on lower(u.email) = v.email
where p.id = u.id;

-- Check: should list 5 rows with the roles above.
select u.email, p.display_name, p.skill_level, p.handedness, p.height_cm
from public.profiles p
join auth.users u on u.id = p.id
where u.email like '%@example.com'
order by p.skill_level, u.email;
