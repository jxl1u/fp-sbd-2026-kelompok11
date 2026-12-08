# 50 Soal Latihan & Kunci Jawaban SQL — Revisi Ide 3 (`creative_studio_licensing_rev_db`)

> **Dialek SQL:** **PostgreSQL 14+ / 16+** (sesuai `schema.sql` dan `seed.sql` revisi, seluruh nilai uang dalam **USD**).

---

## Level 1: Basic Query (`SELECT`, `WHERE`, `ORDER BY`, `LIMIT`, `DISTINCT`, `ILIKE`, `BETWEEN`, `IS NULL`)

### Soal 1
Tampilkan seluruh software komersial yang mendukung akselerasi GPU (`is_gpu_accelerated = TRUE`) dengan biaya standar per kursi di atas `200` USD, urutkan dari termahal.
```sql
SELECT tool_id, tool_code, tool_name, vendor_name, standard_seat_usd
FROM commercial_tools
WHERE is_gpu_accelerated = TRUE
  AND standard_seat_usd > 200
ORDER BY standard_seat_usd DESC;
```

### Soal 2
Tampilkan daftar negara klien (`country`) secara unik dari tabel `clients`.
```sql
SELECT DISTINCT country
FROM clients
ORDER BY country ASC;
```

### Soal 3
Cari paket aset digital yang bertipe `'3D_Model_Pack'` atau `'Shader_Material'` dengan nama mengandung kata `'Arch'` atau `'SciFi'` dan harganya antara `60` hingga `200` USD.
```sql
SELECT pack_id, pack_code, pack_name, asset_type, pack_price_usd
FROM digital_asset_packs
WHERE asset_type IN ('3D_Model_Pack', 'Shader_Material')
  AND (pack_name ILIKE '%Arch%' OR pack_name ILIKE '%SciFi%')
  AND pack_price_usd BETWEEN 60 AND 200;
```

### Soal 4
Tampilkan 5 artis dengan `hourly_rate_usd` tertinggi di studio.
```sql
SELECT emp_code, full_name, specialty, seniority, hourly_rate_usd
FROM studio_artists
ORDER BY hourly_rate_usd DESC
LIMIT 5;
```

### Soal 5
Tampilkan seluruh perangkat di `workstations_nodes` yang tidak terikat ke artis tertentu (`assigned_artist_id IS NULL`) dan berstatus `'Online'`.
```sql
SELECT node_id, node_code, node_role, gpu_spec, vram_gb
FROM workstations_nodes
WHERE assigned_artist_id IS NULL
  AND node_status = 'Online';
```

### Soal 6
Tampilkan seluruh proyek klien bertipe `'Animation_3D'` atau `'Commercial_VFX'` yang berstatus `'In_Progress'` dengan tenggat waktu (`deadline_date`) pada tahun `2026`.
```sql
SELECT project_code, project_name, project_type, deadline_date, budget_usd
FROM client_projects
WHERE project_type IN ('Animation_3D', 'Commercial_VFX')
  AND project_status = 'In_Progress'
  AND deadline_date BETWEEN '2026-01-01' AND '2026-12-31'
ORDER BY deadline_date ASC;
```

### Soal 7
Tampilkan seluruh langganan lisensi bertipe permanen (`renewal_date IS NULL`) yang berstatus `'Active'`.
```sql
SELECT sub_id, pool_code, tool_id, purchased_seats, start_date, actual_cost_usd
FROM license_subscriptions
WHERE renewal_date IS NULL
  AND sub_status = 'Active';
```

### Soal 8
Tampilkan daftar klien luar negeri (`country <> 'Indonesia'`) beserta kota dan tier-nya.
```sql
SELECT client_id, client_name, client_tier, country, city
FROM clients
WHERE country <> 'Indonesia'
ORDER BY country ASC, client_name ASC;
```

### Soal 9
Tampilkan 10 sesi render terbaru yang masih berlangsung atau menggantung (`checkin_at IS NULL`) di tabel `render_tool_sessions`.
```sql
SELECT session_id, sub_id, node_id, project_id, artist_id, checkout_at, session_status
FROM render_tool_sessions
WHERE checkin_at IS NULL
ORDER BY checkout_at DESC
LIMIT 10;
```

### Soal 10
Tampilkan seluruh penugasan anggota proyek (`project_members`) yang berperan sebagai `'Lead_Artist'` dengan alokasi waktu (`allocation_pct`) di atas `40`%.
```sql
SELECT member_id, project_id, artist_id, project_role, allocation_pct, assigned_date
FROM project_members
WHERE project_role = 'Lead_Artist'
  AND allocation_pct > 40
ORDER BY assigned_date ASC;
```

