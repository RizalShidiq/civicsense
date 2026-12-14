(function () {
    'use strict';

    // 1. Mobile navigation drawer toggle + Escape key handling
    function initMobileMenu() {
        const btn = document.getElementById('mobileMenuToggle');
        const drawer = document.getElementById('mobileNav');
        if (!btn || !drawer) return;

        function setOpen(open) {
            drawer.classList.toggle('hidden', !open);
            btn.setAttribute('aria-expanded', open ? 'true' : 'false');
        }

        btn.addEventListener('click', function () {
            setOpen(drawer.classList.contains('hidden'));
        });

        document.addEventListener('keydown', function (ev) {
            if (ev.key === 'Escape' && !drawer.classList.contains('hidden')) {
                setOpen(false);
                btn.focus();
            }
        });
    }

    // 2. Delegated confirmation prompts (replaces inline onsubmit handlers for strict CSP)
    function initConfirmForms() {
        document.addEventListener('submit', function (ev) {
            const form = ev.target;
            if (!(form instanceof HTMLFormElement)) return;
            const msg = form.getAttribute('data-confirm');
            if (msg && !window.confirm(msg)) {
                ev.preventDefault();
            }
        });
    }

    // 3. Auto-print trigger for printable views (replaces inline onload="window.print()")
    function initAutoPrint() {
        if (document.body && document.body.getAttribute('data-autoprint') === 'true') {
            window.print();
        }
    }

    // 4. Operator AI Analytics Chatbot client (XSS-safe textContent + allowlisted links)
    function initChatbot() {
        const form = document.getElementById('chatForm');
        const input = document.getElementById('chatInput');
        const box = document.getElementById('chatMessages');
        const csrfEl = document.getElementById('chatCsrf');
        const sendBtn = document.getElementById('chatSendBtn');
        if (!form || !input || !box || !csrfEl || !sendBtn) return;

        const csrf = csrfEl.value;

        function appendMessage(role, text, links) {
            const wrapper = document.createElement('div');
            wrapper.className = role === 'user' ? 'flex justify-end' : 'flex justify-start';

            const bubble = document.createElement('div');
            bubble.className = role === 'user'
                ? 'max-w-xl bg-indigo-600 text-white rounded-2xl rounded-tr-sm px-4 py-3 text-sm whitespace-pre-wrap shadow-sm'
                : 'max-w-xl bg-white border border-slate-200 text-slate-800 rounded-2xl rounded-tl-sm px-4 py-3 text-sm whitespace-pre-wrap shadow-sm';

            const bodyDiv = document.createElement('div');
            bodyDiv.textContent = text;
            bubble.appendChild(bodyDiv);

            if (Array.isArray(links) && links.length > 0) {
                const linkBox = document.createElement('div');
                linkBox.className = 'mt-3 pt-2 border-t border-slate-100 flex flex-wrap gap-2';
                links.forEach(function (item) {
                    if (
                        item &&
                        typeof item.url === 'string' &&
                        item.url.startsWith('index.php?mnu=detail_laporan&id=')
                    ) {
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
            } catch (_err) {
                appendMessage('bot', 'Network error while reaching AI assistant.', []);
            } finally {
                sendBtn.disabled = false;
                input.focus();
            }
        });
    }

    document.addEventListener('DOMContentLoaded', function () {
        initMobileMenu();
        initConfirmForms();
        initChatbot();
        initAutoPrint();
    });
})();
