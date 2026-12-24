const SYMBOLS = {
  bird: "鸟",
  pawprint: "兽",
  heart: "礼",
  "mountain.2": "山",
  "figure.walk": "街",
  house: "室",
  "moon.stars": "夜",
  "person.crop.rectangle": "人",
  sportscourt: "动",
  "fork.knife": "食",
  "building.columns": "筑",
  sparkles: "花",
};

const COPY = {
  "zh-Hans": {
    name: "镜参",
    sub: "无反相机拍摄参数参考",
    lead: "先选场景，再对上光线。每一档参数都告诉你为什么。",
    search: "搜索场景或关键词，如飞鸟、逆光人像、雪景",
    empty: "没有匹配的场景。试试「飞鸟」「烟花」或拼音 feiniao。",
    gear: "器材",
    lang: "EN",
    recommend: "查看推荐参数",
    back: "返回",
    variant: "拍法",
    light: "光线",
    weather: "天气",
    motion: "主体动态",
    support: "支撑",
    focal: "焦距",
    aperture: "光圈",
    maxAperture: "镜头最大光圈",
    sensor: "画幅",
    stab: "防抖硬件",
    backlight: "逆光",
    equiv: (mm) => "等效 " + mm + " mm",
    why: "为什么这么设",
    tips: "提示",
    adjust: "手动微调",
    adjustNote: "改一档光圈、快门或 ISO。打开“保持曝光”后，另一项会跟着变。",
    keep: "保持曝光不变",
    compensate: "用哪一项补偿",
    wider: "开大",
    smaller: "收小",
    faster: "更快",
    slower: "更慢",
    higher: "提高",
    lower: "降低",
    even: "曝光与推荐一致",
    brighter: (s) => "比推荐亮 " + s + " 档",
    darker: (s) => "比推荐暗 " + s + " 档",
    gearTitle: "记住我的机身",
    gearNote: "画幅和防抖硬件会带到每个场景。防抖开不开，由推荐结果按脚架或手持来决定。",
    done: "完成",
    reset: "恢复推荐",
    disclaimer: "推荐值是起点，以直方图为准。基础 ISO 按 100，防抖只计保守档数，APS-C 按 1.5 倍裁切。不含闪光灯。",
    phone: "用 Safari 打开后，点分享，再选「添加到主屏幕」，下次可以像 App 一样打开。",
    shutter: "快门",
    iso: "ISO",
    mode: "模式",
  },
  en: {
    name: "Jingcan",
    sub: "Mirrorless settings reference",
    lead: "Pick a scene, match the light. Every setting comes with a reason.",
    search: "Search scenes or keywords",
    empty: "No matches. Try a scene name or pinyin such as feiniao.",
    gear: "Gear",
    lang: "中文",
    recommend: "Show the setup",
    back: "Back",
    variant: "Approach",
    light: "Light",
    weather: "Weather",
    motion: "Subject motion",
    support: "Support",
    focal: "Focal length",
    aperture: "Aperture",
    maxAperture: "Maximum aperture",
    sensor: "Sensor",
    stab: "Stabilization hardware",
    backlight: "Backlight",
    equiv: (mm) => mm + " mm equivalent",
    why: "Why these settings",
    tips: "Notes",
    adjust: "Adjust by hand",
    adjustNote: "Change aperture, shutter, or ISO. With exposure locked, another dial follows.",
    keep: "Keep the same exposure",
    compensate: "Compensate with",
    wider: "Open",
    smaller: "Stop",
    faster: "Faster",
    slower: "Slower",
    higher: "Higher",
    lower: "Lower",
    even: "Exposure matches the recommendation",
    brighter: (s) => s + " stops brighter than recommended",
    darker: (s) => s + " stops darker than recommended",
    gearTitle: "Remember my camera",
    gearNote: "Sensor and stabilization hardware carry into every scene. The setup still decides whether to turn stabilization on.",
    done: "Done",
    reset: "Reset",
    disclaimer: "Treat this as a starting point and check the histogram. Base ISO is 100, stabilization credit is conservative, and APS-C crop is 1.5×. Flash is not calculated.",
    phone: "In Safari, share this page and choose Add to Home Screen.",
    shutter: "Shutter",
    iso: "ISO",
    mode: "Mode",
  },
};