---

## Level 2: Aggregation, Grouping & Built-in Functions (`GROUP BY`, `HAVING`, `CASE WHEN`, Date)

### Soal 11
Hitung jumlah proyek dan total anggaran (`budget_usd`) per `project_type` untuk proyek selain status `'On_Hold'`.
```sql
SELECT project_type,
       COUNT(*) AS total_projects,
       ROUND(SUM(budget_usd)::NUMERIC, 2) AS total_budget_usd
FROM client_projects
WHERE project_status <> 'On_Hold'
GROUP BY project_type
ORDER BY total_budget_usd DESC;
```

### Soal 12
Hitung jumlah artis, rata-rata tarif per jam (`hourly_rate_usd`), dan tarif maksimum untuk setiap kombinasi `specialty` dan `seniority`.
```sql
SELECT specialty, seniority,
       COUNT(*) AS artist_count,
       ROUND(AVG(hourly_rate_usd)::NUMERIC, 2) AS avg_hourly_rate_usd,
       MAX(hourly_rate_usd) AS max_hourly_rate_usd
FROM studio_artists
GROUP BY specialty, seniority
ORDER BY specialty, avg_hourly_rate_usd DESC;
```

### Soal 13
Hitung jumlah perangkat, total VRAM, dan rata-rata VRAM untuk setiap `node_role` yang berstatus `'Online'`.
```sql
SELECT node_role,
       COUNT(*) AS node_count,
       SUM(vram_gb) AS total_vram_gb,
       ROUND(AVG(vram_gb)::NUMERIC, 1) AS avg_vram_gb
FROM workstations_nodes
WHERE node_status = 'Online'
GROUP BY node_role;
```

### Soal 14
Hitung total biaya lisensi aset digital yang dibebankan ke proyek (`charged_to_client_usd`) dan jumlah item aset per `clearance_status`.
```sql
SELECT clearance_status,
       COUNT(*) AS asset_license_count,
       ROUND(SUM(charged_to_client_usd)::NUMERIC, 2) AS total_charged_usd
FROM project_asset_licenses
GROUP BY clearance_status;
```

### Soal 15
Hitung jumlah proyek baru yang dimulai per bulan (`YYYY-MM`) sepanjang tahun `2025`.
```sql
SELECT TO_CHAR(start_date, 'YYYY-MM') AS start_month,
       COUNT(*) AS projects_started
FROM client_projects
WHERE start_date BETWEEN '2025-01-01' AND '2025-12-31'
GROUP BY TO_CHAR(start_date, 'YYYY-MM')
ORDER BY start_month ASC;
```

### Soal 16
Klasifikasikan paket aset digital berdasarkan `pack_price_usd`: `'Ekonomis'` (< 80 USD), `'Menengah'` (80–180 USD), dan `'Premium'` (> 180 USD), lalu hitung jumlah paket per kelas.
```sql
SELECT CASE
           WHEN pack_price_usd < 80 THEN 'Ekonomis'
           WHEN pack_price_usd BETWEEN 80 AND 180 THEN 'Menengah'
           ELSE 'Premium'
       END AS price_class,
       COUNT(*) AS pack_count
FROM digital_asset_packs
GROUP BY CASE
             WHEN pack_price_usd < 80 THEN 'Ekonomis'
             WHEN pack_price_usd BETWEEN 80 AND 180 THEN 'Menengah'
             ELSE 'Premium'
         END;
```

### Soal 17
Cari `project_id` yang membeli lebih dari 2 paket aset berbeda di tabel `project_asset_licenses` dengan total tagihan aset di atas `200` USD.
```sql
SELECT project_id,
       COUNT(*) AS pack_count,
       ROUND(SUM(charged_to_client_usd)::NUMERIC, 2) AS total_asset_usd
FROM project_asset_licenses
GROUP BY project_id
HAVING COUNT(*) > 2 AND SUM(charged_to_client_usd) > 200;
```

### Soal 18
Hitung jumlah proyek yang diikuti dan rata-rata `allocation_pct` untuk setiap `project_role` pada tabel `project_members`.
```sql
SELECT project_role,
       COUNT(*) AS assignment_count,
       ROUND(AVG(allocation_pct)::NUMERIC, 1) AS avg_allocation_pct
FROM project_members
GROUP BY project_role
ORDER BY assignment_count DESC;
```

### Soal 19
Hitung rata-rata durasi proyek (dalam hari, `deadline_date - start_date`) untuk setiap `project_type`.
```sql
SELECT project_type,
       COUNT(*) AS project_count,
       ROUND(AVG(deadline_date - start_date)::NUMERIC, 1) AS avg_duration_days
FROM client_projects
GROUP BY project_type;
```

