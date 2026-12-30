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
const SYMBOLS_EN = {
  bird: "Bird",
  pawprint: "Wildlife",
  heart: "Wedding",
  "mountain.2": "Landscape",
  "figure.walk": "Street",
  house: "Indoor",
  "moon.stars": "Night",
  "person.crop.rectangle": "Portrait",
  sportscourt: "Sports",
  "fork.knife": "Food",
  "building.columns": "Architecture",
  sparkles: "Fireworks",
};

function glyph(symbol) {
  const table = state.language === "en" ? SYMBOLS_EN : SYMBOLS;
  return table[symbol] || "·";
}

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
    favorites: "收藏",
    saveFavorite: "收藏这组",
    saved: "已收藏",
    deleteFavorite: "删除",
    lenses: "我的镜头",
    addLens: "添加镜头",
    lensName: "镜头名称",
    useLens: "使用镜头",
    noLens: "不指定镜头",
    baseISO: "基础 ISO",
    trustedStops: "实测防抖档数",
    useMeasured: "使用实测档数",
    maxShutter: "最高快门",
    syncSpeed: "闪光同步速度",
    flash: "闪光灯",
    flashOn: "使用闪光",
    onCamera: "机顶",
    offCamera: "离机",
    guideNumber: "闪光指数（ISO 100，米）",
    flashDistance: "闪光到主体（米）",
    modifier: "柔光损失（档）",
    bracket: "包围曝光",
    histogram: "示意直方图",
    histogramNote: "这是按推荐曝光画的示意，不是相机测到的直方图。",
    wide: "广角",
    tele: "长焦",
    wideAperture: "广角光圈",
    teleAperture: "长焦光圈",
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
    gearNote: "画幅、基础 ISO、防抖和镜头会带到每个场景。防抖开不开，由推荐结果按脚架或手持来决定。",
    done: "完成",
    reset: "恢复推荐",
    disclaimer: "推荐值是起点，以直方图为准。基础 ISO 默认 100，可在器材里改。防抖默认按保守档数，也可以改成你实测的档数。APS-C 按 1.5 倍裁切。闪光按你填的指数计算。",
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
    recommend: "See recommended settings",
    back: "Back",
    favorites: "Saved setups",
    saveFavorite: "Save this setup",
    saved: "Saved",
    deleteFavorite: "Delete",
    lenses: "My lenses",
    addLens: "Add a lens",
    lensName: "Lens name",
    useLens: "Use lens",
    noLens: "No saved lens",
    baseISO: "Base ISO",
    trustedStops: "Measured stabilization stops",
    useMeasured: "Use measured stops",
    maxShutter: "Fastest shutter",
    syncSpeed: "Flash sync speed",
    flash: "Flash",
    flashOn: "Use flash",
    onCamera: "On camera",
    offCamera: "Off camera",
    guideNumber: "Guide number (ISO 100, meters)",
    flashDistance: "Flash-to-subject distance (m)",
    modifier: "Modifier loss (stops)",
    bracket: "Bracketing",
    histogram: "Exposure sketch",
    histogramNote: "This sketch follows the recommended exposure. It is not a histogram read from the camera.",
    wide: "Wide",
    tele: "Tele",
    wideAperture: "Wide aperture",
    teleAperture: "Tele aperture",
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
    smaller: "Stop down",
    faster: "Faster",
    slower: "Slower",
    higher: "Higher",
    lower: "Lower",
    even: "Exposure matches the recommendation",
    brighter: (s) => s + " stops brighter than recommended",
    darker: (s) => s + " stops darker than recommended",
    gearTitle: "Remember my camera",
    gearNote: "Sensor, base ISO, stabilization, and saved lenses carry into every scene. The recommendation still decides whether stabilization should be on.",
    done: "Done",
    reset: "Reset",
    disclaimer: "Use this as a starting point, then check the histogram. The default base ISO is 100, stabilization credit stays conservative unless you enter your own stops, and APS-C is treated as a 1.5× crop. Flash numbers assume the guide number you entered.",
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
  favorites: readFavorites(),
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
  savedFlash: false,
};

function defaultFlash() {
  return { enabled: false, placement: "onCamera", guideNumber: 40, distanceMeters: 3, modifierStops: 0 };
}

