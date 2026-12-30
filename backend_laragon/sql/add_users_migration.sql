-- ============================================================================
-- MIGRASI AMAN: Tambah tabel `users` ke database `arthania_store_local`
-- Tidak menyentuh atau menghapus tabel `products`, `product_variants`,
-- `orders`, maupun `order_items` yang sudah ada.
-- ============================================================================

USE `arthania_store_local`;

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

-- Seed 1 akun admin lokal (dev-only):
-- Email: admin@arthania.com | Password: Admin123!
INSERT IGNORE INTO `users` (`id`, `email`, `full_name`, `password_hash`, `role`)
VALUES (
  'u-admin-local',
  'admin@arthania.com',
  'Admin Arthania',
  '$2y$10$2GAmd7RG0L5dX7cVAZUUneJGM0uKk5bFLuMfB2bDM8rbka8jRy2C2',
  'admin'
);
