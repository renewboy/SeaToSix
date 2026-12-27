import { setupLanding } from './landing.js';

const asset = name => new URL(`./assets/${name}.webp`, import.meta.url).href;
const image = (name, alt) =>
  `<img loading="lazy" decoding="async" draggable="false" src="${asset(name)}" alt="${alt}">`;

const subjects = [
  {
    tab: '鲸影', motif: 4, title: '布缝里的鲸', floor: 2,
    options: [
      {
        label: '布面网格', before: 'mesh', after: 'whale',
        left: '布面网格', right: '透光的鲸影',
        alt: '晾衣巷里同一阵风吹起三张床单，鲸眼正好游进手帕。',
        body: '夹子固定住上沿，布面随风鼓起，底边翻了个卷。把红线往左拉，看看一头鲸怎样穿过三张床单和一方小手帕。',
      },
      {
        label: '棉布透光', before: 'cotton', after: 'whale',
        left: '逆光的棉布', right: '透光的鲸影',
        alt: '同一块逆光的棉布，鲸影透过布纹，绣线压在鲸影之上。',
        body: '把红线拉到鲸眼旁边。靠近布边，鲸的轮廓渐渐散开，红鱼的针脚依然清楚。手帕搭住两边，光才会透过缝隙。',
      },
    ],
  },
  {
    tab: '小城', motif: 25, title: '一扇窗，一户人家', floor: 2,
    options: [
      {
        label: '街巷', before: 'clay', after: 'lane',
        left: '建筑白模', right: '黄昏的晾衣巷',
        alt: '从半空看向海湾，两边的住宅错落排列，窗口逐一染上夕阳。',
        body: '沿街望过去，阳台一进一退，栏杆也各有各的样子。再给窗框刷上青漆，挂起 22 件衣服，夹好 44 只夹子，风就有了去处。',
      },
      {
        label: '阳台', before: 'ledge', after: 'flowers',
        left: '空花台', right: '花叶和投影',
        alt: '三角梅和雏菊摆上同一扇窗前的花台，阳光穿过花叶。',
        body: '三角梅从陶盆里探出头，旁边的小雏菊盛在蓝白瓷盆里。把红线来回拉一拉，留意盆底那一圈影子，还有垂过栏杆的嫩叶。',
      },
    ],
  },
  {
    tab: '角色', motif: 20, title: '外婆的手',
    options: [
      {
        label: '提起布角', lift: true,
        alt: '外婆穿着碎花衫，床单的角捏在她的拇指和食指之间。',
        body: '拖动红线，慢慢提起床单。盯着手指间那一小撮布看，无论手抬多高，弯折的那道青色针脚都要稳稳留在指尖。',
      },
      {
        label: '看指尖', still: 'grip', caption: '六楼 · 从床边看',
        alt: '从床边看，外婆两根手指捏住一角，布边在指腹下打了个褶。',
        body: '从床边望过去，拇指和食指之间刚好留出一道缝，床单从这里垂下来。为了看清她有没有捏稳，程序逐帧比对指腹和布角的位置，检查了 3,840 组姿态。',
      },
      {
        label: '角色图与模型', spoiler: true, left: '全身参考图', right: '三维模型',
        before: 'reference', after: 'model',
        alt: '外婆的正面全身参考图与侧转的三维角色，银发、蓝色碎花衫、布鞋。',
        body: '从一张全身参考图出发，Tripo 生成了外婆的三维模型。衣袖、手臂、双手和身体一共 21 个部件，共用一副骨架。她一抬手，袖口也跟着动。',
      },
    ],
  },
  {
    tab: '回声', motif: 13, title: '谁多敲了一下？', floor: 4,
    landing: true,
    options: [
      {
        label: '合起来听',
        body: '点点画里的水管或扶手，连敲一到三下，再等一等。听听哪一边照着你的节奏敲了回来，又在最后轻轻多敲了一下。',
      },
      {
        label: '只听敲击',
        body: '关掉墙面反射和回敲，再试试两边。空水管亮一点，尾音长。铁扶手结实，声音收得快。',
      },
      {
        label: '只听反射',
        body: '这一次，只听对面墙上散回来的声音。点左边，留意右耳的余音。换到右边，声音也跟着换了方向。',
      },
    ],
  },
  {
    tab: '创作', motif: 35, title: '从一句话到一个世界',
    options: [
      {
        label: '提问', still: 'quay', caption: '从晾衣巷望向海湾',
        alt: '穿过旧楼之间的晾衣绳，海面上漂着帆船，远处的山脊笼在夕光中。',
        quote: '一路上不断给玩家带来意想不到的视觉奇观',
        body: '创作者把这个问题交给 AI。游戏里，一条晾衣巷能游过鲸，一碗汤也能让小船出海。',
      },
      {
        label: '审图', left: '巷子西侧', right: '巷子东侧', before: 'pipe', after: 'riser',
        alt: '西侧浅色落水管和东侧深色落水管的近照，管卡、墙钉和老化痕迹各有不同。',
        quote: '水管太干净、太新，要有些做旧质感，但是不要弄得很破烂，而且不要每一根都一样，要有一些区分度。',
        body: '把镜头推到管卡跟前，就能对照日晒后的漆面。巷里有 15 根落水管、15 种漆色、151 个管卡。',
      },
      {
        label: '核对', still: 'flowers', caption: '窗前花台 · 近景',
        alt: '花盆的底座贴着阳台，枝条从盆里的泥土伸出。',
        body: '花盆放稳了吗？根有没有扎进土里？沿街有 45 盆花，检查程序逐一量过 184 处根部，最浅的一处也埋进土里约 3.8 毫米。',
      },
    ],
  },
];

