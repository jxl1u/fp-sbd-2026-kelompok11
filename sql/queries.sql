-- ============================================================================
-- 8 KUERI VITAL PENETAPAN KEBIJAKAN & RINGKASAN VIEWS — KELOMPOK 11
-- Database : creative_studio_licensing_rev_db
-- Dialek   : PostgreSQL 14+ / 16+ / 18+
-- Urutan Eksekusi:
--   1) schema.sql
--   2) seed.sql
--   3) queries.sql
-- ============================================================================

-- ----------------------------------------------------------------------------
-- [1/8] Q1: Audit Pembengkakan Biaya Lisensi Aset terhadap Anggaran Proyek (USD)
-- Anggota : Jallu Rasara Sadwoyo (NRP 5025261133)
-- ----------------------------------------------------------------------------
WITH proj_asset_ratio AS (
    SELECT cp.project_id,
           cp.project_code,
           cp.project_name,
           c.country,
           cp.budget_usd,
           ROUND(SUM(pal.charged_to_client_usd)::NUMERIC, 2) AS total_asset_cost_usd,
           ROUND((SUM(pal.charged_to_client_usd) * 100.0 / cp.budget_usd)::NUMERIC, 2) AS asset_to_budget_pct
    FROM client_projects cp
    JOIN clients c ON cp.client_id = c.client_id
    JOIN project_asset_licenses pal ON cp.project_id = pal.project_id
    GROUP BY cp.project_id, cp.project_code, cp.project_name, c.country, cp.budget_usd
)
SELECT *
FROM proj_asset_ratio
WHERE asset_to_budget_pct > (
    SELECT AVG(sub.ratio_pct)
    FROM (
        SELECT cp2.project_id,
               SUM(pal2.charged_to_client_usd) * 100.0 / cp2.budget_usd AS ratio_pct
        FROM client_projects cp2
        JOIN project_asset_licenses pal2 ON cp2.project_id = pal2.project_id
        GROUP BY cp2.project_id, cp2.budget_usd
    ) sub
)
ORDER BY asset_to_budget_pct DESC;

-- ----------------------------------------------------------------------------
-- [2/8] Q2: Deteksi Pemborosan Kursi Langganan Menganggur (Idle Subscription Waste)
-- Anggota : Jallu Rasara Sadwoyo (NRP 5025261133)
-- ----------------------------------------------------------------------------
WITH sub_usage AS (
    SELECT ls.sub_id,
           ls.pool_code,
           ct.tool_name,
           ls.purchased_seats,
           ROUND(ls.actual_cost_usd::NUMERIC, 2) AS actual_cost_usd,
           ROUND(COALESCE(SUM(rts.render_hours), 0)::NUMERIC, 2) AS recent_render_hours,
           COUNT(rts.session_id) AS recent_sessions
    FROM license_subscriptions ls
    JOIN commercial_tools ct ON ls.tool_id = ct.tool_id
    LEFT JOIN render_tool_sessions rts
        ON ls.sub_id = rts.sub_id
       AND rts.checkout_at >= NOW() - INTERVAL '60 days'
    WHERE ls.sub_status = 'Active'
      AND ct.billing_cycle IN ('Monthly', 'Annual')
    GROUP BY ls.sub_id, ls.pool_code, ct.tool_name, ls.purchased_seats, ls.actual_cost_usd
)
SELECT *
FROM sub_usage
WHERE recent_render_hours < (
    SELECT AVG(sub_hours)
    FROM (
        SELECT ls2.sub_id, COALESCE(SUM(rts2.render_hours), 0) AS sub_hours
        FROM license_subscriptions ls2
        LEFT JOIN render_tool_sessions rts2
            ON ls2.sub_id = rts2.sub_id
           AND rts2.checkout_at >= NOW() - INTERVAL '60 days'
        WHERE ls2.sub_status = 'Active'
        GROUP BY ls2.sub_id
    ) avg_tbl
)
ORDER BY actual_cost_usd DESC;

-- ----------------------------------------------------------------------------
-- [3/8] Q3: Reklamasi Sesi Crashed/Hung yang Mengunci Lisensi Render Farm
-- Anggota : Syauqi Faza (NRP 5025261138)
-- ----------------------------------------------------------------------------
SELECT wn.node_role,
       ct.tool_name,
       COUNT(rts.session_id) AS stuck_sessions,
       SUM(rts.seats_used) AS locked_seats,
       MIN(rts.checkout_at) AS oldest_stuck_checkout