const APERTURE_CHOICES = [1.2, 1.4, 1.8, 2, 2.8, 4, 5.6, 8];
const state = {
  catalog: null,
  language: localStorage.getItem("jingcan.lang") || "zh-Hans",
  gear: readGear(),
  screen: "home",
  query: "",
  scene: null,
  preset: null,
  request: null,
  rec: null,
  current: null,
  keep: true,
  compensate: "shutter",
  gearOpen: false,
};

function readGear() {
  try {
    const raw = JSON.parse(localStorage.getItem("jingcan.gear") || "{}");
    return { sensor: raw.sensor || "", stabilization: raw.stabilization || "" };
  } catch (error) {
    return { sensor: "", stabilization: "" };
  }
}

function t() { return COPY[state.language] || COPY["zh-Hans"]; }
function labels() { return Jingcan.LABELS[state.language] || Jingcan.LABELS["zh-Hans"]; }
function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text != null) node.textContent = text;
  return node;
}
function gearForRequest() {
  return {
    sensor: state.gear.sensor || null,
    stabilization: state.gear.stabilization || null,
  };
}

function openScene(scene, preset) {
  state.scene = scene;
  state.preset = preset || null;
  state.request = Jingcan.makeRequest(scene, {
    variantID: preset && preset.variantID,
    preset: preset,
    gear: gearForRequest(),
  });
  state.query = "";
  state.screen = "setup";
  render(true);
}

function recommend() {
  state.rec = Jingcan.recommend(state.catalog, state.request, state.language);
  state.current = Object.assign({}, state.rec.exposure);
  state.trade = null;
  state.keep = true;
  state.screen = "result";
  render(true);
}

function setRequest(key, value) {
  state.request[key] = value;
  render();
}

function changeVariant(id) {
  state.preset = null;
  state.request = Jingcan.makeRequest(state.scene, {
    variantID: id || null,
    gear: gearForRequest(),
  });
  render();
}

function nudge(change, direction) {
  const trade = Jingcan.adjust(
    state.rec.exposure,
    state.current,
    change,
    direction,
    state.keep,
    state.compensate,
    state.rec.context,
    state.language
  );
  state.current = trade.setting;
  state.trade = trade;
  render();
}

function render(resetScroll) {
  const y = resetScroll ? 0 : window.scrollY;
  const root = document.getElementById("app");
  root.replaceChildren();
  document.documentElement.lang = state.language === "en" ? "en" : "zh-Hans";
  if (!state.catalog) {
    root.append(el("p", "lead", "…"));
    return;
  }
  if (state.screen === "setup") renderSetup(root);
  else if (state.screen === "result") renderResult(root);
  else renderHome(root);
  if (state.gearOpen) renderGear(root);
  if (resetScroll) window.scrollTo(0, 0);
  else if (y) window.scrollTo(0, y);
}

function renderHome(root) {
  const copy = t();
  const top = el("header", "top");
  const mark = el("div", "mark");
  mark.append(el("span"));
  const titles = el("div");
  titles.append(el("h1", null, copy.name), el("p", "sub", copy.sub));
  const lang = el("button", "icon-btn", copy.lang);
  lang.type = "button";
  lang.addEventListener("click", () => {
    state.language = state.language === "en" ? "zh-Hans" : "en";
    localStorage.setItem("jingcan.lang", state.language);
    render();
  });
  const gear = el("button", "icon-btn", copy.gear);
  gear.type = "button";
  gear.addEventListener("click", () => { state.gearOpen = true; render(); });
  top.append(mark, titles, el("div", "grow"), lang, gear);
  root.append(top, el("p", "lead", copy.lead));

  const search = el("input", "search");
  search.type = "search";
  search.placeholder = copy.search;
  search.value = state.query;
  const results = el("div", "results");
  search.addEventListener("input", () => {
    state.query = search.value;
    fillHomeResults(results);
  });
  root.append(search, results);
  fillHomeResults(results);
}

