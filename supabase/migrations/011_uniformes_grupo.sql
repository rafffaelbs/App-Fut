alter table public.groups
  add column if not exists team_style_left  text check (team_style_left  ~ '^[a-z]{1,10}:[a-z]{1,10}$'),
  add column if not exists team_style_right text check (team_style_right ~ '^[a-z]{1,10}:[a-z]{1,10}$');
