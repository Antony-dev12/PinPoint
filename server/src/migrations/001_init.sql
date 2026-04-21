create extension if not exists pgcrypto;

do $$ begin
  create type app_role as enum ('student', 'lecturer');
exception
  when duplicate_object then null;
end $$;

create table if not exists users (
  id uuid primary key default gen_random_uuid(),
  email text unique not null,
  password_hash text not null,
  full_name text not null,
  id_number text not null,
  role app_role not null default 'student',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_users_email on users (email);

create table if not exists password_resets (
  token text primary key,
  user_id uuid not null references users(id) on delete cascade,
  expires_at timestamptz not null,
  used boolean not null default false
);

create table if not exists class_sessions (
  id uuid primary key default gen_random_uuid(),
  lecturer_id uuid not null references users(id) on delete cascade,
  course_code text not null,
  title text not null,
  latitude double precision not null,
  longitude double precision not null,
  radius_meters int not null default 50,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_sessions_lecturer on class_sessions (lecturer_id);
create index if not exists idx_sessions_time on class_sessions (starts_at, ends_at);

create table if not exists attendance (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references class_sessions(id) on delete cascade,
  student_id uuid not null references users(id) on delete cascade,
  marked_at timestamptz not null default now(),
  latitude double precision not null,
  longitude double precision not null,
  device_id text not null,
  unique (session_id, student_id)
);

create index if not exists idx_attendance_student on attendance (student_id);