function caption(left, right) {
  return `<figcaption><span>${left}</span>${right ? `<span>${right}</span>` : ''}</figcaption>`;
}

function plate(option) {
  const {before, after, left, right, alt, still} = option;
  if (option.lift) {
    return `<div class="at-picture at-lift">${image('lift', alt)}</div>
      <figcaption><span>放低</span><input aria-label="外婆抬手的高度" type="range" min="0" max="11" value="0"><span>提起</span></figcaption>`;
  }
  if (still) {
    return `<div class="at-picture">${image(still, alt)}</div>${caption(option.caption)}`;
  }
  if (option.spoiler || before === 'pipe') {
    return `<div role="img" aria-label="${alt}" class="at-picture at-pair ${option.spoiler ? 'at-model' : ''}">
      ${image(before, '')}${image(after, '')}
    </div>${caption(left, right)}`;
  }
  return `<div class="at-picture at-compare">
      ${image(after, alt)}${image(before, '')}
      <span class="at-needle" aria-hidden="true"><i></i></span>
      <input type="range" min="0" max="100" value="36" aria-label="拖动红线，对照${left}和${right}">
    </div>${caption(left, right)}`;
}

function comparison(input, option) {
  function move() {
    const {left, right} = option;
    const position = input.valueAsNumber;
    if (option.lift) {
      const frames = input.closest('figure').querySelector('img');
      frames.style.left = `-${position % 4 * 100}%`;
      frames.style.top = `-${Math.floor(position / 4) * 100}%`;
      input.setAttribute('aria-valuetext', `抬手 ${Math.round(position / 11 * 100)}%`);
      return;
    }
    input.parentNode.style.setProperty('--split', `${position}%`);
    input.setAttribute('aria-valuetext', `${left} ${position}%，${right} ${100 - position}%`);
  }
  input.addEventListener('input', move);
  move();
}

export function initAtelier(root, {playFilm, sound} = {}) {
  root.classList.add('at-workshop');
  root.setAttribute('aria-labelledby', 'at-title');
  root.innerHTML = `
    <div class="at-sheet">
      <div class="at-head">
        <h2 id="at-title">幕后工作室</h2>
        <div class="at-tabs" role="tablist" aria-label="制作专题">
          ${subjects.map(({tab, motif}, i) =>
            `<button type="button" role="tab" aria-controls="at-panel" id="at-tab-${i}">
              ${image('sewn' + motif, '')}${tab}
            </button>`).join('')}
        </div>
      </div>
      <div id="at-panel" role="tabpanel"></div>
    </div>`;
  const tabs = [...root.querySelectorAll('[role="tab"]')];
  const panel = root.querySelector('#at-panel');
  const landing = setupLanding(sound);

  function select(index) {
    landing.stop();
    const subject = subjects[index];
    tabs.forEach((tab, i) => {
      tab.tabIndex = i === index ? 0 : -1;
      tab.setAttribute('aria-selected', i === index);
    });
    panel.setAttribute('aria-labelledby', tabs[index].id);
    panel.innerHTML = `
      <figure class="at-scene"></figure>
      <div class="at-story">
        <h3>${subject.title}</h3>
        <div class="at-options" role="group" aria-label="${subject.tab}细节">
          ${subject.options.map(option => `<button type="button">${option.label}${
            option.spoiler ? '<small>含剧透</small>' : ''}</button>`).join('')}
        </div>
        <div class="at-notes" aria-live="polite"></div>
        ${subject.floor && playFilm ? '<button class="at-film" type="button">看游戏片段</button>' : ''}
      </div>`;
    const choices = [...panel.querySelectorAll('.at-options button')];
    const figure = panel.querySelector('figure');
    figure.addEventListener('error', event => {
      if (!(event.target instanceof HTMLImageElement) || figure.querySelector('.at-retry')) return;
      const retry = document.createElement('div');
      retry.className = 'at-retry';
      retry.innerHTML = '<button type="button">画面未载入，点击重试</button>';
      retry.firstChild.onclick = () => {
        retry.remove();
        for (const img of figure.querySelectorAll('img')) {
          if (img.complete && !img.naturalWidth) img.src = img.src;
        }
      };
      figure.append(retry);
    }, true);
    const story = panel.querySelector('.at-notes');
    const film = panel.querySelector('.at-film');
    if (film) film.onclick = () => {
      landing.stop();
      playFilm(subject.floor);
    };
    if (subject.landing) landing.mount(figure, image('landing', '四楼的螺旋楼梯，两处敲击点分列两边。'));

    function detail(active) {
      const option = subject.options[active];
      choices.forEach((choice, i) => choice.setAttribute('aria-pressed', i === active));
      if (subject.landing) {
        landing.select(active);
      } else {
        figure.innerHTML = plate(option);
        const range = figure.querySelector('input');
        if (range) comparison(range, option);
      }
      story.innerHTML = `${option.quote ? `<blockquote>“${option.quote}”</blockquote>` : ''}<p>${option.body}</p>`;
    }
    choices.forEach((button, i) => {
      button.onclick = () => {
        if (button.getAttribute('aria-pressed') !== 'true') detail(i);
      };
    });
    detail(0);
  }

  tabs.forEach((tab, index) => {
    tab.onclick = () => {
      if (tab.getAttribute('aria-selected') !== 'true') select(index);
    };
    tab.onkeydown = event => {
      const keys = {ArrowLeft: index - 1, ArrowRight: index + 1, Home: 0, End: tabs.length - 1};
      if (!(event.key in keys)) return;
      event.preventDefault();
      const next = (keys[event.key] + tabs.length) % tabs.length;
      select(next);
      tabs[next].focus();
    };
  });
  select(0);
}