### Soal 20
Cari `artist_id` yang memiliki total `render_hours` di atas `100` jam dan total sesi $\ge 4$ di tabel `render_tool_sessions`.
```sql
SELECT artist_id,
       COUNT(*) AS session_count,
       ROUND(SUM(render_hours)::NUMERIC, 2) AS total_hours
FROM render_tool_sessions
GROUP BY artist_id
HAVING SUM(render_hours) > 100 AND COUNT(*) >= 4
ORDER BY total_hours DESC;
```

---

## Level 3: Multi-Table Joins (`INNER JOIN`, `LEFT JOIN`, `SELF JOIN`, Anti-Join)

### Soal 21
Tampilkan kode proyek, nama proyek, nama klien, negara klien, dan nama `Lead_Artist` (dari `project_members`) untuk seluruh proyek yang sedang `'In_Progress'`.
```sql
SELECT cp.project_code, cp.project_name, c.client_name, c.country,
       sa.full_name AS lead_artist_name, cp.deadline_date
FROM client_projects cp
JOIN clients c ON cp.client_id = c.client_id
JOIN project_members pm ON cp.project_id = pm.project_id AND pm.project_role = 'Lead_Artist'
JOIN studio_artists sa ON pm.artist_id = sa.artist_id
WHERE cp.project_status = 'In_Progress'
ORDER BY cp.deadline_date ASC;
```

### Soal 22
Tampilkan daftar seluruh artis beserta nama supervisor langsungnya menggunakan `SELF JOIN` pada `studio_artists`.
```sql
SELECT sa.emp_code, sa.full_name AS artist_name, sa.seniority,
       COALESCE(sup.full_name, 'Studio Director') AS supervisor_name
FROM studio_artists sa
LEFT JOIN studio_artists sup ON sa.supervisor_id = sup.artist_id
ORDER BY supervisor_name, artist_name;
```

### Soal 23
Tampilkan seluruh klien (beserta `country`) beserta jumlah proyek dan total nilai anggarannya dalam USD (klien yang belum pernah memesan proyek tetap tampil dengan angka `0`).
```sql
SELECT c.client_id, c.client_name, c.country, c.client_tier,
       COUNT(cp.project_id) AS total_projects,
       ROUND(COALESCE(SUM(cp.budget_usd), 0)::NUMERIC, 2) AS total_budget_usd
FROM clients c
LEFT JOIN client_projects cp ON c.client_id = cp.client_id
GROUP BY c.client_id, c.client_name, c.country, c.client_tier
ORDER BY total_budget_usd DESC;
```

### Soal 24
Temukan paket aset digital (`digital_asset_packs`) yang belum pernah digunakan pada proyek mana pun.
```sql
SELECT dap.pack_id, dap.pack_code, dap.pack_name, dap.asset_type, dap.pack_price_usd
FROM digital_asset_packs dap
LEFT JOIN project_asset_licenses pal ON dap.pack_id = pal.pack_id
WHERE pal.proj_asset_id IS NULL;
```

### Soal 25
Tampilkan detail pemakaian tool: nama proyek, nama artis, peran di proyek (`project_role`), kode node, nama tool komersial, durasi render, dan status sesi untuk 15 sesi dengan `render_hours` terbesar.
```sql
SELECT cp.project_name, sa.full_name AS artist_name, pm.project_role,
       wn.node_code, ct.tool_name, rts.render_hours, rts.session_status
FROM render_tool_sessions rts
JOIN project_members pm ON rts.project_id = pm.project_id AND rts.artist_id = pm.artist_id
JOIN client_projects cp ON pm.project_id = cp.project_id
JOIN studio_artists sa ON pm.artist_id = sa.artist_id
JOIN workstations_nodes wn ON rts.node_id = wn.node_id
JOIN license_subscriptions ls ON rts.sub_id = ls.sub_id
JOIN commercial_tools ct ON ls.tool_id = ct.tool_id
ORDER BY rts.render_hours DESC
LIMIT 15;
```

### Soal 26
Bandingkan total anggaran proyek (`budget_usd`) antara pasar domestik (`Indonesia`) dan pasar luar negeri (`International`) per `project_type`.
```sql
SELECT CASE WHEN c.country = 'Indonesia' THEN 'Domestic' ELSE 'International' END AS market_region,
       cp.project_type,
       COUNT(cp.project_id) AS project_count,
       ROUND(SUM(cp.budget_usd)::NUMERIC, 2) AS total_budget_usd
FROM client_projects cp
JOIN clients c ON cp.client_id = c.client_id
GROUP BY CASE WHEN c.country = 'Indonesia' THEN 'Domestic' ELSE 'International' END, cp.project_type
ORDER BY market_region, total_budget_usd DESC;
```