function readGear() {
  try {
    const raw = JSON.parse(localStorage.getItem("jingcan.gear") || "{}");
    return {
      sensor: raw.sensor || "",
      stabilization: raw.stabilization || "",
      baseISO: raw.baseISO || 100,
      stabilizationStops: raw.stabilizationStops == null ? null : raw.stabilizationStops,
      maxShutter: raw.maxShutter || (1 / 8000),
      syncSpeed: raw.syncSpeed || (1 / 200),
      lenses: Array.isArray(raw.lenses) ? raw.lenses : [],
      flash: Object.assign(defaultFlash(), raw.flash || {}),
    };
  } catch (error) {
    return {
      sensor: "",
      stabilization: "",
      baseISO: 100,
      stabilizationStops: null,
      maxShutter: 1 / 8000,
      syncSpeed: 1 / 200,
      lenses: [],
      flash: defaultFlash(),
    };
  }
}

function readFavorites() {
  try {
    const raw = JSON.parse(localStorage.getItem("jingcan.favorites") || "[]");
    return Array.isArray(raw) ? raw : [];
  } catch (error) {
    return [];
  }
}

function saveGear() {
  localStorage.setItem("jingcan.gear", JSON.stringify(state.gear));
}

function saveFavorites() {
  localStorage.setItem("jingcan.favorites", JSON.stringify(state.favorites));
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
    baseISO: state.gear.baseISO || 100,
    stabilizationStops: state.gear.stabilizationStops,
    maxShutter: state.gear.maxShutter || (1 / 8000),
    syncSpeed: state.gear.syncSpeed || (1 / 200),
    lenses: state.gear.lenses || [],
    flash: state.gear.flash || defaultFlash(),
  };
}

function selectedLens() {
  if (!state.request || !state.request.lensID) return null;
  return (state.gear.lenses || []).find((lens) => lens.id === state.request.lensID) || null;
}

function applySelectedLens() {
  const lens = selectedLens();
  if (lens) Jingcan.applyLens(state.request, lens);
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
  state.savedFlash = false;
  state.screen = "result";
  render(true);
}

