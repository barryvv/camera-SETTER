import { createRequire } from "module";
import { readFileSync } from "fs";

const require = createRequire(import.meta.url);
const Jingcan = require("../web/engine.js");
const catalog = JSON.parse(readFileSync(new URL("../web/catalog.json", import.meta.url), "utf8"));

let failed = 0;
function check(name, cond) {
  if (!cond) {
    failed += 1;
    console.error("FAIL", name);
  }
}
function near(actual, expected, accuracy) {
  return Math.abs(actual - expected) <= accuracy;
}

function request(sceneID, variant, edit) {
  const scene = Jingcan.sceneById(catalog, sceneID);
  const req = Jingcan.makeRequest(scene, { variantID: variant });
  if (edit) edit(req);
  return req;
}
function recommend(sceneID, variant, edit, language) {
  return Jingcan.recommend(catalog, request(sceneID, variant, edit), language || "zh-Hans");
}
function param(rec, id) {
  return rec.parameters.find((item) => item.id === id);
}

const sunny = recommend("landscape", null, (r) => {
  Object.assign(r, { light: "harshNoon", weather: "clear", support: "tripod", focalLength: 24, maxAperture: 4, sensor: "fullFrame", motion: "still", backlight: false });
});
check("sunny mode", sunny.mode === "manual" && sunny.usesAutoISO === false);
check("sunny iso", near(sunny.exposure.iso, 100, 1));
check("sunny aperture", near(sunny.exposure.aperture, 8, 0.2));
check("sunny shutter", near(sunny.exposure.shutter, 1 / 500, 0.0004));
check("sunny ec", near(sunny.exposureCompensation, 0, 0.01));
check("sunny error", near(sunny.exposureErrorStops, 0, 0.35));
check("sunny stab", (param(sunny, "stabilization")?.value || "").includes("关闭"));

const clear = recommend("landscape", null, (r) => Object.assign(r, { light: "harshNoon", weather: "clear", support: "tripod", sensor: "fullFrame" }));
const rain = recommend("landscape", null, (r) => Object.assign(r, { light: "harshNoon", weather: "rain", support: "tripod", sensor: "fullFrame" }));
check("rain slower", rain.exposure.shutter > clear.exposure.shutter * 2);

const flight = recommend("birds", "flight", (r) => Object.assign(r, { light: "harshNoon", weather: "clear", focalLength: 400, maxAperture: 5.6, sensor: "fullFrame", support: "handheld", motion: "fast" }));
const perched = recommend("birds", "perched", (r) => Object.assign(r, { light: "harshNoon", weather: "clear", focalLength: 400, maxAperture: 5.6, sensor: "fullFrame", support: "handheld", motion: "slow" }));
check("flight shutter", flight.exposure.shutter <= 1 / 2000 && flight.exposure.shutter >= 1 / 8000);
check("flight faster", flight.exposure.shutter < perched.exposure.shutter);
check("flight mode", flight.mode === "manual" && flight.usesAutoISO);
check("flight af", (param(flight, "focusMode")?.value || "").includes("AF-C"));
check("flight drive", (param(flight, "drive")?.value || "").includes("高速"));
check("flight eye", (param(flight, "subjectDetection")?.value || "").includes("动物眼"));
check("perched drive", (param(perched, "drive")?.value || "").includes("低速"));

const full = recommend("birds", "flight", (r) => Object.assign(r, { light: "goldenHour", weather: "clear", focalLength: 400, maxAperture: 5.6, sensor: "fullFrame", motion: "fast", support: "handheld" }));
const crop = recommend("birds", "flight", (r) => Object.assign(r, { light: "goldenHour", weather: "clear", focalLength: 400, maxAperture: 5.6, sensor: "apsc", motion: "fast", support: "handheld" }));
check("crop faster", crop.exposure.shutter < full.exposure.shutter);

const indoor = recommend("indoor", null, (r) => Object.assign(r, { light: "indoorDim", focalLength: 35, maxAperture: 1.8, sensor: "fullFrame", support: "handheld", motion: "slow", stabilization: "off" }));
check("indoor iso", indoor.exposure.iso >= 800 && indoor.exposure.aperture <= 2 && indoor.mode === "aperture");
check("indoor error", near(indoor.exposureErrorStops, 0, 0.4));