### Soal 27
Tampilkan seluruh workstation pribadi beserta nama artis pemiliknya, dan hitung jumlah sesi render yang pernah dijalankan di masing-masing workstation.
```sql
SELECT wn.node_code, sa.full_name AS owner_artist, wn.gpu_spec,
       COUNT(rts.session_id) AS session_count
FROM workstations_nodes wn
JOIN studio_artists sa ON wn.assigned_artist_id = sa.artist_id
LEFT JOIN render_tool_sessions rts ON wn.node_id = rts.node_id
WHERE wn.node_role = 'Artist_Workstation'
GROUP BY wn.node_id, wn.node_code, sa.full_name, wn.gpu_spec
ORDER BY session_count DESC;
```

### Soal 28
Tampilkan 5 proyek dengan total biaya lisensi aset digital terbesar (USD), lengkap dengan nama klien, negara klien, dan jumlah item asetnya.
```sql
SELECT cp.project_code, cp.project_name, c.client_name, c.country,
       COUNT(pal.proj_asset_id) AS asset_count,
       ROUND(SUM(pal.charged_to_client_usd)::NUMERIC, 2) AS total_asset_cost_usd
FROM client_projects cp
JOIN clients c ON cp.client_id = c.client_id
JOIN project_asset_licenses pal ON cp.project_id = pal.project_id
GROUP BY cp.project_id, cp.project_code, cp.project_name, c.client_name, c.country
ORDER BY total_asset_cost_usd DESC
LIMIT 5;
```

### Soal 29
Cari software komersial (`commercial_tools`) yang saat ini belum memiliki langganan berstatus `'Active'` di tabel `license_subscriptions`.
```sql
SELECT ct.tool_id, ct.tool_code, ct.tool_name, ct.tool_category
FROM commercial_tools ct
LEFT JOIN license_subscriptions ls
    ON ct.tool_id = ls.tool_id AND ls.sub_status = 'Active'
WHERE ls.sub_id IS NULL;
```

### Soal 30
Hitung total biaya langganan aktif studio (`actual_cost_usd`) per `vendor_name` beserta jumlah kursi yang dibeli.
```sql
SELECT ct.vendor_name,
       COUNT(ls.sub_id) AS active_pools,
       SUM(ls.purchased_seats) AS total_purchased_seats,
       ROUND(SUM(ls.actual_cost_usd)::NUMERIC, 2) AS total_subscription_cost_usd
FROM commercial_tools ct
JOIN license_subscriptions ls ON ct.tool_id = ls.tool_id
WHERE ls.sub_status = 'Active'
GROUP BY ct.vendor_name
ORDER BY total_subscription_cost_usd DESC;
```

---

## Level 4: Subqueries, Set Operations & Views (`EXISTS`, Correlated Subquery, `UNION ALL`, `VIEW`)

### Soal 31
Tampilkan proyek yang nilai `budget_usd`-nya lebih besar dari rata-rata anggaran seluruh proyek bertipe `project_type` yang sama.
```sql
SELECT cp1.project_code, cp1.project_name, cp1.project_type, cp1.budget_usd
FROM client_projects cp1
WHERE cp1.budget_usd > (
    SELECT AVG(cp2.budget_usd)
    FROM client_projects cp2
    WHERE cp2.project_type = cp1.project_type
);
```

### Soal 32
Cari proyek yang pernah menggunakan tool kategori `'3D_DCC'` sekaligus pernah menggunakan tool kategori `'GPU_Renderer'`.
```sql
SELECT cp.project_id, cp.project_code, cp.project_name
FROM client_projects cp
WHERE EXISTS (
    SELECT 1
    FROM render_tool_sessions rts
    JOIN license_subscriptions ls ON rts.sub_id = ls.sub_id
    JOIN commercial_tools ct ON ls.tool_id = ct.tool_id
    WHERE rts.project_id = cp.project_id
      AND ct.tool_category = '3D_DCC'
)
AND EXISTS (
    SELECT 1
    FROM render_tool_sessions rts
    JOIN license_subscriptions ls ON rts.sub_id = ls.sub_id
    JOIN commercial_tools ct ON ls.tool_id = ct.tool_id
    WHERE rts.project_id = cp.project_id
      AND ct.tool_category = 'GPU_Renderer'
);
```