function openFavorite(favorite) {
  const scene = Jingcan.sceneById(state.catalog, favorite.request.sceneID);
  if (!scene) return;
  state.scene = scene;
  state.preset = null;
  state.request = Object.assign({}, favorite.request, {
    flash: Object.assign(defaultFlash(), favorite.request.flash || {}),
  });
  recommend();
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

function sectionHead(title) {
  return el("div", "section", "# " + title);
}

function rule() {
  return el("div", "rule", "────────────────────────────────");
}

function searchField(placeholder, value, onInput) {
  const wrap = el("div", "search-wrap");
  wrap.append(el("span", "caret", ">"));
  const search = el("input", "search");
  search.type = "search";
  search.placeholder = placeholder;
  search.value = value;
  search.addEventListener("input", () => onInput(search.value));
  wrap.append(search);
  return wrap;
}

function bracketLabel(on, text) {
  return (on ? "[x] " : "[ ] ") + text;
}

function renderHome(root) {
  const copy = t();
  const top = el("header", "top");
  const mark = el("div", "mark", ">");
  const titles = el("div");
  titles.append(el("h1", null, copy.name), el("p", "sub", copy.sub));
  const lang = el("button", "icon-btn", "[" + copy.lang + "]");
  lang.type = "button";
  lang.addEventListener("click", () => {
    state.language = state.language === "en" ? "zh-Hans" : "en";
    localStorage.setItem("jingcan.lang", state.language);
    if (state.screen === "result" && state.request) {
      state.rec = Jingcan.recommend(state.catalog, state.request, state.language);
    }
    render();
  });
  const gear = el("button", "icon-btn", "[" + copy.gear + "]");
  gear.type = "button";
  gear.addEventListener("click", () => { state.gearOpen = true; render(); });
  top.append(mark, titles, el("div", "grow"), lang, gear);
  root.append(top, el("p", "lead", copy.lead), rule());

  const results = el("div", "results");
  root.append(searchField(copy.search, state.query, (value) => {
    state.query = value;
    fillHomeResults(results);
  }), results);
  fillHomeResults(results);
}

function fillHomeResults(results) {
  const copy = t();
  results.replaceChildren();
  const query = state.query.trim();
  if (query) {
    const hits = Jingcan.search(state.catalog, query, state.language);
    if (!hits.length) {
      results.append(el("p", "empty", "> " + copy.empty));
      return;
    }
    const list = el("div", "hits");
    hits.slice(0, 12).forEach((hit) => {
      const button = el("button", "hit");
      button.type = "button";
      button.append(
        el("div", "glyph", glyph(hit.symbol)),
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

  if (state.favorites.length) {
    results.append(sectionHead(copy.favorites));
    const saved = el("div", "hits");
    state.favorites.forEach((favorite) => {
      const row = el("div", "fav");
      const open = el("button", "hit");
      open.type = "button";
      const scene = Jingcan.sceneById(state.catalog, favorite.request.sceneID);
      open.append(el("strong", null, favorite.name), el("span", null, scene ? Jingcan.textOf(scene.name, state.language) : favorite.request.sceneID));
      open.addEventListener("click", () => openFavorite(favorite));
      const remove = el("button", "ghost", copy.deleteFavorite);
      remove.type = "button";
      remove.addEventListener("click", () => {
        state.favorites = state.favorites.filter((item) => item.id !== favorite.id);
        saveFavorites();
        render();
      });
      row.append(open, remove);
      saved.append(row);
    });
    results.append(saved);
  }

  const groups = ["nature", "people", "places", "detail"];
  groups.forEach((category) => {
    const scenes = state.catalog.scenes.filter((scene) => scene.category === category);
    if (!scenes.length) return;
    results.append(sectionHead(labels().category[category]));
    const grid = el("div", "grid");
    scenes.forEach((scene) => {
      const button = el("button", "card");
      button.type = "button";
      button.append(
        el("div", "glyph", glyph(scene.symbol)),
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
  const back = el("button", "back", "< " + copy.back);
  back.type = "button";
  back.addEventListener("click", () => { state.screen = "home"; render(true); });
  root.append(back);
  const title = Jingcan.textOf(scene.name, state.language);
  root.append(el("h2", null, title));
  root.append(el("p", "summary", Jingcan.textOf(scene.summary, state.language)));
  root.append(rule());

  if (scene.variants && scene.variants.length) {
    root.append(el("label", "field", "# " + copy.variant));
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

  root.append(el("label", "field", "# " + copy.light));
  chipRow(root, "light", Object.keys(labels().light), request.light);
  root.append(el("label", "field", "# " + copy.weather));
  chipRow(root, "weather", Object.keys(labels().weather), request.weather);
  root.append(el("label", "field", "# " + copy.motion));
  chipRow(root, "motion", Object.keys(labels().motion), request.motion);
  root.append(el("label", "field", "# " + copy.support));
  chipRow(root, "support", Object.keys(labels().support), request.support);

  const crop = request.sensor === "apsc" ? 1.5 : request.sensor === "m43" ? 2 : 1;
  if ((state.gear.lenses || []).length) {
    root.append(el("label", "field", "# " + copy.useLens));
    const lensRow = el("div", "chips");
    const none = el("button", "chip" + (!request.lensID ? " on" : ""), copy.noLens);
    none.type = "button";
    none.addEventListener("click", () => {
      state.request.lensID = null;
      render();
    });
    lensRow.append(none);
    state.gear.lenses.forEach((lens) => {
      const button = el("button", "chip" + (request.lensID === lens.id ? " on" : ""), lens.name);
      button.type = "button";
      button.addEventListener("click", () => {
        Jingcan.applyLens(state.request, lens);
        render();
      });
      lensRow.append(button);
    });
    root.append(lensRow);
  }
  root.append(el("label", "field", "# " + copy.focal));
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
    applySelectedLens();
    focalLabel.textContent = Math.round(state.request.focalLength) + " mm";
    equiv.textContent = copy.equiv(Math.round(state.request.focalLength * crop));
  });
  slider.addEventListener("change", () => render());
  focal.append(slider, focalLabel);
  const equiv = el("p", "summary", copy.equiv(Math.round(request.focalLength * crop)));
  root.append(focal, equiv);

  root.append(el("label", "field", "# " + copy.maxAperture));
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

  root.append(el("label", "field", "# " + copy.sensor));
  chipRow(root, "sensor", Object.keys(labels().sensor), request.sensor);
  root.append(el("label", "field", "# " + copy.stab));
  chipRow(root, "stabilization", Object.keys(labels().stabilization), request.stabilization);

  const backlit = el("button", "chip" + (request.backlight ? " on" : ""), bracketLabel(request.backlight, copy.backlight));
  backlit.type = "button";
  backlit.addEventListener("click", () => setRequest("backlight", !request.backlight));
  const wrap = el("div", "chips");
  wrap.append(backlit);
  root.append(el("label", "field", "# " + copy.backlight), wrap);

  if (!state.request.flash) state.request.flash = defaultFlash();
  root.append(el("label", "field", "# " + copy.flash));
  const flashToggle = el("button", "chip" + (state.request.flash.enabled ? " on" : ""), bracketLabel(state.request.flash.enabled, copy.flashOn));
  flashToggle.type = "button";
  flashToggle.addEventListener("click", () => {
    state.request.flash.enabled = !state.request.flash.enabled;
    render();
  });
  const flashWrap = el("div", "chips");
  flashWrap.append(flashToggle);
  root.append(flashWrap);
  if (state.request.flash.enabled) {
    const place = el("div", "chips");
    [["onCamera", copy.onCamera], ["offCamera", copy.offCamera]].forEach((item) => {
      const button = el("button", "chip" + (state.request.flash.placement === item[0] ? " on" : ""), item[1]);
      button.type = "button";
      button.addEventListener("click", () => {
        state.request.flash.placement = item[0];
        state.gear.flash = Object.assign(defaultFlash(), state.request.flash, { enabled: false });
        saveGear();
        render();
      });
      place.append(button);
    });
    root.append(place);
    root.append(stepper(copy.guideNumber, state.request.flash.guideNumber, 10, 80, 1, (value) => {
      state.request.flash.guideNumber = value;
    }));
    root.append(stepper(copy.flashDistance, state.request.flash.distanceMeters, 0.5, 20, 0.5, (value) => {
      state.request.flash.distanceMeters = value;
    }));
    root.append(stepper(copy.modifier, state.request.flash.modifierStops, 0, 3, 0.5, (value) => {
      state.request.flash.modifierStops = value;
    }));
  }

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
  const back = el("button", "back", "< " + copy.back);
  back.type = "button";
  back.addEventListener("click", () => { state.screen = "setup"; render(true); });
  root.append(back);
  const heading = rec.variantTitle ? rec.sceneTitle + " · " + rec.variantTitle : rec.sceneTitle;
  root.append(el("h2", null, heading));
  root.append(el("p", "summary", rec.summary));
  root.append(rule());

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

  (rec.warnings || []).forEach((warning) => root.append(el("p", "warn", "! " + warning.message)));

  if (rec.histogram && rec.histogram.length) {
    root.append(sectionHead(copy.histogram));
    const bars = el("div", "histo");
    rec.histogram.forEach((value) => {
      const bar = el("span");
      bar.style.height = Math.max(4, Math.round(72 * value)) + "px";
      bars.append(bar);
    });
    root.append(bars, el("p", "reason", copy.histogramNote));
  }
  if (rec.bracket) {
    root.append(sectionHead(copy.bracket));
    root.append(el("p", "bracket", rec.bracket.values.join("    ")));
    root.append(el("p", "reason", rec.bracket.reason));
  }
  if (rec.flash) {
    root.append(sectionHead(copy.flash));
    root.append(el("p", "reason", rec.flash.summary));
  }
  const save = el("button", "ghost save", (state.savedFlash ? "[x] " : "[ ] ") + (state.savedFlash ? copy.saved : copy.saveFavorite));
  save.type = "button";
  save.addEventListener("click", () => {
    const name = rec.variantTitle ? rec.sceneTitle + " · " + rec.variantTitle : rec.sceneTitle;
    state.favorites.unshift({
      id: String(Date.now()),
      name,
      savedAt: new Date().toISOString(),
      request: JSON.parse(JSON.stringify(state.request)),
    });
    saveFavorites();
    state.savedFlash = true;
    render();
  });
  root.append(save);

  root.append(sectionHead(copy.why));
  rec.parameters.forEach((item) => {
    const block = el("article", "param");
    const row = el("div", "row");
    row.append(el("span", null, item.title), el("b", null, item.value));
    block.append(row, el("p", "reason", item.reason));
    root.append(block);
  });

  if (rec.tips.length) {
    root.append(sectionHead(copy.tips));
    rec.tips.forEach((tip) => root.append(el("p", "tip", "- " + tip)));
  }

  root.append(sectionHead(copy.adjust));
  root.append(el("p", "reason", copy.adjustNote));
  const delta = Jingcan.adjust(rec.exposure, state.current, "iso", "none", false, null, rec.context, state.language);
  const stops = Math.abs(delta.brightnessDeltaStops) < 0.05
    ? copy.even
    : delta.brightnessDeltaStops > 0
      ? copy.brighter(Jingcan.fmtStops(delta.brightnessDeltaStops))
      : copy.darker(Jingcan.fmtStops(-delta.brightnessDeltaStops));
  root.append(el("p", "delta", stops));
  (state.trade && state.trade.warnings || []).forEach((warning) => root.append(el("p", "warn", "! " + warning)));

  const dials = el("div", "adjust");
  dial(dials, copy.aperture, copy.wider, copy.smaller, "aperture", "wider", "narrower");
  dial(dials, copy.shutter, copy.faster, copy.slower, "shutter", "faster", "slower");
  dial(dials, copy.iso, copy.higher, copy.lower, "iso", "higher", "lower");
  root.append(dials);

  const keep = el("button", "chip" + (state.keep ? " on" : ""), bracketLabel(state.keep, copy.keep));
  keep.type = "button";
  keep.addEventListener("click", () => { state.keep = !state.keep; render(); });
  const keepWrap = el("div", "chips");
  keepWrap.append(keep);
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
  root.append(keepWrap, comp, reset, el("p", "lead", copy.disclaimer));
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

function stepper(label, value, min, max, step, onChange) {
  const row = el("div", "stepper");
  const shown = el("span", null, label + " " + trimNumber(value));
  const minus = el("button", "step", "−");
  const plus = el("button", "step", "+");
  minus.type = "button";
  plus.type = "button";
  minus.addEventListener("click", () => {
    onChange(Math.max(min, Math.round((value - step) * 10) / 10));
    state.gear.flash = Object.assign(defaultFlash(), state.request && state.request.flash ? state.request.flash : state.gear.flash, { enabled: false });
    saveGear();
    render();
  });
  plus.addEventListener("click", () => {
    onChange(Math.min(max, Math.round((value + step) * 10) / 10));
    state.gear.flash = Object.assign(defaultFlash(), state.request && state.request.flash ? state.request.flash : state.gear.flash, { enabled: false });
    saveGear();
    render();
  });
  row.append(shown, minus, plus);
  return row;
}

function trimNumber(value) {
  return Math.abs(value - Math.round(value)) < 0.05 ? String(Math.round(value)) : value.toFixed(1);
}

function renderGear(root) {
  const copy = t();
  const back = el("div", "sheet-back");
  const sheet = el("section", "sheet");
  sheet.append(el("h3", null, "# " + copy.gearTitle), el("p", null, copy.gearNote), rule());
  sheet.append(el("label", "field", "# " + copy.sensor));
  const sensors = el("div", "chips");
  Object.keys(labels().sensor).forEach((id) => {
    const button = el("button", "chip" + (state.gear.sensor === id ? " on" : ""), labels().sensor[id]);
    button.type = "button";
    button.addEventListener("click", () => { state.gear.sensor = id; render(); });
    sensors.append(button);
  });
  sheet.append(sensors);
  sheet.append(el("label", "field", "# " + copy.stab));
  const stabs = el("div", "chips");
  Object.keys(labels().stabilization).forEach((id) => {
    const button = el("button", "chip" + (state.gear.stabilization === id ? " on" : ""), labels().stabilization[id]);
    button.type = "button";
    button.addEventListener("click", () => { state.gear.stabilization = id; render(); });
    stabs.append(button);
  });
  sheet.append(stabs);

  sheet.append(el("label", "field", "# " + copy.baseISO));
  const isos = el("div", "chips");
  [64, 100, 200, 400].forEach((iso) => {
    const button = el("button", "chip" + (state.gear.baseISO === iso ? " on" : ""), String(iso));
    button.type = "button";
    button.addEventListener("click", () => { state.gear.baseISO = iso; render(); });
    isos.append(button);
  });
  sheet.append(isos);

  const measured = el("button", "chip" + (state.gear.stabilizationStops != null ? " on" : ""), bracketLabel(state.gear.stabilizationStops != null, copy.useMeasured));
  measured.type = "button";
  measured.addEventListener("click", () => {
    state.gear.stabilizationStops = state.gear.stabilizationStops == null ? 3 : null;
    render();
  });
  const measuredWrap = el("div", "chips");
  measuredWrap.append(measured);
  sheet.append(el("label", "field", "# " + copy.trustedStops), measuredWrap);
  if (state.gear.stabilizationStops != null) {
    sheet.append(gearStepper(copy.trustedStops, state.gear.stabilizationStops, 0, 8, 0.5, (value) => {
      state.gear.stabilizationStops = value;
    }));
  }

  sheet.append(el("label", "field", "# " + copy.maxShutter));
  const shutters = el("div", "chips");
  [["1/4000", 1 / 4000], ["1/8000", 1 / 8000]].forEach((item) => {
    const button = el("button", "chip" + (Math.abs(state.gear.maxShutter - item[1]) < 1e-9 ? " on" : ""), item[0]);
    button.type = "button";
    button.addEventListener("click", () => { state.gear.maxShutter = item[1]; render(); });
    shutters.append(button);
  });
  sheet.append(shutters);

  sheet.append(el("label", "field", "# " + copy.syncSpeed));
  const syncs = el("div", "chips");
  [["1/160", 1 / 160], ["1/200", 1 / 200], ["1/250", 1 / 250]].forEach((item) => {
    const button = el("button", "chip" + (Math.abs(state.gear.syncSpeed - item[1]) < 1e-9 ? " on" : ""), item[0]);
    button.type = "button";
    button.addEventListener("click", () => { state.gear.syncSpeed = item[1]; render(); });
    syncs.append(button);
  });
  sheet.append(syncs);

  sheet.append(el("label", "field", "# " + copy.lenses));
  if (!(state.gear.lenses || []).length) {
    sheet.append(el("p", "empty", "> " + (state.language === "en" ? "No saved lenses yet." : "还没有保存的镜头。")));
  }
  (state.gear.lenses || []).forEach((lens) => {
    const row = el("div", "fav");
    row.append(el("span", "lens-line", lens.name + "  " + Math.round(lens.focalMin) + "–" + Math.round(lens.focalMax) + " mm"));
    const remove = el("button", "ghost", copy.deleteFavorite);
    remove.type = "button";
    remove.addEventListener("click", () => {
      state.gear.lenses = state.gear.lenses.filter((item) => item.id !== lens.id);
      render();
    });
    row.append(remove);
    sheet.append(row);
  });
  if (!state.lensDraft) {
    state.lensDraft = { name: "", focalMin: 24, focalMax: 70, apertureWide: 2.8, apertureTele: 2.8 };
  }
  sheet.append(searchField(copy.lensName, state.lensDraft.name, (value) => { state.lensDraft.name = value; }));
  sheet.append(gearStepper(copy.wide + " mm", state.lensDraft.focalMin, 8, state.lensDraft.focalMax, 1, (value) => { state.lensDraft.focalMin = value; }));
  sheet.append(gearStepper(copy.tele + " mm", state.lensDraft.focalMax, state.lensDraft.focalMin, 800, 1, (value) => { state.lensDraft.focalMax = value; }));
  sheet.append(gearStepper(copy.wideAperture, state.lensDraft.apertureWide, 0.95, 8, 0.1, (value) => { state.lensDraft.apertureWide = value; }));
  sheet.append(gearStepper(copy.teleAperture, state.lensDraft.apertureTele, 0.95, 8, 0.1, (value) => { state.lensDraft.apertureTele = value; }));
  const add = el("button", "ghost", copy.addLens);
  add.type = "button";
  add.addEventListener("click", () => {
    const lensName = (state.lensDraft.name || "").trim();
    if (!lensName) return;
    state.gear.lenses = state.gear.lenses || [];
    state.gear.lenses.push({
      id: String(Date.now()),
      name: lensName,
      focalMin: state.lensDraft.focalMin,
      focalMax: state.lensDraft.focalMax,
      apertureWide: state.lensDraft.apertureWide,
      apertureTele: state.lensDraft.apertureTele,
    });
    state.lensDraft.name = "";
    render();
  });
  sheet.append(add);

  const done = el("button", "primary", copy.done);
  done.type = "button";
  done.addEventListener("click", () => {
    saveGear();
    state.gearOpen = false;
    if (state.screen === "setup" && state.scene) {
      state.request = Jingcan.makeRequest(state.scene, {
        variantID: state.request && state.request.variantID,
        preset: state.preset,
        gear: gearForRequest(),
      });
    }
    render();
  });
  sheet.append(done);
  back.addEventListener("click", (event) => {
    if (event.target === back) {
      saveGear();
      state.gearOpen = false;
      render();
    }
  });
  back.append(sheet);
  root.append(back);
}

function gearStepper(label, value, min, max, step, onChange) {
  const row = el("div", "stepper");
  const shown = el("span", null, label + " " + trimNumber(value));
  const minus = el("button", "step", "−");
  const plus = el("button", "step", "+");
  minus.type = "button";
  plus.type = "button";
  minus.addEventListener("click", () => {
    onChange(Math.max(min, Math.round((value - step) * 10) / 10));
    render();
  });
  plus.addEventListener("click", () => {
    onChange(Math.min(max, Math.round((value + step) * 10) / 10));
    render();
  });
  row.append(shown, minus, plus);
  return row;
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