const plain = recommend("portrait", null, (r) => Object.assign(r, { light: "goldenHour", weather: "clear", backlight: false, focalLength: 85, maxAperture: 1.8, motion: "still", support: "handheld" }));
const back = recommend("portrait", null, (r) => Object.assign(r, { light: "goldenHour", weather: "clear", backlight: true, focalLength: 85, maxAperture: 1.8, motion: "still", support: "handheld" }));
check("back ec", near(back.exposureCompensation, 1.3, 0.05) && near(plain.exposureCompensation, 0, 0.05));
const brighter = plain.achievedEV - back.achievedEV;
check("back brighter", near(brighter, 1.3, 0.45) && brighter < 2);

const snow = recommend("landscape", null, (r) => Object.assign(r, { light: "harshNoon", weather: "snow", support: "tripod", sensor: "fullFrame", backlight: false }));
check("snow ec", near(snow.exposureCompensation, 0, 0.01) && near(snow.achievedEV, 15.3, 0.45));
check("snow +1", (snow.tips.concat(snow.parameters.map((p) => p.reason))).join("").includes("+1.0"));

const snowStreet = recommend("street", "context", (r) => Object.assign(r, { light: "overcast", weather: "snow", support: "handheld", sensor: "fullFrame", backlight: false }));
const clearStreet = recommend("street", "context", (r) => Object.assign(r, { light: "overcast", weather: "clear", support: "handheld", sensor: "fullFrame", backlight: false }));
check("snow street ec", near(snowStreet.exposureCompensation, 1, 0.05) && near(clearStreet.exposureCompensation, 0, 0.05));
check("snow street ev", near(snowStreet.achievedEV - clearStreet.achievedEV, 0.3, 0.4));

const tripod = recommend("landscape", null, (r) => Object.assign(r, { support: "tripod", stabilization: "ibis" }));
const hand = recommend("portrait", null, (r) => Object.assign(r, { support: "handheld", stabilization: "ibis" }));
check("stab off", (param(tripod, "stabilization")?.value || "").includes("关闭"));
check("stab on", (param(hand, "stabilization")?.value || "").includes("开启"));

const off = recommend("night", "city", (r) => Object.assign(r, { support: "handheld", stabilization: "off", light: "night", weather: "clear", focalLength: 35, maxAperture: 1.8, sensor: "fullFrame", motion: "still" }));
const ibis = recommend("night", "city", (r) => Object.assign(r, { support: "handheld", stabilization: "ibis", light: "night", weather: "clear", focalLength: 35, maxAperture: 1.8, sensor: "fullFrame", motion: "still" }));
check("ibis iso", ibis.exposure.iso < off.exposure.iso && ibis.exposure.shutter > off.exposure.shutter);

const astro = recommend("night", "astro", (r) => Object.assign(r, { light: "darkSky", weather: "clear", support: "tripod", focalLength: 20, maxAperture: 1.8, sensor: "fullFrame", motion: "still" }));
check("astro", near(astro.exposure.shutter, 20, 0.2) && near(astro.exposure.aperture, 1.8, 0.05) && near(astro.exposure.iso, 3200, 1));
check("astro meta", (param(astro, "focusMode")?.value || "").includes("MF") && astro.mode === "manual" && !astro.usesAutoISO && near(astro.exposureErrorStops, 0, 0.35));
check("astro 400", (param(astro, "shutter")?.reason || "").includes("400"));

const moon = recommend("night", "moon", (r) => Object.assign(r, { focalLength: 400, maxAperture: 5.6, sensor: "fullFrame", support: "tripod", light: "night" }));
check("moon", moon.exposure.shutter < 1 / 50 && moon.exposure.iso < 1600 && moon.exposure.aperture >= 8 && near(moon.achievedEV, 14, 0.4));

const fireworks = recommend("fireworks", null, (r) => Object.assign(r, { support: "tripod", maxAperture: 2.8 }));
check("fireworks", near(fireworks.exposure.iso, 100, 1) && fireworks.exposure.shutter >= 2 && near(fireworks.exposure.aperture, 8, 0.2) && fireworks.mode === "manual");
check("fireworks stab", (param(fireworks, "stabilization")?.value || "").includes("关闭"));

const m43 = recommend("landscape", null, (r) => Object.assign(r, { sensor: "m43", support: "tripod", light: "harshNoon", maxAperture: 2.8, focalLength: 12 }));
check("m43", m43.exposure.aperture <= 5.6 && m43.exposure.aperture >= 2.8);