function fillHomeResults(results) {
  const copy = t();
  results.replaceChildren();
  const query = state.query.trim();
  if (query) {
    const hits = Jingcan.search(state.catalog, query, state.language);
    if (!hits.length) {
      results.append(el("p", "empty", copy.empty));
      return;
    }
    const list = el("div", "hits");
    hits.slice(0, 12).forEach((hit) => {
      const button = el("button", "hit");
      button.type = "button";
      button.append(
        el("div", "glyph", SYMBOLS[hit.symbol] || "·"),
        el("strong", null, hit.title),
        el("span", null, hit.subtitle)
      );
      button.addEventListener("click", () => {
        if (hit.kind === "preset") {
          const preset = state.catalog.presets.find((item) => item.id === hit.presetID);
          openScene(Jingcan.sceneById(state.catalog, preset.sceneID), preset);
        } else {
          openScene(Jingcan.sceneById(state.catalog, hit.sceneID), null);
        }
      });
      list.append(button);
    });
    results.append(list);
    return;
  }

  const groups = ["nature", "people", "places", "detail"];
  groups.forEach((category) => {
    const scenes = state.catalog.scenes.filter((scene) => scene.category === category);
    if (!scenes.length) return;
    results.append(el("div", "section", labels().category[category]));
    const grid = el("div", "grid");
    scenes.forEach((scene) => {
      const button = el("button", "card");
      button.type = "button";
      button.append(
        el("div", "glyph", SYMBOLS[scene.symbol] || "·"),
        el("strong", null, Jingcan.textOf(scene.name, state.language)),
        el("span", null, Jingcan.textOf(scene.summary, state.language))
      );
      button.addEventListener("click", () => openScene(scene, null));
      grid.append(button);
    });
    results.append(grid);
  });
  results.append(el("p", "hint lead", copy.phone));
}

function chipRow(root, key, options, current) {
  const row = el("div", "chips");
  options.forEach((option) => {
    const button = el("button", "chip" + (option === current ? " on" : ""), labels()[key][option]);
    button.type = "button";
    button.addEventListener("click", () => setRequest(key === "stab" ? "stabilization" : key, option));
    row.append(button);
  });
  root.append(row);
}

