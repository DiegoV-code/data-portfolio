/* Animazioni e interazioni. Senza JavaScript la pagina resta leggibile: gli stili che nascondono stanno sotto .js */
(() => {
  "use strict";

  gsap.registerPlugin(ScrollTrigger, SplitText);

  const $ = (selector, root = document) => root.querySelector(selector);
  const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
  const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const clamp = value => Math.min(1, Math.max(0, value));

  /* ---------- Racconto: gli ordini come punti ---------- */

  function story() {
    const PER_DOT = 20;                                  // ordini per punto, nelle prime tre scene
    const COLORS = ["#cdd5ff", "#ffc632", "#ffffff"];    // puntuale, in ritardo, eccezione (cerchio vuoto)
    const MONTH_GAP = 1.7;                               // spazio tra i mesi, in punti

    const section = $(".story"), stage = $(".stage"), canvas = $("canvas"), tip = $(".tip");
    const copies = $$(".step .copy"), keys = $$(".key");
    const ctx = canvas.getContext("2d");

    // I numeri arrivano dalla tabella della pagina, la stessa che leggono gli screen reader
    const months = $$("#ordini tbody tr").map(row => {
      const [name, ...values] = [...row.cells].map(cell => cell.textContent);
      const [all, late, odd] = values.map(v => +v.replace(/\D/g, ""));
      return { name, all, late, odd };
    });

    // Da ordini a punti, con i resti più grandi: la somma dei mesi torna con il totale
    const toDots = values => {
      const exact = values.map(v => v / PER_DOT), dots = exact.map(Math.floor);
      const missing = Math.round(exact.reduce((a, b) => a + b)) - dots.reduce((a, b) => a + b);
      exact.map((v, i) => [v - dots[i], i]).sort((a, b) => b[0] - a[0]).slice(0, missing).forEach(([, i]) => dots[i]++);
      return dots;
    };
    const lateDots = toDots(months.map(m => m.late));
    const okDots = toDots(months.map(m => m.all - m.late));

    // Generatore con seme fisso: la nuvola è disordinata, ma sempre nello stesso modo
    const generator = seed => () => {
      seed = seed + 0x6D2B79F5 | 0;
      let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
      t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
      return ((t ^ t >>> 14) >>> 0) / 4294967296;
    };

    // Prima i puntuali, poi i singoli ordini in ritardo: finché non servono stanno uno sull'altro nel loro punto
    const dots = [], trait = generator(3);
    months.forEach((m, month) => {
      for (let k = 0; k < okDots[month]; k++) dots.push({ month, slot: lateDots[month] + k });
    });
    months.forEach((m, month) => {
      for (let k = 0; k < m.late; k++) {
        dots.push({ month, late: true, slot: k % lateDots[month], twin: k >= lateDots[month], odd: m.odd && k === m.late >> 1 });
      }
    });
    dots.forEach(d => { d.depth = trait() ** 2.2; d.luck = trait(); d.phase = trait() * 6.28; d.bend = (trait() - .5) * .36; });

    const count = dots.length, floats = () => new Float32Array(count);
    const now = { x: floats(), y: floats(), r: floats(), a: floats(), c: new Uint8Array(count) };
    const from = { x: floats(), y: floats(), r: floats(), a: floats(), c: new Uint8Array(count) };
    const wait = floats(), last = floats();
    const glide = gsap.parseEase("power3.inOut"), burst = gsap.parseEase("expo.out");

    let scenes = [], chart = null, width = 0, height = 0, wide = false;
    let scene = -1, before = -1, clock = 0, total = 0, seen = true;
    let cloud = 1, labels = 0, focus = 0, month = -1;
    const pointer = { x: 0, y: 0, on: 0, want: 0 };

    /* Posizioni dei punti in ogni scena, ricalcolate quando cambia la misura dello schermo */

    function measure() {
      const box = stage.getBoundingClientRect(), page = section.getBoundingClientRect();
      const ratio = Math.min(2, devicePixelRatio || 1);
      width = box.width; height = box.height;
      wide = getComputedStyle(document.documentElement).getPropertyValue("--wide").trim() === "1";
      canvas.width = Math.round(width * ratio); canvas.height = Math.round(height * ratio);
      ctx.setTransform(ratio, 0, 0, ratio, 0, 0);

      const plot = $(".plot").getBoundingClientRect();
      const area = { x: plot.left - box.left, y: plot.top - box.top, w: plot.width, h: plot.height };
      const around = (el, origin, gap) => {
        const r = el.getBoundingClientRect();
        return { l: r.left - box.left - gap, r: r.right - box.left + gap, t: r.top - origin - gap, b: r.bottom - origin + gap };
      };
      const first = columns(area);
      scenes = [
        scatter([around(keys[0], box.top, 24), ...(wide ? $$(".hero h1, .hero .copy > p").map(el => around(el, page.top, 30)) : [])]),
        first,
        { ...first, a: first.a.map((a, i) => dots[i].late ? 1 : .4), c: first.c.map((c, i) => dots[i].late ? 1 : 0) },
        singles(area, first),
      ];
    }

    function scatter(avoid) {
      const random = generator(11), normal = () => (random() + random() + random() + random() - 2) * 1.2;
      const heaps = wide ? [[.8, .42, .12, .2], [.94, .7, .08, .18], [.7, .82, .1, .1], [.88, .2, .1, .09]]
                         : [[.28, .5, .2, .2], [.74, .4, .2, .18], [.55, .74, .28, .1]];
      const edge = wide ? Math.max(...avoid.slice(1).map(a => a.r)) - 40 : -width;
      const spot = () => {
        for (let tries = 0; tries < 80; tries++) {
          const h = heaps[random() * heaps.length | 0], heaped = random() < .55;
          const x = (heaped ? h[0] + normal() * h[2] : random() * 1.04 - .02) * width;
          const y = (heaped ? h[1] + normal() * h[3] : random() * 1.04 - .02) * height;
          if (y < 72 || avoid.some(a => x > a.l && x < a.r && y > a.t && y < a.b)) continue;
          if (random() > .1 + .9 * clamp((x - edge) / (width * .24))) continue;
          return [x, y];
        }
        return [width * .75, height * .5];
      };
      const out = blank(), size = wide ? 1 : .72, home = {};
      dots.forEach((d, i) => {
        const key = d.late && d.month * 100 + d.slot;
        const [x, y] = d.twin ? home[key] : spot();
        if (d.late) home[key] = [x, y];
        const depth = d.twin ? 0 : d.depth;
        out.x[i] = x; out.y[i] = y; out.r[i] = (1.7 + 5.6 * depth) * size; out.a[i] = .42 + .58 * depth;
      });
      return out;
    }

    function columns(area) {
      const tallest = Math.max(...okDots.map((n, i) => n + lateDots[i]));
      let unit = 0, across = 0;
      for (let k = 2; k <= 8; k++) {
        const u = Math.min(area.w / (12 * k + 11 * MONTH_GAP), (area.h - 30) / Math.ceil(tallest / k));
        if (u > unit) { unit = u; across = k; }
      }
      const pitch = (across + MONTH_GAP) * unit, w = pitch * 12 - MONTH_GAP * unit, h = Math.ceil(tallest / across) * unit;
      const left = area.x + (area.w - w) / 2, base = area.y + (area.h - 30 + h) / 2;
      chart = { left, base, pitch, unit, across, w, h, top: base - h };
      const room = area.x + area.w - left;
      caption(1, left, base + 42, room); caption(2, left, base + 42, room);

      const out = blank();
      dots.forEach((d, i) => {
        out.x[i] = left + d.month * pitch + (d.slot % across + .5) * unit;
        out.y[i] = base - (Math.floor(d.slot / across) + .5) * unit;
        out.r[i] = unit * .37; out.a[i] = .95;
      });
      return out;
    }

    function singles(area, first) {
      const shapes = [[46, 28], [28, 46], [56, 23], [23, 56]];      // 1.288 ordini riempiono un rettangolo esatto
      const fit = ([c, r]) => Math.min(area.w / c, (area.h - 10) / r);
      const [cols, rows] = shapes.reduce((a, b) => fit(b) > fit(a) ? b : a), unit = fit([cols, rows]);
      const left = area.x + (area.w - cols * unit) / 2, top = area.y + (area.h - 10 - rows * unit) / 2;
      caption(3, left, top + rows * unit + 14, area.x + area.w - left);

      const out = blank();
      let j = 0;
      dots.forEach((d, i) => {
        if (d.late) {
          out.x[i] = left + (Math.floor(j / rows) + .5) * unit;
          out.y[i] = top + (j % rows + .5) * unit;
          out.r[i] = unit * (d.odd ? .56 : .34); out.a[i] = 1; out.c[i] = d.odd ? 2 : 1;
          j++;
        } else {
          out.x[i] = first.x[i]; out.y[i] = first.y[i] + height * (.25 + .5 * d.luck);
          out.r[i] = first.r[i]; out.a[i] = 0;
        }
      });
      return out;
    }

    const blank = () => ({ x: floats(), y: floats(), r: floats(), a: floats(), c: new Uint8Array(count) });
    const caption = (i, x, y, w) => {
      keys[i].style.setProperty("--x", `${x}px`); keys[i].style.setProperty("--y", `${y}px`); keys[i].style.setProperty("--w", `${w}px`);
    };

    /* Passaggio da una scena all'altra: ogni punto parte da dove si trova, anche a metà strada */

    function go(next, instant) {
      before = scene; scene = next;
      for (const k of ["x", "y", "r", "a", "c"]) from[k].set(now[k]);
      total = 0;
      dots.forEach((d, i) => {
        let w = d.luck * .35, l = .95;
        if (before < 0) { w = d.luck * .25; l = 1.7; }
        else if (next === 1 && before === 0) { w = d.month * .05 + d.luck * .3; l = 1; }
        else if (next === 2 && before === 1) { w = d.late ? .15 + d.month * .06 : 0; l = .55; }
        else if (next === 3) { w = d.late ? .3 + d.luck * .4 : d.luck * .2; l = d.late ? 1.05 : .55; }
        else if (before === 3) { w = d.late ? d.luck * .3 : .35 + d.luck * .3; l = .8; }
        wait[i] = w; last[i] = l; total = Math.max(total, w + l);
      });
      clock = instant || calm ? total : 0;
      if (scene !== 1 && scene !== 2) hover(-1);
      keys.forEach((key, i) => key.classList.toggle("on", i === scene));
      copies.forEach((copy, i) => copy.parentNode.classList.toggle("on", i === scene - 1));
      draw(gsap.ticker.time);
    }

    function draw(time) {
      const to = scenes[scene], done = clock >= total, ease = before < 0 ? burst : glide;
      ctx.clearRect(0, 0, width, height);
      let fill = -1;
      const dot = (x, y, r, a, c) => {
        ctx.globalAlpha = a;
        ctx.beginPath();
        if (c === 2) {
          ctx.arc(x, y, r * .78, 0, 6.2832);
          ctx.strokeStyle = COLORS[2]; ctx.lineWidth = r * .44; ctx.stroke();
          return;
        }
        if (c !== fill) ctx.fillStyle = COLORS[fill = c];
        ctx.arc(x, y, r, 0, 6.2832);
        ctx.fill();
      };

      for (let i = 0; i < count; i++) {
        const d = dots[i], k = done ? 1 : clamp((clock - wait[i]) / last[i]), e = k === 1 ? 1 : ease(k);
        const dx = to.x[i] - from.x[i], dy = to.y[i] - from.y[i];
        let x = from.x[i] + dx * e, y = from.y[i] + dy * e, r = from.r[i] + (to.r[i] - from.r[i]) * e, a = from.a[i] + (to.a[i] - from.a[i]) * e;
        if (k > 0 && k < 1) {
          const bow = Math.sin(Math.PI * e) * d.bend;
          x -= dy * bow; y += dx * bow;
        }
        now.x[i] = x; now.y[i] = y; now.r[i] = r; now.a[i] = a; now.c[i] = k > .5 ? to.c[i] : from.c[i];
        if (a < .01 || (d.twin && k === 1 && scene < 3)) continue;

        if (cloud > .005) {                              // deriva lenta e reazione al puntatore
          const reach = 6 + 16 * d.depth;
          x += Math.sin(time * .33 + d.phase) * reach * cloud;
          y += Math.cos(time * .27 + d.phase * 1.7) * reach * cloud;
          if (pointer.on > .01) {
            const px = x - pointer.x, py = y - pointer.y, far = Math.hypot(px, py) || 1;
            if (far < 150) { const push = (1 - far / 150) ** 2 * 60 * pointer.on * cloud; x += px / far * push; y += py / far * push; }
          }
        }
        if (d.late && scene === 2 && before === 1 && k > 0 && k < 1) r *= 1 + .5 * Math.sin(Math.PI * k);
        if (focus > .01 && d.month !== month) a *= 1 - .65 * focus;
        const c0 = from.c[i], c1 = to.c[i];
        if (c0 !== c1 && k < 1) { if (k < 1) dot(x, y, r, a * (1 - k), c0); if (k > 0) dot(x, y, r, a * k, c1); }
        else dot(x, y, r, a, c1);
      }

      if (labels > .01) {
        ctx.fillStyle = "#fff"; ctx.textAlign = "center";
        ctx.font = `550 ${chart.pitch < 34 ? 10.5 : 13}px "Mona Sans", sans-serif`;
        months.forEach((m, i) => {
          ctx.globalAlpha = labels * (focus > .01 && i !== month ? 1 - .5 * focus : 1);
          ctx.fillText(m.name, chart.left + i * chart.pitch + chart.across * chart.unit / 2, chart.base + 22);
        });
      }
      ctx.globalAlpha = 1;
    }

    // Un fotogramma si disegna solo se qualcosa si muove
    function tick(time, delta) {
      if (!seen || scene < 0) return;
      const step = Math.min(delta, 50) / 1000, near = (value, goal, speed) => Math.abs(goal - value) < .004 ? goal : value + (goal - value) * Math.min(1, step * speed);
      const old = [cloud, labels, focus, pointer.on].join();
      cloud = near(cloud, scene === 0 && !calm ? 1 : 0, 5);
      labels = near(labels, (scene === 1 && (before !== 0 || clock > 1)) || scene === 2 ? 1 : 0, calm ? 60 : 5);
      focus = near(focus, month >= 0 && tip.classList.contains("on") ? 1 : 0, 14);
      pointer.on = near(pointer.on, pointer.want, 6);
      const moving = clock < total;
      if (moving) clock += step;
      if (moving || (scene === 0 && !calm) || old !== [cloud, labels, focus, pointer.on].join()) draw(time);
    }

    /* Passando su un mese si leggono i suoi numeri */

    function hover(i) {
      if (i < 0) { tip.classList.remove("on"); return; }
      const m = months[i], [all, late] = tip.dataset.words.split("|"), text = n => n.toLocaleString(document.documentElement.lang);
      month = i;
      tip.innerHTML = `<b>${m.name}</b><br>${$$("#ordini tbody tr")[i].cells[1].textContent} ${all}<br>${text(m.late)} ${late}`;
      const x = chart.left + i * chart.pitch + chart.across * chart.unit / 2, half = tip.offsetWidth / 2 + 8;
      tip.style.transform = `translate(${Math.min(width - half, Math.max(half, x)) - tip.offsetWidth / 2}px, ${Math.max(8, chart.top - tip.offsetHeight - 12)}px)`;
      tip.classList.add("on");
    }

    let leaving = 0;
    function point(event) {
      if (event.pointerType === "touch" && event.type !== "click") return;      // un dito che scorre non chiede numeri
      clearTimeout(leaving);
      if (event.pointerType === "touch") leaving = setTimeout(() => hover(-1), 2600);
      const box = stage.getBoundingClientRect(), x = event.clientX - box.left, y = event.clientY - box.top;
      pointer.x = x; pointer.y = y; pointer.want = event.pointerType === "mouse" ? 1 : 0;
      if (scene !== 1 && scene !== 2) return;
      const i = Math.floor((x - chart.left + MONTH_GAP * chart.unit / 2) / chart.pitch);
      hover(i >= 0 && i < 12 && y > chart.top - 30 && y < chart.base + 34 ? i : -1);
    }
    section.addEventListener("pointermove", point);
    section.addEventListener("click", point);
    section.addEventListener("pointerleave", event => { if (event.pointerType !== "touch") { pointer.want = 0; hover(-1); } });

    /* Avvio: i punti esplodono dal centro della nuvola, poi segue lo scorrimento */

    function pick() {
      const line = innerHeight * (wide ? .66 : .9);
      let i = copies.length;
      while (i && copies[i - 1].getBoundingClientRect().top > line) i--;
      if (i !== scene) go(i, scene < 0 && i > 0);
    }

    measure();
    now.x.fill(width * (wide ? .74 : .5)); now.y.fill(height * (wide ? .46 : .55)); now.r.fill(1);
    gsap.ticker.add(tick);
    ScrollTrigger.create({ trigger: section, start: "top bottom", end: "bottom top", onUpdate: pick });
    new IntersectionObserver(([entry]) => { seen = entry.isIntersecting; }).observe(stage);

    let ready = false;
    new ResizeObserver(() => {
      if (!ready || (stage.offsetWidth === Math.round(width) && stage.offsetHeight === Math.round(height))) return;
      measure(); go(scene, true); hover(-1);
    }).observe(stage);

    return () => { measure(); pick(); ready = true; };    // da chiamare a caratteri pronti: le misure dipendono dal testo
  }

  /* ---------- Titolo ---------- */

  function headline() {
    if (calm || scrollY > innerHeight / 2) return;
    const split = SplitText.create(".hero h1", { type: "lines", mask: "lines", linesClass: "line" });
    const show = gsap.timeline({ onComplete: () => split.revert() })
      .from(split.lines, { yPercent: 115, duration: 1.05, stagger: .09, ease: "power4.out" })
      .from(".hero .copy > p", { opacity: 0, y: 14, duration: .7, stagger: .1, ease: "power2.out", clearProps: "all" }, .45);
    setTimeout(() => { if (show.progress() < 1) show.progress(1); }, 2400);      // telefono lento: il titolo non può farsi aspettare
  }

  /* ---------- Testata ---------- */

  function header() {
    const top = $(".top"), blue = $(".story");
    let end = 0;                                         // dove finisce il racconto: fin lì la barra resta blu
    const update = self => {
      top.classList.toggle("solid", self.scroll() > innerHeight * .5);
      top.classList.toggle("deep", self.scroll() < end);
      top.classList.toggle("away", self.direction > 0 && self.scroll() > 120);
    };
    ScrollTrigger.create({ start: 0, end: "max", onUpdate: update, onRefresh: self => { end = blue.offsetTop + blue.offsetHeight - top.offsetHeight; update(self); } });
  }

  function menu() {
    const top = $(".top"), button = $(".burger"), nav = $("#menu"), rest = $$("main, .end");
    const toggle = open => {
      top.classList.toggle("open", open);
      button.setAttribute("aria-expanded", open);
      document.documentElement.classList.toggle("still", open);
      rest.forEach(el => { el.inert = open; });
    };
    button.addEventListener("click", () => toggle(!top.classList.contains("open")));
    nav.addEventListener("click", event => { if (event.target.closest("a")) toggle(false); });
    addEventListener("keydown", event => {
      if (event.key === "Escape" && top.classList.contains("open")) { toggle(false); button.focus(); }
    });
    matchMedia("(min-width: 48rem)").addEventListener("change", () => toggle(false));
  }

  /* ---------- Report da sfogliare ---------- */

  const phone = matchMedia("(max-width: 47.99rem) and (orientation: portrait)");

  function gallery(root) {
    const list = $(".tabs", root), tabs = $$("[role=tab]", list), panels = $$(".panel", root), strip = $(".panels", root);
    const line = document.createElement("span");
    line.className = "line"; line.setAttribute("aria-hidden", "true");
    list.prepend(line);
    let current = 0, running = null;

    const mark = duration => {
      const t = tabs[current];
      gsap.to(line, { x: t.offsetLeft, y: t.offsetTop + t.offsetHeight - 3, width: t.offsetWidth, duration: calm ? 0 : duration, ease: "power3.inOut" });
    };

    function select(i) {
      tabs[current].setAttribute("aria-selected", "false"); tabs[current].tabIndex = -1;
      tabs[i].setAttribute("aria-selected", "true"); tabs[i].tabIndex = 0;
      current = i;
      mark(.45);
    }

    // Sul telefono le pagine sono affiancate e si sfogliano con il dito: qui basta scorrere fino a quella giusta
    const place = i => panels[i].offsetLeft - panels[0].offsetLeft;
    const slide = (i, smooth) => strip.scrollTo({ left: place(i), behavior: smooth && !calm ? "smooth" : "instant" });
    strip.addEventListener("scroll", () => {
      if (!phone.matches) return;
      const i = Math.max(0, Math.min(tabs.length - 1, Math.round(strip.scrollLeft / place(1))));
      if (i === current) return;
      panels[current].classList.remove("on"); panels[i].classList.add("on");
      select(i);
    }, { passive: true });
    phone.addEventListener("change", () => { if (running) running.progress(1); if (phone.matches) slide(current); });

    function open(i) {
      if (i === current) return;
      if (phone.matches) return slide(i, true);
      if (running) running.progress(1);
      const side = i > current ? 1 : -1, old = panels[current], next = panels[i];
      select(i);
      list.scrollTo({ left: tabs[i].offsetLeft - (list.clientWidth - tabs[i].offsetWidth) / 2, behavior: calm ? "auto" : "smooth" });
      next.classList.add("on");
      const finish = () => { old.classList.remove("on"); gsap.set([old, next, ...$$(".finding, .shot", old), ...$$(".finding, .shot", next)], { clearProps: "all" }); running = null; };
      if (calm) return finish();
      const hidden = side > 0 ? "inset(-5rem 0% -8rem 100%)" : "inset(-5rem 100% -8rem 0%)";
      running = gsap.timeline({ onComplete: finish })
        .set(next, { zIndex: 1 })
        .to($(".finding", old), { opacity: 0, duration: .15 }, 0)
        .fromTo($(".finding", next), { opacity: 0, x: 24 * side }, { opacity: 1, x: 0, duration: .45, ease: "power2.out" }, .12)
        .fromTo($(".shot", next), { clipPath: hidden }, { clipPath: "inset(-5rem 0% -8rem 0%)", duration: .65, ease: "power3.inOut" }, 0)
        .to($(".shot", old), { x: -28 * side, duration: .65, ease: "power3.inOut" }, 0);
    }

    tabs.forEach((tab, i) => tab.addEventListener("click", () => open(i)));
    list.addEventListener("keydown", event => {
      const n = tabs.length, goal = { ArrowRight: (current + 1) % n, ArrowLeft: (current + n - 1) % n, Home: 0, End: n - 1 }[event.key];
      if (goal === undefined) return;
      event.preventDefault(); open(goal); tabs[goal].focus({ preventScroll: true });
    });
    new ResizeObserver(() => mark(0)).observe(list);
  }

  // Immagine a tutto schermo: cresce dal punto in cui si trova, dove il browser lo sa fare
  function zoom() {
    const dialog = $(".zoom"), large = $("img", dialog);
    let small = null;
    const swap = (change, a, b) => {
      if (calm || !document.startViewTransition) return change();
      a.style.viewTransitionName = "shot";
      const transition = document.startViewTransition(() => { a.style.viewTransitionName = ""; change(); b.style.viewTransitionName = "shot"; });
      transition.ready.catch(() => {});                  // saltata perché ne è partita un'altra: va bene così
      transition.finished.finally(() => { b.style.viewTransitionName = ""; });
    };
    $$(".shot").forEach(link => link.addEventListener("click", event => {
      if (event.ctrlKey || event.metaKey || event.shiftKey) return;
      event.preventDefault();
      small = $("img", link);
      swap(() => { large.src = link.href; large.alt = small.alt; dialog.setAttribute("aria-label", small.alt); dialog.showModal(); }, small, large);
    }));
    const close = () => swap(() => dialog.close(), large, small);
    $("button", dialog).addEventListener("click", close);
    dialog.addEventListener("cancel", event => { event.preventDefault(); close(); });
    dialog.addEventListener("click", event => { if (event.target !== large) close(); });
  }

  /* ---------- Card da scorrere ---------- */

  function rail(strip) {
    const cards = $$(".card", strip), arrows = $(".arrows", strip.parentElement), [back, next] = $$("button", arrows);
    const end = cards[cards.length - 1], far = () => Math.max(0, end.offsetLeft + end.offsetWidth + cards[0].offsetLeft - strip.clientWidth), pitch = () => cards[1].offsetLeft - cards[0].offsetLeft;
    const go = left => strip.scrollTo({ left: Math.round(left / pitch()) * pitch(), behavior: calm ? "instant" : "smooth" });
    const step = side => go(strip.scrollLeft + side * pitch() * Math.max(1, Math.floor((strip.clientWidth - 2 * cards[0].offsetLeft) / pitch())));

    const update = () => {
      arrows.hidden = far() < 2;
      strip.classList.toggle("long", far() > 1);
      back.setAttribute("aria-disabled", strip.scrollLeft < 2);
      next.setAttribute("aria-disabled", strip.scrollLeft > far() - 2);
    };
    back.addEventListener("click", () => step(-1));
    next.addEventListener("click", () => step(1));
    strip.addEventListener("scroll", update, { passive: true });
    new ResizeObserver(update).observe(strip);

    // Con il mouse si trascina; lasciando, si ferma sulla card più vicina
    let from = null, speed = 0, last = 0;
    strip.addEventListener("mousedown", event => { if (event.button === 0) event.preventDefault(); });
    strip.addEventListener("pointerdown", event => {
      if (event.pointerType !== "mouse" || event.button !== 0 || far() < 2) return;
      from = { x: event.clientX, left: strip.scrollLeft }; speed = 0; last = event.clientX;
      strip.setPointerCapture(event.pointerId); strip.classList.add("drag");
    });
    strip.addEventListener("pointermove", event => {
      if (!from) return;
      strip.scrollLeft = from.left + from.x - event.clientX;
      speed = .6 * speed + .4 * (last - event.clientX); last = event.clientX;
    });
    const drop = event => {
      if (!from) return;
      strip.classList.remove("drag");
      if (Math.abs(from.x - event.clientX) > 4) go(strip.scrollLeft + speed * 14);
      from = null;
    };
    strip.addEventListener("pointerup", drop);
    strip.addEventListener("pointercancel", drop);
  }

  /* ---------- Dettagli ---------- */

  function details() {
    const enter = (selector, start) => $$(selector).forEach(el => ScrollTrigger.create({ trigger: el, start, once: true, onEnter: () => el.classList.add("in") }));
    enter(".panels, .checks", "top 62%");
    enter(".rail", "top 90%");

    // I disegni si compongono quando si vedono, anche quelli che arrivano scorrendo le card
    const seen = new IntersectionObserver(entries => entries.forEach(({ isIntersecting, target }) => {
      if (isIntersecting) { target.classList.add("in"); seen.unobserve(target); }
    }), { threshold: .45, rootMargin: "0px 0px -12% 0px" });
    $$(".dots").forEach(el => seen.observe(el));

    const copy = $("[data-copy]");
    if (navigator.clipboard) {
      const label = copy.textContent;
      copy.hidden = false;
      copy.addEventListener("click", async () => {
        await navigator.clipboard.writeText(copy.dataset.copy);
        copy.textContent = copy.dataset.done;
        setTimeout(() => { copy.textContent = label; }, 2000);
      });
    }
  }

  const start = story();
  header();
  menu();
  $$(".gallery").forEach(gallery);
  $$(".rail").forEach(rail);
  zoom();
  details();
  window.siteReady = true;
  Promise.race([document.fonts.ready, new Promise(done => setTimeout(done, 1200))]).then(() => {
    start();
    headline();
    ScrollTrigger.refresh();
  });
})();
