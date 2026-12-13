-- ============================================================
-- Supabase izin onarımı (Supabase SQL Editor'de çalıştır)
--
-- Sorun: tablolar ve view'lar SQL Editor'de elle yaratıldığı için
-- Supabase'in varsayılan rollerine (anon, authenticated) GRANT
-- verilmedi. Sonuç: her API isteği 42501 "permission denied".
--
-- Bu script Supabase'in standart izin düzenini geri kurar.
-- RLS politikalarına dokunmaz; RLS açık kalmaya devam eder
-- (policy yoksa satırlar görünmez, hata dönmez).
-- ============================================================

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated, service_role;

-- Sonradan yaratılacak nesneler için de otomatik izin:
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES    TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON FUNCTIONS TO anon, authenticated, service_role;

-- ============================================================
-- Doğrulama: bu iki sorgu hata dönmemeli, boş liste [] dönebilir
-- (RLS policy'leri select'e izin veriyorsa veriler gelir).
--   1) SELECT id, username FROM public.feed LIMIT 1;
--   2) SELECT id, name    FROM public.mood_types LIMIT 1;
-- ============================================================

-- ============================================================
-- View'ların security_invoker durumu (bilgi amaçlı):
-- SELECT c.relname AS view_name, c.reloptions
-- FROM pg_class c
-- JOIN pg_namespace n ON n.oid = c.relnamespace
-- WHERE n.nspname = 'public' AND c.relkind = 'v';
-- Eğer reloptions içinde security_invoker=true varsa view'lar
-- altındaki tabloların RLS politikalarını kullanır; o durumda
-- tablolarda SELECT policy'lerinin olduğundan emin ol:
--   SELECT tablename, policyname, cmd FROM pg_policies WHERE schemaname='public';
-- ============================================================
