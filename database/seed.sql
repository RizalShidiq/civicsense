-- ============================================================================
-- CivicSense Synthetic Demo Seed Data (Safe for Public Portfolio)
-- Contains ZERO real citizen PII, ZERO real NIKs, and ZERO production secrets.
-- Default demo password for all accounts below: "password"
-- (Standard bcrypt $2y$10$ hash — change immediately in any real deployment.)
-- ============================================================================

SET NAMES utf8mb4;

-- ----------------------------------------------------------------------------
-- Demo Operator / Staff Accounts (`tb_user`)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO `tb_user`
(`id_user`, `nama_user`, `level`, `email`, `telepon`, `username`, `password_hash`, `status`, `keterangan`)
VALUES
('USR001', 'System Administrator', 'Admin', 'admin@civicsense.local', '+62-811-0000-0001', 'admin', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'Aktif', 'Demo command center administrator'),
('USR002', 'Field Operations Officer', 'Staf', 'staff@civicsense.local', '+62-811-0000-0002', 'staff', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'Aktif', 'Demo dispatch & triage officer'),
('USR003', 'City Command Director', 'Pimpinan', 'director@civicsense.local', '+62-811-0000-0003', 'director', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'Aktif', 'Demo executive oversight user');

-- ----------------------------------------------------------------------------
-- Demo Citizen Volunteers (`tb_relawan`)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO `tb_relawan`
(`id_relawan`, `nik`, `nama_relawan`, `tanggal_lahir`, `jenis_kelamin`, `alamat`, `no_telepon`, `email`, `username`, `password_hash`, `role`, `is_active`, `is_verified`, `keterangan`)
VALUES
('RLA001', '3174000000000001', 'Demo Citizen Reporter', '1999-05-15', 'Laki-laki', 'Jl. Contoh Merdeka No. 10, Jakarta Selatan', '+62-812-0000-0001', 'volunteer@civicsense.local', 'volunteer', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'volunteer', 1, 1, 'Demo mobile & web volunteer account'),
('RLA002', '3174000000000002', 'Siti Civic Observer', '2001-08-20', 'Perempuan', 'Jl. Simulasi Nusantara No. 45, Jakarta Selatan', '+62-812-0000-0002', 'observer@civicsense.local', 'observer', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'volunteer', 1, 1, 'Demo field observer account');

-- ----------------------------------------------------------------------------
-- Demo Report Clusters (`tb_report_groups`)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO `tb_report_groups` (`id_group`, `group_name`, `kategori`, `description`, `status`) VALUES
(1, 'Flooding near Jl. Merdeka Corridor', 'Bencana Alam', 'Multiple citizen reports indicating rising floodwater after heavy rain.', 'In Progress');

