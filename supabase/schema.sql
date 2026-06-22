-- Enable UUID generation
create extension if not exists "uuid-ossp";

-- Profiles (for admin users)
create table public.profiles (
  id uuid references auth.users on delete cascade not null primary key,
  email text unique not null,
  full_name text,
  role text default 'staff' check (role in ('admin', 'staff')),
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Services
create table public.services (
  id uuid default uuid_generate_v4() primary key,
  category text not null check (category in ('hair', 'beauty', 'premium')),
  name text not null,
  description text,
  price numeric(10,2) not null,
  icon text,
  active boolean default true,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Team members
create table public.team_members (
  id uuid default uuid_generate_v4() primary key,
  name text not null,
  position text not null,
  expertise text,
  photo_url text,
  social_links jsonb default '{}',
  active boolean default true,
  sort_order integer default 0,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Gallery images
create table public.gallery_images (
  id uuid default uuid_generate_v4() primary key,
  category text not null check (category in ('hair', 'makeup', 'bridal', 'spa')),
  before_url text,
  after_url text,
  title text,
  description text,
  active boolean default true,
  sort_order integer default 0,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Testimonials
create table public.testimonials (
  id uuid default uuid_generate_v4() primary key,
  client_name text not null,
  client_photo_url text,
  rating integer check (rating >= 1 and rating <= 5) not null,
  review_text text not null,
  active boolean default true,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Pricing packages
create table public.pricing_packages (
  id uuid default uuid_generate_v4() primary key,
  name text not null,
  description text,
  price numeric(10,2) not null,
  features jsonb not null default '[]',
  popular boolean default false,
  active boolean default true,
  sort_order integer default 0,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Appointments
create table public.appointments (
  id uuid default uuid_generate_v4() primary key,
  customer_name text not null,
  email text not null,
  phone text not null,
  service_id uuid references public.services(id),
  stylist_id uuid references public.team_members(id),
  appointment_date date not null,
  appointment_time time not null,
  notes text,
  status text default 'pending' check (status in ('pending', 'confirmed', 'completed', 'cancelled')),
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Contact inquiries
create table public.inquiries (
  id uuid default uuid_generate_v4() primary key,
  name text not null,
  email text not null,
  subject text,
  message text not null,
  is_read boolean default false,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- RLS Policies (simplified)
alter table public.profiles enable row level security;
alter table public.services enable row level security;
alter table public.team_members enable row level security;
alter table public.gallery_images enable row level security;
alter table public.testimonials enable row level security;
alter table public.pricing_packages enable row level security;
alter table public.appointments enable row level security;
alter table public.inquiries enable row level security;

-- Profiles: users can read/update their own profile, admins can read all
create policy "Users can view own profile" on public.profiles for select using (auth.uid() = id);
create policy "Admins can view all profiles" on public.profiles for select using (auth.jwt() ->> 'role' = 'admin');

-- Public read policies (everyone can see active items)
create policy "Public can view active services" on public.services for select using (active = true);
create policy "Public can view active team" on public.team_members for select using (active = true);
create policy "Public can view active gallery" on public.gallery_images for select using (active = true);
create policy "Public can view active testimonials" on public.testimonials for select using (active = true);
create policy "Public can view active pricing" on public.pricing_packages for select using (active = true);

-- Admin write policies (using service_role or custom admin check)
-- In production, use a more secure check (e.g., function is_admin())
create policy "Admin full access to services" on public.services for all using (auth.jwt() ->> 'role' = 'admin') with check (auth.jwt() ->> 'role' = 'admin');
create policy "Admin full access to team" on public.team_members for all using (auth.jwt() ->> 'role' = 'admin') with check (auth.jwt() ->> 'role' = 'admin');
-- similarly for gallery, testimonials, pricing, appointments, inquiries

-- Appointments: public can insert, admin can manage
create policy "Public can create appointments" on public.appointments for insert with check (true);
create policy "Admin can manage appointments" on public.appointments for all using (auth.jwt() ->> 'role' = 'admin');

-- Storage buckets (create via dashboard or SQL)
-- bucket: gallery_images, team_photos, client_photos
-- Set public access for read, authenticated for write (with policies)