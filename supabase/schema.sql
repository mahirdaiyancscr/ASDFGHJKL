create extension if not exists "pgcrypto";

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  price numeric(10, 2) not null check (price >= 0),
  short_description text not null,
  description text not null,
  images text[] not null default '{}',
  stock integer not null default 0 check (stock >= 0),
  is_featured boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  customer_name text not null,
  phone text not null,
  email text,
  address text not null,
  notes text,
  total numeric(10, 2) not null check (total >= 0),
  status text not null default 'pending' check (status in ('pending', 'confirmed', 'delivered', 'cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name text not null,
  quantity integer not null check (quantity > 0),
  price numeric(10, 2) not null check (price >= 0)
);

create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  product_id uuid references public.products(id) on delete cascade,
  customer_name text not null,
  rating integer not null check (rating between 1 and 5),
  comment text not null,
  is_approved boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.admin_users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  full_name text,
  created_at timestamptz not null default now()
);

alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.reviews enable row level security;
alter table public.admin_users enable row level security;

create policy "Public can read active products"
  on public.products for select
  using (is_active = true);

create policy "Public can create orders"
  on public.orders for insert
  with check (true);

create policy "Public can create order items"
  on public.order_items for insert
  with check (true);

create policy "Public can read approved reviews"
  on public.reviews for select
  using (is_approved = true);

create policy "Public can create reviews"
  on public.reviews for insert
  with check (true);

create policy "Admins manage products"
  on public.products for all
  using (exists (select 1 from public.admin_users where id = auth.uid()))
  with check (exists (select 1 from public.admin_users where id = auth.uid()));

create policy "Admins read orders"
  on public.orders for select
  using (exists (select 1 from public.admin_users where id = auth.uid()));

create policy "Admins update orders"
  on public.orders for update
  using (exists (select 1 from public.admin_users where id = auth.uid()))
  with check (exists (select 1 from public.admin_users where id = auth.uid()));

create policy "Admins read order items"
  on public.order_items for select
  using (exists (select 1 from public.admin_users where id = auth.uid()));

create policy "Admins manage reviews"
  on public.reviews for all
  using (exists (select 1 from public.admin_users where id = auth.uid()))
  with check (exists (select 1 from public.admin_users where id = auth.uid()));

create policy "Admins read admin users"
  on public.admin_users for select
  using (id = auth.uid());

insert into public.products (name, slug, price, short_description, description, images, stock, is_featured, is_active)
values
  (
    'TrustWave Smart Watch',
    'trustwave-smart-watch',
    3490,
    'A reliable daily smartwatch with health tracking and long battery life.',
    'Stay connected with a crisp display, heart-rate tracking, sleep insights, call alerts, and up to seven days of battery life.',
    array[
      'https://images.unsplash.com/photo-1606813907291-d86efa9b94db?auto=format&fit=crop&w=1200&q=80',
      'https://images.unsplash.com/photo-1585386959984-a41552231658?auto=format&fit=crop&w=1200&q=80'
    ],
    12,
    true,
    true
  ),
  (
    'Premium Wireless Earbuds',
    'premium-wireless-earbuds',
    2190,
    'Clear calls, rich sound, compact case, and comfortable all-day fit.',
    'Balanced sound, touch controls, low-latency mode, and a compact charging case for daily use.',
    array[
      'https://images.unsplash.com/photo-1585386959984-a41552231658?auto=format&fit=crop&w=1200&q=80',
      'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=1200&q=80'
    ],
    18,
    true,
    true
  ),
  (
    'Comfort Running Shoes',
    'comfort-running-shoes',
    2990,
    'Lightweight everyday shoes with breathable mesh and cushioned soles.',
    'A practical pair for walking, office commutes, and light workouts with breathable upper material.',
    array[
      'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=1200&q=80',
      'https://images.unsplash.com/photo-1556228578-8c89e6adf883?auto=format&fit=crop&w=1200&q=80'
    ],
    9,
    true,
    true
  )
on conflict (slug) do nothing;
