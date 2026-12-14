<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$idLaporan = (int) ($_GET['id'] ?? $_POST['id_laporan'] ?? 0);
$report = $idLaporan > 0
    ? executeQuery('SELECT * FROM tb_laporan WHERE id_laporan = ? LIMIT 1', [$idLaporan])->fetch()
    : null;

if (!$report) {
    echo '<div class="p-6 bg-rose-50 border border-rose-200 rounded-xl text-rose-800 text-sm">Report not found.</div>';
    return;
}

$canMutate = in_array(currentUserRole(), ['Admin', 'Staf'], true);
$flash = '';
$error = '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    requireValidCsrf();
    if (!$canMutate) {
        http_response_code(403);
        $error = 'Read-only access: only Admin and Staf can record follow-up actions.';
    } else {
        $jenis = (string) ($_POST['jenis_tindakan'] ?? 'Follow Up');
        $priority = (string) ($_POST['priority'] ?? 'Medium');
        $deskripsi = sanitizeText($_POST['deskripsi_tindakan'] ?? '', 2000);
        $pesan = sanitizeText($_POST['pesan_tindakan'] ?? '', 1000);

        if (!in_array($jenis, ['Follow Up', 'Verifikasi', 'Penolakan', 'Penyelesaian', 'Eskalasi'], true)) {
            $jenis = 'Follow Up';
        }
        if (!in_array($priority, ['Low', 'Medium', 'High', 'Critical'], true)) {
            $priority = 'Medium';
        }

        if ($deskripsi !== '') {
            $statusTindakan = ($jenis === 'Penyelesaian') ? 'Selesai' : 'Ditindaklanjuti';
            $newReportStatus = ($jenis === 'Penyelesaian') ? 'Selesai' : (($jenis === 'Penolakan') ? 'Ditolak' : 'Ditindaklanjuti');

            runInTransaction(static function () use ($idLaporan, $jenis, $priority, $deskripsi, $statusTindakan, $pesan, $newReportStatus): void {
                executeQuery(
                    'INSERT INTO tb_tindakan
                     (id_laporan, id_user, tanggal_tindakan, jam_tindakan, jenis_tindakan, priority, deskripsi_tindakan, status_tindakan, pesan_tindakan)
                     VALUES (?, ?, CURDATE(), CURTIME(), ?, ?, ?, ?, ?)',
                    [$idLaporan, currentUserId(), $jenis, $priority, $deskripsi, $statusTindakan, $pesan]
                );
                executeQuery('UPDATE tb_laporan SET status = ? WHERE id_laporan = ?', [$newReportStatus, $idLaporan]);
            });

            logActivity(currentUserId(), 'create_action', "Recorded $jenis on Report #$idLaporan");
            $flash = "Action recorded and Report #$idLaporan updated to $newReportStatus.";
        }
    }
}
?>

<div class="max-w-3xl mx-auto space-y-5">
    <div>
        <a href="index.php?mnu=detail_laporan&id=<?= $idLaporan ?>" class="text-xs text-slate-500 hover:text-slate-800">&larr; Back to Report #<?= $idLaporan ?></a>
        <h1 class="text-2xl font-bold text-slate-900 mt-1">Record Follow-up Action</h1>
        <p class="text-sm text-slate-600 mt-1"><?= e($report['what']) ?> &mdash; <?= e($report['where']) ?></p>
    </div>

    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <div class="p-3.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm"><?= e($error) ?></div>
    <?php endif; ?>
    <?php if (!$canMutate): ?>
        <div class="p-4 rounded-xl bg-amber-50 border border-amber-200 text-amber-900 text-sm">
            Your role (<?= e(currentUserRole()) ?>) has read-only oversight access and cannot submit follow-up actions.
        </div>
    <?php else: ?>

    <form method="POST" action="index.php?mnu=tindak_lanjut&id=<?= $idLaporan ?>"
          class="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm space-y-4">
        <?= csrfField() ?>
        <input type="hidden" name="id_laporan" value="<?= $idLaporan ?>">

        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">Action Type</label>
                <select name="jenis_tindakan" class="w-full px-3 py-2 text-sm border border-slate-300 rounded-lg bg-white">
                    <?php foreach (['Follow Up', 'Verifikasi', 'Eskalasi', 'Penyelesaian', 'Penolakan'] as $opt): ?>
                        <option value="<?= e($opt) ?>"><?= e($opt) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div>
                <label class="block text-xs font-semibold text-slate-700 mb-1">Priority</label>
                <select name="priority" class="w-full px-3 py-2 text-sm border border-slate-300 rounded-lg bg-white">
                    <?php foreach (['Low', 'Medium', 'High', 'Critical'] as $p): ?>
                        <option value="<?= e($p) ?>" <?= $p === 'Medium' ? 'selected' : '' ?>><?= e($p) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
        </div>

        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Action Description</label>
            <textarea name="deskripsi_tindakan" rows="4" required
                      class="w-full px-3.5 py-2.5 text-sm border border-slate-300 rounded-lg"
                      placeholder="Describe the field dispatch, verification, or resolution taken..."></textarea>
        </div>

        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Citizen / Internal Note (Optional)</label>
            <input type="text" name="pesan_tindakan"
                   class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg"
                   placeholder="Optional status message for the citizen or team...">
        </div>

        <button type="submit" class="px-5 py-2.5 bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold rounded-xl">
            Save Action
        </button>
    </form>
    <?php endif; ?>
</div>
