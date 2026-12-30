-- ============================================================================
-- ARTHANIA'S STORE — SUPABASE DATABASE SCHEMA, RLS, STORAGE, REALTIME & SEED
-- Jalankan seluruh skrip ini di Supabase Dashboard -> SQL Editor.
-- PENTING: Jangan pernah menaruh service_role key di kode Flutter.
--          Klien hanya menggunakan Project URL + anon (publishable) key.
-- ============================================================================

create extension if not exists pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. PROFILES (Pemisahan Role: customer vs admin)
-- ----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  email text not null default '',
  role text not null default 'customer' check (role in ('customer', 'admin')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, email, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.email, ''),
    'customer'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'admin'
  );
$$;

-- ----------------------------------------------------------------------------
-- 2. PRODUCTS & PRODUCT_VARIANTS
-- ----------------------------------------------------------------------------
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  category text not null check (category in ('mlbb_game', 'robux', 'apps_premium', 'joki_mlbb', 'other_games')),
  name text not null,
  slug text unique not null,
  description text not null default '',
  badge text,
  icon_key text not null default 'diamond',
  stock integer not null default 100 check (stock >= 0),
  estimation text not null default '5-30 menit',
  warranty text not null default 'Garansi penuh',
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products (id) on delete cascade,
  name text not null,
  price integer not null check (price >= 0),
  stock integer not null default 100 check (stock >= 0),
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_products_category on public.products (category);
create index if not exists idx_product_variants_product on public.product_variants (product_id);

-- ----------------------------------------------------------------------------
-- 3. ORDERS & ORDER_ITEMS (dengan snapshot nama/varian/harga)
-- ----------------------------------------------------------------------------
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_code text unique not null,
  user_id uuid not null references auth.users (id) on delete cascade,
  customer_name text not null default '',
  customer_email text not null default '',
  note text not null default '',
  total_amount integer not null check (total_amount >= 0),
  status text not null default 'pending'
    check (status in ('pending', 'processing', 'completed', 'cancelled')),
  payment_proof_path text,
  payment_proof_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  product_id uuid references public.products (id) on delete set null,
  variant_id uuid references public.product_variants (id) on delete set null,
  product_name_snapshot text not null,
  variant_name_snapshot text not null,
  unit_price_snapshot integer not null check (unit_price_snapshot >= 0),
  quantity integer not null check (quantity > 0),
  subtotal integer not null check (subtotal >= 0)
);

create index if not exists idx_orders_user_id on public.orders (user_id);
create index if not exists idx_orders_status on public.orders (status);
create index if not exists idx_orders_created_at on public.orders (created_at desc);
create index if not exists idx_order_items_order_id on public.order_items (order_id);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_orders_updated_at on public.orders;
create trigger trg_orders_updated_at
  before update on public.orders
  for each row execute function public.set_updated_at();

-- Proteksi agar customer tidak bisa memodifikasi role atau status order sendiri
create or replace function public.prevent_role_escalation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() and new.role is distinct from old.role then
    raise exception 'Hanya admin yang dapat mengubah role pengguna.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_role_escalation on public.profiles;
create trigger trg_prevent_role_escalation
  before update on public.profiles
  for each row execute function public.prevent_role_escalation();

-- ----------------------------------------------------------------------------
-- 4. ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.product_variants enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

-- PROFILES
drop policy if exists "profiles_select_own_or_admin" on public.profiles;
create policy "profiles_select_own_or_admin"
  on public.profiles for select
  using (auth.uid() = id or public.is_admin());

drop policy if exists "profiles_update_own_or_admin" on public.profiles;
create policy "profiles_update_own_or_admin"
  on public.profiles for update
  using (auth.uid() = id or public.is_admin())
  with check (auth.uid() = id or public.is_admin());

-- PRODUCTS
drop policy if exists "products_public_read_active" on public.products;
create policy "products_public_read_active"
  on public.products for select
  using (is_active = true or public.is_admin());

drop policy if exists "products_admin_all" on public.products;
create policy "products_admin_all"
  on public.products for all
  using (public.is_admin())
  with check (public.is_admin());

-- PRODUCT VARIANTS
drop policy if exists "variants_public_read_active" on public.product_variants;
create policy "variants_public_read_active"
  on public.product_variants for select
  using (is_active = true or public.is_admin());

drop policy if exists "variants_admin_all" on public.product_variants;
create policy "variants_admin_all"
  on public.product_variants for all
  using (public.is_admin())
  with check (public.is_admin());

-- ORDERS
drop policy if exists "orders_select_own_or_admin" on public.orders;
create policy "orders_select_own_or_admin"
  on public.orders for select
  using (auth.uid() = user_id or public.is_admin());