### Soal 33
Temukan artis yang tergabung penuh dalam proyek (`project_members`) namun belum pernah mengalami sesi render berstatus `'Crashed_Hung'` (`NOT EXISTS`).
```sql
SELECT sa.artist_id, sa.emp_code, sa.full_name, sa.specialty
FROM studio_artists sa
WHERE EXISTS (
    SELECT 1 FROM project_members pm WHERE pm.artist_id = sa.artist_id
)
AND NOT EXISTS (
    SELECT 1
    FROM render_tool_sessions rts
    WHERE rts.artist_id = sa.artist_id
      AND rts.session_status = 'Crashed_Hung'
);
```

### Soal 34
Tampilkan seluruh paket aset digital yang pernah ditagihkan ke klien (`charged_to_client_usd`) lebih mahal daripada harga katalog standarnya (`pack_price_usd`) minimal satu kali.
```sql
SELECT dap.pack_id, dap.pack_name, dap.pack_price_usd
FROM digital_asset_packs dap
WHERE EXISTS (
    SELECT 1
    FROM project_asset_licenses pal
    WHERE pal.pack_id = dap.pack_id
      AND pal.charged_to_client_usd > dap.pack_price_usd
);
```

### Soal 35
Gabungkan (`UNION ALL`) dalam satu daftar tugas admin studio: langganan aktif yang akan jatuh tempo dalam 30 hari ke depan (`'Subscription Renewal'`) dan proyek `'In_Progress'` yang deadline-nya $\le 14$ hari ke depan (`'Project Deadline'`).
```sql
SELECT 'Subscription Renewal' AS task_category,
       pool_code AS ref_code,
       renewal_date AS due_date
FROM license_subscriptions
WHERE sub_status = 'Active'
  AND renewal_date BETWEEN CURRENT_DATE AND (CURRENT_DATE + INTERVAL '30 days')::DATE

UNION ALL

SELECT 'Project Deadline' AS task_category,
       project_code AS ref_code,
       deadline_date AS due_date
FROM client_projects
WHERE project_status = 'In_Progress'
  AND deadline_date BETWEEN CURRENT_DATE AND (CURRENT_DATE + INTERVAL '14 days')::DATE
ORDER BY due_date ASC;
```

### Soal 36
Tampilkan nama artis yang total `render_hours`-nya melampaui rata-rata `render_hours` seluruh artis dengan `seniority` yang sama.
```sql
SELECT sa.artist_id, sa.full_name, sa.seniority,
       ROUND(SUM(rts.render_hours)::NUMERIC, 2) AS total_render_hours
FROM studio_artists sa
JOIN render_tool_sessions rts ON sa.artist_id = rts.artist_id
GROUP BY sa.artist_id, sa.full_name, sa.seniority
HAVING SUM(rts.render_hours) > (
    SELECT COALESCE(SUM(rts2.render_hours), 0) / COUNT(DISTINCT sa2.artist_id)
    FROM studio_artists sa2
    LEFT JOIN render_tool_sessions rts2 ON sa2.artist_id = rts2.artist_id
    WHERE sa2.seniority = sa.seniority
);
```

### Soal 37
Cari node render (`Render_Farm_Node`) yang total `seats_used` aktifnya saat ini (`checkin_at IS NULL`) melebihi rata-rata kursi aktif per node.
```sql
SELECT wn.node_id, wn.node_code, wn.gpu_spec,
       SUM(rts.seats_used) AS active_seats_on_node
FROM workstations_nodes wn
JOIN render_tool_sessions rts ON wn.node_id = rts.node_id
WHERE wn.node_role = 'Render_Farm_Node'
  AND rts.checkin_at IS NULL
GROUP BY wn.node_id, wn.node_code, wn.gpu_spec
HAVING SUM(rts.seats_used) > (
    SELECT AVG(sub.node_seats)
    FROM (
        SELECT node_id, SUM(seats_used) AS node_seats
        FROM render_tool_sessions
        WHERE checkin_at IS NULL
        GROUP BY node_id
    ) sub
);
```

### Soal 38
Tampilkan proyek dengan total biaya lisensi aset terbesar (USD) pada masing-masing `project_type` (`>= ALL`).
```sql
SELECT cp.project_type, cp.project_code, cp.project_name,
       ROUND(SUM(pal.charged_to_client_usd)::NUMERIC, 2) AS total_asset_cost_usd
FROM client_projects cp
JOIN project_asset_licenses pal ON cp.project_id = pal.project_id
GROUP BY cp.project_type, cp.project_id, cp.project_code, cp.project_name
HAVING SUM(pal.charged_to_client_usd) >= ALL (
    SELECT SUM(pal2.charged_to_client_usd)
    FROM client_projects cp2
    JOIN project_asset_licenses pal2 ON cp2.project_id = pal2.project_id
    WHERE cp2.project_type = cp.project_type
    GROUP BY cp2.project_id
);
```