FROM render_tool_sessions rts
JOIN workstations_nodes wn ON rts.node_id = wn.node_id
JOIN license_subscriptions ls ON rts.sub_id = ls.sub_id
JOIN commercial_tools ct ON ls.tool_id = ct.tool_id
WHERE rts.checkin_at IS NULL
  AND (rts.session_status = 'Crashed_Hung' OR rts.checkout_at < NOW() - INTERVAL '48 hours')
GROUP BY wn.node_role, ct.tool_name
HAVING SUM(rts.seats_used) >= (
    SELECT AVG(seats_used) FROM render_tool_sessions WHERE checkin_at IS NULL
)
ORDER BY locked_seats DESC;

-- ----------------------------------------------------------------------------
-- [4/8] Q4: Audit Kepatuhan Hak Cipta Proyek Selesai (Copyright Clearance Gate)
-- Anggota : Syauqi Faza (NRP 5025261138)
-- ----------------------------------------------------------------------------
SELECT cp.project_code,
       cp.project_name,
       c.client_name,
       c.country,
       sa.full_name AS lead_artist,
       COUNT(pal.proj_asset_id) AS uncleared_assets,
       ROUND(SUM(pal.charged_to_client_usd)::NUMERIC, 2) AS outstanding_license_cost_usd
FROM client_projects cp
JOIN clients c ON cp.client_id = c.client_id
JOIN project_members pm
    ON cp.project_id = pm.project_id AND pm.project_role = 'Lead_Artist'
JOIN studio_artists sa ON pm.artist_id = sa.artist_id
JOIN project_asset_licenses pal ON cp.project_id = pal.project_id
WHERE cp.project_status = 'Completed'
  AND pal.clearance_status IN ('Pending_Payment', 'Expired_Rights')
GROUP BY cp.project_id, cp.project_code, cp.project_name, c.client_name, c.country, sa.full_name
HAVING COUNT(pal.proj_asset_id) >= (
    SELECT MIN(1) FROM project_asset_licenses
)
ORDER BY outstanding_license_cost_usd DESC;

-- ----------------------------------------------------------------------------
-- [5/8] Q5: Evaluasi Keandalan Hardware & Kebutuhan Upgrade GPU VRAM
-- Anggota : Syahrino Ryant R. (NRP 5025261137)
-- ----------------------------------------------------------------------------
WITH gpu_trouble AS (
    SELECT wn.gpu_spec,
           wn.vram_gb,
           COUNT(rts.session_id) AS total_sessions,
           COUNT(CASE WHEN rts.session_status IN ('Crashed_Hung', 'Overtime_Alert') THEN 1 END) AS troubled_sessions,
           ROUND((
               COUNT(CASE WHEN rts.session_status IN ('Crashed_Hung', 'Overtime_Alert') THEN 1 END) * 100.0
               / COUNT(rts.session_id)
           )::NUMERIC, 2) AS trouble_rate_pct
    FROM workstations_nodes wn
    JOIN render_tool_sessions rts ON wn.node_id = rts.node_id
    GROUP BY wn.gpu_spec, wn.vram_gb
)
SELECT *
FROM gpu_trouble
WHERE trouble_rate_pct > (
    SELECT COUNT(CASE WHEN session_status IN ('Crashed_Hung', 'Overtime_Alert') THEN 1 END) * 100.0
           / COUNT(*)
    FROM render_tool_sessions
)
ORDER BY trouble_rate_pct DESC;

-- ----------------------------------------------------------------------------
-- [6/8] Q6: Konversi Lisensi Aset Single-Project ke Lisensi Korporat Permanen (USD)
-- Anggota : Syahrino Ryant R. (NRP 5025261137)
-- ----------------------------------------------------------------------------
SELECT dap.pack_id,
       dap.pack_name,
       dap.asset_type,
       COUNT(pal.proj_asset_id) AS times_purchased,
       ROUND(SUM(pal.charged_to_client_usd)::NUMERIC, 2) AS cumulative_spend_usd
FROM digital_asset_packs dap
JOIN project_asset_licenses pal ON dap.pack_id = pal.pack_id
WHERE dap.license_scope = 'Single_Project'
GROUP BY dap.pack_id, dap.pack_name, dap.asset_type
HAVING COUNT(pal.proj_asset_id) >= 3
   AND SUM(pal.charged_to_client_usd) > (
       SELECT COALESCE(AVG(pack_price_usd), 0)
       FROM digital_asset_packs
       WHERE license_scope = 'Royalty_Free_Org'
   )