drop policy if exists "orders_insert_own_pending" on public.orders;
create policy "orders_insert_own_pending"
  on public.orders for insert
  with check (auth.uid() = user_id and status = 'pending');

drop policy if exists "orders_update_own_proof_while_pending" on public.orders;
create policy "orders_update_own_proof_while_pending"
  on public.orders for update
  using (auth.uid() = user_id and status = 'pending')
  with check (auth.uid() = user_id and status = 'pending');

drop policy if exists "orders_admin_update" on public.orders;
create policy "orders_admin_update"
  on public.orders for update
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "orders_admin_delete" on public.orders;
create policy "orders_admin_delete"
  on public.orders for delete
  using (public.is_admin());

-- ORDER ITEMS
drop policy if exists "order_items_select_own_or_admin" on public.order_items;
create policy "order_items_select_own_or_admin"
  on public.order_items for select
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.user_id = auth.uid() or public.is_admin())
    )
  );

drop policy if exists "order_items_insert_own_order" on public.order_items;
create policy "order_items_insert_own_order"
  on public.order_items for insert
  with check (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and o.user_id = auth.uid()
    )
  );

drop policy if exists "order_items_admin_all" on public.order_items;
create policy "order_items_admin_all"
  on public.order_items for all
  using (public.is_admin())
  with check (public.is_admin());

-- ----------------------------------------------------------------------------
-- 5. STORAGE BUCKET: payment-proofs (private + policy owner/admin)
-- ----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'payment-proofs',
  'payment-proofs',
  false,
  5242880, -- 5 MB
  array['image/png', 'image/jpeg', 'image/webp']
)
on conflict (id) do nothing;

drop policy if exists "proofs_upload_own_folder" on storage.objects;
create policy "proofs_upload_own_folder"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "proofs_select_own_or_admin" on storage.objects;
create policy "proofs_select_own_or_admin"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'payment-proofs'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
    )
  );

drop policy if exists "proofs_delete_admin" on storage.objects;
create policy "proofs_delete_admin"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'payment-proofs' and public.is_admin());

-- ----------------------------------------------------------------------------
-- 6. REALTIME PUBLICATION
-- ----------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'orders'
  ) then
    alter publication supabase_realtime add table public.orders;
  end if;
end $$;

