# Revisi Ide 3: UMKM Studio Animasi, Arsitektur & Game Dev — Skala Global & Keterlibatan Penuh Tim (`creative_studio_licensing_rev_db`)

> **Kategori Ketentuan 1:** **UMKM** (Studio Animasi 3D, Visualisasi Arsitektur, & Game Dev yang melayani klien domestik maupun luar negeri).
> **Dialek SQL:** **PostgreSQL 14+ / 16+**

---

## 1. Ringkasan Revisi dari Dosen

Folder ini merupakan revisi menyeluruh dari Ide 3 sebelumnya tanpa menimpa versi awal (`03-umkm-studio-render-licensing`), berdasarkan dua masukan utama dosen:

1. **Setiap Artis Terlibat Penuh pada Proyek (Menutup Celah Artis Menganggur):**
   - Pada rancangan awal, `studio_artists` hanya terhubung langsung ke `client_projects` lewat `lead_artist_id` (relasi 1:N opsional `0..N`), sehingga artis level *Mid* dan *Junior* tidak tercatat sebagai anggota resmi proyek.
   - **Solusi Revisi:** Relasi opsional `lead_artist_id` dihapus dari `client_projects` dan digantikan oleh tabel relasi **Many-to-Many (M:N) wajib (`1..N` di kedua sisi)** bernama **`project_members`**.
   - **Pengaman Struktural Tambahan:**
     - `CONSTRAINT uq_project_artist UNIQUE (project_id, artist_id)` mencegah artis tercatat ganda di proyek yang sama.
     - *Partial Unique Index* `uq_one_lead_per_project` memastikan **tepat maksimal 1 `Lead_Artist` per proyek**.
     - *Composite Foreign Key* `(project_id, artist_id)` di `render_tool_sessions` yang merujuk `project_members (project_id, artist_id)` menjamin **artis tidak dapat membuka sesi render pada proyek tempat ia tidak ditugaskan**.
     - Seluruh 22 artis di `seed.sql` dipastikan aktif terlibat pada banyak proyek (0 artis menganggur), serta disediakan `VIEW v_artist_involvement_summary` untuk memantau keterlibatan setiap artis.

2. **Klien Luar Negeri & Standardisasi Mata Uang ke US Dollar (`USD`):**
   - Tabel `clients` kini memiliki kolom **`country`** untuk membedakan klien domestik (`Indonesia`) dan internasional (`USA`, `Singapore`, `Japan`, `Malaysia`, `New Zealand`, `South Korea`, `UK`, `Canada`).
   - Seluruh kolom moneter di seluruh tabel (`hourly_rate_usd`, `standard_seat_usd`, `pack_price_usd`, `budget_usd`, `actual_cost_usd`, `charged_to_client_usd`) distandardisasi menjadi **USD (`_usd`)** agar tidak terjadi pencampuran kurs antar proyek domestik dan mancanegara.

---

## 2. Aturan Bisnis (*Business Rules*) Terkini