function renderSetup(root) {
  const copy = t();
  const scene = state.scene;
  const request = state.request;
  const back = el("button", "back", "‹ " + copy.back);
  back.type = "button";
  back.addEventListener("click", () => { state.screen = "home"; render(true); });
  root.append(back);
  const title = Jingcan.textOf(scene.name, state.language);
  root.append(el("h2", null, title));
  root.append(el("p", "summary", Jingcan.textOf(scene.summary, state.language)));

  if (scene.variants && scene.variants.length) {
    root.append(el("label", "field", copy.variant));
    const row = el("div", "chips");
    scene.variants.forEach((variant) => {
      const on = request.variantID === variant.id;
      const button = el("button", "chip" + (on ? " on" : ""), Jingcan.textOf(variant.name, state.language));
      button.type = "button";
      button.addEventListener("click", () => changeVariant(variant.id));
      row.append(button);
    });
    root.append(row);
  }

  root.append(el("label", "field", copy.light));
  chipRow(root, "light", Object.keys(labels().light), request.light);
  root.append(el("label", "field", copy.weather));
  chipRow(root, "weather", Object.keys(labels().weather), request.weather);
  root.append(el("label", "field", copy.motion));
  chipRow(root, "motion", Object.keys(labels().motion), request.motion);
  root.append(el("label", "field", copy.support));
  chipRow(root, "support", Object.keys(labels().support), request.support);

  const crop = request.sensor === "apsc" ? 1.5 : request.sensor === "m43" ? 2 : 1;
  root.append(el("label", "field", copy.focal));
  const focal = el("div", "focal");
  const slider = document.createElement("input");
  slider.type = "range";
  slider.min = "0";
  slider.max = "1000";
  const minLog = Math.log(8);
  const maxLog = Math.log(800);
  slider.value = String(Math.round(((Math.log(request.focalLength) - minLog) / (maxLog - minLog)) * 1000));
  const focalLabel = el("b", null, Math.round(request.focalLength) + " mm");
  slider.addEventListener("input", () => {
    const value = Math.round(Math.exp(minLog + (Number(slider.value) / 1000) * (maxLog - minLog)));
    state.request.focalLength = value;
    focalLabel.textContent = value + " mm";
    equiv.textContent = copy.equiv(Math.round(value * crop));
  });
  focal.append(slider, focalLabel);
  const equiv = el("p", "summary", copy.equiv(Math.round(request.focalLength * crop)));
  root.append(focal, equiv);

  root.append(el("label", "field", copy.maxAperture));
  const apertures = APERTURE_CHOICES.slice();
  if (!apertures.some((f) => Math.abs(f - request.maxAperture) < 0.05)) apertures.push(request.maxAperture);
  apertures.sort((a, b) => a - b);
  const arow = el("div", "chips");
  apertures.forEach((f) => {
    const on = Math.abs(f - request.maxAperture) < 0.05;
    const button = el("button", "chip" + (on ? " on" : ""), "f/" + String(f));
    button.type = "button";
    button.addEventListener("click", () => setRequest("maxAperture", f));
    arow.append(button);
  });
  root.append(arow);

  root.append(el("label", "field", copy.sensor));
  chipRow(root, "sensor", Object.keys(labels().sensor), request.sensor);
  root.append(el("label", "field", copy.stab));
  chipRow(root, "stabilization", Object.keys(labels().stabilization), request.stabilization);

  const backlit = el("button", "chip" + (request.backlight ? " on" : ""), copy.backlight);
  backlit.type = "button";
  backlit.addEventListener("click", () => setRequest("backlight", !request.backlight));
  const wrap = el("div", "chips");
  wrap.append(backlit);
  root.append(el("label", "field", copy.backlight), wrap);

  const bar = el("div", "sticky");
  const go = el("button", "primary", copy.recommend);
  go.type = "button";
  go.addEventListener("click", recommend);
  bar.append(go);
  root.append(bar);
}

function renderResult(root) {
  const copy = t();
  const rec = state.rec;
  const back = el("button", "back", "‹ " + copy.back);
  back.type = "button";
  back.addEventListener("click", () => { state.screen = "setup"; render(true); });
  root.append(back);
  const heading = rec.variantTitle ? rec.sceneTitle + " · " + rec.variantTitle : rec.sceneTitle;
  root.append(el("h2", null, heading));
  root.append(el("p", "summary", rec.summary));

  const lcd = el("div", "lcd");
  const cells = [
    [copy.mode, rec.mode === "aperture" ? "A" : "M", "mode"],
    [copy.aperture, Jingcan.fmtAperture(state.current.aperture), ""],
    [copy.shutter, Jingcan.fmtShutter(state.current.shutter), ""],
    [copy.iso, String(Math.round(state.current.iso)), ""],
  ];
  cells.forEach((cell) => {
    const box = el("div");
    box.append(el("small", null, cell[0]), el("b", cell[2], cell[1]));
    lcd.append(box);
  });
  root.append(lcd);
  if (rec.usesAutoISO) {
    const iso = rec.parameters.find((item) => item.id === "iso");
    if (iso) root.append(el("p", "summary", iso.value));
  }

  (rec.warnings || []).forEach((warning) => root.append(el("p", "warn", warning.message)));

  root.append(el("div", "why", copy.why));
  rec.parameters.forEach((item) => {
    const block = el("article", "param");
    const row = el("div", "row");
    row.append(el("span", null, item.title), el("b", null, item.value));
    block.append(row, el("p", "reason", item.reason));
    root.append(block);
  });

  if (rec.tips.length) {
    root.append(el("div", "why", copy.tips));
    rec.tips.forEach((tip) => root.append(el("p", "tip", tip)));
  }

  root.append(el("div", "why", copy.adjust));
  root.append(el("p", "reason", copy.adjustNote));
  const delta = Jingcan.adjust(rec.exposure, state.current, "iso", "none", false, null, rec.context, state.language);
  const stops = Math.abs(delta.brightnessDeltaStops) < 0.05
    ? copy.even
    : delta.brightnessDeltaStops > 0
      ? copy.brighter(Jingcan.fmtStops(delta.brightnessDeltaStops))
      : copy.darker(Jingcan.fmtStops(-delta.brightnessDeltaStops));
  root.append(el("p", "delta", stops));
  (state.trade && state.trade.warnings || []).forEach((warning) => root.append(el("p", "warn", warning)));

  const dials = el("div", "adjust");
  dial(dials, copy.aperture, copy.wider, copy.smaller, "aperture", "wider", "narrower");
  dial(dials, copy.shutter, copy.faster, copy.slower, "shutter", "faster", "slower");
  dial(dials, copy.iso, copy.higher, copy.lower, "iso", "higher", "lower");
  root.append(dials);

  const keep = el("label", "toggle");
  const box = document.createElement("input");
  box.type = "checkbox";
  box.checked = state.keep;
  box.addEventListener("change", () => { state.keep = box.checked; });
  keep.append(box, document.createTextNode(copy.keep));
  const comp = el("label", "toggle");
  comp.append(document.createTextNode(copy.compensate + " "));
  const select = el("select", "plain");
  [["aperture", copy.aperture], ["shutter", copy.shutter], ["iso", copy.iso]].forEach((option) => {
    const node = el("option", null, option[1]);
    node.value = option[0];
    if (option[0] === state.compensate) node.selected = true;
    select.append(node);
  });
  select.addEventListener("change", () => { state.compensate = select.value; });
  comp.append(select);
  const reset = el("button", "ghost", copy.reset);
  reset.type = "button";
  reset.addEventListener("click", () => {
    state.current = Object.assign({}, rec.exposure);
    state.trade = null;
    render();
  });
  root.append(keep, comp, reset, el("p", "lead", copy.disclaimer));
}