const ceremony = recommend("wedding", "ceremony");
const reception = recommend("wedding", "reception");
check("wedding", reception.exposure.aperture < ceremony.exposure.aperture);
check("wedding file", (param(ceremony, "fileFormat")?.value || "").includes("JPEG"));
check("wedding eye", (param(ceremony, "subjectDetection")?.value || "").includes("人眼"));

for (const scene of catalog.scenes) {
  const rec = Jingcan.recommend(catalog, Jingcan.makeRequest(scene));
  const ids = new Set(rec.parameters.map((p) => p.id));
  for (const required of ["mode", "aperture", "shutter", "iso", "exposureCompensation", "whiteBalance", "focusMode", "drive", "metering", "stabilization", "fileFormat"]) {
    check(scene.id + " " + required, ids.has(required));
  }
  for (const parameter of rec.parameters) {
    check(scene.id + " reason " + parameter.id, parameter.value && parameter.reason.length > 8);
  }
  check(scene.id + " exposure", rec.exposure.aperture > 0.5 && rec.exposure.shutter > 0 && rec.exposure.iso >= 100);
  const compromised = rec.warnings.some((w) => w.id === "under" || w.id === "over" || w.id === "astroHandheld");
  if (!compromised) check(scene.id + " error " + rec.exposureErrorStops.toFixed(2), near(rec.exposureErrorStops, 0, 0.45));
}

const chinese = recommend("portrait");
const english = recommend("portrait", null, null, "en");
check("lang", chinese.summary !== english.summary && near(chinese.exposure.aperture, english.exposure.aperture, 0.01));
check("en aperture", (param(english, "mode")?.reason || "").toLowerCase().includes("aperture"));

const birdSearch = Jingcan.search(catalog, "飞鸟");
check("search feiniao preset", birdSearch[0] && birdSearch[0].kind === "preset" && birdSearch[0].presetID === "birds-flight");
check("search 烟花", Jingcan.search(catalog, "烟花").some((hit) => hit.kind === "scene" && hit.sceneID === "fireworks"));
check("search 逆光", Jingcan.search(catalog, "逆光人像")[0]?.presetID === "backlit-portrait");
check("search pinyin", Jingcan.search(catalog, "feiniao").some((hit) => hit.presetID === "birds-flight" || hit.sceneID === "birds"));
check("search spaced", Jingcan.search(catalog, "fei niao").some((hit) => hit.presetID === "birds-flight" || hit.sceneID === "birds"));

const base = recommend("landscape", null, (r) => Object.assign(r, { light: "harshNoon", weather: "clear", support: "tripod", sensor: "fullFrame", baseISO: 200 }));
check("base iso", near(base.exposure.iso, 200, 1) && near(base.exposure.aperture, 8, 0.2) && near(base.exposure.shutter, 1 / 1000, 0.0003) && near(base.exposureErrorStops, 0, 0.4));

const lens = { id: "z", name: "70-200", focalMin: 70, focalMax: 200, apertureWide: 2.8, apertureTele: 4 };
check("lens wide", near(Jingcan.lensAperture(lens, 70), 2.8, 0.05));
check("lens tele", near(Jingcan.lensAperture(lens, 200), 4, 0.05));
check("lens mid", Jingcan.lensAperture(lens, 135) > 2.8);

const flashReq = request("portrait", null, (r) => {
  Object.assign(r, { light: "goldenHour", focalLength: 85, maxAperture: 1.8, flash: { enabled: true, placement: "onCamera", guideNumber: 40, distanceMeters: 2.5, modifierStops: 0 }, syncSpeed: 1 / 200 });
});
flashReq.flash = { enabled: true, placement: "onCamera", guideNumber: 40, distanceMeters: 2.5, modifierStops: 0 };
const flashed = Jingcan.recommend(catalog, flashReq);
check("flash on", flashed.flash && near(flashed.flash.fullPowerAperture, 40 / 2.5 * Math.sqrt(flashed.exposure.iso / 100), 0.3));
check("flash fill", flashed.flash && near(flashed.flash.fillPowerStops, flashed.flash.matchPowerStops + 1, 0.05));

check("bracket portrait", back.bracket && back.bracket.frames === 3 && back.histogram.length === 24 && near(Math.max(...back.histogram), 1, 0.001));
check("birds no bracket", flight.bracket == null);

if (failed) {
  console.error(failed + " failed");
  process.exit(1);
}
console.log("web engine matches the Swift checks");
