// Dry contact, distant response and wall reflection from the game's fourth floor.
const sounds = [
  ['drain', 'hollow', 'hollow_air'],
  ['iron_tap', 'landing', 'landing_air'],
];
const labels = ['水管', '扶手'];

export function setupLanding(sound = () => true) {
  let context;
  let loading;
  const sources = new Set();
  const timers = new Set();
  let generation = 0;
  let reply = false;
  let held = false;
  let side = -1;
  let mode = 0;
  let beats = [];
  let pads, message, unmute;

  function prepare() {
    if (!window.AudioContext || !sound()) return;
    if (!context) context = new AudioContext();
    if (context.state === 'suspended') context.resume().catch(() => {});
    if (!loading) {
      loading = Promise.all(sounds.flat().map(async name => {
        const response = await fetch(new URL(`../sound/${name}.wav`, import.meta.url));
        if (!response.ok) throw Error(name);
        return context.decodeAudioData(await response.arrayBuffer());
      })).catch(() => {
        loading = null;
        return null;
      });
    }
  }

  async function play(contact, returning, extra) {
    if (!sound()) return;
    prepare();
    const ticket = generation;
    const clips = await loading;
    if (ticket !== generation || !sound()) return;
    if (!clips || context.state !== 'running') {
      message.textContent = '声音未就绪，点光圈重试';
      return;
    }
    const direction = contact ? 1 : -1;
    function hit(index, strength, pan, rate) {
      const voice = context.createBufferSource();
      const gain = context.createGain();
      const stereo = context.createStereoPanner();
      voice.buffer = clips[3 * contact + index];
      voice.playbackRate.value = rate;
      gain.gain.value = strength * (extra ? .54 : 1);
      stereo.pan.value = direction * pan;
      voice.connect(gain).connect(stereo).connect(context.destination);
      sources.add(voice);
      voice.onended = () => sources.delete(voice);
      voice.start();
    }
    if (mode !== 2) hit(returning ? 1 : 0, returning ? .35 : .48, .38, returning ? .963 : 1);
    if (mode !== 1) hit(2, mode === 2 ? .48 : .11, -.68, .98);
  }

  function clearTimers() {
    timers.forEach(id => clearTimeout(id));
    timers.clear();
  }

  function stop() {
    generation++;
    clearTimers();
    sources.forEach(voice => voice.stop());
    sources.clear();
    beats = [];
    held = reply = false;
    if (message?.isConnected) {
      message.textContent = '轻点光圈，敲一到三下';
      unmute.hidden = sound();
    }
  }

  function later(fn, delay) {
    const id = setTimeout(() => {
      timers.delete(id);
      fn();
    }, delay);
    timers.add(id);
  }

  function pulse(contact, returning, extra = false) {
    play(contact, returning, extra);
    const target = pads[contact].querySelector('i');
    const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
    target.animate([
      { opacity: 1, transform: 'scale(1)' },
      { opacity: 0, transform: reduced ? 'scale(1)' : 'scale(2.4)' },
    ], {duration: extra ? 820 : 560, easing: 'ease-out'});
  }

  // Echo on the original press intervals. The rail adds a softer final tap.
  function answer() {
    reply = true;
    message.textContent = '等一等，听回声';
    const times = beats.map(beat => 420 + beat - beats[0]);
    if (side === 1) times.push(times[times.length - 1] + 560);
    times.forEach((delay, i) => later(() => {
      const extra = i === beats.length;
      pulse(side, true, extra);
      message.textContent = extra ? '扶手又轻轻多敲了一下' : `${labels[side]}回了 ${i + 1} 下`;
    }, delay));
  }

  function press(contact) {
    if (held) return;
    if (side !== contact || reply || mode && beats.length === 3) stop();
    held = true;
    clearTimers();
    side = contact;
    beats.push(performance.now());
    message.textContent = `${labels[side]} · 第 ${beats.length} 下`;
    pulse(side, false);
  }

  function release() {
    if (!held) return;
    held = false;
    if (mode !== 0) {
      later(() => { beats = []; }, 840);
    } else if (beats.length === 3) answer();
    else later(answer, 840);
  }

  function mount(figure, photo) {
    figure.innerHTML = `
      <div class="at-picture at-stairs">${photo}
        ${labels.map(label => `<button type="button" class="at-pad">
          <i aria-hidden="true"></i><span>敲${label}</span>
        </button>`).join('')}
      </div>
      <figcaption>
        <span role="status"></span>
        <button class="at-listen" type="button">开启试听</button>
      </figcaption>`;
    message = figure.querySelector('[role="status"]');
    unmute = figure.querySelector('.at-listen');
    pads = figure.querySelectorAll('.at-pad');
    unmute.onclick = () => {
      window.dispatchEvent(new Event('sea:unmute'));
      unmute.hidden = sound();
      prepare();
    };
    pads.forEach((pad, i) => {
      pad.onpointerdown = e => {
        if (e.button !== 0 || !e.isPrimary) return;
        pad.setPointerCapture(e.pointerId);
        press(i);
      };
      pad.onpointerup = e => { if (e.isPrimary) release(); };
      pad.onpointercancel = e => { if (e.isPrimary) stop(); };
      pad.onclick = e => {
        if (!e.detail && !held) {
          press(i);
          release();
        }
      };
    });
    prepare();
  }

  window.addEventListener('sea:silence', stop);
  window.addEventListener('sea:unmute', () => {
    if (unmute?.isConnected) unmute.hidden = true;
  });
  document.addEventListener('visibilitychange', () => { if (document.hidden) stop(); });
  window.addEventListener('blur', stop);
  return {mount, stop, select(value) { mode = value; stop(); }};
}
