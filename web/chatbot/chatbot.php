<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);
?>
<div class="max-w-4xl mx-auto">
    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-hidden flex flex-col" style="height: 75vh;">
        <div class="px-6 py-4 bg-slate-900 text-white flex items-center justify-between">
            <div>
                <h1 class="text-lg font-bold">CivicSense AI Analytics Assistant</h1>
                <p class="text-xs text-slate-300">Ask natural-language questions across Mobile Visual AI, WhatsApp, and Web reports</p>
            </div>
            <span class="text-xs px-2.5 py-1 rounded-full bg-indigo-600/30 border border-indigo-400/40 text-indigo-200">RAG + Gemini AI</span>
        </div>

        <div id="chatMessages" class="flex-1 p-5 overflow-y-auto space-y-4 bg-slate-50">
            <div class="flex justify-start">
                <div class="max-w-xl bg-white border border-slate-200 rounded-2xl rounded-tl-sm px-4 py-3 text-sm text-slate-700 shadow-sm">
                    Hello <?= e(currentUserName()) ?>! Try asking:
                    <ul class="list-disc ml-5 mt-2 space-y-1 text-slate-600">
                        <li>"Summarize today's high-urgency incidents"</li>
                        <li>"Cari laporan di wilayah Merdeka"</li>
                        <li>"Compare reports between 2025-10-01 and 2025-12-31"</li>
                    </ul>
                </div>
            </div>
        </div>

        <form id="chatForm" class="p-4 bg-white border-t border-slate-200 flex gap-3">
            <input type="hidden" id="chatCsrf" value="<?= e(csrfToken()) ?>">
            <input
                type="text"
                id="chatInput"
                placeholder="Ask CivicSense AI about incidents, trends, or locations..."
                class="flex-1 px-4 py-2.5 text-sm border border-slate-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-indigo-500"
                required
                autocomplete="off"
            >
            <button
                type="submit"
                id="chatSendBtn"
                class="px-5 py-2.5 bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold rounded-xl transition"
            >
                Send
            </button>
        </form>
    </div>
</div>

<script>
(function () {
    const form = document.getElementById('chatForm');
    const input = document.getElementById('chatInput');
    const box = document.getElementById('chatMessages');
    const csrf = document.getElementById('chatCsrf').value;
    const sendBtn = document.getElementById('chatSendBtn');

    function appendMessage(role, text, links) {
        const wrapper = document.createElement('div');
        wrapper.className = role === 'user' ? 'flex justify-end' : 'flex justify-start';

        const bubble = document.createElement('div');
        bubble.className = role === 'user'
            ? 'max-w-xl bg-indigo-600 text-white rounded-2xl rounded-tr-sm px-4 py-3 text-sm whitespace-pre-wrap shadow-sm'
            : 'max-w-xl bg-white border border-slate-200 text-slate-800 rounded-2xl rounded-tl-sm px-4 py-3 text-sm whitespace-pre-wrap shadow-sm';

        // Always use textContent (never innerHTML) to prevent DOM/prompt-injection XSS
        const p = document.createElement('div');
        p.textContent = text;
        bubble.appendChild(p);

        if (Array.isArray(links) && links.length > 0) {
            const linkBox = document.createElement('div');
            linkBox.className = 'mt-3 pt-2 border-t border-slate-100 flex flex-wrap gap-2';
            links.forEach(function (item) {
                if (typeof item.url === 'string' && item.url.startsWith('index.php?mnu=detail_laporan&id=')) {
                    const a = document.createElement('a');
                    a.href = item.url;
                    a.textContent = item.label || ('Report #' + item.id);
                    a.className = 'inline-block px-2.5 py-1 text-xs font-medium bg-indigo-50 text-indigo-700 hover:bg-indigo-100 rounded-lg border border-indigo-200';
                    linkBox.appendChild(a);
                }
            });
            bubble.appendChild(linkBox);
        }

        wrapper.appendChild(bubble);
        box.appendChild(wrapper);
        box.scrollTop = box.scrollHeight;
    }

    form.addEventListener('submit', async function (ev) {
        ev.preventDefault();
        const msg = input.value.trim();
        if (!msg) return;

        appendMessage('user', msg, []);
        input.value = '';
        sendBtn.disabled = true;

        try {
            const body = new URLSearchParams({ message: msg, csrf_token: csrf });
            const res = await fetch('chatbot/api.php', {
                method: 'POST',
                headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                body: body.toString(),
            });
            const data = await res.json();
            appendMessage('bot', data.reply || 'No response received.', data.links || []);
        } catch (err) {
            appendMessage('bot', 'Network error while reaching AI assistant.', []);
        } finally {
            sendBtn.disabled = false;
            input.focus();
        }
    });
})();
</script>
