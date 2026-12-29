/* Port of CameraGuideCore's exposure solver for the phone site.
   Numeric results follow the Swift package; copy is the same advice, shortened only where noted. */
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  root.Jingcan = api;
})(typeof globalThis !== "undefined" ? globalThis : this, function () {
  const APERTURES = [1, 1.1, 1.2, 1.4, 1.6, 1.8, 2, 2.2, 2.5, 2.8, 3.2, 3.5, 4, 4.5, 5, 5.6, 6.3, 7.1, 8, 9, 10, 11, 13, 14, 16, 18, 20, 22];
  const SHUTTERS = [30, 25, 20, 15, 13, 10, 8, 6, 5, 4, 3.2, 2.5, 2, 1.6, 1.3, 1, 0.8, 0.6, 0.5, 0.4, 0.3, 1 / 4, 1 / 5, 1 / 6, 1 / 8, 1 / 10, 1 / 13, 1 / 15, 1 / 20, 1 / 25, 1 / 30, 1 / 40, 1 / 50, 1 / 60, 1 / 80, 1 / 100, 1 / 125, 1 / 160, 1 / 200, 1 / 250, 1 / 320, 1 / 400, 1 / 500, 1 / 640, 1 / 800, 1 / 1000, 1 / 1250, 1 / 1600, 1 / 2000, 1 / 2500, 1 / 3200, 1 / 4000, 1 / 5000, 1 / 6400, 1 / 8000].sort((a, b) => b - a);
  const ISOS = [50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, 640, 800, 1000, 1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400, 8000, 10000, 12800, 16000, 20000, 25600, 32000, 40000, 51200];
  const BASE_ISO = 100;
  const FASTEST = 1 / 8000;
  const SLOWEST = 30;
  const ACTION_CAP = 1 / 4000;

  const SENSORS = {
    fullFrame: { crop: 1, deep: 8, diffraction: 16, clean: 3200, ok: 12800, hard: 25600, action: 800, zh: "全画幅", en: "full frame" },
    apsc: { crop: 1.5, deep: 5.6, diffraction: 11, clean: 1600, ok: 6400, hard: 12800, action: 640, zh: "APS-C", en: "APS-C" },
    m43: { crop: 2, deep: 4, diffraction: 8, clean: 800, ok: 3200, hard: 6400, action: 400, zh: "M4/3", en: "Micro Four Thirds" },
  };
  const STOPS = { off: 0, optical: 3, ibis: 3, both: 4 };
  const LIGHT_EV = { harshNoon: 15, brightDay: 14, goldenHour: 12, overcast: 12, blueHour: 7, night: 4.5, darkSky: -7.5, indoorBright: 8, indoorDim: 5 };

  function sensorOf(id) { return SENSORS[id] || SENSORS.fullFrame; }
  function log2(n) { return Math.log(n) / Math.LN2; }
  function loc(language, zh, en) { return language === "en" ? en : zh; }

  function nearest(value, grid) {
    let best = grid[0];
    let bestDist = Infinity;
    for (const item of grid) {
      const dist = Math.abs(log2(item / value));
      if (dist < bestDist - 1e-9 || (Math.abs(dist - bestDist) < 1e-9 && item < best)) {
        best = item;
        bestDist = dist;
      }
    }
    return best;
  }

  function snapAperture(desired, lensMax) {
    const allowed = APERTURES.filter((f) => f + 1e-6 >= lensMax && f <= 22);
    const pool = allowed.length ? allowed : APERTURES;
    return nearest(Math.max(desired, lensMax), pool);
  }

  function snapShutterNotSlower(limit) {
    const capped = Math.min(Math.max(limit, FASTEST), SLOWEST);
    const candidates = SHUTTERS.filter((t) => t <= capped + 1e-9);
    return candidates.length ? Math.max(...candidates) : FASTEST;
  }

  function snapShutterNearest(value) {
    const capped = Math.min(Math.max(value, FASTEST), SLOWEST);
    return nearest(capped, SHUTTERS);
  }

  function snapShutter(ideal, floor) {
    let chosen = snapShutterNearest(ideal);
    if (floor != null) {
      const limit = Math.min(floor, ideal);
      if (chosen > limit + 1e-9) chosen = snapShutterNotSlower(limit);
    }
    return Math.max(chosen, FASTEST);
  }

  function snapISO(value, minISO, maxISO) {
    const lo = minISO == null ? BASE_ISO : minISO;
    const hi = maxISO == null ? 51200 : maxISO;
    const clamped = Math.min(Math.max(value, lo), hi);
    const pool = ISOS.filter((iso) => iso + 1e-6 >= lo && iso <= hi + 1e-6);
    return nearest(clamped, pool.length ? pool : ISOS);
  }

  function ev100(aperture, shutter) { return log2((aperture * aperture) / shutter); }
  function meteredEV(aperture, shutter, iso) { return ev100(aperture, shutter) - log2(iso / 100); }
  function isoFor(aperture, shutter, targetEV) { return 100 * (aperture * aperture / shutter) / Math.pow(2, targetEV); }
  function shutterFor(aperture, iso, targetEV) { return (aperture * aperture) * 100 / (Math.pow(2, targetEV) * iso); }
  function apertureFor(shutter, iso, targetEV) { return Math.sqrt(Math.max(shutter * Math.pow(2, targetEV) * iso / 100, 0.01)); }
  function handholdShutter(focal, crop, stops) { return 1 / Math.max(focal * crop / Math.pow(2, stops), 1); }
  function starLimit(focal, crop) { return 400 / Math.max(focal * crop, 1); }

  function fmtAperture(value) {
    const snapped = nearest(value, APERTURES);
    const shown = Math.abs(log2(snapped / value)) < 0.08 ? snapped : value;
    return "f/" + trim(shown);
  }
  function fmtShutter(value) {
    const snapped = nearest(value, SHUTTERS);
    const display = Math.abs(log2(snapped / value)) < 0.08 ? snapped : value;
    if (display >= 0.3 - 1e-6) {
      if (display >= 10 || Math.abs(display - Math.round(display)) < 0.05) return Math.round(display) + "″";
      return display.toFixed(1) + "″";
    }
    return "1/" + Math.max(Math.round(1 / display), 1);
  }
  function fmtISO(value) {
    const snapped = nearest(value, ISOS);
    const display = Math.abs(log2(snapped / Math.max(value, 1))) < 0.08 ? snapped : value;
    return "ISO " + Math.round(display);
  }
  function fmtStops(value) {
    const rounded = Math.round(value * 10) / 10;
    if (Math.abs(rounded - Math.round(rounded)) < 0.001) return String(Math.round(rounded));
    return rounded.toFixed(1);
  }
  function fmtMm(value) {
    if (Math.abs(value - Math.round(value)) < 0.05) return String(Math.round(value));
    return value.toFixed(1);
  }
  function trim(value) {
    if (Math.abs(value - Math.round(value)) < 0.05) return String(Math.round(value));
    return value.toFixed(1);
  }

  function ambientEV(light, weather) {
    let ev = LIGHT_EV[light];
    const strong = light === "harshNoon" || light === "brightDay";
    const day = strong || light === "goldenHour" || light === "overcast";
    if (weather === "cloudy") {
      if (strong) ev -= 1;
      else if (light === "goldenHour") ev -= 0.4;
    } else if (weather === "rain") {
      if (strong) ev -= 1.7;
      else if (light === "goldenHour" || light === "overcast") ev -= 1;
      else if (light !== "darkSky") ev -= 0.6;
    } else if (weather === "snow") {
      if (light === "harshNoon" || light === "brightDay" || light === "goldenHour" || light === "overcast" || light === "blueHour" || light === "night") ev += 0.3;
    } else if (weather === "fog") {
      if (light !== "darkSky") ev -= 1;
    }
    return { ev, day };
  }

  function meterBias(weather, backlightStops) {
    let bias = 0;
    if (weather === "snow") bias += 1;
    else if (weather === "fog") bias += 0.5;
    bias += Math.max(backlightStops, 0);
    return bias;
  }

  function motionDuration(constraint, focal, crop) {
    if (!constraint) return null;
    const equivalent = Math.max(focal * crop, 1);
    let shutter = constraint.seconds * constraint.referenceFocal / equivalent;
    if (constraint.longest != null) shutter = Math.min(shutter, constraint.longest);
    if (constraint.shortest != null) shutter = Math.max(shutter, constraint.shortest);
    return shutter;
  }

  function parseAperture(raw) {
    if (!raw) return { type: "moderate", f: 4 };
    if (typeof raw === "string") return { type: raw };
    return { type: raw.type, f: raw.f };
  }

  function mergeProfile(base, over) {
    if (!over) return base;
    return {
      policy: over.policy || base.policy,
      aperture: over.aperture != null ? parseAperture(over.aperture) : base.aperture,
      motion: over.motion ? over.motion : base.motion,
      exposureBias: over.exposureBias != null ? over.exposureBias : (base.exposureBias || 0),
      backlightStops: over.backlightStops != null ? over.backlightStops : (base.backlightStops || 0),
      whiteBalance: over.whiteBalance || base.whiteBalance,
      focusMode: over.focusMode || base.focusMode,
      focusArea: over.focusArea || base.focusArea,
      subjectDetection: over.subjectDetection || base.subjectDetection,
      drive: over.drive || base.drive,
      metering: over.metering || base.metering,
      fileFormat: over.fileFormat || base.fileFormat,
      timer: over.timer || base.timer,
    };
  }

  function normalizeProfile(raw) {
    return mergeProfile({
      policy: "aperturePriority",
      aperture: { type: "moderate", f: 4 },
      motion: {},
      exposureBias: 0,
      backlightStops: 0,
      whiteBalance: "preserveSceneColor",
      focusMode: "afS",
      focusArea: "single",
      subjectDetection: "off",
      drive: "single",
      metering: "evaluative",
      fileFormat: "raw",
      timer: "off",
    }, raw);
  }

  function mergeDefaults(base, over) {
    if (!over) return Object.assign({}, base);
    const copy = Object.assign({}, base);
    for (const key of Object.keys(over)) {
      if (over[key] != null) copy[key] = over[key];
    }
    return copy;
  }

  function creativeAperture(intent, lensMax, sensor) {
    let raw;
    if (intent.type === "nearWideOpen") raw = lensMax * Math.pow(2, 1 / 6);
    else if (intent.type === "deep") raw = sensor.deep;
    else raw = intent.f;
    return snapAperture(Math.max(raw, lensMax), lensMax);
  }

  function wantsDeep(intent) {
    if (intent.type === "deep") return true;
    if (intent.type === "moderate") return intent.f >= 5.6;
    if (intent.type === "fixed") return intent.f >= 8;
    return false;
  }

  function solveWithFloor(desired, creative, lensMax, floor, isoOpen, isoHard, spendISO) {
    let aperture = creative;
    let shutter = snapShutterNotSlower(floor);
    let iso = isoFor(aperture, shutter, desired);
    if (spendISO != null && iso < spendISO) {
      let ideal = shutterFor(aperture, spendISO, desired);
      if (ideal < ACTION_CAP) ideal = ACTION_CAP;
      if (ideal + 1e-9 < shutter) {
        shutter = snapShutter(ideal, floor);
        iso = isoFor(aperture, shutter, desired);
      }
    }
    if (iso < BASE_ISO) {
      const ideal = shutterFor(aperture, BASE_ISO, desired);
      if (ideal >= FASTEST) {
        shutter = snapShutter(ideal, floor);
        iso = isoFor(aperture, shutter, desired);
      } else {
        shutter = FASTEST;
        const needed = apertureFor(shutter, BASE_ISO, desired);
        aperture = snapAperture(Math.min(Math.max(needed, lensMax), 22), lensMax);
        iso = isoFor(aperture, shutter, desired);
      }
    }
    if (iso > isoOpen) {
      const needed = apertureFor(shutter, isoOpen, desired);
      const target = Math.min(aperture, Math.max(needed, lensMax));
      const opened = snapAperture(target, lensMax);
      if (opened + 0.05 < aperture) {
        aperture = opened;
        iso = isoFor(aperture, shutter, desired);
        if (iso < BASE_ISO) {
          const ideal = shutterFor(aperture, BASE_ISO, desired);
          if (ideal >= FASTEST) {
            shutter = snapShutter(ideal, floor);
            iso = isoFor(aperture, shutter, desired);
          }
        }
      }
    }
    return { aperture, shutter, iso: snapISO(iso, BASE_ISO, isoHard) };
  }

  function solveTripod(desired, creative, lensMax, isoHard) {
    let aperture = creative;
    let shutter = shutterFor(aperture, BASE_ISO, desired);
    if (shutter < FASTEST) {
      shutter = FASTEST;
      const needed = apertureFor(shutter, BASE_ISO, desired);
      aperture = snapAperture(Math.min(Math.max(needed, lensMax), 22), lensMax);
    } else if (shutter > SLOWEST) {
      aperture = snapAperture(lensMax, lensMax);
      shutter = shutterFor(aperture, BASE_ISO, desired);
      if (shutter > SLOWEST) shutter = SLOWEST;
    }
    shutter = snapShutterNearest(Math.min(Math.max(shutter, FASTEST), SLOWEST));
    const iso = isoFor(aperture, shutter, desired);
    return { aperture, shutter, iso: snapISO(iso, BASE_ISO, isoHard) };
  }

  function solveAstro(desired, lensMax, stars, isoHard) {
    let aperture = snapAperture(lensMax, lensMax);
    let shutter = snapShutterNotSlower(stars);
    let iso = isoFor(aperture, shutter, desired);
    if (lensMax <= 1.4 && iso < 1600) {
      const stopped = snapAperture(lensMax * Math.pow(2, 1 / 6), lensMax);
      const isoStopped = isoFor(stopped, shutter, desired);
      if (isoStopped <= 3200) {
        aperture = stopped;
        iso = isoStopped;
      }
    }
    if (iso < BASE_ISO) {
      const ideal = shutterFor(aperture, BASE_ISO, desired);
      shutter = snapShutterNearest(Math.min(Math.max(ideal, FASTEST), stars));
      iso = isoFor(aperture, shutter, desired);
    }
    return { aperture, shutter, iso: snapISO(iso, BASE_ISO, isoHard) };
  }

  function solveMoon(lensMax, floor, okISO, isoHard) {
    const target = 14;
    let aperture = snapAperture(Math.max(11, lensMax), lensMax);
    let shutter = shutterFor(aperture, BASE_ISO, target);
    let iso = BASE_ISO;
    if (shutter > floor) {
      shutter = snapShutterNotSlower(floor);
      iso = isoFor(aperture, shutter, target);
      if (iso > okISO) {
        const needed = apertureFor(shutter, okISO, target);
        aperture = snapAperture(Math.max(Math.min(needed, aperture), lensMax), lensMax);
        iso = isoFor(aperture, shutter, target);
      }
    } else {
      shutter = snapShutterNearest(Math.max(shutter, FASTEST));
      iso = isoFor(aperture, shutter, target);
    }
    return { aperture, shutter, iso: snapISO(iso, BASE_ISO, isoHard) };
  }

  function solveFireworks(lensMax, handheld, handhold) {
    if (handheld) {
      const aperture = snapAperture(Math.max(2.8, lensMax), lensMax);
      const limit = Math.min(1 / 15, handhold == null ? 1 / 15 : handhold);
      return { aperture, shutter: snapShutterNotSlower(limit), iso: 1600 };
    }
    return { aperture: snapAperture(Math.max(8, lensMax), lensMax), shutter: 4, iso: 100 };
  }

  function textOf(node, language) {
    if (!node) return "";
    if (typeof node === "string") return node;
    if (language === "en") return node.en || node["zh-Hans"] || "";
    return node["zh-Hans"] || node.en || "";
  }

  function sceneById(catalog, id) {
    return (catalog.scenes || []).find((scene) => scene.id === id) || null;
  }

  function makeRequest(scene, options) {
    const opts = options || {};
    const preset = opts.preset || null;
    const chosen = (preset && preset.variantID) || opts.variantID || null;
    const variant = (scene.variants || []).find((item) => item.id === chosen) || null;
    let conditions = mergeDefaults(scene.defaults, variant && variant.defaults);
    if (preset && preset.apply) conditions = mergeDefaults(conditions, preset.apply);
    const gear = opts.gear || {};
    if (gear.sensor) conditions.sensor = gear.sensor;
    if (gear.stabilization) conditions.stabilization = gear.stabilization;
    const request = Object.assign({ sceneID: scene.id, variantID: variant ? variant.id : null }, conditions, {
      baseISO: gear.baseISO || 100,
      stabilizationStops: gear.stabilizationStops == null ? null : gear.stabilizationStops,
      maxShutter: gear.maxShutter || (1 / 8000),
      syncSpeed: gear.syncSpeed || (1 / 200),
      flash: Object.assign({ enabled: false, placement: "onCamera", guideNumber: 40, distanceMeters: 3, modifierStops: 0 }, gear.flash || {}, { enabled: false }),
      lensID: null,
    });
    const lens = (gear.lenses || [])[0];
    if (lens) applyLens(request, lens);
    return request;
  }

  function lensAperture(lens, focal) {
    const minF = Math.min(lens.focalMin, lens.focalMax);
    const maxF = Math.max(lens.focalMin, lens.focalMax);
    const clamped = Math.min(Math.max(focal, minF), maxF);
    if (maxF - minF < 0.5) return Math.max(lens.apertureWide, lens.apertureTele);
    const t = (clamped - minF) / (maxF - minF);
    return Math.pow(2, log2(lens.apertureWide) + (log2(lens.apertureTele) - log2(lens.apertureWide)) * t);
  }

  function applyLens(request, lens) {
    request.lensID = lens.id;
    request.focalLength = Math.min(Math.max(request.focalLength, Math.min(lens.focalMin, lens.focalMax)), Math.max(lens.focalMin, lens.focalMax));
    request.maxAperture = lensAperture(lens, request.focalLength);
  }

  function applyBody(shot) {
    const base = Math.max(shot.request.baseISO || 100, 50);
    const maxShutter = Math.max(shot.request.maxShutter || (1 / 8000), FASTEST);
    if (shot.result.shutter + 1e-9 < maxShutter) {
      const limited = snapShutterNearest(maxShutter);
      let iso = isoFor(shot.result.aperture, limited, shot.desiredEV);
      let aperture = shot.result.aperture;
      if (iso < 100) {
        iso = 100;
        const needed = apertureFor(limited, 100, shot.desiredEV);
        aperture = snapAperture(Math.min(Math.max(needed, shot.lensMax), 22), shot.lensMax);
        iso = isoFor(aperture, limited, shot.desiredEV);
      }
      shot.result = { aperture, shutter: limited, iso: snapISO(iso, 100, shot.sensor.hard) };
    }
    if (shot.result.iso + 0.5 < base) {
      const extra = log2(base / Math.max(shot.result.iso, 1));
      const faster = shot.result.shutter / Math.pow(2, extra);
      if (faster + 1e-9 >= maxShutter) {
        const snapped = snapShutterNearest(faster);
        shot.result = {
          aperture: shot.result.aperture,
          shutter: snapped,
          iso: snapISO(isoFor(shot.result.aperture, snapped, shot.desiredEV), base, 51200),
        };
      } else {
        const limited = snapShutterNearest(maxShutter);
        const needed = apertureFor(limited, base, shot.desiredEV);
        const aperture = needed > shot.result.aperture + 0.05
          ? snapAperture(Math.min(Math.max(needed, shot.lensMax), 22), shot.lensMax)
          : shot.result.aperture;
        shot.result = {
          aperture,
          shutter: limited,
          iso: snapISO(isoFor(aperture, limited, shot.desiredEV), base, 51200),
        };
      }
    } else if (shot.result.iso < base) {
      shot.result.iso = base;
    }
    return shot;
  }

  function flashAdvice(request, result, language) {
    const setup = request.flash;
    if (!setup || !setup.enabled) return null;
    const distance = Math.max(setup.distanceMeters || 3, 0.3);
    const gn = Math.max(setup.guideNumber || 40, 1) * Math.sqrt(Math.max(result.iso, 1) / 100) / Math.pow(2, Math.max(setup.modifierStops || 0, 0) / 2);
    const full = gn / distance;
    const match = 2 * log2(Math.max(full, 0.1) / Math.max(result.aperture, 0.1));
    const fill = match + 1;
    const hss = result.shutter + 1e-9 < (request.syncSpeed || 1 / 200);
    const syncSpeed = request.syncSpeed || 1 / 200;
    const place = setup.placement === "offCamera";
    const sync = hss
      ? (language === "en"
        ? "The recommended shutter is faster than the sync speed, so the flash needs high-speed sync or the shutter has to drop to " + fmtShutter(syncSpeed) + "."
        : "推荐快门快过同步速度，需要高速同步，或者把快门降到 " + fmtShutter(syncSpeed) + "。")
      : (language === "en"
        ? "The shutter is at or slower than the sync speed, so a normal flash exposure works."
        : "快门不快过同步速度，普通闪光可以同步。");
    let summary;
    if (language === "en") {
      summary = match < -0.3
        ? "At " + fmtAperture(result.aperture) + " and " + Math.round(distance) + " m, even full power is about " + fmtStops(-match) + " stops short. Move closer, raise ISO, or open the aperture. " + sync
        : "Full power would suit about " + fmtAperture(full) + ". To match the ambient aperture, set the flash about " + fmtStops(match) + " stops down. For fill, go one stop further, about " + fmtStops(fill) + " stops down, or set flash compensation to −1. " + (place ? "Distance is from the flash head to the subject." : "Distance is from the camera to the subject.") + " " + sync;
    } else if (match < -0.3) {
      summary = "在 " + fmtAperture(result.aperture) + "、" + fmtStops(distance) + " 米时，全功率仍大约欠 " + fmtStops(-match) + " 档。靠近一点、提高 ISO，或开大光圈。" + sync;
    } else {
      summary = "全功率大约适合 " + fmtAperture(full) + "。要和现场光圈一致，闪光大约减 " + fmtStops(match) + " 档。做补光再减 1 档，大约减 " + fmtStops(fill) + " 档，或把闪光补偿设为 −1。" + (place ? "距离按灯头到主体算。" : "距离按相机到主体算。") + sync;
    }
    return { fullPowerAperture: full, matchPowerStops: match, fillPowerStops: fill, fillCompensation: -1, needsHighSpeedSync: hss, summary };
  }

  function bracketPlan(request, shot, language) {
    const wide = ["landscape", "architecture", "night", "wedding"].indexOf(request.sceneID) >= 0 || request.backlight || request.weather === "snow";
    if (!wide) return null;
    const step = (request.backlight || request.weather === "snow") ? 1 : 2 / 3;
    const meter = shot.usesAutoISO || shot.mode === "aperture" || shot.mode === "shutter" || shot.mode === "program";
    const values = [-step, 0, step].map((offset) => {
      if (meter) {
        if (Math.abs(offset) < 0.05) return "0";
        return (offset > 0 ? "+" : "−") + fmtStops(Math.abs(offset));
      }
      return fmtShutter(snapShutterNearest(shot.result.shutter / Math.pow(2, offset)));
    });
    const reason = language === "en"
      ? (meter
        ? "This scene has a wide brightness range. Shoot three frames, " + fmtStops(step) + " stops apart, by changing exposure compensation. Keep aperture and the ISO ceiling fixed."
        : "This scene has a wide brightness range. Shoot three frames, " + fmtStops(step) + " stops apart, by changing the shutter. Keep aperture and ISO fixed.")
      : (meter
        ? "这个场景明暗跨度大。用曝光补偿拍三张，间隔 " + fmtStops(step) + " 档。光圈和自动 ISO 上限不要跟着改。"
        : "这个场景明暗跨度大。用快门拍三张，间隔 " + fmtStops(step) + " 档。光圈和 ISO 保持不变。");
    return { frames: 3, step, dial: meter ? (language === "en" ? "exposure compensation" : "曝光补偿") : (language === "en" ? "shutter" : "快门"), values, reason };
  }

  function histogramSketch(request, error) {
    const values = [];
    const center = 11 + error * 2;
    const highlight = (request.backlight || request.weather === "snow") ? 4.5 : 0;
    for (let index = 0; index < 24; index++) {
      const subject = Math.exp(-Math.pow(index - center, 2) / 18);
      const bright = highlight > 0 ? Math.exp(-Math.pow(index - (20 + highlight * 0.2), 2) / 8) * 0.85 : 0;
      const night = (request.light === "night" || request.light === "darkSky" || request.light === "indoorDim") ? Math.exp(-Math.pow(index - 4, 2) / 10) * 0.7 : 0;
      values.push(subject + bright + night);
    }
    const peak = Math.max.apply(null, values) || 1;
    return values.map((value) => value / peak);
  }

  function solve(request, profile) {
    const sensor = sensorOf(request.sensor);
    const focal = Math.min(Math.max(request.focalLength, 8), 800);
    const requestedMax = Math.min(Math.max(request.maxAperture, 0.95), 22);
    const lensMax = snapAperture(requestedMax, requestedMax);
    const crop = sensor.crop;
    const handheld = request.support === "handheld";
    const backlightApplied = request.backlight ? Math.max(profile.backlightStops || 0, 0) : 0;
    const ambient = ambientEV(request.light, request.weather);
    const incident = ambient.ev + (profile.exposureBias || 0);
    const bias = meterBias(request.weather, backlightApplied);
    const motionLimit = motionDuration(profile.motion && profile.motion[request.motion], focal, crop);
    const stabStops = request.stabilizationStops == null ? (STOPS[request.stabilization] || 0) : request.stabilizationStops;
    const handholdLimit = handheld ? handholdShutter(focal, crop, stabStops) : null;
    const stars = starLimit(focal, crop);
    const vibration = 1 / Math.max(focal * crop, 1);

    let desired = incident - backlightApplied;
    let astroMismatch = false;
    if (profile.policy === "astro") {
      if (request.light === "darkSky") desired = incident;
      else if (request.light === "night") desired = request.weather === "fog" ? -4 : -3.5;
      else { desired = incident; astroMismatch = true; }
    } else if (profile.policy === "moon") desired = 14;
    else if (profile.policy === "fireworks") desired = incident;

    const creative = creativeAperture(profile.aperture, lensMax, sensor);
    const mode = profile.policy === "aperturePriority" ? "aperture" : "manual";
    const usesAutoISO = profile.policy === "action" || profile.policy === "aperturePriority" || (profile.policy === "tripodStill" && handheld);
    const binding = [motionLimit, handholdLimit].filter((v) => v != null).reduce((min, v) => Math.min(min, v), Infinity);
    const floor = binding === Infinity ? SLOWEST : binding;

    let solved;
    if (profile.policy === "action") {
      solved = solveWithFloor(desired, creative, lensMax, floor, sensor.ok, sensor.hard, request.motion === "fast" ? sensor.action : null);
    } else if (profile.policy === "aperturePriority") {
      solved = solveWithFloor(desired, creative, lensMax, floor, sensor.ok, sensor.hard, null);
    } else if (profile.policy === "tripodStill") {
      solved = handheld
        ? solveWithFloor(desired, creative, lensMax, floor, sensor.clean, sensor.hard, null)
        : solveTripod(desired, creative, lensMax, sensor.hard);
    } else if (profile.policy === "astro") {
      if (handheld) {
        const astroFloor = Math.min(handholdLimit == null ? stars : handholdLimit, stars);
        solved = solveWithFloor(desired, snapAperture(lensMax, lensMax), lensMax, astroFloor, sensor.hard, sensor.hard, null);
      } else solved = solveAstro(desired, lensMax, stars, sensor.hard);
    } else if (profile.policy === "moon") {
      let moonFloor = vibration;
      if (handheld && handholdLimit != null) moonFloor = Math.min(moonFloor, handholdLimit);
      if (motionLimit != null) moonFloor = Math.min(moonFloor, motionLimit);
      solved = solveMoon(lensMax, moonFloor, sensor.ok, sensor.hard);
    } else {
      solved = solveFireworks(lensMax, handheld, handholdLimit);
    }

    let desiredEV = desired;
    if (profile.policy === "fireworks") desiredEV = meteredEV(solved.aperture, solved.shutter, solved.iso);
    const meteringDrives = usesAutoISO || mode === "aperture";
    let timer = profile.timer;
    if (!handheld && (profile.policy === "tripodStill" || profile.policy === "astro" || profile.policy === "moon" || profile.policy === "fireworks")) timer = "seconds2";
    let stability = null;
    if (handheld) stability = handholdLimit;
    else if (profile.policy === "moon") stability = vibration;

    return {
      request, profile, focal, lensMax, crop, sensor, incident, desiredEV, backlightApplied, meterBias: bias,
      motionLimit, handholdLimit, bindingFloor: binding === Infinity ? null : binding,
      starLimit: profile.policy === "astro" ? stars : null, stabilityLimit: stability, creative,
      result: solved, mode, usesAutoISO, exposureCompensation: meteringDrives ? bias : 0,
      timer, focusMode: profile.focusMode, focusArea: profile.focusArea, subjectDetection: profile.subjectDetection,
      drive: profile.drive, metering: (profile.policy === "fireworks" || (profile.policy === "astro" && !astroMismatch)) ? "manual" : profile.metering,
      fileFormat: profile.fileFormat, wantsDeepDOF: wantsDeep(profile.aperture), astroMismatch, day: ambient.day,
    };
  }

  function advice(id, titleZh, titleEn, valueZh, valueEn, reasonZh, reasonEn, language) {
    return {
      id,
      title: loc(language, titleZh, titleEn),
      value: loc(language, valueZh, valueEn),
      reason: loc(language, reasonZh, reasonEn),
    };
  }

  function parametersOf(shot, language) {
    const f = fmtAperture(shot.result.aperture);
    const lens = fmtAperture(shot.lensMax);
    const creative = fmtAperture(shot.creative);
    const shown = fmtShutter(shot.result.shutter);
    const sensorName = loc(language, shot.sensor.zh, shot.sensor.en);
    const equiv = fmtMm(shot.focal * shot.crop);
    const items = [];

    if (shot.mode === "manual" && shot.usesAutoISO) {
      items.push(advice("mode", "拍摄模式", "Mode", "M · 手动 + 自动 ISO", "M · Manual + Auto ISO",
        "光圈和快门都按这个场景锁死，ISO 跟着光线走。不用快门优先，是为了不让相机在变暗时擅自收光圈。",
        "Aperture and shutter stay locked for the scene; ISO follows the light. Shutter priority is avoided so the body cannot stop the lens down on its own.",
        language));
    } else if (shot.mode === "manual") {
      items.push(advice("mode", "拍摄模式", "Mode", "M · 手动", "M · Manual",
        "光圈、快门、ISO 都按计算值拨。固定 ISO 的 M 档里，曝光补偿通常不起作用。",
        "Dial aperture, shutter, and ISO yourself. Exposure compensation usually does nothing in manual with a fixed ISO.",
        language));
    } else {
      items.push(advice("mode", "拍摄模式", "Mode", "A · 光圈优先", "A · Aperture priority",
        "这张照片先看景深，所以锁光圈。快门是预计值，请看它有没有慢过安全快门；自动 ISO 到顶以后，相机会继续放慢快门。",
        "Depth of field comes first, so the aperture is locked. The shutter shown is what the meter should choose. Once Auto ISO hits its ceiling the body will slow the shutter further.",
        language));
    }

    const fromCreative = 2 * log2(shot.result.aperture / shot.creative);
    let apZh, apEn;
    if (shot.profile.policy === "fireworks") {
      apZh = shot.request.support === "tripod"
        ? "烟花用 " + f + " 让光点细一点，也给焦平面留余量。ISO 保持很低，曝光时间去记录光迹。"
        : "手持只能开到 " + f + " 多接一点光。光迹会很短，脚架才是烟花的正常拍法。";
      apEn = shot.request.support === "tripod"
        ? "Fireworks use " + f + " so the bursts stay thin and focus has some room. ISO stays low; time records the trail."
        : "Handheld, " + f + " is as much light as this compromise can take. A tripod is the real fireworks setup.";
    } else if (shot.profile.policy === "moon") {
      apZh = "月亮十一：月面是被太阳照亮的，从 " + creative + " 起算。长焦若必须加快快门，再把光圈打开或提高 ISO，而不是按夜景去狂开。";
      apEn = "Looney 11 starts at " + creative + " because the moon's surface is sunlit. Open up or raise ISO rather than exposing it like a night landscape.";
    } else if (shot.profile.policy === "astro") {
      apZh = "星空几乎全开（" + f + "）。镜头最大光圈是 " + lens + "。只有在 ISO 仍然从容时才收 1/3 档换边角。";
      apEn = "Astro stays nearly wide open at " + f + ". The lens opens to " + lens + ".";
    } else if (fromCreative > 0.4) {
      apZh = "创作上想用 " + creative + "，但按这个光圈会超过快门上限还过曝，所以收到 " + f + "。";
      apEn = "The picture wanted " + creative + ", but that still overexposed at the fastest shutter, so it is stopped down to " + f + ".";
    } else if (fromCreative < -0.4) {
      apZh = "原本倾向 " + creative + "，但那样 ISO 会过高，所以打开到 " + f + "（镜头最大 " + lens + "）。景深会比最初设想更浅。";
      apEn = creative + " pushed ISO too high, so the lens is opened to " + f + " (maximum " + lens + ").";
    } else if (shot.profile.aperture.type === "nearWideOpen") {
      apZh = "从最大光圈 " + lens + " 收到约 1/3 档的 " + f + "。长焦和变焦通常在这一档比全开更锐；如果后面 ISO 不够，会再打开。";
      apEn = "Stopped about a third from the maximum " + lens + ", to " + f + ".";
    } else if (shot.profile.aperture.type === "deep") {
      apZh = sensorName + "的风景和建筑用 " + f + "，景深和衍射大致相当于全画幅 f/8。不要为了“更清晰”收到 f/16。";
      apEn = "On " + sensorName + ", " + f + " is the landscape aperture: depth of field and diffraction similar to f/8 on full frame.";
    } else if (shot.profile.aperture.type === "shallow") {
      apZh = "用 " + f + " 把主体从背景里剥出来。镜头最大是 " + lens + "。人多或想要全身都实，再收到 f/4 左右。";
      apEn = f + " separates the subject. This lens opens to " + lens + " and no further.";
    } else if (shot.profile.aperture.type === "moderate") {
      apZh = "用 " + f + " 换一层比较深的景深，街拍或环境人像能同时留下背景。";
      apEn = f + " keeps a useful depth of field so the place stays in the picture.";
    } else {
      apZh = "这个题材把光圈固定在 " + f + "。";
      apEn = "This scene keeps the aperture at " + f + ".";
    }
    items.push(advice("aperture", "光圈", "Aperture", f, f, apZh, apEn, language));

    let shZh, shEn;
    if (shot.profile.policy === "fireworks") {
      shZh = shot.request.support === "tripod" ? shown + " 用来留下烟花的光迹。可以在 2″ 到 8″ 之间试，或用 B 门自己数。" : "手持只能用 " + shown + "，否则机身会抖。这几乎拍不出光迹。";
      shEn = shot.request.support === "tripod" ? shown + " records the trail. Try anything from 2s to 8s, or Bulb." : "Handheld is limited to " + shown + " or the camera shakes.";
    } else if (shot.profile.policy === "astro") {
      const limit = fmtShutter(shot.starLimit || shot.result.shutter);
      shZh = shot.request.support === "tripod"
        ? "快门上限用 400 法则：t ≤ 400 /（" + fmtMm(shot.focal) + " mm × " + fmtMm(shot.crop) + "）≈ " + limit + "。比 500 法则更适合高像素机身。现在取 " + shown + "。"
        : "手持安全快门约 " + shown + "，但星星在 " + limit + " 之后就会拖线。请改用脚架。";
      shEn = "The 400 rule caps the shutter near " + limit + ". " + shown + " is the setting used here.";
    } else if (shot.profile.policy === "moon") {
      shZh = "月面按日光来曝光，但 " + fmtMm(shot.focal) + " mm（等效 " + equiv + " mm）即使上脚架也不宜慢于倒数法则。快门是 " + shown + "，不够的亮度用 ISO 补。";
      shEn = "The moon is a daylight exposure, but " + equiv + " mm equivalent should still respect the reciprocal rule. Shutter is " + shown + ".";
    } else if (shot.profile.policy === "tripodStill" && shot.request.support === "tripod") {
      shZh = "脚架上快门可以变长。光圈停在景深合适的一档、ISO 尽量 " + Math.round(shot.request.baseISO || 100) + "，算出来是 " + shown + "。超过 1 秒就用 2 秒延时或快门线。";
      shEn = "On a tripod the shutter can run long. With ISO near " + Math.round(shot.request.baseISO || 100) + ", that is " + shown + ".";
    } else {
      const motionText = shot.motionLimit == null ? null : fmtShutter(shot.motionLimit);
      const holdText = shot.handholdLimit == null ? null : fmtShutter(shot.handholdLimit);
      const spedUp = shot.bindingFloor != null && shot.result.shutter < shot.bindingFloor * 0.8;
      const stops = fmtStops(shot.request.stabilizationStops == null ? (STOPS[shot.request.stabilization] || 0) : shot.request.stabilizationStops);
      let hold = shot.request.support === "handheld"
        ? "手持 " + fmtMm(shot.focal) + " mm × 裁切 " + fmtMm(shot.crop) + "，等效 " + equiv + " mm。防抖按 " + stops + " 档计算，安全快门约 " + (holdText || "—") + "。"
        : "脚架承担了机身稳定，倒数法则不再限制快门。";
      let holdEn = shot.request.support === "handheld"
        ? (Math.abs(shot.crop - 1) < 0.01
          ? "Handheld " + fmtMm(shot.focal) + " mm. The safe shutter is about " + (holdText || "—") + "."
          : "Handheld " + fmtMm(shot.focal) + " mm at " + fmtMm(shot.crop) + "× is " + equiv + " mm equivalent. The safe shutter is about " + (holdText || "—") + ".")
        : "The tripod takes care of camera shake.";
      const motion = motionText ? "主体动态要求大约 " + motionText + "，并且焦距越长越要快。" : "主体按静止处理，没有额外的动态快门。";
      const motionEn = motionText ? "Subject motion wants about " + motionText + "." : "The subject is treated as still.";
      let spend = "两者取更快的一个，得到 " + shown + "。";
      let spendEn = "The faster of those limits is " + shown + ".";
      if (spedUp) {
        if (shot.result.iso <= 200) {
          spend = "光线够用，快门可以快于安全下限，ISO 仍留在低位，得到 " + shown + "。";
          spendEn = "There is enough light to go faster than the safe minimum and still keep ISO low, so the shutter is " + shown + ".";
        } else {
          spend = "光线还有余量，所以没有停在最低安全快门，而是加快到 " + shown + "，用还能接受的 ISO 换更清晰的瞬间。";
          spendEn = "There is light to spare, so the shutter is pushed to " + shown + ".";
        }
      }
      shZh = hold + motion + spend;
      shEn = holdEn + " " + motionEn + " " + spendEn;
    }
    const shutterTitleZh = shot.mode === "aperture" ? "快门（预计）" : "快门";
    const shutterTitleEn = shot.mode === "aperture" ? "Shutter (expected)" : "Shutter";
    items.push(advice("shutter", shutterTitleZh, shutterTitleEn, shown, shown, shZh, shEn, language));

    const autoMax = shot.usesAutoISO ? Math.min(shot.sensor.hard, Math.max(shot.sensor.ok, shot.result.iso)) : null;
    const autoMin = Math.round(shot.request.baseISO || 100);
    if (shot.usesAutoISO && autoMax != null) {
      const ceiling = Math.round(autoMax);
      items.push(advice("iso", "感光度", "ISO",
        "自动 " + autoMin + "–" + ceiling + "（预计 " + Math.round(shot.result.iso) + "）",
        "Auto " + autoMin + "–" + ceiling + " (about " + Math.round(shot.result.iso) + ")",
        "预计此刻 " + fmtISO(shot.result.iso) + "。自动 ISO 从 " + autoMin + " 起，上限放到 " + ceiling + "，是这块" + shot.sensor.zh + "还能用的范围。",
        "Expect about " + fmtISO(shot.result.iso) + ". Auto ISO starts at " + autoMin + ". The ceiling is " + ceiling + " on this " + shot.sensor.en + " sensor.",
        language));
    } else {
      items.push(advice("iso", "感光度", "ISO", fmtISO(shot.result.iso), fmtISO(shot.result.iso),
        "固定 " + fmtISO(shot.result.iso) + "。这个题材不交给自动 ISO，避免相机在变暗时自己加感。",
        "ISO stays at " + Math.round(shot.result.iso) + ". This scene does not hand sensitivity to Auto ISO.",
        language));
    }

    const ec = shot.exposureCompensation;
    const ecText = Math.abs(ec) < 0.05 ? "0" : (ec > 0 ? "+" : "−") + fmtStops(Math.abs(ec));
    let ecZh, ecEn;
    if (ec > 0.05) {
      ecZh = "测光会把" + (shot.request.weather === "snow" ? "白雪" : shot.request.weather === "fog" ? "雾" : "主体") + "测暗，所以补偿 " + ecText + "。这组光圈快门已经按想要的亮度算过，不要再把补偿加进手动曝光里。";
      ecEn = "The meter reads this scene dark, so compensation is " + ecText + ". Do not also bake that into a manual exposure.";
    } else if (shot.meterBias > 0.05) {
      ecZh = "固定手动曝光，补偿保持 0。若改用 A 档或自动 ISO，测光需要 " + (shot.request.weather === "snow" ? "+1.0" : "+" + fmtStops(shot.meterBias)) + "，否则高光会发灰。";
      ecEn = "Fixed manual exposure, so compensation stays at 0. In an auto mode the meter needs about +" + fmtStops(shot.meterBias) + ".";
    } else {
      ecZh = "没有雪、雾或逆光把测光带偏，补偿保持 0。";
      ecEn = "Snow, fog, and backlight are not pulling the meter, so compensation stays at 0.";
    }
    items.push(advice("exposureCompensation", "曝光补偿", "Exposure comp.", ecText, ecText, ecZh, ecEn, language));

    const wb = whiteBalance(shot, language);
    items.push(wb);

    const focus = focusAdvice(shot, language);
    items.push(focus.mode, focus.area, focus.detect, focus.drive);

    const meterMap = {
      evaluative: ["评价测光", "Evaluative", "评价测光先看整张画面。雪、雾和逆光时以曝光补偿为准，不要只看取景器里的 ±0。", "Evaluative metering reads the whole frame. In snow, fog, or backlight, trust the compensation."],
      spot: ["点测光", "Spot", "点测光只看很小一块。对准你要保留层次的位置，然后锁定曝光。", "Spot metering reads a tiny patch. Aim it at the tone you want to keep."],
      centerWeighted: ["中央重点", "Center-weighted", "中央重点更看画面中间。主体在中间时好用，构图偏了要重新测。", "Center-weighted metering favors the middle of the frame."],
      manual: ["手动，不看测光", "Manual, ignore the meter", "这个题材的曝光不来自测光表。按上面的光圈、快门和 ISO 拨，不要被测光的 ±0 带跑。", "This exposure does not come from the meter. Dial the numbers above."],
    };
    const meter = meterMap[shot.metering] || meterMap.evaluative;
    items.push(advice("metering", "测光", "Metering", meter[0], meter[1], meter[2], meter[3], language));

    if (shot.timer !== "off") {
      const seconds = shot.timer === "seconds5" ? "5" : "2";
      items.push(advice("timer", "延时", "Timer", seconds + " 秒", seconds + " s",
        "用 " + seconds + " 秒延时，等手指离开机身再曝光，减少快门震动。",
        "A " + seconds + "-second timer lets your hand leave the camera before the exposure.",
        language));
    }

    items.push(stabilizationAdvice(shot, language));
    items.push(fileAdvice(shot, language));
    return items;
  }

  function whiteBalance(shot, language) {
    const daylight = ["日光 5200K", "Daylight 5200K"];
    const cloudy = ["阴天 6000K", "Cloudy 6000K"];
    const auto = ["自动", "Auto"];
    let value = daylight;
    let zh = "日光下用日光白平衡，颜色最接近眼睛看到的样子。";
    let en = "Daylight white balance in daylight is the closest match to what the eye sees.";
    const policy = shot.profile.whiteBalance;
    const light = shot.request.light;
    const weather = shot.request.weather;
    if (policy === "daylight") {
      zh = "这个题材要固定的日光色温，避免自动白平衡在每一张之间漂移。RAW 里仍可再调。";
      en = "This scene wants a fixed daylight balance so Auto WB does not drift. RAW can still be edited.";
    } else if (policy === "tungstenOrAuto") {
      value = ["自动，或 3200–4000K", "Auto, or 3200–4000K"];
      zh = "室内光源经常是钨丝灯和 LED 混在一起。先用自动，若整场都是暖黄灯再固定到 3200–4000K。务必拍 RAW。";
      en = "Indoor light is often tungsten mixed with LED. Start on Auto, and shoot RAW.";
    } else if (policy === "autoMixed") {
      value = auto;
      zh = "光源不单一，自动白平衡更省事。颜色是否准确交给 RAW。";
      en = "The light is mixed, so Auto WB is the practical choice. Settle the color in RAW.";
    } else if (weather === "fog" || light === "overcast" || (weather === "cloudy" && shot.day)) {
      value = cloudy;
      zh = "阴天或雾的光谱偏冷，阴天白平衡让肤色和石头不发青。";
      en = "Overcast and fog are cool. Cloudy WB keeps skin and stone from going cyan.";
    } else if (weather === "snow" && shot.day) {
      zh = "雪地用日光。阴影里的雪容易偏蓝，若整张都在阴影里，再改阴天或加 200K。";
      en = "Snow in sun wants daylight. Snow in shade goes blue.";
    } else if (light === "goldenHour") {
      zh = "黄金时刻用日光，把暖调留下来。自动白平衡会把它拉回中性。";
      en = "Golden hour wants daylight so the warmth stays.";
    } else if (light === "blueHour") {
      zh = "蓝调用日光，蓝色才会留下。自动白平衡会把蓝调抵消掉。";
      en = "Blue hour wants daylight so the blue remains.";
    } else if (light === "night" || light === "indoorBright" || light === "indoorDim") {
      value = auto;
      zh = "夜晚和室内光源混杂，先用自动。RAW 可以事后统一。";
      en = "Night and indoor light is mixed, so start on Auto.";
    } else if (light === "darkSky") {
      zh = "星空从日光 5200K 起步，天空不会被偏暖的灯火预设染黄。";
      en = "Start the night sky at daylight 5200K so it is not stained by a tungsten preset.";
    }
    return advice("whiteBalance", "白平衡", "White balance", value[0], value[1], zh, en, language);
  }

  function focusAdvice(shot, language) {
    let mode;
    if (shot.focusMode === "afC") {
      const why = shot.subjectDetection === "humanEye"
        ? ["连续对焦。佳能称为 Servo。人会呼吸和晃，眼部对焦配合 AF-C 比单次更稳。", "Continuous AF. People breathe and sway, so eye AF plus AF-C is steadier."]
        : shot.subjectDetection === "animal" || shot.subjectDetection === "animalEye"
          ? ["连续对焦。佳能称为 Servo。鸟和动物不会停住等你对焦，半按或背键要一直跟。", "Continuous AF. Birds and animals will not hold still."]
          : ["连续对焦，主体一动就修正。佳能称为 Servo，尼康和索尼也是 AF-C。", "Continuous AF keeps correcting as the subject moves."];
      mode = advice("focusMode", "对焦模式", "Focus", "AF-C · 连续对焦", "AF-C · Continuous", why[0], why[1], language);
    } else if (shot.focusMode === "manual") {
      mode = advice("focusMode", "对焦模式", "Focus", "MF · 手动对焦", "MF · Manual",
        "对到无限远或一颗亮星后改手动，避免相机在黑暗里反复拉风箱。",
        "Focus at infinity or on a bright star, then switch to manual so the lens does not hunt.",
        language);
    } else {
      mode = advice("focusMode", "对焦模式", "Focus", "AF-S · 单次对焦", "AF-S · Single",
        "半按锁定焦点，适合不再移动的主体。重新构图前先确认焦点没有落在背景上。",
        "Half-press locks focus. Check that focus did not fall on the background before you recompose.",
        language);
    }
    const areas = {
      single: ["单点", "Single point", "单点对在眼睛或主体边缘上，构图时不要让焦点滑到背景。", "A single point on the eye or the edge you care about."],
      zone: ["区域", "Zone", "区域对焦给主体一点活动余地，又不会像广域那样跳到最近的树枝。", "A zone gives the subject room without jumping to the nearest branch."],
      wide: ["广域 / 跟踪", "Wide / tracking", "广域跟踪让相机自己找主体。背景杂乱时改回区域或单点。", "Wide tracking lets the camera find the subject. Switch back when the background is busy."],
      center: ["中央", "Center", "中央点最稳。对上以后锁定，再重新构图。", "The center point is the most reliable. Lock it, then recompose."],
    };
    const area = areas[shot.focusArea] || areas.single;
    const detectMap = {
      off: ["关闭", "Off", "这个题材不靠主体识别。自己把焦点放在要实的地方。", "This scene does not use subject detection. Place the point yourself."],
      humanEye: ["人眼", "Human eye", "打开人眼识别，优先近处的眼睛。戴墨镜或侧脸失败时改单点。", "Turn on eye detection and prefer the nearer eye."],
      animal: ["动物", "Animal", "打开动物识别，优先身体轮廓。能稳定识别眼睛时再切到动物眼。", "Animal detection tracks the body. Switch to animal-eye when the eye stays detected."],
      animalEye: ["动物眼", "Animal eye", "动物眼对在眼睛上。鸟太小或逆光失败时，改区域对焦自己放点。", "Animal eye aims at the eye. If the bird is tiny, place a zone yourself."],
    };
    const detect = detectMap[shot.subjectDetection] || detectMap.off;
    const drives = {
      single: ["单张", "Single", "单张就够。连拍只会让你多选，不会让这张更实。", "One frame is enough. A burst will not make this picture sharper."],
      lowBurst: ["低速连拍", "Low burst", "低速连拍留住一个表情或一次抬头，又不会像高速连拍那样无法筛选。", "A short burst keeps one expression without an uneditable pile of frames."],
      highBurst: ["高速连拍", "High burst", "高速连拍，并且如果机身有“对焦优先”就用它。关键瞬间只存在于其中一两帧。", "High-speed burst, and focus-priority if the body offers it. The moment lives in one or two frames."],
    };
    const drive = drives[shot.drive] || drives.single;
    return {
      mode,
      area: advice("focusArea", "对焦区域", "Focus area", area[0], area[1], area[2], area[3], language),
      detect: advice("subjectDetection", "主体识别", "Subject detection", detect[0], detect[1], detect[2], detect[3], language),
      drive: advice("drive", "驱动", "Drive", drive[0], drive[1], drive[2], drive[3], language),
    };
  }

  function stabilizationAdvice(shot, language) {
    if (shot.request.support !== "handheld") {
      return advice("stabilization", "防抖", "Stabilization", "关闭", "Off",
        "上了脚架就关掉机身防抖和镜头防抖。防抖元件在没有抖动时会自己慢慢漂，长曝光反而糊。",
        "On a tripod, turn body and lens stabilization off. The element drifts when nothing is shaking.",
        language);
    }
    if (shot.request.stabilization === "off") {
      return advice("stabilization", "防抖", "Stabilization", "未配备，保持关闭", "None, leave off",
        "没有防抖可用，安全快门就是完整的倒数法则。想再慢就靠脚架或把肘支住。",
        "With no stabilization, the reciprocal rule is the whole limit.",
        language);
    }
    const names = {
      optical: ["镜头防抖", "Lens stabilization"],
      ibis: ["机身防抖", "IBIS"],
      both: ["机身 + 镜头防抖", "IBIS + lens stabilization"],
    };
    const name = names[shot.request.stabilization] || names.ibis;
    return advice("stabilization", "防抖", "Stabilization", "开启" + name[0], name[1] + " on",
      "手持时打开" + name[0] + "。计算里只计了保守档数，不要按说明书上的 7 档去放慢快门。",
      "Turn " + name[1] + " on while handholding. The math only credits a conservative number of stops.",
      language);
  }

  function fileAdvice(shot, language) {
    if (shot.fileFormat === "rawPlusJPEG") {
      return advice("fileFormat", "文件格式", "File format", "RAW + JPEG", "RAW + JPEG",
        "当天可能要交片，JPEG 能直接选；RAW 留下白纱和混合光源的后期余地。",
        "You may have to deliver today, so JPEG can be picked at once. RAW keeps room for mixed light.",
        language);
    }
    if (shot.fileFormat === "jpeg") {
      return advice("fileFormat", "文件格式", "File format", "JPEG", "JPEG",
        "这个题材用 JPEG 即可。若还要后期，改成 RAW。",
        "JPEG is enough here. Switch to RAW if you still want to edit.",
        language);
    }
    return advice("fileFormat", "文件格式", "File format", "RAW", "RAW",
      "拍 RAW。白平衡、高光和降噪都留到后期，机内 JPEG 会把这些决定做死。",
      "Shoot RAW. Leave white balance, highlights, and noise for later.",
      language);
  }

  function tipsFor(scene, variant, shot, error, language) {
    const lines = [];
    (scene.tips || []).forEach((tip) => lines.push(textOf(tip, language)));
    if (variant) (variant.tips || []).forEach((tip) => lines.push(textOf(tip, language)));
    if (error > 0.45) lines.push(loc(language, "按相机做得到的最快快门和最小光圈，仍然大约亮 " + fmtStops(error) + " 档。加同档数的 ND，或等到光弱下来。", "The frame is still about " + fmtStops(error) + " stops hot. Add ND, or wait for the light to drop."));
    if (error < -0.45) lines.push(loc(language, "已经开到镜头最大、ISO 也到了上限，仍大约暗 " + fmtStops(-error) + " 档。", "The lens is wide open and ISO is at its ceiling, and the frame is still about " + fmtStops(-error) + " stops dark."));
    if (shot.result.iso > shot.sensor.clean) lines.push(loc(language, "ISO 高于这块传感器的干净区间。对焦点要准，后期只做轻度降噪。", "ISO is above the clean range. Focus has to be exact, and denoise lightly."));
    if (shot.request.weather === "snow") lines.push(loc(language, "雪是高反射。手动按现在这组即可；一旦交给测光，补偿 +1.0，否则白雪变灰。", "Snow is highly reflective. If the meter is driving exposure, set +1.0 or the snow goes gray."));
    if (shot.request.weather === "fog") lines.push(loc(language, "雾会骗测光，也会吃掉对比。自动曝光可再加 +0.3 到 +0.7。", "Fog fools the meter. In an auto mode, add +0.3 to +0.7."));
    if (shot.backlightApplied >= 0.7) lines.push(loc(language, "这组曝光是为了保住主体。如果想要剪影，按环境光来，并再减 0.7 到 1 档。", "This exposure saves the subject. For a silhouette, expose for the background and take another stop away."));
    if (shot.request.backlight && (shot.profile.backlightStops || 0) === 0) lines.push(loc(language, "这个题材不按逆光去加曝光。逆光在这里是光本身，而不是需要补亮的脸。", "This scene does not add exposure for backlight."));
    if (shot.request.support === "tripod" && shot.request.stabilization !== "off") lines.push(loc(language, "记得真正把防抖拨到关闭。只在参数表上写“关闭”而机身仍开着，长曝光还是会糊。", "Actually switch stabilization off."));
    if (shot.profile.policy === "astro" && shot.request.support === "handheld") lines.push(loc(language, "星空请用脚架，并关闭防抖和长时间曝光降噪。", "Use a tripod for the sky, and turn stabilization and long-exposure noise reduction off."));
    else if (shot.profile.policy === "astro") lines.push(loc(language, "若要后期堆栈，关掉长时间曝光降噪和高 ISO 降噪。对焦放大一颗亮星。", "If you will stack, turn noise reduction off. Magnify a bright star."));
    if (shot.astroMismatch) lines.push(loc(language, "当前光线不是暗夜或城市夜空。要拍银河，请把光线改成「暗夜」。", "This is not dark-sky light. For the Milky Way, set the light to dark sky."));
    if (shot.request.weather === "rain") lines.push(loc(language, "雨会打湿镜头前组。遮光罩和一块布比再开一档光圈有用。", "Rain hits the front element. A hood and a cloth matter more than another stop."));
    if (shot.profile.policy === "tripodStill" && shot.request.support === "tripod") lines.push(loc(language, "对焦大约放在画面纵深的前三分之一。光圈已经考虑衍射，不必再收。", "Focus about a third of the way into the scene. Do not stop down further."));
    if ((shot.request.sceneID === "birds" || shot.request.sceneID === "sports") && shot.request.motion === "fast") lines.push(loc(language, "如果想表现速度，可以改成横向追随：快门放慢到 1/60–1/125，主体跟着走。", "To show speed, pan at 1/60–1/125 and follow the subject."));
    if (shot.request.sceneID === "wedding") lines.push(loc(language, "白纱和白衬衫可以再加 +0.3 到 +0.7，否则衣服发灰。仪式上用静音快门。", "A white dress can take another +0.3 to +0.7. At the ceremony use the silent shutter."));
    if (shot.profile.policy === "moon") lines.push(loc(language, "这组只照顾月面。想同时留下地面，需要包围曝光或后期合成。", "This exposure is only for the moon's surface. A moonlit landscape needs a second frame."));
    if (shot.profile.policy === "fireworks" && shot.request.support === "handheld") lines.push(loc(language, "手持烟花只是权宜。脚架、ISO 100、f/8、数秒曝光才是能看的光迹。", "Handheld fireworks are a compromise. A tripod, ISO 100, f/8, and a few seconds draws the burst."));
    if (shot.result.aperture > shot.sensor.diffraction + 0.3) lines.push(loc(language, "光圈已经进入衍射。除非必须再换景深，否则不要继续收。", "The aperture is into diffraction. Do not stop down further."));
    const seen = [];
    lines.forEach((line) => { if (line && seen.indexOf(line) < 0) seen.push(line); });
    return seen;
  }

  function warningsFor(shot, error, language) {
    const notes = [];
    if (error > 0.45) notes.push({ id: "over", severity: "serious", message: loc(language, "最快快门和可用的最小光圈仍然大约过曝 " + fmtStops(error) + " 档，需要 ND。", "Even the fastest shutter is about " + fmtStops(error) + " stops over. You need an ND filter.") });
    if (error < -0.45) notes.push({ id: "under", severity: "serious", message: loc(language, "按可接受的最高 ISO 仍然大约欠曝 " + fmtStops(-error) + " 档。", "Even at the highest acceptable ISO the frame is about " + fmtStops(-error) + " stops under.") });
    if (shot.profile.policy === "astro" && shot.request.support === "handheld") notes.push({ id: "astroHandheld", severity: "serious", message: loc(language, "手持拍不到点状星空。下面的快门要么拖线，要么严重欠曝。", "Point stars are not a handheld picture.") });
    if (shot.profile.policy === "fireworks" && shot.request.support === "handheld") notes.push({ id: "fireworksHandheld", severity: "caution", message: loc(language, "手持烟花几乎没有光迹，强烈建议脚架。", "Handheld fireworks barely leave a trail.") });
    if (shot.result.iso > shot.sensor.ok + 1) notes.push({ id: "noise", severity: "caution", message: loc(language, "预计 ISO " + Math.round(shot.result.iso) + " 已高于这块传感器比较稳妥的上限。", "The expected ISO is above a practical ceiling for this sensor.") });
    return notes;
  }

  function summaryOf(shot, language) {
    if (shot.profile.policy === "fireworks") {
      return loc(language, "烟花是点光源，不按环境 EV 计算。用低感、较小光圈和数秒曝光记录光迹。", "Fireworks are point sources. Low ISO, a smaller aperture, and a few seconds record the trail.");
    }
    if (shot.profile.policy === "moon") {
      return loc(language, "月面按月亮十一，目标约 EV 14，而不是夜景。等效焦距 " + fmtMm(shot.focal * shot.crop) + " mm。", "The moon uses Looney 11, about EV 14. Equivalent focal length " + fmtMm(shot.focal * shot.crop) + " mm.");
    }
    const back = shot.backlightApplied > 0 ? loc(language, "逆光已多给 " + fmtStops(shot.backlightApplied) + " 档。", "Backlight adds " + fmtStops(shot.backlightApplied) + " stops. ") : "";
    return loc(language,
      "按入射光约 EV " + shot.desiredEV.toFixed(1) + " 计算。" + back + "以直方图为准，这是起点。",
      "Calculated for about EV " + shot.desiredEV.toFixed(1) + ". " + back + "Check the histogram; this is a starting point.");
  }

  function recommend(catalog, request, language) {
    const lang = language || "zh-Hans";
    const scene = sceneById(catalog, request.sceneID);
    if (!scene) {
      return { missing: true, summary: loc(lang, "找不到这个场景。", "That scene is missing."), parameters: [], tips: [], warnings: [] };
    }
    const profile = mergeProfile(normalizeProfile(scene.profile), (scene.variants || []).find((v) => v.id === request.variantID)?.profile);
    const variant = (scene.variants || []).find((v) => v.id === request.variantID) || null;
    const shot = applyBody(solve(request, profile));
    const achieved = meteredEV(shot.result.aperture, shot.result.shutter, shot.result.iso);
    const error = shot.desiredEV - achieved;
    return {
      sceneTitle: textOf(scene.name, lang),
      variantTitle: variant ? textOf(variant.name, lang) : "",
      summary: summaryOf(shot, lang),
      mode: shot.mode,
      usesAutoISO: shot.usesAutoISO,
      exposure: shot.result,
      exposureCompensation: shot.exposureCompensation,
      targetEV: shot.desiredEV,
      achievedEV: achieved,
      exposureErrorStops: error,
      parameters: parametersOf(shot, lang),
      tips: tipsFor(scene, variant, shot, error, lang),
      warnings: warningsFor(shot, error, lang),
      context: {
        lensMaxAperture: shot.lensMax,
        motionLongest: shot.motionLimit,
        stabilityLongest: shot.stabilityLimit,
        starLongest: shot.starLimit,
        diffractionAperture: shot.sensor.diffraction,
        creativeAperture: shot.creative,
        wantsDeepDOF: shot.wantsDeepDOF,
        cleanISO: shot.sensor.clean,
        noisyISO: shot.sensor.ok,
        fastestShutter: request.maxShutter || (1 / 8000),
        highlightSensitive: request.weather === "snow",
        handheld: request.support === "handheld",
      },
      bracket: bracketPlan(request, shot, lang),
      histogram: histogramSketch(request, error),
      flash: flashAdvice(request, shot.result, lang),
    };
  }

  function normalize(raw) {
    return String(raw || "").normalize("NFD").replace(/\p{M}/gu, "").toLowerCase().replace(/[\s\-_·]/g, "");
  }

  function scoreQuery(query, title, keywords, pinyin, summary, exactBoost) {
    let best = 0;
    const normalizedTitle = normalize(title);
    if (normalizedTitle === query) best = Math.max(best, 100);
    else if (normalizedTitle.includes(query)) best = Math.max(best, 86);
    (keywords || []).forEach((keyword) => {
      const normalized = normalize(keyword);
      if (normalized === query) best = Math.max(best, exactBoost);
      else if (normalized.includes(query) || (query.includes(normalized) && normalized.length >= 2)) best = Math.max(best, 80);
    });
    const latin = /^[\u0000-\u007f]*$/.test(query);
    if (!latin || query.length >= 2) {
      (pinyin || []).forEach((syllable) => {
        const normalized = normalize(syllable);
        if (normalized === query) best = Math.max(best, 92);
        else if (normalized.startsWith(query) || normalized.includes(query)) best = Math.max(best, 74);
      });
      if (normalize(summary).includes(query)) best = Math.max(best, 46);
    }
    return best;
  }

  function search(catalog, query, language) {
    const normalized = normalize(query);
    if (!normalized) return [];
    const lang = language || "zh-Hans";
    const hits = [];
    (catalog.scenes || []).forEach((scene) => {
      const keywords = (scene.keywords || []).concat(...(scene.variants || []).map((v) => v.keywords || []));
      const pinyin = (scene.pinyin || []).concat(...(scene.variants || []).map((v) => v.pinyin || []));
      const title = textOf(scene.name, lang);
      const summary = textOf(scene.summary, lang);
      const score = scoreQuery(normalized, title, keywords, pinyin, summary, 96);
      if (score > 0) hits.push({ id: "scene:" + scene.id, kind: "scene", sceneID: scene.id, title, subtitle: summary, symbol: scene.symbol, score });
    });
    (catalog.presets || []).forEach((preset) => {
      const title = textOf(preset.title, lang);
      const summary = textOf(preset.detail, lang);
      let score = scoreQuery(normalized, title, preset.keywords, preset.pinyin, summary, 110);
      if (normalize(title) === normalized) score = Math.max(score, 112);
      if (score > 0) {
        const symbol = (sceneById(catalog, preset.sceneID) || {}).symbol || "magnifyingglass";
        hits.push({ id: "preset:" + preset.id, kind: "preset", presetID: preset.id, title, subtitle: summary, symbol, score });
      }
    });
    hits.sort((a, b) => b.score - a.score || (a.title < b.title ? -1 : 1));
    return hits;
  }

  function nextAperture(current, wider, lensMax) {
    const allowed = APERTURES.filter((f) => f + 1e-6 >= lensMax);
    let index = 0;
    let best = Infinity;
    allowed.forEach((f, i) => {
      const dist = Math.abs(log2(f / current));
      if (dist < best) { best = dist; index = i; }
    });
    const next = wider ? index - 1 : index + 1;
    return allowed[next] != null ? allowed[next] : allowed[index];
  }
  function nextShutter(current, faster) {
    let index = 0;
    let best = Infinity;
    SHUTTERS.forEach((t, i) => {
      const dist = Math.abs(log2(t / current));
      if (dist < best) { best = dist; index = i; }
    });
    const next = faster ? index + 1 : index - 1;
    return SHUTTERS[next] != null ? SHUTTERS[next] : SHUTTERS[index];
  }
  function nextISO(current, higher) {
    let index = 0;
    let best = Infinity;
    ISOS.forEach((iso, i) => {
      const dist = Math.abs(log2(iso / current));
      if (dist < best) { best = dist; index = i; }
    });
    const next = higher ? index + 1 : index - 1;
    return ISOS[next] != null ? ISOS[next] : ISOS[index];
  }

  function adjust(baseline, current, change, direction, keep, preference, context, language) {
    const setting = { aperture: current.aperture, shutter: current.shutter, iso: current.iso };
    if (direction && direction !== "none") {
      if (change === "aperture") setting.aperture = nextAperture(current.aperture, direction === "wider", context.lensMaxAperture);
      if (change === "shutter") setting.shutter = nextShutter(current.shutter, direction === "faster");
      if (change === "iso") setting.iso = nextISO(current.iso, direction === "higher");
    }
    let compensated = null;
    if (keep) {
      let partner = preference && preference !== change ? preference : (change === "aperture" ? "shutter" : change === "shutter" ? "iso" : "aperture");
      compensated = partner;
      const target = meteredEV(baseline.aperture, baseline.shutter, baseline.iso);
      if (partner === "aperture") setting.aperture = snapAperture(apertureFor(setting.shutter, setting.iso, target), context.lensMaxAperture);
      if (partner === "shutter") setting.shutter = snapShutterNearest(shutterFor(setting.aperture, setting.iso, target));
      if (partner === "iso") setting.iso = snapISO(isoFor(setting.aperture, setting.shutter, target));
    }
    const delta = meteredEV(baseline.aperture, baseline.shutter, baseline.iso) - meteredEV(setting.aperture, setting.shutter, setting.iso);
    const warnings = [];
    if (setting.aperture + 0.05 < context.lensMaxAperture) warnings.push(loc(language, fmtAperture(setting.aperture) + " 比这支镜头的最大光圈还大。", "Faster than this lens."));
    if (context.motionLongest && log2(setting.shutter / context.motionLongest) > 0.33) warnings.push(loc(language, "快门比主体所需的 " + fmtShutter(context.motionLongest) + " 慢了，运动主体容易糊。", "Shutter is slower than the subject needs."));
    if (context.stabilityLongest && log2(setting.shutter / context.stabilityLongest) > 0.33) warnings.push(loc(language, "快门比安全快门 " + fmtShutter(context.stabilityLongest) + " 慢了，画面容易抖。", "Shutter is slower than the stability limit."));
    if (context.starLongest && log2(setting.shutter / context.starLongest) > 0.25) warnings.push(loc(language, "快门长于 400 法则，星星会拉成短线。", "Stars will trail."));
    if (setting.iso > context.noisyISO + 1) warnings.push(loc(language, "ISO 已经高于这块传感器比较稳妥的上限。", "ISO is above a practical ceiling."));
    else if (setting.iso > context.cleanISO + 1) warnings.push(loc(language, "ISO 高于干净范围，可以接受，但不宜再大幅裁切。", "ISO is above the clean range."));
    if (context.wantsDeepDOF && 2 * log2(context.creativeAperture / setting.aperture) > 1) warnings.push(loc(language, "光圈比这个场景要的更开，景深会明显变浅。", "Depth of field will be shallower than this scene wants."));
    if (setting.aperture > context.diffractionAperture + 0.4) warnings.push(loc(language, "光圈已经过了衍射起点，细节会变糊。", "This aperture is past diffraction."));
    if (delta > 0.6) warnings.push(loc(language, "比推荐曝光亮了 " + fmtStops(delta) + " 档。", fmtStops(delta) + " stops brighter."));
    else if (delta < -0.6) warnings.push(loc(language, "比推荐曝光暗了 " + fmtStops(-delta) + " 档。", fmtStops(-delta) + " stops darker."));
    return { setting, brightnessDeltaStops: delta, compensatedWith: compensated, warnings };
  }

  const LABELS = {
    "zh-Hans": {
      light: { harshNoon: "正午强光", brightDay: "明亮白天", goldenHour: "黄金时刻", overcast: "阴天", blueHour: "蓝调时刻", night: "夜晚", darkSky: "暗夜（无月）", indoorBright: "室内明亮", indoorDim: "室内昏暗" },
      weather: { clear: "晴", cloudy: "多云", rain: "雨", snow: "雪", fog: "雾" },
      motion: { still: "静止", slow: "慢速", fast: "快速" },
      support: { handheld: "手持", tripod: "脚架" },
      sensor: { fullFrame: "全画幅", apsc: "APS-C", m43: "M4/3" },
      stabilization: { off: "无", optical: "镜头", ibis: "机身", both: "双防抖" },
      category: { nature: "自然", people: "人物", places: "风光与城市", detail: "近景与特殊" },
    },
    en: {
      light: { harshNoon: "Harsh noon", brightDay: "Bright day", goldenHour: "Golden hour", overcast: "Overcast", blueHour: "Blue hour", night: "Night", darkSky: "Dark sky", indoorBright: "Bright indoor", indoorDim: "Dim indoor" },
      weather: { clear: "Clear", cloudy: "Cloudy", rain: "Rain", snow: "Snow", fog: "Fog" },
      motion: { still: "Still", slow: "Slow", fast: "Fast" },
      support: { handheld: "Handheld", tripod: "Tripod" },
      sensor: { fullFrame: "Full frame", apsc: "APS-C", m43: "M4/3" },
      stabilization: { off: "None", optical: "Lens", ibis: "IBIS", both: "Both" },
      category: { nature: "Nature", people: "People", places: "Places", detail: "Detail" },
    },
  };

  return {
    recommend, search, adjust, makeRequest, sceneById, textOf, LABELS, fmtAperture, fmtShutter, fmtISO, fmtStops,
    normalize, applyLens, lensAperture,
  };
});