### Soal 39
Buat `VIEW` bernama `v_global_client_revenue` yang merangkum pendapatan proyek per `country` dan `client_tier`: jumlah klien, jumlah proyek, total `budget_usd`, dan total biaya lisensi aset yang ditagihkan (`charged_to_client_usd`).
```sql
CREATE OR REPLACE VIEW v_global_client_revenue AS
SELECT c.country,
       c.client_tier,
       COUNT(DISTINCT c.client_id) AS total_clients,
       COUNT(DISTINCT cp.project_id) AS total_projects,
       ROUND(COALESCE(SUM(DISTINCT cp.budget_usd), 0)::NUMERIC, 2) AS total_project_budget_usd,
       ROUND(COALESCE(SUM(pal.charged_to_client_usd), 0)::NUMERIC, 2) AS total_asset_billed_usd
FROM clients c
LEFT JOIN client_projects cp ON c.client_id = cp.client_id
LEFT JOIN project_asset_licenses pal ON cp.project_id = pal.project_id
GROUP BY c.country, c.client_tier;
```

### Soal 40
Cari langganan software (`license_subscriptions`) yang sudah pernah dibeli (`sub_status = 'Active'`) tetapi belum pernah dipakai dalam sesi render satu kali pun.
```sql
SELECT ls.sub_id, ls.pool_code, ct.tool_name, ls.actual_cost_usd, ls.start_date
FROM license_subscriptions ls
JOIN commercial_tools ct ON ls.tool_id = ct.tool_id
WHERE ls.sub_status = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM render_tool_sessions rts WHERE rts.sub_id = ls.sub_id
  );
```

---

## Level 5: Complex & Analytical Queries (`CTE`, `WITH RECURSIVE`, Window Functions, Pareto, Cohort)

### Soal 41
Gunakan CTE dan `DENSE_RANK()` untuk menampilkan Top 3 paket aset dengan total tagihan proyek terbesar (USD) pada tiap `asset_type`.
```sql
WITH asset_rev AS (
    SELECT dap.asset_type, dap.pack_id, dap.pack_name,
           SUM(pal.charged_to_client_usd) AS total_charged
    FROM digital_asset_packs dap
    JOIN project_asset_licenses pal ON dap.pack_id = pal.pack_id
    GROUP BY dap.asset_type, dap.pack_id, dap.pack_name
),
ranked AS (
    SELECT *,
           DENSE_RANK() OVER (PARTITION BY asset_type ORDER BY total_charged DESC) AS rnk
    FROM asset_rev
)
SELECT asset_type, rnk, pack_name, ROUND(total_charged::NUMERIC, 2) AS total_charged_usd
FROM ranked
WHERE rnk <= 3
ORDER BY asset_type, rnk;
```

### Soal 42
Bangun hierarki supervisi lengkap seluruh tim studio dari `Studio Director` hingga artis level bawah menggunakan `WITH RECURSIVE`.
```sql
WITH RECURSIVE artist_tree AS (
    SELECT artist_id, full_name, specialty, supervisor_id,
           1 AS level_depth,
           full_name::TEXT AS reporting_chain
    FROM studio_artists
    WHERE supervisor_id IS NULL

    UNION ALL

    SELECT sa.artist_id, sa.full_name, sa.specialty, sa.supervisor_id,
           at.level_depth + 1,
           at.reporting_chain || ' -> ' || sa.full_name
    FROM studio_artists sa
    JOIN artist_tree at ON sa.supervisor_id = at.artist_id
)
SELECT artist_id, full_name, specialty, level_depth, reporting_chain
FROM artist_tree
ORDER BY reporting_chain;
```

### Soal 43
Hitung total jam render bulanan studio pada tahun `2025`, akumulasi kumulatifnya (*running total*), dan pertumbuhan bulan ke bulan (`LAG()`).
```sql
WITH monthly_render AS (
    SELECT TO_CHAR(checkout_at, 'YYYY-MM') AS ym,
           SUM(render_hours) AS hours_sum
    FROM render_tool_sessions
    WHERE EXTRACT(YEAR FROM checkout_at) = 2025
    GROUP BY TO_CHAR(checkout_at, 'YYYY-MM')
)
SELECT ym,
       ROUND(hours_sum::NUMERIC, 2) AS monthly_render_hours,
       ROUND(SUM(hours_sum) OVER (ORDER BY ym)::NUMERIC, 2) AS cumulative_hours,
       ROUND((hours_sum - LAG(hours_sum) OVER (ORDER BY ym))::NUMERIC, 2) AS mom_hour_change
FROM monthly_render
ORDER BY ym;
```