ORDER BY cumulative_spend_usd DESC;

-- ----------------------------------------------------------------------------
-- [7/8] Q7: Evaluasi Beban Jam Render & Keterlibatan Proyek per Spesialisasi Artis
-- Anggota : Ghayzan Alief I.K. (NRP 5025261132)
-- ----------------------------------------------------------------------------
WITH spec_load AS (
    SELECT sa.specialty,
           COUNT(DISTINCT sa.artist_id) AS active_artists,
           COUNT(DISTINCT pm.project_id) AS involved_projects,
           COUNT(rts.session_id) AS total_sessions,
           ROUND(SUM(rts.render_hours)::NUMERIC, 2) AS total_render_hours,
           ROUND((SUM(rts.render_hours) / COUNT(DISTINCT sa.artist_id))::NUMERIC, 2) AS avg_hours_per_artist
    FROM studio_artists sa
    JOIN project_members pm ON sa.artist_id = pm.artist_id
    JOIN render_tool_sessions rts
        ON pm.project_id = rts.project_id AND pm.artist_id = rts.artist_id
    GROUP BY sa.specialty
)
SELECT *
FROM spec_load
WHERE avg_hours_per_artist > (
    SELECT SUM(rts2.render_hours) / COUNT(DISTINCT rts2.artist_id)
    FROM render_tool_sessions rts2
)
ORDER BY avg_hours_per_artist DESC;

-- ----------------------------------------------------------------------------
-- [8/8] Q8: Pencegahan Auto-Renewal Langganan untuk Proyek yang Sudah Selesai
-- Anggota : Ghayzan Alief I.K. (NRP 5025261132)
-- ----------------------------------------------------------------------------
SELECT ls.sub_id,
       ls.pool_code,
       ct.tool_name,
       ls.renewal_date,
       ROUND(ls.actual_cost_usd::NUMERIC, 2) AS upcoming_charge_usd,
       COUNT(rts.session_id) AS historical_sessions
FROM license_subscriptions ls
JOIN commercial_tools ct ON ls.tool_id = ct.tool_id
LEFT JOIN render_tool_sessions rts ON ls.sub_id = rts.sub_id
WHERE ls.sub_status = 'Active'
  AND ls.renewal_date BETWEEN CURRENT_DATE AND (CURRENT_DATE + INTERVAL '30 days')::DATE
  AND NOT EXISTS (
      SELECT 1
      FROM render_tool_sessions rts2
      JOIN client_projects cp2 ON rts2.project_id = cp2.project_id
      WHERE rts2.sub_id = ls.sub_id
        AND cp2.project_status = 'In_Progress'
  )
GROUP BY ls.sub_id, ls.pool_code, ct.tool_name, ls.renewal_date, ls.actual_cost_usd
ORDER BY ls.renewal_date ASC;

-- ============================================================================
-- KUERI PEMERIKSAAN ANALYTICAL VIEWS (DARI schema.sql)
-- ============================================================================
SELECT * FROM v_project_licensing_cost ORDER BY project_id LIMIT 10;
SELECT * FROM v_tool_seat_utilization ORDER BY live_utilization_pct DESC LIMIT 10;
SELECT * FROM v_artist_involvement_summary ORDER BY artist_id;

-- ============================================================================
-- OPSIONAL: CONTOH UJI CONSTRAINT UPDATE / DELETE / INSERT (DIKOMENTARI)
-- Jalankan satu per satu untuk membuktikan penolakan constraint di PostgreSQL.
-- ============================================================================
-- UPDATE client_projects SET budget_usd = -500.00 WHERE project_code = 'PRJ-STD-001';
-- UPDATE client_projects SET deadline_date = '2024-01-01' WHERE project_code = 'PRJ-STD-001';
-- INSERT INTO project_members (project_id, artist_id, project_role, allocation_pct, assigned_date) VALUES (1, 10, 'Lead_Artist', 40, '2026-01-05');
-- INSERT INTO render_tool_sessions (sub_id, node_id, project_id, artist_id, checkout_at, seats_used, render_hours, session_status) VALUES (10, 1, 1, 22, NOW(), 1, 2.0, 'Running');
-- DELETE FROM clients WHERE client_id = 1;
