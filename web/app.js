(() => {
  const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'dalington_admin';
  const post = (ev, data = {}) =>
    fetch(`https://${RES}/${ev}`, { method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data) })
      .then(r => r.json()).catch(() => ({}));
  const $ = id => document.getElementById(id);
  const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const RANKS = ['Player', 'Moderator', 'Admin', 'Superadmin'];

  let allowed = {}, level = 0, state = {}, durations = [], reasons = [], favs = [], presets = [];
  let players = [], selected = null, info = null, bans = [], tab = 'players', timer = null;
  let toastTimer = null, bannerTimer = null, confirming = null;

  const can = a => !!allowed[a];
  const send = (action, data = {}) => post('action', { action, data });

  function toast(msg, bad) {
    const t = $('toast');
    t.textContent = msg; t.className = bad ? 'bad' : '';
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.add('hidden'), 2600);
  }
  function copy(text) {
    const ta = document.createElement('textarea');
    ta.value = text; document.body.appendChild(ta); ta.select();
    try { document.execCommand('copy'); toast('Copied to clipboard'); } catch (e) { toast('Copy failed', true); }
    ta.remove();
  }

  // ───── tabs ─────
  function showTab(name) {
    tab = name;
    document.querySelectorAll('#nav button').forEach(b => b.classList.toggle('on', b.dataset.tab === name));
    document.querySelectorAll('.tab').forEach(s => s.classList.toggle('hidden', s.id !== 'tab-' + name));
    clearInterval(timer);
    if (name === 'players') { post('getPlayers'); timer = setInterval(() => post('getPlayers'), 5000); }
    if (name === 'bans') post('getBans');
    if (name === 'server') $('onlineInfo').textContent = players.length ? players.length + ' player(s) online.' : '';
  }

  // ───── players ─────
  function renderPlayers() {
    const q = $('q').value.trim().toLowerCase();
    const list = players.filter(p => !q || String(p.id) === q || p.name.toLowerCase().includes(q) || (p.char || '').toLowerCase().includes(q));
    $('plist').innerHTML = list.length ? list.map(p => `
      <button class="prow ${p.id === selected ? 'on' : ''}" data-pid="${p.id}">
        <span class="mono">${p.id}</span>
        <span class="pname"><span>${esc(p.name)}</span>${p.char && p.char !== p.name ? `<small>${esc(p.char)}</small>` : ''}</span>
        <span class="mono">${p.ping} ms</span>
      </button>`).join('') : '<p class="sub">No players match.</p>';
  }

  function renderDetail() {
    const el = $('pdetail');
    const p = players.find(x => x.id === selected);
    if (!p) { el.innerHTML = '<p class="empty">Select a player to see their details and actions.</p>'; return; }
    const keep = { reason: ($('reason') || {}).value || '', msg: ($('msgText') || {}).value || '', dur: ($('dur') || {}).value };
    const i = info && info.id === p.id ? info : null;
    const btn = (act, label, cls = '') => `<button class="${cls}" data-act="${act}" ${can(act) ? '' : 'disabled'}>${label}</button>`;

    el.innerHTML = `
      <div class="phead"><h2>${esc(p.name)}</h2>${p.level > 0 ? `<span class="tag">${RANKS[p.level] || ''}</span>` : ''}</div>
      <p class="sub">Server ID ${p.id}${p.char && p.char !== p.name ? ' · Character: ' + esc(p.char) : ''}</p>
      <div class="kv">
        <div><b>${i && i.health != null ? i.health : '–'}</b><span>Health</span></div>
        <div><b>${i && i.armor != null ? i.armor : '–'}</b><span>Armor</span></div>
        <div><b>${p.ping} ms</b><span>Ping</span></div>
        <div><b>${p.frozen ? 'Frozen' : 'Free'}</b><span>State</span></div>
      </div>
      <div class="btns">
        ${btn('spectate', 'Spectate')}${btn('gotoplayer', 'Go to')}${btn('bring', 'Bring')}
        ${btn('freeze', p.frozen ? 'Unfreeze' : 'Freeze')}${btn('revive', 'Revive')}
      </div>
      <div class="field"><label for="msgText">Message to player</label>
        <div class="row"><input id="msgText" maxlength="250" placeholder="Shown as a notification">${btn('message', 'Send')}</div></div>
      <div class="field"><label for="reason">Reason for kick or ban</label>
        <input id="reason" maxlength="200" placeholder="Shown to the player">
        <div class="chips">${reasons.map(r => `<button data-reason="${esc(r)}">${esc(r)}</button>`).join('')}</div></div>
      <div class="row">
        ${btn('kick', 'Kick', 'warn')}
        <select id="dur">${durations.map(d => `<option value="${d.hours}">${esc(d.label)}</option>`).join('')}</select>
        ${btn('ban', 'Ban', 'danger')}
      </div>
      <details><summary>Identifiers (click one to copy)</summary>
        <ul class="ids">${i ? i.ids.map(x => `<li data-copy="${esc(x)}">${esc(x)}</li>`).join('') : '<li>Loading…</li>'}</ul></details>`;

    $('reason').value = keep.reason; $('msgText').value = keep.msg;
    if (keep.dur != null) $('dur').value = keep.dur;
  }

  function playerAction(act, btnEl) {
    const target = selected;
    if (target == null) return;
    if (act === 'kick' || act === 'ban') {
      if (confirming !== act) {
        confirming = act; const old = btnEl.textContent; btnEl.textContent = 'Click again to confirm';
        setTimeout(() => { confirming = null; if (btnEl.isConnected) btnEl.textContent = old; }, 3000);
        return;
      }
      confirming = null;
    }
    const data = { target };
    if (act === 'kick' || act === 'ban') data.reason = $('reason').value;
    if (act === 'ban') data.hours = +$('dur').value;
    if (act === 'message') { data.text = $('msgText').value; $('msgText').value = ''; }
    send(act, data);
    if (act === 'kick' || act === 'ban') setTimeout(() => post('getPlayers'), 600);
    if (act === 'freeze') setTimeout(() => post('getPlayers'), 400);
  }

  // ───── self / vehicles ─────
  const SELF = [
    ['noclip', 'Noclip', 'Fly through the world'], ['godmode', 'God mode', 'Take no damage'], ['invisible', 'Invisible', 'Hide your character'],
    ['nametags', 'Player names', 'Show names above heads'], ['coords', 'Show coordinates', 'Overlay on screen'],
    ['heal', 'Heal', 'Restore health'], ['armor', 'Armor', 'Restore armor'],
  ];
  const VACT = [
    ['repairvehicle', 'Repair', 'Fix damage and dirt'], ['cleanvehicle', 'Clean', 'Wash the vehicle'], ['flipvehicle', 'Flip upright', 'Set it back on its wheels'],
    ['tunevehicle', 'Max performance', 'Engine, brakes, turbo...'], ['deletevehicle', 'Delete', 'Current or nearest vehicle'],
  ];
  function renderSelf() {
    $('selfBtns').innerHTML = SELF.map(([a, l, s]) => {
      const toggle = a in state;
      const on = toggle && state[a];
      return `<button data-self="${a}" class="${on ? 'active' : ''}" ${can(a) ? '' : 'disabled'}>${l}<small>${toggle ? (on ? 'On' : 'Off') : s}</small></button>`;
    }).join('') + (state.spectating ? '<button data-self="stopspectate" class="active">Stop spectating<small>Or press Backspace</small></button>' : '');
  }
  function renderVehicles() {
    $('vfav').innerHTML = favs.map(v => `<button data-vfav="${esc(v)}" ${can('spawnvehicle') ? '' : 'disabled'}>${esc(v)}</button>`).join('');
    $('vact').innerHTML = VACT.map(([a, l, s]) => `<button data-vact="${a}" ${can(a) ? '' : 'disabled'}>${l}<small>${s}</small></button>`).join('')
      + `<button data-vact="deleteradius" ${can('deletevehicle') ? '' : 'disabled'}>Delete empty nearby<small>Within 25 m</small></button>`;
  }
  function renderTeleport() {
    $('tpPresets').innerHTML = presets.map((p, i) => `<button data-tppreset="${i}" ${can('tpcoords') ? '' : 'disabled'}>${esc(p.label)}</button>`).join('');
  }

  // ───── bans ─────
  const fmt = t => t ? new Date(t * 1000).toLocaleString() : '';
  function renderBans() {
    const q = $('bq').value.trim().toLowerCase();
    const list = bans.filter(b => !q || String(b.id) === q || (b.name || '').toLowerCase().includes(q) || (b.reason || '').toLowerCase().includes(q));
    $('blist').innerHTML = list.length ? list.map(b => `
      <div class="ban">
        <b>${esc(b.name)} <span class="mono sub">#${b.id}</span></b>
        <button data-unban="${b.id}" class="danger" ${can('unban') ? '' : 'disabled'}>Unban</button>
        <small>${esc(b.reason)}</small>
        <small>By ${esc(b.by)} · ${fmt(b.at)} · ${b.expires ? 'Expires ' + fmt(b.expires) : 'Permanent'}</small>
      </div>`).join('') : '<p class="sub">No bans found.</p>';
  }

  // ───── events ─────
  document.addEventListener('click', e => {
    const t = e.target.closest('button, li[data-copy]');
    if (!t || t.disabled) return;
    const d = t.dataset;
    if (t.id === 'closeBtn') return post('close');
    if (d.tab) return showTab(d.tab);
    if (d.pid) { selected = +d.pid; info = null; renderPlayers(); renderDetail(); post('getPlayerInfo', { target: selected }); return; }
    if (d.act) return playerAction(d.act, t);
    if (d.reason) { $('reason').value = d.reason; return; }
    if (d.copy) return copy(d.copy);
    if (d.self) {
      if (d.self === 'stopspectate') return send('stopspectate');
      return send(d.self);
    }
    if (d.vspawn !== undefined) { const m = $('vmodel').value.trim(); if (m) send('spawnvehicle', { model: m }); return; }
    if (d.vfav) return send('spawnvehicle', { model: d.vfav });
    if (d.vact) return d.vact === 'deleteradius' ? send('deletevehicle', { mode: 'radius', radius: 25 }) : send(d.vact);
    if (d.tp) {
      if (d.tp === 'waypoint') return send('tpwaypoint');
      if (d.tp === 'go') return send('tpcoords', { x: $('tx').value, y: $('ty').value, z: $('tz').value });
      return post('getCoords').then(c => {
        if (c.x === undefined) return;
        if (d.tp === 'mine') { $('tx').value = c.x.toFixed(2); $('ty').value = c.y.toFixed(2); $('tz').value = c.z.toFixed(2); }
        else copy(`vec4(${c.x.toFixed(2)}, ${c.y.toFixed(2)}, ${c.z.toFixed(2)}, ${c.h.toFixed(2)})`);
      });
    }
    if (d.tppreset) { const p = presets[+d.tppreset]; return send('tpcoords', { x: p.x, y: p.y, z: p.z }); }
    if (d.unban) return send('unban', { banId: +d.unban }), setTimeout(() => post('getBans'), 400);
    if (d.bans === 'refresh') return post('getBans');
    if (d.server === 'announce') {
      const text = $('ann').value.trim();
      if (!text) return toast('Write a message first', true);
      send('announce', { text }); $('ann').value = ''; return toast('Announcement sent');
    }
  });

  $('q').addEventListener('input', renderPlayers);
  $('bq').addEventListener('input', renderBans);
  $('vmodel').addEventListener('keydown', e => { if (e.key === 'Enter') { const m = $('vmodel').value.trim(); if (m) send('spawnvehicle', { model: m }); } });
  document.addEventListener('keydown', e => { if (e.key === 'Escape' && !$('app').classList.contains('hidden')) post('close'); });

  const handlers = {
    open(d) {
      allowed = d.allowed || {}; level = d.level || 0; state = d.state || {};
      reasons = d.reasons || []; durations = d.durations || []; favs = d.vehicles || []; presets = d.presets || [];
      $('rank').textContent = RANKS[level] || 'Staff';
      renderSelf(); renderVehicles(); renderTeleport(); renderDetail();
      $('app').classList.remove('hidden');
      showTab(tab);
    },
    close() { $('app').classList.add('hidden'); clearInterval(timer); },
    state(d) { state = d; renderSelf(); },
    players(list) {
      players = list || [];
      if (selected != null && !players.some(p => p.id === selected)) { selected = null; info = null; renderDetail(); }
      renderPlayers();
      const sel = players.find(p => p.id === selected);
      if (sel && document.activeElement && document.activeElement.id !== 'reason' && document.activeElement.id !== 'msgText') renderDetail();
    },
    playerInfo(d) { info = d; renderDetail(); },
    bans(list) { bans = list || []; renderBans(); },
    announce(d) {
      $('bannerText').textContent = d.text; $('bannerBy').textContent = d.by ? 'From ' + d.by : '';
      $('banner').classList.remove('hidden');
      clearTimeout(bannerTimer); bannerTimer = setTimeout(() => $('banner').classList.add('hidden'), 9000);
    },
  };

  window.addEventListener('message', e => {
    const m = e.data;
    if (m && handlers[m.action]) handlers[m.action](m.data || {});
  });
})();
