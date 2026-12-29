// The game polls physical keys. Keep independent pointer ownership for
// moving, aiming and changing altitude, even as fingers cross controls.
(() => {
  'use strict';
  const option = new URLSearchParams(location.search).get('touch');
  const enabled = option === '1' || (option !== '0' && matchMedia('(pointer: coarse)').matches);
  let layer, pad, stick, drawer, more, boost;
  let playing = false;
  const pointers = new Map();
  const held = new Set();
  const moveKeys = ['KeyA', 'KeyD', 'KeyW', 'KeyS'];
  const options = [
    ['KeyQ', '换档'], ['KeyB', '骑姿'], ['KeyC', '环绕'], ['KeyM', '地图'],
    ['KeyT', '时刻'], ['KeyH', '天气'], ['KeyL', '光照'], ['KeyV', '云层'],
    ['KeyJ', '巡航'], ['KeyU', '接驳'], ['KeyK', '衣橱'], ['KeyX', '表情'],
    ['Digit1', '选项一'], ['Digit2', '选项二'], ['Enter', '确认'], ['KeyG', '回城门'],
    ['ArrowLeft','←'],['ArrowUp','↑'],['ArrowDown','↓'],['ArrowRight','→']
  ];

  function key(code, down) {
    if (held.has(code) === down) return;
    if (down) held.add(code);
    else held.delete(code);
    if (code === 'ShiftLeft') boost.setAttribute('aria-pressed', String(down));
    window.wlKey(code, down);
  }

  function expand(on) {
    drawer.hidden = !on;
    more.setAttribute('aria-expanded', String(on));
  }

  function move(p, x, y) {
    const dx = x - p.x, dy = y - p.y;
    const distance = Math.hypot(dx, dy);
    const scale = Math.min(1, p.radius / Math.max(1, distance));
    stick.style.transform = 'translate(' + dx * scale + 'px,' + dy * scale + 'px)';
    // Hysteresis around the diagonals prevents rapid A/D switching.
    [-dx, dx, -dy, dy].forEach((v, i) => {
      const code = moveKeys[i];
      const threshold = held.has(code) ? 0.31 : 0.43;
      key(code, distance > p.radius * 0.21 && v > threshold * distance);
    });
  }

  function press(e) {
    if (!playing || e.button !== 0 || pointers.has(e.pointerId)) return;
    e.preventDefault();
    const button = e.target.closest('button');
    if (button === more) { expand(drawer.hidden); return; }
    if (button?.dataset.action === 'menu') {
      release();
      window.wlMenu();
      return;
    }
    const p = {x: e.clientX, y: e.clientY, button};
    if (button) {
      p.code = button.dataset.code;
      if (!p.code || [...pointers.values()].some(a => a.code === p.code)) return;
      p.type = 'key';
    } else {
      if (!drawer.hidden) { expand(false); return; }
      const r = pad.getBoundingClientRect();
      const isPad = pad.contains(e.target) ||
        (e.clientX < innerWidth * 0.39 && e.clientY > innerHeight * 0.42);
      p.type = isPad ? 'move' : 'look';
      if ([...pointers.values()].some(a => a.type === p.type)) return;
      if (isPad) {
        p.radius = r.width * 0.37;
        const x = r.left + r.width / 2, y = r.top + r.height / 2;
        if (Math.hypot(x - e.clientX, y - e.clientY) <= r.width / 2) {
          p.x = x;
          p.y = y;
        } else {
          pad.style.transform = 'translate(' + (p.x - x) + 'px,' + (p.y - y) + 'px)';
        }
      }
    }
    layer.setPointerCapture(e.pointerId);
    pointers.set(e.pointerId, p);
    if (p.type === 'move') {
      pad.classList.add('wt-active');
      move(p, e.clientX, e.clientY);
    }
    if (p.type === 'key') {
      button.classList.add('wt-active');
      if (drawer.contains(button)) expand(false);
      if (button === boost) {
        // Tap to latch acceleration for two-thumb play. Hold for a short burst.
        p.start = performance.now();
        p.latched = held.has(p.code);
        key(p.code, !p.latched);
      } else key(p.code, true);
    }
  }

  function drag(e) {
    const p = pointers.get(e.pointerId);
    if (!p) return;
    if (p.type === 'move') move(p, e.clientX, e.clientY);
    if (p.type === 'look') {
      const dx = e.clientX - p.x, dy = e.clientY - p.y;
      p.x = e.clientX;
      p.y = e.clientY;
      if (dx || dy) window.wlLook(dx, dy);
    }
  }

  function end(e) {
    const p = pointers.get(e.pointerId);
    if (!p) return;
    pointers.delete(e.pointerId);
    if (p.type === 'move') {
      pad.classList.remove('wt-active');
      pad.style.transform = stick.style.transform = '';
      moveKeys.forEach(code => key(code, false));
    } else if (p.type === 'key') {
      p.button.classList.remove('wt-active');
      if (p.button === boost && e.type === 'pointerup' && !p.latched &&
          performance.now() - p.start < 260) return;
      key(p.code, false);
    }
  }

  function release() {
    if (!layer) return;
    for (const pointerId of pointers.keys()) {
      end({pointerId});
      if (layer.hasPointerCapture(pointerId)) layer.releasePointerCapture(pointerId);
    }
    for (const code of held) key(code, false);
    expand(false);
  }

  function build() {
    layer = document.createElement('div');
    layer.id = 'wl-touch';
    layer.hidden = true;
    layer.innerHTML = `
      <div class="wt-toolbar">
        <button data-action="menu" aria-label="菜单或返回"><svg viewBox="0 0 24 24"><path d="M4 6h16M4 12h12M4 18h16"/></svg>菜单</button>
        <button data-action="more" aria-controls="wt-more" aria-expanded="false"><svg viewBox="0 0 24 24"><path d="m12 3 4 4-4 4-4-4ZM6 11l4 4-4 4-4-4Zm12 0 4 4-4 4-4-4Z"/></svg>更多</button>
      </div>
      <div id="wt-more" hidden>${options.map(([code, title]) =>
        '<button data-code="' + code + '">' + title + '</button>').join('')}</div>
      <div class="wt-pad" aria-label="移动摇杆">
        <svg viewBox="0 0 100 100"><path d="M45 10l5-5 5 5M45 90l5 5 5-5M10 45l-5 5 5 5M90 45l5 5-5 5"/></svg>
        <div class="wt-stick"></div>
      </div>
      <div class="wt-flight">
        <button data-code="KeyE">交互</button>
        <button data-code="ShiftLeft" aria-pressed="false" aria-label="轻触切换加速，长按临时加速"><svg viewBox="0 0 24 24"><path d="m5 19 7-6 7 6M5 11l7-6 7 6"/></svg>加速</button>
        <button data-code="Space" aria-label="上升或跳跃"><svg viewBox="0 0 24 24"><path d="M4 15l8-7 8 7"/></svg>上升</button>
        <button data-code="ControlLeft"><svg viewBox="0 0 24 24"><path d="M4 9l8 7 8-7"/></svg>下降</button>
        <button data-code="KeyF" aria-label="骑上或离开扫帚"><svg viewBox="0 0 32 32"><path d="m13 18 14-14M3 26c3-1 3-7 8-9l5 5c-2 5-7 6-13 4Zm6 0 4-4m-1-7 6 6"/></svg>扫帚</button>
      </div>`;
    document.body.appendChild(layer);
    pad = layer.querySelector('.wt-pad');
    stick = layer.querySelector('.wt-stick');
    drawer = layer.querySelector('#wt-more');
    more = layer.querySelector('[data-action="more"]');
    boost = layer.querySelector('[data-code="ShiftLeft"]');
    layer.addEventListener('pointerdown', press);
    layer.addEventListener('pointermove', drag);
    for (const type of ['pointerup', 'pointercancel', 'lostpointercapture']) {
      layer.addEventListener(type, end);
    }
    layer.addEventListener('contextmenu', e => e.preventDefault());
    for (const type of ['blur', 'pagehide', 'resize']) window.addEventListener(type, release);
    document.addEventListener('visibilitychange', () => { if (document.hidden) release(); });
  }

  function setPlaying(on) {
    if (!enabled || playing === Boolean(on)) return;
    if (!layer) build();
    playing = Boolean(on);
    if (!playing) release();
    layer.hidden = !playing;
  }

  window.WindTouch = {enabled, setPlaying, release};
})();