function dial(parent, label, plus, minus, change, up, down) {
  const row = el("div", "dial");
  const slower = el("button", "step", minus);
  const faster = el("button", "step", plus);
  slower.type = "button";
  faster.type = "button";
  slower.addEventListener("click", () => nudge(change, down));
  faster.addEventListener("click", () => nudge(change, up));
  row.append(el("span", null, label), slower, faster);
  parent.append(row);
}

function renderGear(root) {
  const copy = t();
  const back = el("div", "sheet-back");
  const sheet = el("section", "sheet");
  sheet.append(el("h3", null, copy.gearTitle), el("p", null, copy.gearNote));
  sheet.append(el("label", "field", copy.sensor));
  const sensors = el("div", "chips");
  Object.keys(labels().sensor).forEach((id) => {
    const button = el("button", "chip" + (state.gear.sensor === id ? " on" : ""), labels().sensor[id]);
    button.type = "button";
    button.addEventListener("click", () => { state.gear.sensor = id; render(); });
    sensors.append(button);
  });
  sheet.append(sensors);
  sheet.append(el("label", "field", copy.stab));
  const stabs = el("div", "chips");
  Object.keys(labels().stabilization).forEach((id) => {
    const button = el("button", "chip" + (state.gear.stabilization === id ? " on" : ""), labels().stabilization[id]);
    button.type = "button";
    button.addEventListener("click", () => { state.gear.stabilization = id; render(); });
    stabs.append(button);
  });
  sheet.append(stabs);
  const done = el("button", "primary", copy.done);
  done.type = "button";
  done.addEventListener("click", () => {
    localStorage.setItem("jingcan.gear", JSON.stringify(state.gear));
    state.gearOpen = false;
    render();
  });
  sheet.append(done);
  back.addEventListener("click", (event) => {
    if (event.target === back) {
      state.gearOpen = false;
      render();
    }
  });
  back.append(sheet);
  root.append(back);
}

fetch("catalog.json")
  .then((response) => response.json())
  .then((catalog) => {
    state.catalog = catalog;
    render();
  })
  .catch(() => {
    document.getElementById("app").append(el("p", "lead", "catalog.json"));
  });