### Soal 44
Analisis Pareto (80/20) Klien Global: temukan klien-klien teratas (domestik & luar negeri) yang menyumbang 80% pertama total anggaran proyek (`budget_usd`) studio.
```sql
WITH client_budget AS (
    SELECT c.client_id, c.client_name, c.country,
           SUM(cp.budget_usd) AS total_budget
    FROM clients c
    JOIN client_projects cp ON c.client_id = cp.client_id
    WHERE cp.project_status <> 'On_Hold'
    GROUP BY c.client_id, c.client_name, c.country
),
pareto AS (
    SELECT client_id, client_name, country, total_budget,
           SUM(total_budget) OVER (ORDER BY total_budget DESC, client_id ASC) AS cum_budget,
           SUM(total_budget) OVER () AS grand_total
    FROM client_budget
)
SELECT client_name, country,
       ROUND(total_budget::NUMERIC, 2) AS total_budget_usd,
       ROUND((cum_budget * 100.0 / grand_total)::NUMERIC, 2) AS cumulative_pct
FROM pareto
WHERE (cum_budget - total_budget) * 100.0 / grand_total < 80.0
ORDER BY total_budget DESC;
```

### Soal 45
Bandingkan total jam render setiap proyek terhadap rata-rata jam render seluruh proyek pada `project_type` yang sama menggunakan Window Function.
```sql
WITH proj_hours AS (
    SELECT cp.project_id, cp.project_code, cp.project_type,
           COALESCE(SUM(rts.render_hours), 0) AS total_render_hours
    FROM client_projects cp
    LEFT JOIN render_tool_sessions rts ON cp.project_id = rts.project_id
    GROUP BY cp.project_id, cp.project_code, cp.project_type
)
SELECT project_code, project_type,
       ROUND(total_render_hours::NUMERIC, 2) AS project_hours,
       ROUND(AVG(total_render_hours) OVER (PARTITION BY project_type)::NUMERIC, 2) AS type_avg_hours,
       ROUND((total_render_hours - AVG(total_render_hours) OVER (PARTITION BY project_type))::NUMERIC, 2) AS diff_from_avg
FROM proj_hours
ORDER BY project_type, diff_from_avg DESC;
```

### Soal 46
Kelompokkan seluruh `studio_artists` (yang terlibat penuh di `project_members`) menjadi 4 kuartil (`NTILE(4)`) berdasarkan total jam render mereka.
```sql
WITH artist_hours AS (
    SELECT sa.artist_id, sa.full_name, sa.specialty,
           COUNT(DISTINCT pm.project_id) AS project_count,
           COALESCE(SUM(rts.render_hours), 0) AS total_hours
    FROM studio_artists sa
    JOIN project_members pm ON sa.artist_id = pm.artist_id
    LEFT JOIN render_tool_sessions rts
        ON pm.project_id = rts.project_id AND pm.artist_id = rts.artist_id
    GROUP BY sa.artist_id, sa.full_name, sa.specialty
)
SELECT full_name, specialty, project_count,
       ROUND(total_hours::NUMERIC, 2) AS total_render_hours,
       NTILE(4) OVER (ORDER BY total_hours ASC, artist_id ASC) AS render_quartile
FROM artist_hours;
```

### Soal 47
Deteksi lonjakan beban render: tampilkan sesi render yang `render_hours`-nya lebih dari 1,5 kali rata-rata 3 sesi sebelumnya oleh artis yang sama (`ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING`).
```sql
WITH artist_rolling AS (
    SELECT sa.full_name, rts.session_id, rts.checkout_at, rts.render_hours,
           AVG(rts.render_hours) OVER (
               PARTITION BY rts.artist_id
               ORDER BY rts.checkout_at ASC, rts.session_id ASC
               ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
           ) AS prev_3_avg_hours
    FROM render_tool_sessions rts
    JOIN studio_artists sa ON rts.artist_id = sa.artist_id
    WHERE rts.session_status = 'Completed'
)
SELECT full_name, session_id, checkout_at, render_hours,
       ROUND(prev_3_avg_hours::NUMERIC, 2) AS prev_3_avg_hours
FROM artist_rolling
WHERE prev_3_avg_hours IS NOT NULL
  AND render_hours > prev_3_avg_hours * 1.5
ORDER BY (render_hours - prev_3_avg_hours) DESC;
```