-- ----------------------------------------------------------------------------
-- Demo Unified Reports (`tb_laporan` — Mobile Visual AI, WhatsApp AI, Web Portal)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO `tb_laporan`
(`id_laporan`, `client_analysis_id`, `group_id`, `id_relawan`, `tanggal`, `jam`, `kategori`, `what`, `where`, `when`, `who`, `why`, `how`, `latitude`, `longitude`, `media_type`, `face_detection_status`, `visual_analysis_json`, `user_notes`, `device_info`, `language`, `reporter_type`, `urgency_level`, `verification_status`, `source`, `status`, `keterangan`)
VALUES
(
  1,
  'demo-visual-ai-0001',
  1,
  'RLA001',
  CURDATE(),
  '08:15:00',
  'Bencana Alam',
  'Flood rescue operation involving official disaster agency inflatable boat',
  'Jl. Merdeka Selatan, Sector 3, Jakarta',
  'Today at 08:15 WIB',
  'BNPB rescue personnel and stranded residents',
  'Prolonged heavy rainfall caused drainage overflow',
  'Residents are being evacuated using motorized orange inflatable boats',
  -6.2088000,
  106.8456000,
  'none',
  'not_applicable',
  '{"contextual_description":"Official flood evacuation scene with disaster-response boat operating along a flooded arterial street.","objects":[{"name":"Inflatable Rescue Boat","description":"Orange rescue boat marked with BNPB emblem","confidence":0.97,"category":"Emergency Equipment"},{"name":"Floodwater","description":"Knee-to-waist-deep standing water across roadway","confidence":0.95,"category":"Environmental Hazard"}],"persons":[{"name":"Unidentified Rescue Officers","position":"Disaster Response Personnel","affiliation":"BNPB","biography":"Wearing standard rescue vests assisting evacuees","confidence":0.92}],"technical":{"model":"Motorized Rigid Inflatable Boat","manufacturer":"Standard Rescue Craft","year_of_production":"Contemporary","specifications":"Multi-chamber inflatable hull","common_usage":"Urban flood evacuation"},"historical":{"era":"Contemporary (21st century)","historical_significance":"Recurring seasonal urban drainage incident","related_events":"Monsoon rainfall peak","cultural_context":"Community-assisted municipal emergency response"},"relationships":[{"entity1":"Rescue Officers","entity2":"Residents","relationship_type":"Assistance","description":"Officers actively guiding residents onto the rescue craft"}]}',
  'Water rising ~10cm over the past 30 minutes; urgent pump dispatch requested.',
  'Android Demo Device',
  'en',
  'volunteer',
  'Tinggi',
  'Verified',
  'mobile_visual_ai',
  'Ditindaklanjuti',
  'Synced automatically from CivicSense Mobile Visual AI'
),
(
  2,
  NULL,
  1,
  'RLA002',
  CURDATE(),
  '08:25:00',
  'Bencana Alam',
  'Flood rescue needed — water overflowing onto Jl. Merdeka Selatan intersection',
  'Jl. Merdeka Selatan near Bus Stop B',
  'Sekitar jam 08:20 pagi tadi',
  'Warga sekitar & pengendara motor',
  'Saluran air tersumbat sampah setelah hujan deras',
  'Air setinggi lutut menghambat lalu lintas dua arah',
  -6.2091000,
  106.8461000,
  'none',
  'not_applicable',
  NULL,
  NULL,
  'WhatsApp Client',
  'id',
  'citizen',
  'Tinggi',
  'Verified',
  'whatsapp_webhook',
  'Proses',
  'Extracted via WhatsApp 5W+1H AI Pipeline'
),
(
  3,
  NULL,
  NULL,
  'RLA001',
  DATE_SUB(CURDATE(), INTERVAL 1 DAY),
  '19:40:00',
  'Infrastruktur',
  'Streetlight outage along pedestrian crossing',
  'Jl. Nusantara Raya KM 4',
  'Yesterday evening around 19:30',
  'Pedestrians and local commuters',
  'Three consecutive LED lamp poles failed to power on',
  'Dark crossing creates collision risk for evening commuters',
  -6.3412000,
  106.8142000,
  'none',
  'not_applicable',
  NULL,
  NULL,
  'Web Browser',
  'en',
  'volunteer',
  'Menengah',
  'Verified',
  'web_portal',
  'Selesai',
  'Repaired by municipal lighting team'
);

-- ----------------------------------------------------------------------------
-- Demo Follow-Up Actions (`tb_tindakan`)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO `tb_tindakan`
(`id_tindakan`, `id_laporan`, `id_user`, `tanggal_tindakan`, `jam_tindakan`, `jenis_tindakan`, `priority`, `deskripsi_tindakan`, `status_tindakan`, `pesan_tindakan`)
VALUES
(1, 1, 'USR002', CURDATE(), '08:30:00', 'Eskalasi', 'High', 'Dispatched mobile water pump unit and coordinated with local BPBD unit.', 'Ditindaklanjuti', 'Team ETA 15 minutes to Jl. Merdeka Selatan.'),
(2, 3, 'USR001', CURDATE(), '09:00:00', 'Penyelesaian', 'Medium', 'Replaced faulty relay switch and verified all 3 streetlamp poles operational.', 'Selesai', 'Issue resolved and verified on site.');

-- ----------------------------------------------------------------------------
-- Demo WhatsApp Log (`tb_wa`)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO `tb_wa`
(`id_wa`, `id_laporan`, `id_relawan`, `tanggal`, `jam`, `nama_wa`, `no_hp`, `pesan_type`, `pesan`, `status`, `keterangan`)
VALUES
(1, 2, 'RLA002', CURDATE(), '08:25:00', 'Siti Observer', '6281200000002', 'text', 'Pagi pak, air meluap banjir selutut di Jl. Merdeka Selatan dekat halte B sejak jam 08.20 karena saluran mampet.', 'Valid', 'Auto-extracted 5W+1H and linked to Report #2');