1. **Klien Domestik & Internasional:** `clients` mencatat negara (`country`) dan kota (`city`) seluruh klien. Semua kontrak proyek dan tagihan dicatat seragam dalam **USD**.
2. **Tim Kreatif & Keterlibatan Penuh (M:N #1):** `studio_artists` mencatat spesialisasi, senioritas, tarif per jam (`hourly_rate_usd`), dan pembimbing (`supervisor_id`). Setiap artis wajib tergabung minimal 1 proyek melalui **`project_members`** dengan peran (`Lead_Artist`, `3D_Modeler`, `Animator`, `Lighting_VFX_TD`, `ArchViz_Specialist`, `Game_Developer`) dan persentase alokasi waktu (`allocation_pct`).
3. **Workstation & Render Farm:** `workstations_nodes` membedakan PC pribadi artis (`assigned_artist_id` terisi) dan mesin *Render Farm / Build Server* bersama (`assigned_artist_id IS NULL`).
4. **Langganan Pool Lisensi:** Studio menyewa/membeli `license_subscriptions` dalam USD untuk tiap `commercial_tools`. Lisensi tipe `Perpetual` memiliki `renewal_date = NULL`.
5. **Lisensi Aset Per Proyek (M:N #2):** Satu proyek dapat memakai banyak paket aset (`digital_asset_packs`), dan satu paket dapat dipakai banyak proyek $\rightarrow$ dicatat di **`project_asset_licenses`** beserta tagihan USD (`charged_to_client_usd`) dan status hak cipta (`clearance_status`).
6. **Sesi Check-Out Render oleh Anggota Proyek (M:N #3):** Artis hanya bisa menjalankan sesi software (`render_tool_sessions`) untuk proyek di mana ia terdaftar resmi sebagai anggota (`project_members`).

---

## 3. Desain CDM, Normalisasi 3NF, dan PDM (10 Tabel)

### A. Conceptual Data Model (CDM)
Terdiri dari **7 Entitas**, **1 Relasi Rekursif** (`studio_artists`), dan **3 Relasi Many-to-Many (M:N)**:

```mermaid
erDiagram
    CLIENT ||--o{ CLIENT_PROJECT : "memesan (1:N)"
    STUDIO_ARTIST ||--o{ STUDIO_ARTIST : "membimbing (rekursif)"
    CLIENT_PROJECT }|--|{ STUDIO_ARTIST : "melibatkan tim penuh (M:N wajib)"
    STUDIO_ARTIST ||--o{ WORKSTATION_NODE : "menggunakan PC (1:N)"
    COMMERCIAL_TOOL ||--o{ LICENSE_SUBSCRIPTION : "dilanggan via (1:N)"
    CLIENT_PROJECT }o--o{ DIGITAL_ASSET_PACK : "memakai aset (M:N)"
    LICENSE_SUBSCRIPTION }o--o{ WORKSTATION_NODE : "dijalankan di sesi (M:N)"
    PROJECT_MEMBER ||--o{ RENDER_TOOL_SESSION : "mengeksekusi render (1:N)"
```

> [!NOTE]
> Perhatikan perubahan penting di CDM: relasi antara `CLIENT_PROJECT` dan `STUDIO_ARTIST` kini berjenis **M:N wajib di kedua sisi (`}|--|{`)**, sehingga secara konseptual tidak ada artis yang boleh menganggur tanpa proyek, dan setiap proyek wajib memiliki tim artis (termasuk 1 `Lead_Artist`).

### B. Pembuktian Normalisasi 3NF
- **1NF:** Spesifikasi hardware (`gpu_spec`, `vram_gb`, `os_name`) dan lokasi klien (`country`, `city`) bersifat atomik per kolom; daftar anggota, aset, dan sesi tiap proyek dipisah menjadi baris-baris tabel relasi.
- **2NF:** Pada tabel M:N `project_members` (`project_role`, `allocation_pct`), `project_asset_licenses` (`charged_to_client_usd`, `clearance_status`), dan `render_tool_sessions`, seluruh atribut non-kunci bergantung penuh pada relasi pasangannya masing-masing.
- **3NF:**
  - `lead_artist_id` tidak diduplikasi di `client_projects` karena peran `Lead_Artist` sudah berada di `project_members` dengan *partial unique index* (menjamin konsistensi tunggal).
  - Total biaya aset proyek tidak disimpan di `client_projects`, melainkan dihitung lewat **`VIEW v_project_licensing_cost`**.
  - Harga katalog `standard_seat_usd` dipisah dari `actual_cost_usd` pada kontrak langganan untuk menjaga akurasi historis harga transaksi.
  - Seluruh mata uang sudah seragam dalam **USD**, tanpa kolom kurs campuran yang rawan ketergantungan transitif.

### C. Physical Data Model (PDM) & Klasifikasi Jumlah Baris (Ketentuan 3)

| Klasifikasi | Nama Tabel | Minimal Baris | Target di `seed.sql` | Keterangan |
| :--- | :--- | :---: | :---: | :--- |
| **Master** | `clients` | $\ge 20$ | **22 baris** | Klien domestik & luar negeri (USA, SG, JP, MY, NZ, KR, UK, CA) |
| **Master** | `studio_artists` | $\ge 20$ | **22 baris** | 3 Lead + 19 Senior/Mid/Junior artist (tarif USD) |
| **Master** | `commercial_tools` | $\ge 20$ | **24 baris** | DCC 3D, GPU Renderer, Game Engine, CAD/BIM (harga USD) |
| **Master** | `workstations_nodes` | $\ge 20$ | **25 baris** | Workstation artist + GPU Render Farm nodes |
| **Master** | `digital_asset_packs` | $\ge 20$ | **20 baris** | Paket model 3D, shader, font komersial, mocap, plugin (USD) |
| **Transaksi** | `client_projects` | $\ge 80$ | **80 baris** | Proyek komersial klien global 2025–2026 (`budget_usd`) |
| **Transaksi** | `license_subscriptions` | $\ge 80$ | **85 baris** | Pool langganan/kontrak lisensi software studio (`actual_cost_usd`) |
| **Hasil M:N #1** | `project_members` | $\ge 80$ | **160 baris** | Penugasan wajib seluruh 22 artis ke 80 proyek (masing-masing 1 `Lead_Artist` + anggota) |
| **Hasil M:N #2** | `project_asset_licenses` | $\ge 80$ | **105 baris** | Resolusi M:N proyek klien dan paket aset digital (`charged_to_client_usd`) |
| **Hasil M:N #3** | `render_tool_sessions` | $\ge 80$ | **140 baris** | Sesi render oleh anggota proyek resmi (`(project_id, artist_id)`) |

---

## 4. Delapan Kueri Vital Penetapan Kebijakan UMKM Studio (Ketentuan 4 — PostgreSQL & USD)

### Anggota 1 — Kueri 1: Audit Pembengkakan Biaya Lisensi Aset terhadap Anggaran Proyek (USD)
- **Kebijakan yang Didukung:** Penetapan margin aman penawaran harga (*project quoting SOP*) dalam USD bagi proyek yang proporsi biaya lisensi aset digitalnya melebihi rata-rata rasio biaya aset seluruh proyek (baik domestik maupun internasional).
```sql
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
```

### Anggota 1 — Kueri 2: Deteksi Pemborosan Kursi Langganan Menganggur (*Idle Subscription Waste*)
- **Kebijakan yang Didukung:** Pengurangan kuota kursi (*seat downsizing*) atau penghentian sementara (*pause*) langganan aktif yang tingkat pemanfaatan jam rendernya 60 hari terakhir di bawah rata-rata studio, diurutkan dari penghematan USD terbesar.
```sql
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
```

### Anggota 2 — Kueri 3: Reklamasi Sesi *Crashed/Hung* yang Mengunci Lisensi Render Farm
- **Kebijakan yang Didukung:** Implementasi skrip *watchdog auto-kill* untuk melepaskan kursi lisensi yang tertahan akibat sesi `Crashed_Hung` atau menggantung > 48 jam di node.
```sql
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
```

### Anggota 2 — Kueri 4: Audit Kepatuhan Hak Cipta Proyek Selesai (*Copyright Clearance Gate*)
- **Kebijakan yang Didukung:** Pelarangan serah terima file final kepada klien domestik maupun luar negeri (*delivery freeze*) bagi proyek berstatus `'Completed'` yang masih memiliki aset komersial berstatus `'Pending_Payment'` atau `'Expired_Rights'`, lengkap dengan penanggung jawab `Lead_Artist`-nya dari `project_members`.
```sql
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
```

### Anggota 3 — Kueri 5: Evaluasi Keandalan Hardware & Kebutuhan Upgrade GPU VRAM
- **Kebijakan yang Didukung:** Penentuan prioritas anggaran upgrade GPU dengan mendeteksi perangkat keras (`gpu_spec`) yang rasio kegagalan render (`Crashed_Hung`/`Overtime_Alert`) di atas rata-rata studio.
```sql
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
```

### Anggota 3 — Kueri 6: Konversi Lisensi Aset *Single-Project* ke Lisensi Korporat Permanen (USD)
- **Kebijakan yang Didukung:** Efisiensi biaya USD dengan mendeteksi paket aset bertipe `'Single_Project'` yang dibeli berulang kali sehingga akumulasi biayanya melampaui rata-rata harga beli paket `'Royalty_Free_Org'`.
```sql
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
```

### Anggota 4 — Kueri 7: Evaluasi Beban Jam Render & Keterlibatan Proyek per Spesialisasi Artis
- **Kebijakan yang Didukung:** Penyeimbangan alokasi tim dan kuota kursi per spesialisasi bagi divisi yang rata-rata jam rendernya per artis melampaui rata-rata seluruh studio.
```sql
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
```

### Anggota 4 — Kueri 8: Pencegahan *Auto-Renewal* Langganan untuk Proyek yang Sudah Selesai
- **Kebijakan yang Didukung:** Penghematan kas studio (USD) dengan menandai langganan aktif yang `renewal_date`-nya jatuh dalam 30 hari ke depan namun sudah tidak memiliki proyek `'In_Progress'` yang menggunakannya.
```sql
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
```