-- ----------------------------------------------------------------------------
-- 7. SEED DATA AWAL (Katalog Arthania's Store)
-- ----------------------------------------------------------------------------
insert into public.products (category, name, slug, description, badge, icon_key, stock, estimation, warranty, sort_order)
values
  ('mlbb_game', 'Weekly Diamond Pass (WDP)', 'mlbb-wdp', 'Hemat & resmi via ID + Server. Bisa stack sampai 10x.', 'Best Seller', 'diamond', 100, '5-15 menit', 'Garansi aman & legal', 1),
  ('mlbb_game', 'Starlight Card', 'mlbb-starlight', 'Gift/top up Starlight Member bulanan resmi.', 'Populer', 'star', 100, '5-20 menit', 'Garansi resmi', 2),
  ('mlbb_game', 'Diamond MLBB Fast', 'mlbb-diamond', 'Top up Diamond Mobile Legends proses cepat via ID & Server.', 'Fast', 'gem', 100, '1-10 menit', 'Legal 100%', 3),
  ('robux', 'Robux via Gamepass', 'robux-gamepass', 'Robux rate hemat, pajak ditanggung sesuai varian. Estimasi pending 5 hari.', 'Hemat', 'robux', 100, 'Pending 5 hari', 'Garansi refund jika gagal', 4),
  ('robux', 'Robux Giftcard / Instant', 'robux-instant', 'Kode redeem / instant Robux siap pakai tanpa pending.', 'Instant', 'card', 50, '5-15 menit', 'Garansi kode aktif', 5),
  ('apps_premium', 'Netflix Premium', 'apps-netflix', 'Nonton 4K UHD tanpa iklan. Tersedia Sharing & Private.', 'Best Seller', 'movie', 40, '5-30 menit', 'Garansi full durasi', 6),
  ('apps_premium', 'Disney+ Hotstar', 'apps-disney', 'Streaming film Disney, Marvel, Pixar & K-Drama favorit.', 'Promo', 'sparkle', 35, '5-30 menit', 'Garansi full durasi', 7),
  ('apps_premium', 'Spotify Premium', 'apps-spotify', 'Bebas iklan & download offline dengan akun fresh atau perpanjang.', 'Favorit', 'music', 50, '5-30 menit', 'Garansi full durasi', 8),
  ('apps_premium', 'CapCut Pro & Canva Pro', 'apps-design', 'Tools editing & desain premium untuk kebutuhan konten dan kuliah.', 'Student Pick', 'palette', 60, '5-20 menit', 'Garansi full durasi', 9),
  ('joki_mlbb', 'Joki Rank MLBB', 'joki-rank', 'Dikerjakan player Mythical Immortal berpengalaman, privacy aman.', 'Trusted', 'trophy', 20, 'Sesuai target rank', 'Garansi target tercapai', 10),
  ('other_games', 'Genshin Impact (Welkin / GC)', 'other-genshin', 'Blessing of the Welkin Moon & Genesis Crystal via UID + Server.', 'Fast', 'controller', 100, '5-15 menit', 'Legal 100%', 11),
  ('other_games', 'Valorant Points (VP)', 'other-valorant', 'Top up VP Riot ID region Indonesia.', 'Fast', 'bolt', 100, '5-15 menit', 'Legal 100%', 12)
on conflict (slug) do nothing;

-- Helper insert variants idempotent per product slug
insert into public.product_variants (product_id, name, price, stock, sort_order)
select p.id, v.name, v.price, v.stock, v.sort_order
from (
  values
    ('mlbb-wdp', 'WDP 1x', 25000, 100, 1),
    ('mlbb-wdp', 'WDP 2x', 50000, 100, 2),
    ('mlbb-wdp', 'WDP 3x', 75000, 100, 3),
    ('mlbb-wdp', 'WDP 5x', 124000, 100, 4),
    ('mlbb-wdp', 'WDP 10x', 246000, 100, 5),
    ('mlbb-starlight', 'Starlight Card Normal', 45000, 100, 1),
    ('mlbb-starlight', 'Starlight Card Plus', 98000, 100, 2),
    ('mlbb-diamond', '86 Diamonds', 22000, 100, 1),
    ('mlbb-diamond', '172 Diamonds', 43000, 100, 2),
    ('mlbb-diamond', '257 Diamonds', 64000, 100, 3),
    ('mlbb-diamond', '514 Diamonds', 126000, 100, 4),
    ('robux-gamepass', '100 Robux', 15000, 100, 1),
    ('robux-gamepass', '300 Robux', 42000, 100, 2),
    ('robux-gamepass', '500 Robux', 68000, 100, 3),
    ('robux-gamepass', '1000 Robux', 132000, 100, 4),
    ('robux-instant', '400 Robux Instant', 78000, 50, 1),
    ('robux-instant', '800 Robux Instant', 152000, 50, 2),
    ('apps-netflix', 'Sharing 1P2U — 1 Bulan', 28000, 25, 1),
    ('apps-netflix', 'Sharing 1P1U — 1 Bulan', 38000, 20, 2),
    ('apps-netflix', 'Private 1 Bulan', 135000, 10, 3),
    ('apps-disney', 'Sharing — 1 Bulan', 22000, 35, 1),
    ('apps-disney', 'Private — 1 Bulan', 65000, 15, 2),
    ('apps-spotify', 'Indplan 1 Bulan', 20000, 50, 1),
    ('apps-spotify', 'Famplan 1 Bulan', 16000, 50, 2),
    ('apps-design', 'CapCut Pro 1 Bulan', 25000, 40, 1),
    ('apps-design', 'Canva Pro 1 Bulan', 12000, 60, 2),
    ('joki-mlbb', 'Epic (per bintang)', 6000, 20, 1),
    ('joki-mlbb', 'Legend (per bintang)', 8000, 20, 2),
    ('joki-mlbb', 'Mythic (per bintang)', 12000, 20, 3),
    ('other-genshin', 'Welkin Moon 1x', 62000, 100, 1),
    ('other-genshin', '300+30 Genesis Crystal', 62000, 100, 2),
    ('other-valorant', '475 VP', 52000, 100, 1),
    ('other-valorant', '1000 VP', 105000, 100, 2)
) as v (slug, name, price, stock, sort_order)
join public.products p on p.slug = v.slug
where not exists (
  select 1 from public.product_variants pv
  where pv.product_id = p.id and pv.name = v.name
);

-- ============================================================================
-- CARA MENJADIKAN AKUN SEBAGAI ADMIN (setelah user tersebut register):
--   update public.profiles
--   set role = 'admin'
--   where email = 'email_admin_kamu@gmail.com';
--
-- CHECKLIST DEPLOY DOMAIN (arthania.com):
--   Supabase Dashboard -> Authentication -> URL Configuration:
--   - Site URL: https://arthania.com
--   - Redirect URLs: https://arthania.com/** , http://localhost:*/**
-- ============================================================================
