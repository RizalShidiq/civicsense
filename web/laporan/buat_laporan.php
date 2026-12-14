<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Relawan', 'Admin', 'Staf']);

$flash = '';
$error = '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    requireValidCsrf();
    $kategori = sanitizeText($_POST['kategori'] ?? 'Umum', 80);
    $what = sanitizeText($_POST['what'] ?? '', 2000);
    $where = sanitizeText($_POST['where'] ?? '', 500);
    $when = sanitizeText($_POST['when'] ?? date('Y-m-d H:i'), 255);
    $who = sanitizeText($_POST['who'] ?? currentUserName(), 500);
    $why = sanitizeText($_POST['why'] ?? '', 1000);
    $how = sanitizeText($_POST['how'] ?? '', 1000);
    $urgency = sanitizeText($_POST['urgency_level'] ?? 'Menengah', 20);
    if (!in_array($urgency, ['Rendah', 'Menengah', 'Tinggi', 'Kritis'], true)) {
        $urgency = 'Menengah';
    }

    if ($what === '' || $where === '') {
        $error = 'Incident description (What) and Location (Where) are required.';
    } else {
        try {
            $mediaType = 'none';
            $mediaPath = null;
            $thumbPath = null;
            $mediaSize = null;
            $faceStatus = 'not_applicable';

            if (isset($_FILES['media_file']) && ($_FILES['media_file']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
                $stored = validateAndStoreUpload($_FILES['media_file'], REPORTS_UPLOAD_PATH, true);
                $mediaType = $stored['media_type'];
                $mediaPath = $stored['relative_path'];
                $mediaSize = $stored['size'];
                if ($mediaType === 'image') {
                    $faceStatus = 'pending';
                    $thumbName = 'thumb_' . pathinfo($stored['filename'], PATHINFO_FILENAME) . '.jpg';
                    if (createImageThumbnail($stored['full_path'], THUMBNAILS_UPLOAD_PATH . '/' . $thumbName, 320)) {
                        $thumbPath = 'uploads/reports/thumbnails/' . $thumbName;
                    }
                }
            }

            $relawanId = (currentUserRole() === 'Relawan') ? currentUserId() : null;

            executeQuery(
                'INSERT INTO tb_laporan
                 (id_relawan, tanggal, jam, kategori, `what`, `where`, `when`, `who`, `why`, `how`,
                  media_type, media_path, thumbnail_path, media_size, face_detection_status,
                  reporter_type, urgency_level, verification_status, source, status)
                 VALUES
                 (?, CURDATE(), CURTIME(), ?, ?, ?, ?, ?, ?, ?,
                  ?, ?, ?, ?, ?,
                  ?, ?, "Unverified", "web_portal", "Proses")',
                [
                    $relawanId, $kategori, $what, $where, $when, $who, $why, $how,
                    $mediaType, $mediaPath, $thumbPath, $mediaSize, $faceStatus,
                    $relawanId ? 'volunteer' : 'operator', $urgency,
                ]
            );
            $newId = (int) getLastInsertId();
            logActivity(currentUserId(), 'create_web_report', "Created Report #$newId via web portal");
            $flash = "Report #$newId submitted successfully.";
        } catch (InvalidArgumentException $e) {
            $error = $e->getMessage();
        } catch (Throwable $e) {
            error_log('[CivicSense Web Report] ' . $e->getMessage());
            $error = 'Failed to submit report due to a server error. Please try again.';
        }
    }
}
?>

<div class="max-w-3xl mx-auto space-y-5">
    <div>
        <h1 class="text-2xl font-bold text-slate-900">Submit New Civic Report</h1>
        <p class="text-sm text-slate-500">Provide structured 5W+1H details and optional visual evidence</p>
    </div>

    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <div class="p-3.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm"><?= e($error) ?></div>
    <?php endif; ?>

    <form method="POST" action="index.php?mnu=buat_laporan" enctype="multipart/form-data"
          class="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm space-y-4">
        <?= csrfField() ?>

        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">Category</label>
                <select name="kategori" class="w-full px-3 py-2 text-sm border border-slate-300 rounded-lg bg-white">
                    <?php foreach (['Infrastruktur', 'Bencana Alam', 'Kelistrikan', 'Air Bersih', 'Keamanan & Ketertiban', 'Lingkungan', 'Umum'] as $c): ?>
                        <option value="<?= e($c) ?>"><?= e($c) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">Urgency Level</label>
                <select name="urgency_level" class="w-full px-3 py-2 text-sm border border-slate-300 rounded-lg bg-white">
                    <?php foreach (['Rendah', 'Menengah', 'Tinggi', 'Kritis'] as $u): ?>
                        <option value="<?= e($u) ?>" <?= $u === 'Menengah' ? 'selected' : '' ?>><?= e($u) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
        </div>

        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">What happened? *</label>
            <textarea name="what" rows="3" required class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg"
                      placeholder="Describe the incident clearly..."></textarea>
        </div>

        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">Where? (Location) *</label>
                <input type="text" name="where" required class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
            </div>
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">When?</label>
                <input type="text" name="when" value="<?= e(date('Y-m-d H:i')) ?>" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
            </div>
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">Who is affected?</label>
                <input type="text" name="who" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
            </div>
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">Why did it happen?</label>
                <input type="text" name="why" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
            </div>
        </div>

        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">How is the situation unfolding?</label>
            <textarea name="how" rows="2" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg"></textarea>
        </div>

        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Photo / Video Evidence (optional, max 50 MB)</label>
            <input type="file" name="media_file" accept="image/*,video/mp4,video/quicktime,video/webm"
                   class="block w-full text-sm text-slate-600 file:mr-4 file:py-2 file:px-4 file:rounded-lg file:border-0 file:bg-slate-100 file:text-slate-700">
        </div>

        <button type="submit" class="px-5 py-2.5 bg-[#33609c] hover:bg-[#234370] text-white text-sm font-semibold rounded-xl">
            Submit Report
        </button>
    </form>
</div>
