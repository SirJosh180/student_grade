-- BatStateU Grading Portal: Supabase schema
-- Each instructor signs in with email + password. Row-level security keeps every
-- course, task, student and score visible only to the instructor who owns it.

create table public.courses (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  code text not null,
  title text not null default '',
  section text not null default '',
  ay text not null default '',
  sem text not null default 'First',
  instructor text not null default '',
  target numeric not null default 70,
  class_target numeric not null default 30,
  bp numeric not null default 60 check (bp > 0 and bp < 100),
  base numeric not null default 50 check (base >= 0 and base < 75),
  scale jsonb not null default '[]'::jsonb,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  weight numeric not null default 0 check (weight >= 0 and weight <= 100),
  max numeric not null default 100 check (max > 0),
  position int not null default 0
);
create table public.students (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  sr text not null,
  name text not null,
  status text not null default '' check (status in ('', 'INC', 'DRP')),
  position int not null default 0,
  unique (course_id, sr)
);
create table public.scores (
  student_id uuid not null references public.students(id) on delete cascade,
  task_id uuid not null references public.tasks(id) on delete cascade,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  score numeric not null,
  primary key (student_id, task_id)
);
create index on public.courses(owner);
create index on public.tasks(course_id);
create index on public.tasks(owner);
create index on public.students(course_id);
create index on public.students(owner);
create index on public.scores(task_id);
create index on public.scores(owner);

alter table public.courses enable row level security;
alter table public.tasks enable row level security;
alter table public.students enable row level security;
alter table public.scores enable row level security;

create policy "own courses" on public.courses for all to authenticated
  using (owner = (select auth.uid())) with check (owner = (select auth.uid()));
create policy "own tasks" on public.tasks for all to authenticated
  using (owner = (select auth.uid()))
  with check (owner = (select auth.uid()) and exists (select 1 from public.courses c where c.id = course_id and c.owner = (select auth.uid())));
create policy "own students" on public.students for all to authenticated
  using (owner = (select auth.uid()))
  with check (owner = (select auth.uid()) and exists (select 1 from public.courses c where c.id = course_id and c.owner = (select auth.uid())));
create policy "own scores" on public.scores for all to authenticated
  using (owner = (select auth.uid()))
  with check (owner = (select auth.uid())
    and exists (select 1 from public.students s where s.id = student_id and s.owner = (select auth.uid()))
    and exists (select 1 from public.tasks t where t.id = task_id and t.owner = (select auth.uid())));

-- Saves one whole course atomically. Runs with the caller's rights, so RLS applies.
create or replace function public.save_course(p jsonb)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  cid uuid := (p->>'id')::uuid;
  uid uuid := auth.uid();
begin
  if uid is null then raise exception 'not signed in'; end if;

  insert into public.courses as c (id, owner, code, title, section, ay, sem, instructor, target, class_target, bp, base, scale, position, updated_at)
  values (cid, uid, p->'course'->>'code', coalesce(p->'course'->>'title',''), coalesce(p->'course'->>'section',''),
          coalesce(p->'course'->>'ay',''), coalesce(p->'course'->>'sem','First'), coalesce(p->'course'->>'instructor',''),
          coalesce((p->>'target')::numeric,70), coalesce((p->>'classTarget')::numeric,30),
          coalesce((p->>'bp')::numeric,60), coalesce((p->>'base')::numeric,50),
          coalesce(p->'scale','[]'::jsonb), coalesce((p->>'position')::int,0), now())
  on conflict (id) do update set code = excluded.code, title = excluded.title, section = excluded.section, ay = excluded.ay,
    sem = excluded.sem, instructor = excluded.instructor, target = excluded.target, class_target = excluded.class_target,
    bp = excluded.bp, base = excluded.base, scale = excluded.scale, position = excluded.position, updated_at = now()
  where c.owner = uid;
  if not found then raise exception 'course not found'; end if;

  -- remove tasks and students no longer in the course
  delete from public.tasks where course_id = cid
    and id not in (select (t->>'id')::uuid from jsonb_array_elements(coalesce(p->'tasks','[]')) t);
  delete from public.students where course_id = cid
    and id not in (select (s->>'id')::uuid from jsonb_array_elements(coalesce(p->'students','[]')) s);

  insert into public.tasks as t (id, course_id, owner, name, weight, max, position)
  select (x->>'id')::uuid, cid, uid, x->>'name', (x->>'weight')::numeric, (x->>'max')::numeric, (ord - 1)::int
  from jsonb_array_elements(coalesce(p->'tasks','[]')) with ordinality as e(x, ord)
  on conflict (id) do update set name = excluded.name, weight = excluded.weight, max = excluded.max, position = excluded.position
  where t.course_id = cid;

  -- free SR codes first so swapping or renaming them never trips the unique key
  update public.students set sr = '~' || id::text where course_id = cid;
  insert into public.students as s (id, course_id, owner, sr, name, status, position)
  select (x->>'id')::uuid, cid, uid, x->>'sr', x->>'name', coalesce(x->>'status',''), (ord - 1)::int
  from jsonb_array_elements(coalesce(p->'students','[]')) with ordinality as e(x, ord)
  on conflict (id) do update set sr = excluded.sr, name = excluded.name, status = excluded.status, position = excluded.position
  where s.course_id = cid;

  delete from public.scores sc using public.students st where sc.student_id = st.id and st.course_id = cid;
  insert into public.scores (student_id, task_id, owner, score)
  select (x->>'id')::uuid, k::uuid, uid, (v #>> '{}')::numeric
  from jsonb_array_elements(coalesce(p->'students','[]')) x,
       jsonb_each(coalesce(x->'scores','{}'::jsonb)) as kv(k, v)
  where jsonb_typeof(v) = 'number'
    and k::uuid in (select (t->>'id')::uuid from jsonb_array_elements(coalesce(p->'tasks','[]')) t);
end;
$$;
revoke execute on function public.save_course(jsonb) from public, anon;
grant execute on function public.save_course(jsonb) to authenticated;