### Soal 48
Identifikasi *Asset Bundle Pattern*: temukan 5 pasangan `digital_asset_packs` berbeda yang paling sering dipakai bersamaan dalam satu proyek yang sama.
```sql
SELECT dap1.pack_name AS pack_a,
       dap2.pack_name AS pack_b,
       COUNT(DISTINCT pal1.project_id) AS co_used_projects
FROM project_asset_licenses pal1
JOIN project_asset_licenses pal2
    ON pal1.project_id = pal2.project_id
   AND pal1.pack_id < pal2.pack_id
JOIN digital_asset_packs dap1 ON pal1.pack_id = dap1.pack_id
JOIN digital_asset_packs dap2 ON pal2.pack_id = dap2.pack_id
GROUP BY dap1.pack_id, dap1.pack_name, dap2.pack_id, dap2.pack_name
ORDER BY co_used_projects DESC
LIMIT 5;
```

### Soal 49
Hitung rata-rata selisih hari antar proyek berurutan dari klien yang memesan minimal 2 proyek (`LAG()`).
```sql
WITH client_seq AS (
    SELECT client_id, start_date,
           LAG(start_date) OVER (
               PARTITION BY client_id
               ORDER BY start_date ASC, project_id ASC
           ) AS prev_start_date
    FROM client_projects
)
SELECT c.client_id, c.client_name, c.country,
       COUNT(cs.prev_start_date) + 1 AS total_projects,
       ROUND(AVG(cs.start_date - cs.prev_start_date)::NUMERIC, 1) AS avg_days_between_projects
FROM client_seq cs
JOIN clients c ON cs.client_id = c.client_id
WHERE cs.prev_start_date IS NOT NULL
GROUP BY c.client_id, c.client_name, c.country
ORDER BY avg_days_between_projects ASC;
```

### Soal 50
Buat *Global Studio Project Profitability, Team Allocation & License Risk Report* dengan minimal 3 CTE per proyek: anggaran USD, jumlah anggota tim (`project_members`), total biaya aset USD, jumlah aset belum *Cleared*, total jam render + estimasi biaya tenaga kerja (`render_hours * hourly_rate_usd`), serta status kesehatan proyek.
```sql
WITH proj_team AS (
    SELECT project_id,
           COUNT(*) AS team_size,
           SUM(allocation_pct) AS total_allocation_pct
    FROM project_members
    GROUP BY project_id
),
proj_assets AS (
    SELECT project_id,
           SUM(charged_to_client_usd) AS asset_cost_usd,
           COUNT(CASE WHEN clearance_status <> 'Cleared' THEN 1 END) AS uncleared_assets
    FROM project_asset_licenses
    GROUP BY project_id
),
proj_labor_render AS (
    SELECT rts.project_id,
           SUM(rts.render_hours) AS total_render_hours,
           SUM(rts.render_hours * sa.hourly_rate_usd) AS est_labor_cost_usd,
           COUNT(CASE WHEN rts.session_status = 'Crashed_Hung' THEN 1 END) AS crash_count
    FROM render_tool_sessions rts
    JOIN studio_artists sa ON rts.artist_id = sa.artist_id
    GROUP BY rts.project_id
),
proj_summary AS (
    SELECT cp.project_id, cp.project_code, cp.project_name, c.country, cp.project_status, cp.budget_usd,
           COALESCE(pt.team_size, 0) AS team_size,
           COALESCE(pa.asset_cost_usd, 0) AS asset_cost_usd,
           COALESCE(pa.uncleared_assets, 0) AS uncleared_assets,
           COALESCE(plr.total_render_hours, 0) AS total_render_hours,
           COALESCE(plr.est_labor_cost_usd, 0) AS est_labor_cost_usd,
           COALESCE(plr.crash_count, 0) AS crash_count
    FROM client_projects cp
    JOIN clients c ON cp.client_id = c.client_id
    LEFT JOIN proj_team pt ON cp.project_id = pt.project_id
    LEFT JOIN proj_assets pa ON cp.project_id = pa.project_id
    LEFT JOIN proj_labor_render plr ON cp.project_id = plr.project_id
)
SELECT project_code, project_name, country, project_status, team_size,
       ROUND(budget_usd::NUMERIC, 2) AS budget_usd,
       ROUND(asset_cost_usd::NUMERIC, 2) AS asset_cost_usd,
       ROUND(est_labor_cost_usd::NUMERIC, 2) AS est_labor_cost_usd,
       ROUND((budget_usd - asset_cost_usd - est_labor_cost_usd)::NUMERIC, 2) AS est_gross_margin_usd,
       uncleared_assets,
       crash_count,
       CASE
           WHEN uncleared_assets > 0 OR (budget_usd - asset_cost_usd - est_labor_cost_usd) < 0
               THEN 'Critical_Review'
           ELSE 'Healthy'
       END AS project_health_flag
FROM proj_summary
ORDER BY est_gross_margin_usd ASC;
```
