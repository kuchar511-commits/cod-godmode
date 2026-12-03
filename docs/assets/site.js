/* COD Godmode – project website. Showcase cross-fade + latest release info from the public GitHub API (no cookies, no storage). */
(function () {
  'use strict';
  var pl = (document.documentElement.lang || '').toLowerCase().indexOf('pl') === 0;

  // ---------- showcase: Before / Play / During / After ----------
  var show = document.querySelector('.show');
  if (show) {
    var tabs = Array.prototype.slice.call(show.querySelectorAll('[role="tab"]'));
    var figs = Array.prototype.slice.call(show.querySelectorAll('.stage figure'));
    var dwell = 4200, cur = 0, timer = null;
    var still = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    show.style.setProperty('--dwell', dwell + 'ms');
    function go(i, fromUser) {
      cur = (i + figs.length) % figs.length;
      tabs.forEach(function (t, k) {
        var on = k === cur;
        t.setAttribute('aria-selected', on ? 'true' : 'false');
        t.tabIndex = on ? 0 : -1;
        // restart the progress bar animation
        var bar = t.querySelector('i'); if (bar) { bar.style.animation = 'none'; void bar.offsetWidth; bar.style.animation = ''; }
      });
      figs.forEach(function (f, k) { f.classList.toggle('on', k === cur); f.setAttribute('aria-hidden', k === cur ? 'false' : 'true'); });
      if (fromUser) stop();
    }
    function start() { if (still || timer) return; show.classList.add('auto'); timer = setInterval(function () { go(cur + 1); }, dwell); }
    function stop() { show.classList.remove('auto'); if (timer) { clearInterval(timer); timer = null; } }
    tabs.forEach(function (t, k) {
      t.addEventListener('click', function () { go(k, true); });
      t.addEventListener('keydown', function (e) {
        var d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
        if (d) { e.preventDefault(); go(cur + d, true); tabs[cur].focus(); }
      });
    });
    // pause while the showcase is off screen or the tab is hidden
    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (en) { if (show.dataset.user) return; en[0].isIntersecting ? start() : stop(); }, { threshold: .25 }).observe(show);
    } else { start(); }
    tabs.forEach(function (t) { t.addEventListener('click', function () { show.dataset.user = '1'; }); });
    document.addEventListener('visibilitychange', function () { if (document.hidden) stop(); else if (!show.dataset.user) start(); });
    go(0);
  }

  // ---------- latest release: version · date · size · SHA-256 ----------
  var slots = document.querySelectorAll('[data-release]');
  var hashSlot = document.querySelector('[data-sha]');
  if (!slots.length || !window.fetch) return;
  fetch('https://api.github.com/repos/kuchar511-commits/cod-godmode/releases/latest', { headers: { 'Accept': 'application/vnd.github+json' }, credentials: 'omit' })
    .then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); })
    .then(function (j) {
      var a = (j.assets || []).filter(function (x) { return x.name === 'COD_Godmode_Setup.exe'; })[0];
      var parts = [];
      if (j.tag_name) parts.push('<b>' + esc(j.tag_name) + '</b>');
      if (j.published_at) {
        try { parts.push(new Intl.DateTimeFormat(pl ? 'pl-PL' : 'en-GB', { day: 'numeric', month: 'short', year: 'numeric' }).format(new Date(j.published_at))); } catch (e) {}
      }
      if (a && a.size) parts.push((a.size / 1048576).toLocaleString(pl ? 'pl-PL' : 'en-US', { maximumFractionDigits: 1 }) + ' MB');
      parts.push('Windows 10/11');
      Array.prototype.forEach.call(slots, function (s) { s.innerHTML = parts.join(' · '); });
      if (hashSlot && a && a.digest && a.digest.indexOf('sha256:') === 0) {
        var h = a.digest.slice(7);
        hashSlot.textContent = 'SHA-256 ' + h;
        hashSlot.hidden = false;
      }
    })
    .catch(function () { /* keep the static text */ });

  function esc(s) { return String(s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
})();
