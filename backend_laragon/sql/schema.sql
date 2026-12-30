-- ============================================================================
-- ARTHANIA'S STORE — SKEMA MYSQL LOKAL (LARAGON)
-- Kompatibel dengan kontrak field Supabase (`order_code`, `customer_email`,
-- `customer_note`, `total_amount`, `qris_mode`, `proof_path`, `status`).
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `arthania_store_local`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `arthania_store_local`;

-- ----------------------------------------------------------------------------
-- 0. USERS (Auth Lokal dengan password_hash / password_verify)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `users` (
  `id` VARCHAR(64) NOT NULL,
  `email` VARCHAR(190) NOT NULL UNIQUE,
  `full_name` VARCHAR(160) NOT NULL DEFAULT '',
  `password_hash` VARCHAR(255) NOT NULL,
  `role` ENUM('customer', 'admin') NOT NULL DEFAULT 'customer',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_users_role` (`role`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Seed 1 akun admin lokal (dev-only)
-- Email: admin@arthania.com | Password lokal dev: Admin123!
-- Segera ganti password saat production / migrasi ke Supabase Auth.
INSERT IGNORE INTO `users` (`id`, `email`, `full_name`, `password_hash`, `role`)
VALUES (
  'u-admin-local',
  'admin@arthania.com',
  'Admin Arthania',
  '$2y$10$2GAmd7RG0L5dX7cVAZUUneJGM0uKk5bFLuMfB2bDM8rbka8jRy2C2',
  'admin'
);

-- ----------------------------------------------------------------------------
-- 1. PRODUCTS & PRODUCT_VARIANTS
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `products` (
  `id` VARCHAR(64) NOT NULL,
  `category` ENUM('mlbb_game', 'robux', 'apps_premium', 'joki_mlbb', 'other_games') NOT NULL,
  `name` VARCHAR(160) NOT NULL,
  `slug` VARCHAR(160) NOT NULL UNIQUE,
  `description` TEXT NOT NULL,
  `badge` VARCHAR(60) NULL,
  `icon_key` VARCHAR(40) NOT NULL DEFAULT 'diamond',
  `stock` INT NOT NULL DEFAULT 100,
  `estimation` VARCHAR(80) NOT NULL DEFAULT '5-30 menit',
  `warranty` VARCHAR(120) NOT NULL DEFAULT 'Garansi penuh',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `sort_order` INT NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_products_category` (`category`),
  INDEX `idx_products_active` (`is_active`, `sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `product_variants` (
  `id` VARCHAR(64) NOT NULL,
  `product_id` VARCHAR(64) NOT NULL,
  `name` VARCHAR(160) NOT NULL,
  `price` INT NOT NULL DEFAULT 0,
  `stock` INT NOT NULL DEFAULT 100,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `sort_order` INT NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_variants_product` (`product_id`, `sort_order`),
  CONSTRAINT `fk_variants_product`
    FOREIGN KEY (`product_id`) REFERENCES `products` (`id`)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. ORDERS & ORDER_ITEMS (snapshot nama/varian/harga)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `orders` (
  `id` VARCHAR(64) NOT NULL,
  `order_code` VARCHAR(64) NOT NULL UNIQUE,
  `user_id` VARCHAR(64) NULL,
  `customer_name` VARCHAR(160) NOT NULL DEFAULT '',
  `customer_email` VARCHAR(190) NOT NULL DEFAULT '',
  `customer_note` TEXT NOT NULL,
  `total_amount` INT NOT NULL DEFAULT 0,
  `qris_mode` ENUM('dynamic', 'static_fallback') NOT NULL DEFAULT 'static_fallback',
  `status` ENUM('pending', 'processing', 'completed', 'cancelled') NOT NULL DEFAULT 'pending',
  `proof_path` VARCHAR(255) NULL,
  `proof_url` VARCHAR(512) NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_orders_status` (`status`),
  INDEX `idx_orders_created_at` (`created_at`),
  INDEX `idx_orders_customer_email` (`customer_email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `order_items` (
  `id` VARCHAR(64) NOT NULL,
  `order_id` VARCHAR(64) NOT NULL,
  `product_id` VARCHAR(64) NULL,
  `variant_id` VARCHAR(64) NULL,
  `product_name_snapshot` VARCHAR(160) NOT NULL,
  `variant_name_snapshot` VARCHAR(160) NOT NULL,
  `unit_price_snapshot` INT NOT NULL DEFAULT 0,
  `quantity` INT NOT NULL DEFAULT 1,
  `subtotal` INT NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  INDEX `idx_order_items_order_id` (`order_id`),
  CONSTRAINT `fk_order_items_order`
    FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. SEED DATA AWAL (Selaras dengan supabase/schema.sql)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO `products`
  (`id`, `category`, `name`, `slug`, `description`, `badge`, `icon_key`, `stock`, `estimation`, `warranty`, `is_active`, `sort_order`)
VALUES
  ('p-wdp',        'mlbb_game',    'Weekly Diamond Pass (WDP)',     'mlbb-wdp',        'Hemat & resmi via ID + Server. Bisa stack sampai 10x.',                     'Best Seller',  'diamond',    100, '5-15 menit',          'Garansi aman & legal',       1, 1),
  ('p-starlight',  'mlbb_game',    'Starlight Card',                'mlbb-starlight',  'Gift/top up Starlight Member bulanan resmi.',                               'Populer',      'star',       100, '5-20 menit',          'Garansi resmi',              1, 2),
  ('p-mlbb-dm',    'mlbb_game',    'Diamond MLBB Fast',             'mlbb-diamond',    'Top up Diamond Mobile Legends proses cepat via ID & Server.',               'Fast',         'gem',        100, '1-10 menit',          'Legal 100%',                 1, 3),
  ('p-robux-gp',   'robux',        'Robux via Gamepass',            'robux-gamepass',  'Robux rate hemat via Gamepass. Estimasi pending 5 hari.',                   'Hemat',        'robux',      100, 'Pending 5 hari',      'Garansi refund jika gagal',  1, 4),
  ('p-robux-inst', 'robux',        'Robux Giftcard / Instant',      'robux-instant',   'Kode redeem / instant Robux siap pakai tanpa pending.',                     'Instant',      'card',        50, '5-15 menit',          'Garansi kode aktif',         1, 5),
  ('p-netflix',    'apps_premium', 'Netflix Premium',               'apps-netflix',    'Nonton 4K UHD tanpa iklan. Tersedia Sharing 1P2U, 1P1U & Private.',         'Best Seller',  'movie',       40, '5-30 menit',          'Garansi full durasi',        1, 6),
  ('p-disney',     'apps_premium', 'Disney+ Hotstar',               'apps-disney',     'Streaming film Disney, Marvel, Pixar & K-Drama favorit.',                   'Promo',        'sparkle',     35, '5-30 menit',          'Garansi full durasi',        1, 7),
  ('p-spotify',    'apps_premium', 'Spotify Premium',               'apps-spotify',    'Bebas iklan & download offline dengan akun fresh atau perpanjang.',         'Favorit',      'music',       50, '5-30 menit',          'Garansi full durasi',        1, 8),
  ('p-design',     'apps_premium', 'CapCut Pro & Canva Pro',        'apps-design',     'Tools editing & desain premium untuk kebutuhan konten dan kuliah.',         'Student Pick', 'palette',     60, '5-20 menit',          'Garansi full durasi',        1, 9),
  ('p-joki',       'joki_mlbb',    'Joki Rank MLBB',                'joki-rank',       'Dikerjakan player Mythical Immortal berpengalaman, privacy aman.',          'Trusted',      'trophy',      20, 'Sesuai target rank',  'Garansi target tercapai',    1, 10),
  ('p-genshin',    'other_games',  'Genshin Impact (Welkin / GC)',  'other-genshin',   'Blessing of the Welkin Moon & Genesis Crystal via UID + Server.',           'Fast',         'controller', 100, '5-15 menit',          'Legal 100%',                 1, 11),
  ('p-valorant',   'other_games',  'Valorant Points (VP)',          'other-valorant',  'Top up VP Riot ID region Indonesia.',                                       'Fast',         'bolt',       100, '5-15 menit',          'Legal 100%',                 1, 12);

INSERT IGNORE INTO `product_variants`
  (`id`, `product_id`, `name`, `price`, `stock`, `is_active`, `sort_order`)
VALUES
  ('v-wdp-1',    'p-wdp',        'WDP 1x',                    25000, 100, 1, 1),
  ('v-wdp-2',    'p-wdp',        'WDP 2x',                    50000, 100, 1, 2),
  ('v-wdp-3',    'p-wdp',        'WDP 3x',                    75000, 100, 1, 3),
  ('v-wdp-5',    'p-wdp',        'WDP 5x',                   124000, 100, 1, 4),
  ('v-wdp-10',   'p-wdp',        'WDP 10x',                  246000, 100, 1, 5),
  ('v-sl-1',     'p-starlight',  'Starlight Card Normal',     45000, 100, 1, 1),
  ('v-sl-2',     'p-starlight',  'Starlight Card Plus',       98000, 100, 1, 2),
  ('v-dm-86',    'p-mlbb-dm',    '86 Diamonds',               22000, 100, 1, 1),
  ('v-dm-172',   'p-mlbb-dm',    '172 Diamonds',              43000, 100, 1, 2),
  ('v-dm-257',   'p-mlbb-dm',    '257 Diamonds',              64000, 100, 1, 3),
  ('v-dm-514',   'p-mlbb-dm',    '514 Diamonds',             126000, 100, 1, 4),
  ('v-rbx-100',  'p-robux-gp',   '100 Robux',                 15000, 100, 1, 1),
  ('v-rbx-300',  'p-robux-gp',   '300 Robux',                 42000, 100, 1, 2),
  ('v-rbx-500',  'p-robux-gp',   '500 Robux',                 68000, 100, 1, 3),
  ('v-rbx-1000', 'p-robux-gp',   '1000 Robux',               132000, 100, 1, 4),
  ('v-rbxi-400', 'p-robux-inst', '400 Robux Instant',         78000,  50, 1, 1),
  ('v-rbxi-800', 'p-robux-inst', '800 Robux Instant',        152000,  50, 1, 2),
  ('v-nf-1p2u',  'p-netflix',    'Sharing 1P2U — 1 Bulan',    28000,  25, 1, 1),
  ('v-nf-1p1u',  'p-netflix',    'Sharing 1P1U — 1 Bulan',    38000,  20, 1, 2),
  ('v-nf-priv',  'p-netflix',    'Private 1 Bulan',          135000,  10, 1, 3),
  ('v-dis-sh',   'p-disney',     'Sharing — 1 Bulan',         22000,  35, 1, 1),
  ('v-dis-pr',   'p-disney',     'Private — 1 Bulan',         65000,  15, 1, 2),
  ('v-sp-ind',   'p-spotify',    'Indplan 1 Bulan',           20000,  50, 1, 1),
  ('v-sp-fam',   'p-spotify',    'Famplan 1 Bulan',           16000,  50, 1, 2),
  ('v-cc-1',     'p-design',     'CapCut Pro 1 Bulan',        25000,  40, 1, 1),
  ('v-cv-1',     'p-design',     'Canva Pro 1 Bulan',         12000,  60, 1, 2),
  ('v-jk-ep',    'p-joki',       'Epic (per bintang)',         6000,  20, 1, 1),
  ('v-jk-lg',    'p-joki',       'Legend (per bintang)',       8000,  20, 1, 2),
  ('v-jk-my',    'p-joki',       'Mythic (per bintang)',      12000,  20, 1, 3),
  ('v-gi-wk',    'p-genshin',    'Welkin Moon 1x',            62000, 100, 1, 1),
  ('v-gi-gc',    'p-genshin',    '300+30 Genesis Crystal',    62000, 100, 1, 2),
  ('v-vp-475',   'p-valorant',   '475 VP',                    52000, 100, 1, 1),
  ('v-vp-1000',  'p-valorant',   '1000 VP',                  105000, 100, 1, 2);
