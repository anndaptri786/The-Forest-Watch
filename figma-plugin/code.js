// The Forest Watch — Figma UI Generator v4 (Clean · Peran & Akun, Light + Dark)
// 19 layar: 13 layar inti + 6 layar peran/akun (Daftar Ranger/Operator, Kelola Akun,
// Aksi Akun, Dispatch Pusdalops, Profil Admin).
// Konsep: emil-design-eng (hierarki, restraint, whitespace, satu aksen) +
// apple-design (clarity, familiarity, craft) — tanpa meniru chrome iOS.

const T_LIGHT = {
  mode: 'light',
  pageBg: '#EDEFEA',
  bg: '#F7F8F5',
  surface: '#FFFFFF',
  surfaceAlt: '#F0F2EE',
  text: '#141A16',
  secondary: '#5E6A61',
  tertiary: '#8B958D',
  sep: '#E4E8E2',
  brand: '#1C6B3C',
  brandText: '#1C6B3C',
  brandSoft: '#E8F2EB',
  brandDeep: '#124A29',
  primaryFill: '#1C6B3C',
  primaryFg: '#FFFFFF',
  critText: '#A3221B',
  critFill: '#B3261E',
  critSoft: '#FBEAE8',
  warnText: '#8A5A00',
  warnFill: '#C58A1A',
  warnSoft: '#FCF3E2',
  warnOn: '#231A00',
  infoText: '#1F5FA8',
  infoFill: '#1F5FA8',
  infoSoft: '#EAF1FA',
  okText: '#1C6B3C',
  okFill: '#1C6B3C',
  okSoft: '#E8F2EB',
  mapBg: '#EDF3EE',
  mapBlob: '#E1ECE3',
  mapBlob2: '#D6E6DB',
  mapLine: '#B7D2C0',
  mapText: '#41604C',
  navBg: '#F7F8F5',
  navInactive: '#8B958D',
  switchOn: '#1C6B3C',
  switchOff: '#DDE3DC',
  shadow: true,
  labelColor: '#6A746C',
  phoneStroke: '#DCE1DA',
  heroSky: '#E4EFE6',
  heroHill1: '#D2E6D8',
  heroHill2: '#B9DAC4',
  heroTree1: '#6AA37F',
  heroTree2: '#3F7C55',
  heroSun: '#E7B84E',
  heroRing: '#7FB391',
  heroText: '#12241A',
  heroSub: '#456153',
};

const T_DARK = {
  mode: 'dark',
  pageBg: '#080A09',
  bg: '#0D1110',
  surface: '#151B17',
  surfaceAlt: '#1C2420',
  text: '#F3F6F3',
  secondary: '#A3AEA6',
  tertiary: '#77837B',
  sep: '#242E28',
  brand: '#8BE0A8',
  brandText: '#8BE0A8',
  brandSoft: '#14271B',
  brandDeep: '#0B1F13',
  primaryFill: '#8BE0A8',
  primaryFg: '#0B1F13',
  critText: '#F2A09A',
  critFill: '#C0392F',
  critSoft: '#2A1512',
  warnText: '#EAC46B',
  warnFill: '#D9A441',
  warnSoft: '#2A2110',
  warnOn: '#231A00',
  infoText: '#8CB8F0',
  infoFill: '#2F6DB5',
  infoSoft: '#132030',
  okText: '#8BE0A8',
  okFill: '#2E8B57',
  okSoft: '#14271B',
  mapBg: '#111914',
  mapBlob: '#16221B',
  mapBlob2: '#1A2920',
  mapLine: '#2A4033',
  mapText: '#9DB5A6',
  navBg: '#0D1110',
  navInactive: '#77837B',
  switchOn: '#8BE0A8',
  switchOff: '#2C3830',
  shadow: false,
  labelColor: '#8C978F',
  phoneStroke: '#1F2823',
  heroSky: '#0F1D15',
  heroHill1: '#15281D',
  heroHill2: '#1B3325',
  heroTree1: '#2C5A3F',
  heroTree2: '#3A7051',
  heroSun: '#D9C98B',
  heroRing: '#5E8E6F',
  heroText: '#F3F6F3',
  heroSub: '#A9BBAF',
};

let font = {
  regular: { family: 'Inter', style: 'Regular' },
  medium: { family: 'Inter', style: 'Medium' },
  semibold: { family: 'Inter', style: 'Semi Bold' },
  bold: { family: 'Inter', style: 'Bold' },
};

// ---------------------------------------------------------------- utils

function r(n) {
  return Math.round(n * 10) / 10;
}

function hexToRgb(hex) {
  const h = hex.replace('#', '');
  return {
    r: parseInt(h.slice(0, 2), 16) / 255,
    g: parseInt(h.slice(2, 4), 16) / 255,
    b: parseInt(h.slice(4, 6), 16) / 255,
  };
}

function solid(hex, a) {
  const c = hexToRgb(hex);
  return { type: 'SOLID', color: { r: c.r, g: c.g, b: c.b }, opacity: a === undefined ? 1 : a };
}

function shadowEffect(a) {
  return {
    type: 'DROP_SHADOW',
    color: { r: 0.04, g: 0.09, b: 0.06, a: a === undefined ? 0.1 : a },
    offset: { x: 0, y: 4 },
    radius: 14,
    spread: 0,
    visible: true,
    blendMode: 'NORMAL',
  };
}

function addFrame(parent, o) {
  const f = figma.createFrame();
  parent.appendChild(f);
  f.x = o.x || 0;
  f.y = o.y || 0;
  f.resize(o.w, o.h);
  f.fills = o.fill ? [solid(o.fill, o.fillOpacity)] : [];
  f.cornerRadius = o.radius || 0;
  if (o.stroke) {
    f.strokes = [solid(o.stroke)];
    f.strokeWeight = o.strokeWeight || 1;
    f.strokeAlign = 'INSIDE';
  }
  if (o.dash) f.dashPattern = o.dash;
  if (o.shadow) f.effects = [shadowEffect(o.shadow === true ? 0.1 : o.shadow)];
  if (o.opacity !== undefined) f.opacity = o.opacity;
  f.clipsContent = o.clip !== false;
  if (o.name) f.name = o.name;
  return f;
}

function txt(parent, str, x, y, size, color, weight, o) {
  o = o || {};
  const t = figma.createText();
  parent.appendChild(t);
  t.fontName = font[weight || 'regular'];
  t.fontSize = size;
  t.characters = str;
  t.fills = [solid(color || '#000000')];
  if (o.track !== undefined) t.letterSpacing = { unit: 'PERCENT', value: o.track };
  if (o.lh) t.lineHeight = { unit: 'PIXELS', value: o.lh };
  if (o.align) t.textAlignHorizontal = o.align;
  if (o.w) {
    t.textAutoResize = 'HEIGHT';
    t.resize(o.w, t.height);
  }
  t.x = x;
  t.y = y;
  if (o.opacity !== undefined) t.opacity = o.opacity;
  if (o.name) t.name = o.name;
  return t;
}

function ctext(parent, str, cx, y, size, color, weight, o) {
  o = o || {};
  const t = txt(parent, str, 0, y, size, color, weight, o);
  if (o.w) t.x = cx - o.w / 2;
  else t.x = cx - t.width / 2;
  return t;
}

function rightText(parent, str, rightX, y, size, color, weight, o) {
  const t = txt(parent, str, 0, y, size, color, weight, o);
  t.x = rightX - t.width;
  return t;
}

function divider(parent, T, x, y, w) {
  return addFrame(parent, { x: x, y: y, w: w, h: 1, fill: T.sep, name: 'Divider' });
}

function card(parent, T, x, y, w, h, o) {
  o = o || {};
  return addFrame(parent, {
    x: x,
    y: y,
    w: w,
    h: h,
    fill: o.fill || T.surface,
    radius: o.radius === undefined ? 16 : o.radius,
    stroke: o.stroke === undefined ? T.sep : o.stroke,
    shadow: o.shadow === undefined ? false : o.shadow,
    name: o.name || 'Card',
  });
}

function badge(parent, x, y, label, bg, fg, o) {
  o = o || {};
  const t = figma.createText();
  parent.appendChild(t);
  t.fontName = font[o.weight || 'semibold'];
  t.fontSize = o.size || 11;
  t.characters = label;
  t.fills = [solid(fg)];
  const padX = o.padX === undefined ? 9 : o.padX;
  const h = o.h || 22;
  const w = t.width + padX * 2;
  const f = addFrame(parent, { x: x, y: y, w: w, h: h, fill: bg, radius: h / 2, name: 'Badge' });
  f.appendChild(t);
  t.x = padX;
  t.y = (h - t.height) / 2 - 1;
  return f;
}

function badgeRight(parent, rightX, y, label, bg, fg, o) {
  const b = badge(parent, 0, y, label, bg, fg, o);
  b.x = rightX - b.width;
  return b;
}

function autoChip(parent, T, x, y, label, o) {
  o = o || {};
  const h = o.h || 26;
  const padX = o.padX === undefined ? 12 : o.padX;
  const t = txt(parent, label, 0, 0, o.size || 10.5, o.fg || T.secondary, 'medium');
  const f = addFrame(parent, { x: x, y: y, w: t.width + padX * 2, h: h, fill: o.bg || T.surface, radius: h / 2, stroke: o.stroke === undefined ? T.sep : o.stroke, name: 'Chip' });
  f.appendChild(t);
  t.x = padX;
  t.y = (h - t.height) / 2 - 1;
  return f;
}

function pill(parent, x, y, label, bg, fg, o) {
  o = o || {};
  const t = figma.createText();
  parent.appendChild(t);
  t.fontName = font.semibold;
  t.fontSize = o.size || 12.5;
  t.characters = label;
  t.fills = [solid(fg)];
  const padX = o.padX === undefined ? 13 : o.padX;
  const h = o.h || 32;
  const w = t.width + padX * 2;
  const c = addFrame(parent, { x: x, y: y, w: w, h: h, fill: bg, radius: h / 2, stroke: o.stroke, name: 'Pill' });
  c.appendChild(t);
  t.x = padX;
  t.y = (h - t.height) / 2 - 1;
  return c;
}

function button(parent, x, y, w, label, o) {
  o = o || {};
  const h = o.h || 50;
  const b = addFrame(parent, {
    x: x,
    y: y,
    w: w,
    h: h,
    fill: o.fill,
    radius: o.radius === undefined ? 12 : o.radius,
    stroke: o.stroke,
    shadow: o.shadow,
    name: 'Button',
  });
  const t = figma.createText();
  b.appendChild(t);
  t.fontName = font[o.weight || 'semibold'];
  t.fontSize = o.size || 15.5;
  t.characters = label;
  t.fills = [solid(o.fg || '#FFFFFF')];
  t.x = (w - t.width) / 2;
  t.y = (h - t.height) / 2 - 1;
  return b;
}

function btnPrimary(parent, T, x, y, w, label, o) {
  o = o || {};
  return button(parent, x, y, w, label, {
    h: o.h || 50,
    size: o.size || 15.5,
    fill: T.primaryFill,
    fg: T.primaryFg,
    radius: o.radius,
    weight: o.weight,
  });
}

function btnSoft(parent, T, x, y, w, label, o) {
  o = o || {};
  return button(parent, x, y, w, label, {
    h: o.h || 50,
    size: o.size || 15.5,
    fill: T.brandSoft,
    fg: T.brandText,
    radius: o.radius,
    weight: o.weight,
  });
}

function btnGhost(parent, T, x, y, w, label, o) {
  o = o || {};
  return button(parent, x, y, w, label, {
    h: o.h || 50,
    size: o.size || 15.5,
    fill: T.surface,
    fg: o.fg || T.text,
    stroke: T.sep,
    radius: o.radius,
    weight: o.weight,
  });
}

function inputField(parent, T, x, y, w, h, str, o) {
  o = o || {};
  const box = addFrame(parent, {
    x: x,
    y: y,
    w: w,
    h: h,
    fill: o.fill || T.surface,
    radius: 12,
    stroke: o.stroke || T.sep,
    strokeWeight: o.strokeWeight || 1,
    name: 'Input',
  });
  txt(box, str, 14, (h - 20) / 2 - 1, o.size || 14.5, o.color || T.text, o.weight || 'medium', { w: w - 28 });
  return box;
}

function sectionLabel(parent, T, str, x, y) {
  return txt(parent, str, x, y, 11, T.secondary, 'semibold', { track: 6 });
}

function fieldLabel(parent, T, str, x, y) {
  return txt(parent, str, x, y, 12.5, T.text, 'semibold');
}

function tabs(parent, T, x, y, w, items, active) {
  const h = 34;
  addFrame(parent, { x: x, y: y + h, w: w, h: 1, fill: T.sep });
  let cx = x;
  items.forEach((label, i) => {
    const isActive = i === active;
    const t = txt(parent, label, cx, y + 7, 13.5, isActive ? T.text : T.secondary, isActive ? 'semibold' : 'medium');
    if (isActive) {
      addFrame(parent, { x: cx, y: y + h - 2, w: t.width, h: 2, fill: T.brandText, radius: 1 });
    }
    cx += t.width + 26;
  });
  return y + h + 1;
}

function toggle(parent, T, x, y, on) {
  addFrame(parent, { x: x, y: y, w: 46, h: 28, fill: on ? T.switchOn : T.switchOff, radius: 14, name: 'Toggle' });
  const knob = figma.createEllipse();
  parent.appendChild(knob);
  knob.resize(24, 24);
  knob.x = on ? x + 20 : x + 2;
  knob.y = y + 2;
  knob.fills = [solid(on ? '#FFFFFF' : T.surface)];
  return knob;
}

// ---------------------------------------------------------------- vector art

function vector(parent, data, fill, opacity, stroke, strokeWeight, strokeOpacity, name) {
  const v = figma.createVector();
  parent.appendChild(v);
  v.vectorPaths = [{ windingRule: 'NONZERO', data: data }];
  v.fills = fill ? [solid(fill, opacity)] : [];
  v.strokes = stroke ? [solid(stroke, strokeOpacity)] : [];
  if (stroke) {
    v.strokeWeight = strokeWeight || 1.5;
    v.strokeCap = 'ROUND';
    v.strokeJoin = 'ROUND';
  }
  v.name = name || 'Vector';
  return v;
}

function vectorAt(parent, x, y, data, fill, opacity, stroke, strokeWeight, strokeOpacity, name) {
  const v = vector(parent, data, fill, opacity, stroke, strokeWeight, strokeOpacity, name);
  v.x = x;
  v.y = y;
  return v;
}

function pinePath(h, w) {
  const p = (dx, dy) => r(dx * w) + ' ' + r(dy * h);
  return (
    'M ' + p(0.5, 0) +
    ' L ' + p(0.78, 0.34) +
    ' L ' + p(0.62, 0.34) +
    ' L ' + p(0.9, 0.66) +
    ' L ' + p(0.7, 0.66) +
    ' L ' + p(1, 1) +
    ' L ' + p(0, 1) +
    ' L ' + p(0.3, 0.66) +
    ' L ' + p(0.1, 0.66) +
    ' L ' + p(0.38, 0.34) +
    ' L ' + p(0.22, 0.34) + ' Z'
  );
}

function pine(parent, x, baseY, h, w, fill, trunk) {
  addFrame(parent, { x: r(x - w * 0.055), y: r(baseY - h * 0.08), w: r(w * 0.11), h: r(h * 0.18), fill: trunk, radius: 1, name: 'Trunk' });
  vectorAt(parent, r(x - w / 2), r(baseY - h), pinePath(h, w), fill, 1, null, 0, null, 'Pine');
}

function flamePath(s) {
  const X = (v) => r(0.55 * s + v * s);
  const Y = (v) => r(s - v * s);
  return (
    'M ' + X(0) + ' ' + Y(0) +
    ' C ' + X(-0.55) + ' ' + Y(0.05) + ' ' + X(-0.5) + ' ' + Y(0.5) + ' ' + X(-0.18) + ' ' + Y(0.7) +
    ' C ' + X(-0.12) + ' ' + Y(0.52) + ' ' + X(-0.02) + ' ' + Y(0.5) + ' ' + X(0.02) + ' ' + Y(0.62) +
    ' C ' + X(0.06) + ' ' + Y(0.85) + ' ' + X(0.2) + ' ' + Y(0.95) + ' ' + X(0.3) + ' ' + Y(1) +
    ' C ' + X(0.28) + ' ' + Y(0.7) + ' ' + X(0.6) + ' ' + Y(0.5) + ' ' + X(0.48) + ' ' + Y(0.25) +
    ' C ' + X(0.4) + ' ' + Y(0.05) + ' ' + X(0.2) + ' ' + Y(0) + ' ' + X(0) + ' ' + Y(0) + ' Z'
  );
}

function flame(parent, cx, baseY, s, fill, innerFill) {
  vectorAt(parent, r(cx - 0.55 * s), r(baseY - s), flamePath(s), fill, 1, null, 0, null, 'Flame');
  if (innerFill) {
    const s2 = s * 0.55;
    vectorAt(parent, r(cx - 0.55 * s2), r(baseY - s2), flamePath(s2), innerFill, 1, null, 0, null, 'FlameInner');
  }
}

function contour(parent, T, x, y, w, amp, opacity) {
  const H = amp * 1.6;
  const d =
    'M 0 ' + r(amp) +
    ' C ' + r(w * 0.22) + ' 0, ' + r(w * 0.4) + ' ' + r(H) + ', ' + r(w * 0.58) + ' ' + r(amp * 0.8) +
    ' C ' + r(w * 0.74) + ' ' + r(amp * 0.1) + ', ' + r(w * 0.88) + ' ' + r(amp * 1.4) + ', ' + r(w) + ' ' + r(amp * 0.7);
  return vectorAt(parent, x, r(y - amp), d, null, 0, T.mapLine, 1.4, opacity === undefined ? 0.9 : opacity, 'Contour');
}

function blob(parent, x, y, w, h, fill, opacity, rot) {
  const e = figma.createEllipse();
  parent.appendChild(e);
  e.resize(w, h);
  e.x = x;
  e.y = y;
  e.fills = [solid(fill)];
  e.opacity = opacity;
  e.rotation = rot || 0;
  return e;
}

function ring(parent, cx, cy, w, h, color, opacity, rot, strokeOnly, strokeWeight) {
  const e = figma.createEllipse();
  parent.appendChild(e);
  e.resize(w, h);
  e.x = cx - w / 2;
  e.y = cy - h / 2;
  if (strokeOnly) {
    e.fills = [];
    e.strokes = [solid(color, opacity)];
    e.strokeWeight = strokeWeight || 1.5;
  } else {
    e.fills = [solid(color)];
    e.opacity = opacity;
  }
  e.rotation = rot || 0;
  return e;
}

function hotspotDot(parent, cx, cy, color, T) {
  ring(parent, cx, cy, 30, 30, color, 0.9, 0, true, 2);
  ring(parent, cx, cy, 54, 54, color, 0.22, 0, true, 1.5);
  const dot = figma.createEllipse();
  parent.appendChild(dot);
  dot.resize(13, 13);
  dot.x = cx - 6.5;
  dot.y = cy - 6.5;
  dot.fills = [solid(color)];
  dot.strokes = [solid(T.surface)];
  dot.strokeWeight = 2;
  return dot;
}

// ---------------------------------------------------------------- hero header

function heroDecor(g, T, h, kind) {
  const login = kind === 'login';
  const profile = kind === 'profile';
  const compact = !login && !profile && h <= 140;
  // Sun tucks safely inside the top-right corner on tall heroes; on compact
  // headers it sits left of the optional right-side action so text never
  // lands on top of the sun disc.
  const sunX = login ? 300 : profile ? 316 : compact ? 246 : 306;
  const sunY = login ? 88 : profile ? 54 : 42;
  const sunR = login ? 42 : 28;

  ring(g, sunX, sunY, sunR * 2.4, sunR * 2.4, T.heroSun, 0.14, 0, false);
  ring(g, sunX, sunY, sunR * 2, sunR * 2, T.heroSun, 0.92, 0, false);

  // far hill
  vectorAt(g, 0, h - 90, 'M 0 50 C 80 14 170 10 250 34 C 310 50 355 44 390 28 L 390 90 L 0 90 Z', T.heroHill1, 1, null, 0, null, 'HillFar');

  // back pines (soft)
  if (login) {
    pine(g, 72, h - 18, 62, 42, T.heroTree1, T.heroTree1);
    pine(g, 322, h - 16, 54, 36, T.heroTree1, T.heroTree1);
  } else if (profile) {
    pine(g, 52, h - 20, 56, 38, T.heroTree1, T.heroTree1);
    pine(g, 340, h - 18, 48, 32, T.heroTree1, T.heroTree1);
  } else if (compact) {
    pine(g, 290, h - 14, 36, 28, T.heroTree1, T.heroTree1);
  } else {
    pine(g, 296, h - 16, 46, 32, T.heroTree1, T.heroTree1);
  }

  // near hill
  vectorAt(g, 0, h - 48, 'M 0 26 C 100 8 200 14 290 24 C 335 29 365 30 390 26 L 390 48 L 0 48 Z', T.heroHill2, 1, null, 0, null, 'HillNear');

  // front pines — always on the right side, clear of the title/subtitle copy
  if (login) {
    pine(g, 44, h - 4, 70, 48, T.heroTree2, T.heroTree2);
    pine(g, 96, h - 4, 46, 32, T.heroTree2, T.heroTree2);
    pine(g, 348, h - 4, 60, 42, T.heroTree2, T.heroTree2);
  } else if (profile) {
    pine(g, 38, h - 4, 62, 44, T.heroTree2, T.heroTree2);
    pine(g, 356, h - 4, 52, 36, T.heroTree2, T.heroTree2);
  } else if (compact) {
    pine(g, 320, h - 4, 42, 32, T.heroTree2, T.heroTree2);
    pine(g, 356, h - 4, 36, 28, T.heroTree2, T.heroTree2);
  } else {
    pine(g, 316, h - 4, 52, 38, T.heroTree2, T.heroTree2);
    pine(g, 356, h - 4, 44, 32, T.heroTree2, T.heroTree2);
  }
}

function hero(f, T, o) {
  const h = o.h;
  const g = addFrame(f, { x: 0, y: 0, w: 390, h: h, fill: T.heroSky, name: 'Hero', clip: true });
  g.bottomLeftRadius = 28;
  g.bottomRightRadius = 28;

  heroDecor(g, T, h, o.kind || 'plain');

  if (o.back) {
    txt(f, '\u2039', 18, 38, 32, T.heroText, 'regular');
  }
  if (o.avatar) {
    const av = figma.createEllipse();
    f.appendChild(av);
    av.resize(34, 34);
    av.x = 336;
    av.y = 44;
    av.fills = [solid(T.surface)];
    av.strokes = [solid(T.sep)];
    av.strokeWeight = 1;
    ctext(f, o.avatar, 353, 52, 12, T.brandText, 'bold');
  }
  if (o.right) {
    rightText(f, o.right, 372, 54, 12.5, T.brandText, 'semibold');
  }
  if (o.title) {
    txt(f, o.title, 20, o.titleY, o.titleSize || 26, T.heroText, 'bold', { track: -2 });
  }
  if (o.subtitle) {
    txt(f, o.subtitle, 20, o.subtitleY, 12.5, T.heroSub, 'medium');
  }
  return g;
}

function simpleHero(f, T, title, o) {
  o = o || {};
  return hero(f, T, {
    h: 132,
    kind: o.kind || 'plain',
    title: title,
    titleY: 82,
    titleSize: 22,
    back: o.back,
    right: o.right,
  });
}

// ---------------------------------------------------------------- map blocks

function mapCard(parent, T, x, y, w, h, o) {
  o = o || {};
  const m = addFrame(parent, { x: x, y: y, w: w, h: h, fill: T.mapBg, radius: o.radius === undefined ? 16 : o.radius, stroke: T.sep, strokeWeight: 1, name: 'Map' });
  blob(m, 16, 18, w * 0.42, h * 0.42, T.mapBlob, 0.95, -10);
  blob(m, w * 0.52, h * 0.42, w * 0.44, h * 0.46, T.mapBlob2, 0.9, 12);
  blob(m, 10, h * 0.58, w * 0.34, h * 0.34, T.mapBlob, 0.8, 0);
  contour(m, T, 0, h * 0.34, w, 22, 0.85);
  contour(m, T, 0, h * 0.6, w, 26, 0.7);
  contour(m, T, 0, h * 0.82, w, 18, 0.55);
  return m;
}

function barChart(parent, T, x, y, w, h, values) {
  const n = values.length;
  const bw = 9;
  const gap = (w - n * bw) / (n - 1);
  values.forEach((v, i) => {
    const bh = Math.round(h * v);
    const color = v > 0.86 ? T.critFill : v > 0.66 ? T.warnFill : T.brandFill;
    addFrame(parent, { x: r(x + i * (bw + gap)), y: r(y + h - bh), w: bw, h: bh, fill: color, radius: 3 });
  });
}

function thumbTile(parent, T, x, y, size) {
  const th = addFrame(parent, { x: x, y: y, w: size, h: size, fill: T.brandSoft, radius: 12, name: 'Thumb' });
  const s = size;
  const tri = figma.createPolygon();
  th.appendChild(tri);
  tri.resize(s * 0.56, s * 0.4);
  tri.x = s * 0.2;
  tri.y = s * 0.44;
  tri.fills = [solid(T.brandText)];
  const sun = figma.createEllipse();
  th.appendChild(sun);
  sun.resize(s * 0.17, s * 0.17);
  sun.x = s * 0.62;
  sun.y = s * 0.2;
  sun.fills = [solid(T.heroSun)];
  return th;
}

function riskTokens(T) {
  return {
    Kritis: { fill: T.critFill, text: T.critText, soft: T.critSoft, on: '#FFFFFF' },
    Waspada: { fill: T.warnFill, text: T.warnText, soft: T.warnSoft, on: T.warnOn },
    Pantau: { fill: T.okFill, text: T.okText, soft: T.okSoft, on: '#FFFFFF' },
  };
}

function checkRow(f, T, x, y, label) {
  const c = figma.createEllipse();
  f.appendChild(c);
  c.resize(18, 18);
  c.x = x;
  c.y = y;
  c.fills = [solid(T.okSoft)];
  const t = figma.createText();
  f.appendChild(t);
  t.fontName = font.bold;
  t.fontSize = 10;
  t.characters = '\u2713';
  t.fills = [solid(T.okText)];
  t.x = x + (18 - t.width) / 2;
  t.y = y + 2.5;
  txt(f, label, x + 28, y + 1, 12.5, T.text, 'medium');
}

function progressSteps(f, T, current) {
  for (let i = 0; i < 3; i++) {
    addFrame(f, {
      x: 20 + i * 120,
      y: 148,
      w: 110,
      h: 3,
      fill: i < current ? T.brandText : T.sep,
      radius: 2,
      name: 'Step' + (i + 1),
    });
  }
}
// ---------------------------------------------------------------- icons

function iconHome(parent, x, y, s, color, sw) {
  return vectorAt(parent, x, y, 'M 1 10.5 L 11 2 L 21 10.5 M 3.5 9.5 L 3.5 20 L 8.5 20 L 8.5 14 L 13.5 14 L 13.5 20 L 18.5 20 L 18.5 9.5', null, 0, color, sw, 1, 'IconHome');
}

function iconReport(parent, x, y, s, color, sw) {
  return vectorAt(parent, x, y, 'M 4.5 2 L 13 2 L 18 7 L 18 20 L 4.5 20 Z M 13 2 L 13 7 L 18 7 M 11 10 L 11 16 M 8 13 L 14 13', null, 0, color, sw, 1, 'IconReport');
}

function iconTask(parent, x, y, s, color, sw) {
  return vectorAt(parent, x, y, 'M 5 4.5 L 17 4.5 L 17 20.5 L 5 20.5 Z M 8.5 4.5 L 8.5 2.5 L 13.5 2.5 L 13.5 4.5 M 8 10.5 L 9.8 12.3 L 13.5 8.5 M 8 16 L 9.8 17.8 L 13.5 14', null, 0, color, sw, 1, 'IconTask');
}

function iconProfile(parent, x, y, s, color, sw) {
  return vectorAt(parent, x, y, 'M 11 3 C 13.7 3 15.5 5 15.5 7.5 C 15.5 10 13.7 12 11 12 C 8.3 12 6.5 10 6.5 7.5 C 6.5 5 8.3 3 11 3 Z M 3 20.5 C 3 16.2 6.6 13.5 11 13.5 C 15.4 13.5 19 16.2 19 20.5', null, 0, color, sw, 1, 'IconProfile');
}

function chevron(parent, T, rightX, y) {
  return rightText(parent, '\u203A', rightX, y, 20, T.tertiary, 'regular');
}

function navItem(parent, T, x, w, drawFn, label, active) {
  const color = active ? T.brandText : T.navInactive;
  const item = addFrame(parent, { x: x, y: 0, w: w, h: 60, clip: false, name: 'NavItem ' + label });
  const bx = (w - 22) / 2;
  const by = 11;
  const v = drawFn(item, bx, by, 22, color, active ? 1.9 : 1.7);
  if (v) {
    v.x = v.width > 0 && v.width <= 22 ? bx + (22 - v.width) / 2 : bx;
    v.y = v.height > 0 && v.height <= 22 ? by + (22 - v.height) / 2 : by;
  }
  ctext(item, label, w / 2, 36.5, 10.5, color, active ? 'semibold' : 'medium');
}

const NAV_KEYS = {
  ranger: ['beranda', 'lapor', 'tugas', 'profil'],
  operator: ['beranda', 'tugas', 'profil'],
  admin: ['beranda', 'tugas', 'profil'],
};
const NAV_LABELS = { beranda: 'Beranda', lapor: 'Lapor', tugas: 'Tugas', profil: 'Profil' };
const NAV_DRAW = { beranda: iconHome, lapor: iconReport, tugas: iconTask, profil: iconProfile };

// Floating island: pil menggantung 20 px dari tepi, pil aktif lembut di belakang item.
// Ranger punya 4 tab (termasuk Lapor); operator & admin 3 tab (tanpa Lapor).
function bottomNavFor(f, T, role, activeKey) {
  const keys = NAV_KEYS[role] || NAV_KEYS.ranger;
  const active = keys.indexOf(activeKey);
  const island = addFrame(f, {
    x: 20,
    y: 764,
    w: 350,
    h: 60,
    fill: T.surface,
    radius: 30,
    stroke: T.sep,
    strokeWeight: 1,
    shadow: T.shadow ? 0.12 : false,
    name: 'Nav Island',
  });
  const slot = 350 / keys.length;
  if (active >= 0) {
    addFrame(island, {
      x: active * slot + 5,
      y: 6,
      w: slot - 10,
      h: 48,
      fill: T.brandSoft,
      radius: 24,
      name: 'Nav Active Pill',
    });
  }
  keys.forEach((key, i) => {
    navItem(island, T, i * slot, slot, NAV_DRAW[key], NAV_LABELS[key], i === active);
  });
}

function bottomNav(f, T, active) {
  bottomNavFor(f, T, 'ranger', NAV_KEYS.ranger[active]);
}

function centeredBadge(f, cx, y, label, bg, fg, o) {
  const b = badge(f, 0, y, label, bg, fg, o);
  b.x = cx - b.width / 2;
  return b;
}

// ---------------------------------------------------------------- peran & akun

function roleTokens(T) {
  return {
    Admin: { soft: T.primaryFill, fg: T.primaryFg },
    Operator: { soft: T.infoSoft, fg: T.infoText },
    Ranger: { soft: T.brandSoft, fg: T.brandText },
  };
}

function roleBadgeRight(f, T, rightX, y, role) {
  const tok = roleTokens(T)[role];
  return badgeRight(f, rightX, y, role, tok.soft, tok.fg, { h: 22, size: 11, padX: 9 });
}

function initialsAvatar(parent, T, cx, cy, d, initials, o) {
  o = o || {};
  const c = figma.createEllipse();
  parent.appendChild(c);
  c.resize(d, d);
  c.x = cx - d / 2;
  c.y = cy - d / 2;
  c.fills = [solid(o.bg || T.brandSoft)];
  if (o.stroke) {
    c.strokes = [solid(o.stroke)];
    c.strokeWeight = o.strokeWeight || 1;
  }
  const size = o.size || Math.round(d * 0.32);
  ctext(parent, initials, cx, cy - size * 0.62, size, o.fg || T.brandText, 'bold');
  return c;
}

// Chip pilihan: selected memakai satu-satunya aksen, unselected netral.
function choiceChip(parent, T, x, y, label, active, o) {
  o = o || {};
  const h = o.h || 34;
  const padX = o.padX === undefined ? 14 : o.padX;
  const t = txt(parent, label, 0, 0, o.size || 12.5, active ? T.primaryFg : T.secondary, active ? 'semibold' : 'medium');
  const f = addFrame(parent, {
    x: x,
    y: y,
    w: t.width + padX * 2,
    h: h,
    fill: active ? T.primaryFill : T.surfaceAlt,
    radius: 10,
    name: 'Choice ' + label,
  });
  f.appendChild(t);
  t.x = padX;
  t.y = (h - t.height) / 2 - 1;
  return f;
}

function plusIcon(parent, x, y, color, size, sw) {
  const s = size || 12;
  return vectorAt(parent, x, y, 'M ' + s / 2 + ' 0 L ' + s / 2 + ' ' + s + ' M 0 ' + s / 2 + ' L ' + s + ' ' + s / 2, null, 0, color, sw || 1.8, 1, 'IconPlus');
}

// Kartu pilihan peran di layar Daftar Akun.
function roleOption(f, T, x, y, w, title, sub, active) {
  const c = card(f, T, x, y, w, 72, {
    fill: active ? T.brandSoft : T.surface,
    stroke: active ? T.brandText : T.sep,
    radius: 14,
  });
  c.strokeWeight = active ? 1.5 : 1;
  txt(c, title, 14, 11, 14.5, active ? T.brandText : T.text, 'semibold');
  txt(c, sub, 14, 34, 11.5, T.secondary, 'regular');
  const ring = figma.createEllipse();
  c.appendChild(ring);
  ring.resize(18, 18);
  ring.x = w - 30;
  ring.y = 15;
  if (active) {
    ring.fills = [solid(T.primaryFill)];
    ring.strokes = [];
    ctext(c, '\u2713', w - 21, 16.5, 11, T.primaryFg, 'bold');
  } else {
    ring.fills = [];
    ring.strokes = [solid(T.tertiary)];
    ring.strokeWeight = 1.5;
  }
  return c;
}

// ---------------------------------------------------------------- screens

function sLogin(f, T) {
  hero(f, T, { h: 320, kind: 'login' });

  const tile = addFrame(f, { x: 163, y: 56, w: 64, h: 64, fill: T.surface, radius: 18, stroke: T.sep, name: 'Logo' });
  pine(tile, 32, 54, 38, 25, T.brandText, T.brandText);
  ctext(f, 'The Forest Watch', 195, 140, 26, T.heroText, 'bold', { track: -2 });
  ctext(f, 'Pantau hotspot, lapor ground-check, tetap jalan tanpa sinyal.', 195, 178, 13, T.heroSub, 'medium', { w: 300, lh: 19, align: 'CENTER' });

  fieldLabel(f, T, 'ID lencana', 20, 348);
  inputField(f, T, 20, 368, 350, 48, 'Andi Putra');
  fieldLabel(f, T, 'PIN', 20, 432);
  inputField(f, T, 20, 452, 350, 48, '\u2022\u2022\u2022\u2022\u2022\u2022');

  card(f, T, 20, 520, 350, 64, { radius: 14 });
  const dot = figma.createEllipse();
  f.appendChild(dot);
  dot.resize(8, 8);
  dot.x = 36;
  dot.y = 533;
  dot.fills = [solid(T.okFill)];
  txt(f, 'Server posko', 52, 528, 13.5, T.text, 'semibold');
  rightText(f, 'Online', 354, 530, 12, T.okText, 'semibold');
  txt(f, 'http://192.168.18.6:8081', 52, 549, 11.5, T.secondary, 'regular');
  rightText(f, 'Atur', 354, 548, 12.5, T.brandText, 'semibold');

  btnPrimary(f, T, 20, 600, 350, 'Masuk');
  btnGhost(f, T, 20, 660, 350, 'Masuk Mode Lapangan (offline)', { fg: T.brandText });
  const regLead = txt(f, 'Belum punya akun? ', 0, 724, 12.5, T.secondary, 'regular');
  const regLink = txt(f, 'Daftar', 0, 724, 12.5, T.brandText, 'semibold');
  const regX = 195 - (regLead.width + 3 + regLink.width) / 2;
  regLead.x = regX;
  regLink.x = regX + regLead.width + 3;
  ctext(f, 'Akun demo: Andi Putra / 456654', 195, 754, 11, T.tertiary, 'regular');
  ctext(f, 'Data tersimpan lokal \u2022 Sinkron saat server aktif', 195, 812, 11, T.tertiary, 'regular');
}

function hotspotListCard(f, T, y, title, meta, risk, pct) {
  const R = riskTokens(T);
  const toks = R[risk];
  card(f, T, 20, y, 350, 84);
  txt(f, title, 36, y + 13, 15, T.text, 'semibold');
  badgeRight(f, 354, y + 12, risk, toks.soft, toks.text);
  txt(f, meta, 36, y + 35, 11.5, T.secondary, 'regular');
  txt(f, 'Lihat detail', 36, y + 55, 12.5, toks.text, 'semibold');
  rightText(f, pct, 354, y + 56, 11.5, T.secondary, 'regular');
}

function sHome(f, T) {
  hero(f, T, {
    h: 176,
    kind: 'landscape',
    title: 'Beranda',
    titleY: 94,
    subtitle: 'Andi Putra \u2022 Regu Alpha-02',
    subtitleY: 136,
    avatar: 'AP',
  });

  addFrame(f, { x: 20, y: 192, w: 350, h: 36, fill: T.warnSoft, radius: 12, name: 'OfflineBanner' });
  const od = figma.createEllipse();
  f.appendChild(od);
  od.resize(6, 6);
  od.x = 34;
  od.y = 207;
  od.fills = [solid(T.warnFill)];
  txt(f, 'Mode offline \u2014 data lokal terakhir', 48, 202, 12, T.warnText, 'medium');
  rightText(f, 'Sinkronkan', 358, 202, 12, T.warnText, 'semibold');

  card(f, T, 20, 244, 350, 132);
  addFrame(f, { x: 195, y: 258, w: 1, h: 104, fill: T.sep });
  addFrame(f, { x: 36, y: 312, w: 318, h: 1, fill: T.sep });
  const stats = [
    ['10', 'Hotspot aktif', T.text, 36, 252],
    ['3', 'Kritis', T.critText, 215, 252],
    ['2', 'Ground-check', T.warnText, 36, 318],
    ['4', 'Ranger aktif', T.text, 215, 318],
  ];
  stats.forEach((s) => {
    txt(f, s[0], s[3], s[4], 26, s[2], 'bold', { track: -1.5 });
    txt(f, s[1], s[3], s[4] + 34, 11.5, T.secondary, 'regular');
  });

  txt(f, 'Hotspot terdekat', 20, 394, 16, T.text, 'semibold', { track: -1 });
  rightText(f, 'Lihat semua', 370, 398, 12.5, T.brandText, 'semibold');
  tabs(f, T, 20, 428, 350, ['Semua', 'Kritis', 'Waspada', 'Pantau'], 0);

  hotspotListCard(f, T, 474, 'HW-2026-0142', '2.4 km \u2022 1 jam lalu', 'Kritis', 'Kelembapan 31%');
  hotspotListCard(f, T, 570, 'HW-2026-0139', '5.8 km \u2022 3 jam lalu', 'Waspada', 'Kelembapan 42%');
  hotspotListCard(f, T, 666, 'HW-2026-0131', '12.1 km \u2022 5 jam lalu', 'Pantau', 'Kelembapan 58%');

  bottomNav(f, T, 0);
}

function sDetail(f, T) {
  simpleHero(f, T, 'Detail Hotspot', { back: true, right: '\u2022\u2022\u2022' });

  card(f, T, 20, 148, 350, 76, { fill: T.critSoft, stroke: null });
  addFrame(f, { x: 34, y: 166, w: 3, h: 40, fill: T.critFill, radius: 2 });
  badge(f, 48, 160, 'Kritis', T.critFill, '#FFFFFF');
  txt(f, 'HW-2026-0142', 48, 188, 15, T.text, 'semibold');
  rightText(f, '38\u00B0C', 354, 160, 22, T.critText, 'bold', { track: -1 });
  rightText(f, 'Kelembapan 31%', 354, 192, 11, T.secondary, 'regular');

  const m = mapCard(f, T, 20, 236, 350, 180);
  hotspotDot(f, 200, 322, T.critFill, T);
  autoChip(f, T, 32, 380, 'Hutan Sebangau', { h: 28, size: 11.5, fg: T.text });

  card(f, T, 20, 428, 350, 108);
  addFrame(f, { x: 195, y: 444, w: 1, h: 76, fill: T.sep });
  addFrame(f, { x: 36, y: 480, w: 318, h: 1, fill: T.sep });
  const info = [
    ['Luas', '12,4 ha', 36, 440],
    ['Akses', 'Sulit', 215, 440],
    ['Sensor', '3 unit', 36, 492],
    ['Deteksi', 'Satelit', 215, 492],
  ];
  info.forEach((it) => {
    txt(f, it[0], it[2], it[3], 11, T.secondary, 'regular');
    txt(f, it[1], it[2], it[3] + 17, 14.5, T.text, 'semibold');
  });

  card(f, T, 20, 548, 350, 88);
  txt(f, 'Prediksi sebaran', 36, 560, 13.5, T.text, 'semibold');
  rightText(f, '68%', 354, 561, 13.5, T.brandText, 'bold');
  txt(f, 'Menyebar ke timur laut \u2022 angin 12 km/j', 36, 580, 11.5, T.secondary, 'regular');
  addFrame(f, { x: 36, y: 610, w: 318, h: 6, fill: T.sep, radius: 3 });
  addFrame(f, { x: 36, y: 610, w: 216, h: 6, fill: T.brandText, radius: 3 });

  btnPrimary(f, T, 20, 700, 206, 'Lapor Ground-Check');
  btnGhost(f, T, 238, 700, 132, 'Tugaskan', { fg: T.brandText });
}

function sWizard1(f, T) {
  simpleHero(f, T, 'Lapor Ground-Check', { back: true, right: '1/3' });
  progressSteps(f, T, 1);

  card(f, T, 20, 168, 350, 56, { radius: 14 });
  const d = figma.createEllipse();
  f.appendChild(d);
  d.resize(8, 8);
  d.x = 36;
  d.y = 192;
  d.fills = [solid(T.critFill)];
  txt(f, 'HW-2026-0142', 52, 185, 14.5, T.text, 'semibold');
  badgeRight(f, 354, 185, 'Kritis', T.critSoft, T.critText);

  txt(f, 'Deskripsi lapangan', 20, 244, 12.5, T.text, 'semibold');
  rightText(f, 'Wajib', 370, 246, 11, T.secondary, 'regular');
  const ta = addFrame(f, { x: 20, y: 266, w: 350, h: 86, fill: T.surface, radius: 12, stroke: T.sep, name: 'Textarea' });
  txt(ta, 'Asap tebal terlihat dari pos jaga, api menyebar ke arah utara...', 14, 12, 12.5, T.secondary, 'regular', { w: 322, lh: 18 });
  rightText(ta, '0/240', 336, 60, 10.5, T.tertiary, 'medium');

  txt(f, 'Tingkat urgensi', 20, 372, 12.5, T.text, 'semibold');
  const p1 = pill(f, 20, 394, 'Terkendali', T.okSoft, T.okText, { h: 34 });
  const p2 = pill(f, 20 + p1.width + 8, 394, 'Butuh Bantuan', T.warnSoft, T.warnText, { h: 34 });
  pill(f, 20 + p1.width + p2.width + 16, 394, 'Evakuasi', T.critSoft, T.critText, { h: 34 });

  txt(f, 'Akses air', 20, 448, 12.5, T.text, 'semibold');
  const a1 = pill(f, 20, 470, 'Ada', T.primaryFill, T.primaryFg, { h: 34 });
  pill(f, 20 + a1.width + 8, 470, 'Tidak ada', T.surfaceAlt, T.secondary, { h: 34 });

  txt(f, 'Estimasi luas (m\u00B2)', 20, 524, 12.5, T.text, 'semibold');
  inputField(f, T, 20, 548, 350, 48, '12.400');

  card(f, T, 20, 604, 350, 60, { radius: 14 });
  const g = figma.createEllipse();
  f.appendChild(g);
  g.resize(8, 8);
  g.x = 36;
  g.y = 628;
  g.fills = [solid(T.okFill)];
  txt(f, 'Lokasi terdeteksi', 52, 614, 13, T.text, 'semibold');
  txt(f, '-2.5412, 113.8741', 52, 634, 11.5, T.secondary, 'regular');
  rightText(f, 'Perbarui', 354, 624, 12.5, T.brandText, 'semibold');

  btnPrimary(f, T, 20, 700, 350, 'Lanjut');
}

function sWizard2(f, T) {
  simpleHero(f, T, 'Lapor Ground-Check', { back: true, right: '2/3' });
  progressSteps(f, T, 2);

  const area = addFrame(f, { x: 20, y: 168, w: 350, h: 268, fill: T.surface, radius: 16, stroke: T.sep, strokeWeight: 1.5, dash: [6, 5], name: 'PhotoArea' });
  const c = figma.createEllipse();
  area.appendChild(c);
  c.resize(56, 56);
  c.x = 147;
  c.y = 74;
  c.fills = [solid(T.brandSoft)];
  ctext(area, '+', 175, 82, 28, T.brandText, 'medium');
  ctext(area, 'Ambil foto lapangan', 175, 146, 14.5, T.text, 'semibold');
  ctext(area, 'Kamera langsung atau pilih dari galeri', 175, 169, 12, T.secondary, 'regular');
  ctext(area, 'JPG/PNG maks. 5 MB', 175, 190, 11, T.tertiary, 'regular');

  const pv = addFrame(f, { x: 20, y: 448, w: 350, h: 128, radius: 14, fill: '#1C2A22', clip: true, name: 'WatermarkPreview' });
  pine(pv, 48, 124, 54, 36, '#2F5D42', '#2F5D42');
  pine(pv, 304, 126, 44, 30, '#28503A', '#28503A');
  ctext(pv, 'The Forest Watch', 175, 46, 17, '#FFFFFF', 'bold');
  ctext(pv, 'Ground-Check \u2022 16 Des 2026 \u2022 09:41', 175, 72, 10.5, '#FFFFFF', 'medium', { opacity: 0.82 });

  checkRow(f, T, 20, 596, 'GPS & waktu otomatis ditandai');
  checkRow(f, T, 20, 622, 'Watermark The Forest Watch ditambahkan');
  checkRow(f, T, 20, 648, 'Foto disimpan lokal sebelum dikirim');

  btnGhost(f, T, 20, 700, 112, 'Kembali');
  btnPrimary(f, T, 144, 700, 226, 'Lanjut');
}

function sWizard3(f, T) {
  simpleHero(f, T, 'Lapor Ground-Check', { back: true, right: '3/3' });
  progressSteps(f, T, 3);

  card(f, T, 20, 168, 350, 296);
  const rows = [
    ['Hotspot', 'HW-2026-0142 \u2022 Kritis', 182, 199, 230],
    ['Deskripsi', 'Asap tebal, api menyebar ke utara', 240, 257, 288],
    ['Urgensi', 'Butuh Bantuan', 298, 315, 346],
    ['Foto', '2 foto \u2022 watermark aktif', 356, 373, 404],
    ['Lokasi', '-2.5412, 113.8741', 414, 431, 0],
  ];
  rows.forEach((rw) => {
    txt(f, rw[0], 36, rw[2], 11, T.secondary, 'regular');
    txt(f, rw[1], 36, rw[3], 13.5, T.text, 'semibold');
    if (rw[4]) divider(f, T, 36, rw[4], 318);
  });

  card(f, T, 20, 480, 350, 64, { fill: T.infoSoft, stroke: null, radius: 14 });
  const nd = figma.createEllipse();
  f.appendChild(nd);
  nd.resize(6, 6);
  nd.x = 36;
  nd.y = 495;
  nd.fills = [solid(T.infoText)];
  txt(f, 'Dikirim ke posko saat server terhubung. Tanpa sinyal, masuk antrean offline.', 50, 488, 12, T.infoText, 'medium', { w: 308, lh: 17 });

  pill(f, 20, 560, 'Akan dikirim otomatis', T.warnSoft, T.warnText, { h: 30, size: 12 });

  btnPrimary(f, T, 20, 700, 350, 'Kirim Laporan');
  ctext(f, 'ID klien: CLT-20261216-0007', 195, 762, 11, T.tertiary, 'regular');
}

function reportRow(f, T, y, title, meta, risk, note, noteColor) {
  const R = riskTokens(T);
  const toks = R[risk];
  card(f, T, 20, y, 350, 84);
  thumbTile(f, T, 36, y + 16, 52);
  txt(f, title, 100, y + 12, 13.5, T.text, 'semibold');
  txt(f, meta, 100, y + 32, 11.5, T.secondary, 'regular');
  badgeRight(f, 354, y + 12, risk, toks.soft, toks.text);
  txt(f, note, 100, y + 52, 11.5, noteColor, 'semibold');
  chevron(f, T, 352, y + 36);
}

function sRiwayat(f, T) {
  simpleHero(f, T, 'Riwayat Laporan', { back: true, right: 'Sinkron' });

  card(f, T, 20, 148, 350, 64);
  addFrame(f, { x: 136, y: 162, w: 1, h: 36, fill: T.sep });
  addFrame(f, { x: 254, y: 162, w: 1, h: 36, fill: T.sep });
  const sum = [
    ['12', 'Laporan', T.text, 78],
    ['9', 'Tersinkron', T.okText, 195],
    ['3', 'Di antrean', T.warnText, 312],
  ];
  sum.forEach((s) => {
    ctext(f, s[0], s[3], 156, 20, s[2], 'bold', { track: -1 });
    ctext(f, s[1], s[3], 184, 11, T.secondary, 'regular');
  });

  reportRow(f, T, 228, 'REP-20261216-0003', '16 Des 2026 \u2022 09:41', 'Kritis', 'Tersinkron', T.okText);
  reportRow(f, T, 324, 'REP-20261216-0002', '16 Des 2026 \u2022 09:18', 'Waspada', 'Menunggu sinyal', T.warnText);
  reportRow(f, T, 420, 'REP-20261215-0011', '15 Des 2026 \u2022 16:02', 'Pantau', 'Tersinkron', T.okText);
}

function dispatchCard(f, T, y, title, sub, meta, risk) {
  const R = riskTokens(T);
  const toks = R[risk];
  card(f, T, 20, y, 350, 108);
  txt(f, title, 36, y + 12, 14.5, T.text, 'semibold');
  badgeRight(f, 354, y + 11, risk, toks.soft, toks.text);
  txt(f, sub, 36, y + 34, 11.5, T.secondary, 'regular');
  txt(f, meta, 36, y + 51, 11, T.tertiary, 'regular');
  btnPrimary(f, T, 36, y + 68, 118, 'Mulai', { h: 30, size: 12.5, radius: 9 });
  btnGhost(f, T, 162, y + 68, 78, 'Tolak', { h: 30, size: 12.5, radius: 9, fg: T.critText });
}

function sDispatch(f, T) {
  simpleHero(f, T, 'Tugas Dispatch', { back: true });
  tabs(f, T, 20, 148, 350, ['Aktif (3)', 'Selesai (5)'], 0);

  dispatchCard(f, T, 196, 'Ground-check HW-2026-0142', 'Regu Alpha-02 \u2022 2.4 km dari posko', 'Batas waktu 30 menit', 'Kritis');
  dispatchCard(f, T, 316, 'Ground-check HW-2026-0139', 'Regu Bravo-01 \u2022 5.8 km dari posko', 'Batas waktu 2 jam', 'Waspada');
  dispatchCard(f, T, 436, 'Ground-check HW-2026-0131', 'Regu Alpha-02 \u2022 12.1 km dari posko', 'Batas waktu 6 jam', 'Pantau');

  bottomNav(f, T, 2);
}

function sensorCard(f, T, y, title, risk, temp, ppm, time) {
  const R = riskTokens(T);
  const toks = R[risk];
  card(f, T, 20, y, 350, 82);
  txt(f, title, 36, y + 12, 14, T.text, 'semibold');
  badgeRight(f, 354, y + 11, risk, toks.soft, toks.text);
  txt(f, 'Kebakaran hutan \u2022 Sebangau', 36, y + 33, 11.5, T.secondary, 'regular');
  txt(f, temp, 36, y + 52, 13.5, toks.text, 'semibold');
  txt(f, ppm, 104, y + 54, 12, T.secondary, 'regular');
  rightText(f, time, 354, y + 55, 11, T.tertiary, 'regular');
}

function sSensors(f, T) {
  simpleHero(f, T, 'Sensor IoT', { back: true });

  const p1 = pill(f, 20, 148, '8 aktif', T.okSoft, T.okText, { h: 30, size: 12 });
  const p2 = pill(f, 20 + p1.width + 8, 148, '2 peringatan', T.warnSoft, T.warnText, { h: 30, size: 12 });
  pill(f, 20 + p1.width + p2.width + 16, 148, '1 offline', T.surfaceAlt, T.secondary, { h: 30, size: 12 });

  card(f, T, 20, 190, 350, 136);
  txt(f, 'Kelembapan udara \u2014 SNS-014', 36, 202, 13, T.text, 'semibold');
  rightText(f, '31%', 354, 202, 13.5, T.critText, 'bold');
  barChart(f, T, 40, 250, 310, 44, [0.45, 0.5, 0.42, 0.55, 0.6, 0.52, 0.58, 0.7, 0.66, 0.78, 0.9, 0.86]);
  txt(f, '00', 40, 302, 10, T.tertiary, 'medium');
  ctext(f, '06', 195, 302, 10, T.tertiary, 'medium');
  rightText(f, '12', 350, 302, 10, T.tertiary, 'medium');

  sensorCard(f, T, 342, 'SNS-014 \u2022 Titik Utara', 'Kritis', '38\u00B0C', '410 ppm', '2 mnt lalu');
  sensorCard(f, T, 434, 'SNS-009 \u2022 Titik Timur', 'Waspada', '35\u00B0C', '365 ppm', '2 mnt lalu');
  sensorCard(f, T, 526, 'SNS-021 \u2022 Titik Selatan', 'Pantau', '29\u00B0C', '315 ppm', '3 mnt lalu');
  sensorCard(f, T, 618, 'SNS-033 \u2022 Pos Jaga', 'Pantau', '28\u00B0C', '302 ppm', '5 mnt lalu');
}

function sPrediksi(f, T) {
  simpleHero(f, T, 'Prediksi Sebaran', { back: true, right: '\u21BB', kind: 'map' });

  const m = mapCard(f, T, 20, 148, 350, 256, { radius: 16 });
  ring(f, 236, 300, 244, 152, T.critFill, 0.22, -18, true, 1.5);
  ring(f, 236, 300, 164, 102, T.critFill, 0.42, -18, true, 1.5);
  ring(f, 236, 300, 96, 60, T.critFill, 0.66, -18, true, 1.5);
  ring(f, 236, 300, 46, 30, T.critFill, 0.9, -18, true, 1.5);
  hotspotDot(f, 218, 306, T.critFill, T);
  vectorAt(f, 300, 206, 'M 0 14 L 38 0 M 29 2 L 38 0 L 35 9', null, 0, T.mapText, 1.6, 0.8, 'WindArrow');
  autoChip(f, T, 32, 366, 'Heuristik v1.0.0');

  card(f, T, 20, 420, 350, 108);
  txt(f, 'Angin', 36, 432, 11, T.secondary, 'regular');
  txt(f, '12 km/j NE', 36, 449, 14, T.text, 'semibold');
  txt(f, 'Kelembapan', 200, 432, 11, T.secondary, 'regular');
  txt(f, '31%', 200, 449, 14, T.text, 'semibold');
  divider(f, T, 36, 478, 318);
  txt(f, 'Keyakinan model', 36, 488, 11.5, T.secondary, 'regular');
  rightText(f, '68%', 354, 487, 12, T.brandText, 'semibold');
  addFrame(f, { x: 36, y: 508, w: 318, h: 5, fill: T.sep, radius: 3 });
  addFrame(f, { x: 36, y: 508, w: 216, h: 5, fill: T.brandText, radius: 3 });

  tabs(f, T, 20, 544, 350, ['Sekarang', '+6 jam', '+12 jam', '+24 jam'], 0);

  const legend = [
    ['Kritis', T.critFill, 20],
    ['Waspada', T.warnFill, 104],
    ['Pantau', T.okFill, 196],
  ];
  legend.forEach((lg) => {
    const d = figma.createEllipse();
    f.appendChild(d);
    d.resize(8, 8);
    d.x = lg[2];
    d.y = 598;
    d.fills = [solid(lg[1])];
    txt(f, lg[0], lg[2] + 14, 592, 11.5, T.secondary, 'medium');
  });
  txt(f, 'Perkiraan arah dan kecepatan sebaran berdasarkan angin, kelembapan, dan tutupan lahan. Bukan pengganti pengamatan lapangan.', 20, 620, 11, T.tertiary, 'regular', { w: 350, lh: 16 });

  btnGhost(f, T, 20, 700, 350, 'Perbarui Prediksi', { fg: T.brandText });
}

function profilRow(f, T, y, label, o) {
  o = o || {};
  txt(f, label, 36, y + 17, 13.5, o.color || T.text, 'medium');
  if (o.toggle !== undefined) {
    toggle(f, T, 308, y + 12, o.toggle);
  } else {
    chevron(f, T, 354, y + 13);
  }
}

function sProfil(f, T) {
  hero(f, T, { h: 176, kind: 'profile' });

  const av = figma.createEllipse();
  f.appendChild(av);
  av.resize(84, 84);
  av.x = 153;
  av.y = 136;
  av.fills = [solid(T.surface)];
  av.strokes = [solid(T.sep)];
  av.strokeWeight = 1.5;
  ctext(f, 'AP', 195, 162, 26, T.brandText, 'bold', { track: -1 });

  ctext(f, 'Andi Putra', 195, 234, 21, T.text, 'bold', { track: -1.5 });
  centeredBadge(f, 195, 268, 'Ranger \u2022 Regu Alpha-02', T.brandSoft, T.brandText, { h: 24, size: 11.5 });
  ctext(f, 'Posko Sebangau Selatan', 195, 302, 12, T.secondary, 'regular');

  card(f, T, 20, 332, 350, 76);
  addFrame(f, { x: 136, y: 346, w: 1, h: 48, fill: T.sep });
  addFrame(f, { x: 254, y: 346, w: 1, h: 48, fill: T.sep });
  const stats = [
    ['24', 'Laporan', 78],
    ['18', 'Ground-check', 195],
    ['6', 'Tugas selesai', 312],
  ];
  stats.forEach((s) => {
    ctext(f, s[0], s[2], 342, 20, T.text, 'bold', { track: -1 });
    ctext(f, s[1], s[2], 370, 11, T.secondary, 'regular');
  });

  card(f, T, 20, 424, 350, 260);
  profilRow(f, T, 424, 'Mode Lapangan', { toggle: false });
  divider(f, T, 36, 476, 318);
  profilRow(f, T, 476, 'Notifikasi');
  divider(f, T, 36, 528, 318);
  profilRow(f, T, 528, 'Pengaturan');
  divider(f, T, 36, 580, 318);
  profilRow(f, T, 580, 'Bantuan');
  divider(f, T, 36, 632, 318);
  txt(f, 'Keluar', 36, 653, 13.5, T.critText, 'medium');

  bottomNav(f, T, 3);
}

function sPengaturan(f, T) {
  simpleHero(f, T, 'Pengaturan', { back: true });

  sectionLabel(f, T, 'SERVER POSKO', 20, 150);
  card(f, T, 20, 172, 350, 134);
  const d = figma.createEllipse();
  f.appendChild(d);
  d.resize(8, 8);
  d.x = 36;
  d.y = 193;
  d.fills = [solid(T.okFill)];
  txt(f, 'Online', 50, 185, 12, T.okText, 'semibold');
  rightText(f, 'Tersambung', 354, 186, 11, T.secondary, 'regular');
  txt(f, 'http://192.168.18.6:8081', 36, 210, 14, T.text, 'semibold');
  txt(f, 'Health check tiap 20 detik', 36, 232, 11.5, T.secondary, 'regular');
  btnGhost(f, T, 36, 256, 104, 'Periksa', { h: 34, size: 13, radius: 10 });
  btnPrimary(f, T, 150, 256, 104, 'Ubah', { h: 34, size: 13, radius: 10 });

  sectionLabel(f, T, 'ALAMAT SERVER', 20, 324);
  card(f, T, 20, 346, 350, 96);
  txt(f, 'Ubah alamat server kapan saja. Tidak ada IP yang di-hardcode.', 36, 360, 12, T.secondary, 'regular', { w: 318, lh: 17 });
  txt(f, 'Ketuk untuk mengubah', 36, 404, 12.5, T.brandText, 'semibold');

  sectionLabel(f, T, 'NOTIFIKASI', 20, 460);
  card(f, T, 20, 482, 350, 112);
  txt(f, 'Hotspot kritis', 36, 500, 13.5, T.text, 'medium');
  toggle(f, T, 308, 494, true);
  divider(f, T, 36, 538, 318);
  txt(f, 'Pengumuman posko', 36, 556, 13.5, T.text, 'medium');
  toggle(f, T, 308, 550, false);

  sectionLabel(f, T, 'DATA LOKAL', 20, 612);
  card(f, T, 20, 634, 350, 112);
  txt(f, 'Sinkronkan sekarang', 36, 652, 13.5, T.text, 'medium');
  rightText(f, 'Terakhir 09:41', 354, 654, 11.5, T.secondary, 'regular');
  divider(f, T, 36, 690, 318);
  txt(f, 'Bersihkan cache', 36, 706, 13.5, T.text, 'medium');
  chevron(f, T, 354, 702);

  ctext(f, 'The Forest Watch 1.0.0', 195, 800, 11, T.tertiary, 'regular');
}

function alertCard(f, T, y, title, sub, time, tone) {
  const kinds = {
    crit: { bg: T.critSoft, bar: T.critFill },
    warn: { bg: T.warnSoft, bar: T.warnFill },
    info: { bg: T.infoSoft, bar: T.infoFill },
    read: { bg: T.surface, bar: T.sep },
  };
  const k = kinds[tone];
  card(f, T, 20, y, 350, 80, { fill: k.bg, stroke: tone === 'read' ? T.sep : null, radius: 14 });
  addFrame(f, { x: 34, y: y + 18, w: 3, h: 44, fill: k.bar, radius: 2 });
  txt(f, title, 50, y + 14, 13.5, T.text, 'semibold');
  rightText(f, time, 354, y + 16, 10.5, T.secondary, 'regular');
  txt(f, sub, 50, y + 35, 11.5, T.secondary, 'regular', { w: 290, lh: 16 });
  if (tone !== 'read') {
    const d = figma.createEllipse();
    f.appendChild(d);
    d.resize(7, 7);
    d.x = 347;
    d.y = y + 46;
    d.fills = [solid(k.bar)];
  }
}

function sNotifikasi(f, T) {
  simpleHero(f, T, 'Notifikasi', { back: true, right: 'Tandai dibaca' });

  alertCard(f, T, 148, 'Hotspot kritis terdeteksi', 'HW-2026-0142 \u2022 2.4 km dari posisi Anda', '2 mnt lalu', 'crit');
  alertCard(f, T, 236, 'Prediksi sebaran diperbarui', 'Api berpotensi menyebar ke timur laut', '18 mnt lalu', 'warn');
  alertCard(f, T, 324, 'Tugas dispatch baru', 'Ground-check HW-2026-0139 ditugaskan', '1 jam lalu', 'info');
  alertCard(f, T, 412, 'Sinkronisasi selesai', '3 laporan terkirim ke posko', '3 jam lalu', 'read');
}

// ---------------------------------------------------------------- peran & akun screens

function sRegister(f, T, role) {
  const isOp = role === 'Operator';
  const d = isOp
    ? { badge: 'Anton Setia', name: 'Anton Setia', squad: 'PUSDALOPS', base: 'Palangka Raya' }
    : { badge: 'Andi Putra', name: 'Andi Putra', squad: 'Regu Charlie-03', base: 'Sebangau Utara' };

  simpleHero(f, T, 'Daftar Akun', { back: true });

  sectionLabel(f, T, 'DAFTAR SEBAGAI', 20, 150);
  roleOption(f, T, 20, 170, 169, 'Ranger', 'Petugas lapangan', !isOp);
  roleOption(f, T, 201, 170, 169, 'Operator', 'Staf Pusdalops', isOp);

  sectionLabel(f, T, 'DATA AKUN', 20, 264);

  fieldLabel(f, T, 'Nama akun (ID)', 20, 286);
  inputField(f, T, 20, 304, 350, 46, d.badge);

  fieldLabel(f, T, 'Nama lengkap', 20, 364);
  inputField(f, T, 20, 382, 350, 46, d.name);

  fieldLabel(f, T, 'Regu', 20, 442);
  inputField(f, T, 20, 460, 169, 46, d.squad, { size: 13.5 });
  fieldLabel(f, T, 'Posko', 201, 442);
  inputField(f, T, 201, 460, 169, 46, d.base, { size: 13.5 });

  fieldLabel(f, T, 'PIN', 20, 520);
  inputField(f, T, 20, 538, 169, 46, '\u2022\u2022\u2022\u2022\u2022\u2022');
  fieldLabel(f, T, 'Konfirmasi PIN', 201, 520);
  inputField(f, T, 201, 538, 169, 46, '\u2022\u2022\u2022\u2022\u2022\u2022');

  card(f, T, 20, 600, 350, 46, { fill: T.infoSoft, stroke: null, radius: 14 });
  txt(f, 'Akun perlu disetujui admin sebelum bisa masuk.', 36, 614, 12, T.infoText, 'medium', { w: 318, lh: 17 });

  btnPrimary(f, T, 20, 664, 350, 'Ajukan Pendaftaran');

  const lead = txt(f, 'Sudah punya akun? ', 0, 730, 12.5, T.secondary, 'regular');
  const link = txt(f, 'Masuk', 0, 730, 12.5, T.brandText, 'semibold');
  const lx = 195 - (lead.width + 3 + link.width) / 2;
  lead.x = lx;
  link.x = lx + lead.width + 3;
}

function pendingAccountCard(f, T, y, name, badgeId, initials, requested) {
  card(f, T, 20, y, 350, 176);
  initialsAvatar(f, T, 56, y + 34, 40, initials, { size: 13 });
  txt(f, name, 88, y + 16, 14.5, T.text, 'semibold');
  txt(f, badgeId + ' \u2022 ' + requested, 88, y + 37, 11.5, T.secondary, 'regular');
  roleBadgeRight(f, T, 354, y + 14, requested);

  txt(f, 'Setujui sebagai', 36, y + 73, 11.5, T.secondary, 'medium');
  const c1 = choiceChip(f, T, 36, y + 90, 'Operator', requested === 'Operator', { h: 34, size: 12.5 });
  choiceChip(f, T, 36 + c1.width + 8, y + 90, 'Ranger', requested === 'Ranger', { h: 34, size: 12.5 });

  btnPrimary(f, T, 36, y + 134, 104, 'Setujui', { h: 30, size: 12.5, radius: 9 });
  btnGhost(f, T, 148, y + 134, 84, 'Tolak', { h: 30, size: 12.5, radius: 9, fg: T.critText });
}

function sKelolaAkun(f, T) {
  simpleHero(f, T, 'Kelola Akun', { back: true });

  const p1 = pill(f, 20, 148, '2 menunggu', T.warnSoft, T.warnText, { h: 30, size: 12 });
  const p2 = pill(f, 20 + p1.width + 8, 148, '3 aktif', T.okSoft, T.okText, { h: 30, size: 12 });
  pill(f, 20 + p1.width + p2.width + 16, 148, '1 nonaktif', T.surfaceAlt, T.secondary, { h: 30, size: 12 });
  rightText(f, 'Buat akun', 370, 155, 12.5, T.brandText, 'semibold');

  sectionLabel(f, T, 'MENUNGGU PERSETUJUAN', 20, 194);
  pendingAccountCard(f, T, 216, 'Dina Puspita', 'Dina Puspita', 'DP', 'Operator');
  pendingAccountCard(f, T, 404, 'Yoga Saputra', 'Yoga Saputra', 'YS', 'Ranger');

  sectionLabel(f, T, 'AKUN AKTIF', 20, 604);
  rightText(f, '3 akun', 370, 604, 11.5, T.secondary, 'regular');

  card(f, T, 20, 626, 350, 186);
  const rows = [
    ['AD', 'Admin', 'Admin \u2022 Superuser', 'Admin'],
    ['AS', 'Anton Setia', 'Anton Setia', 'Operator'],
    ['AP', 'Andi Putra', 'Andi Putra', 'Ranger'],
  ];
  rows.forEach((row, i) => {
    const ry = 626 + i * 62;
    if (i > 0) divider(f, T, 36, ry, 318);
    initialsAvatar(f, T, 53, ry + 31, 34, row[0], { size: 12 });
    txt(f, row[1], 82, ry + 12, 13.5, T.text, 'semibold');
    txt(f, row[2], 82, ry + 32, 11.5, T.secondary, 'regular');
    roleBadgeRight(f, T, 326, ry + 20, row[3]);
    chevron(f, T, 354, ry + 17);
  });
}

function sAksiAkun(f, T) {
  sKelolaAkun(f, T);
  addFrame(f, { x: 0, y: 0, w: 390, h: 844, fill: '#000000', opacity: T.mode === 'dark' ? 0.55 : 0.4, name: 'Scrim' });

  const sheet = addFrame(f, { x: 0, y: 454, w: 390, h: 390, fill: T.surface, radius: 24, shadow: T.shadow ? 0.18 : false, name: 'Sheet — Aksi Akun' });
  sheet.topLeftRadius = 24;
  sheet.topRightRadius = 24;
  sheet.bottomLeftRadius = 0;
  sheet.bottomRightRadius = 0;

  addFrame(sheet, { x: 177, y: 12, w: 36, h: 4, fill: T.sep, radius: 2, name: 'Grabber' });

  initialsAvatar(sheet, T, 42, 58, 44, 'AP', { size: 14 });
  txt(sheet, 'Andi Putra', 76, 38, 16, T.text, 'semibold', { track: -1 });
  txt(sheet, 'Andi Putra \u2022 Ranger', 76, 62, 11.5, T.secondary, 'regular');
  roleBadgeRight(sheet, T, 370, 40, 'Ranger');
  divider(sheet, T, 20, 92, 350);

  txt(sheet, 'Ubah peran', 20, 104, 13.5, T.text, 'medium');
  txt(sheet, 'Saat ini Ranger \u2014 bisa diubah ke Operator', 20, 125, 11.5, T.secondary, 'regular');
  chevron(sheet, T, 370, 108);
  divider(sheet, T, 20, 150, 350);

  txt(sheet, 'Reset PIN', 20, 162, 13.5, T.text, 'medium');
  txt(sheet, 'Buat PIN baru sementara untuk akun ini', 20, 183, 11.5, T.secondary, 'regular');
  chevron(sheet, T, 370, 166);
  divider(sheet, T, 20, 208, 350);

  txt(sheet, 'Nonaktifkan akun', 20, 220, 13.5, T.critText, 'medium');
  txt(sheet, 'Akun tidak bisa masuk sampai diaktifkan lagi', 20, 241, 11.5, T.secondary, 'regular');
  rightText(sheet, '\u203A', 370, 223, 20, T.critText, 'regular');
  divider(sheet, T, 20, 266, 350);

  btnGhost(sheet, T, 20, 302, 350, 'Tutup');
}

function opsDispatchCard(f, T, y, title, meta, status, tone, deadline, risk) {
  const R = riskTokens(T);
  const toks = R[risk];
  const tones = {
    wait: { bg: T.warnSoft, fg: T.warnText },
    go: { bg: T.infoSoft, fg: T.infoText },
    done: { bg: T.okSoft, fg: T.okText },
  };
  const tk = tones[tone];
  card(f, T, 20, y, 350, 110);
  txt(f, title, 36, y + 14, 14.5, T.text, 'semibold');
  badgeRight(f, 354, y + 12, risk, toks.soft, toks.text);
  txt(f, meta, 36, y + 36, 11.5, T.secondary, 'regular');
  divider(f, T, 36, y + 58, 318);
  const sp = pill(f, 36, y + 68, status, tk.bg, tk.fg, { h: 28, size: 11, padX: 11 });
  txt(f, deadline, 36 + sp.width + 10, y + 74, 11, T.tertiary, 'regular');
  rightText(f, 'Batalkan', 354, y + 73, 12.5, T.critText, 'semibold');
}

function sDispatchPusdalops(f, T) {
  hero(f, T, {
    h: 176,
    kind: 'plain',
    title: 'Dispatch Pusdalops',
    titleY: 94,
    subtitle: 'Anton Setia \u2022 Operator',
    subtitleY: 136,
    avatar: 'AS',
  });

  tabs(f, T, 20, 194, 350, ['Aktif (5)', 'Selesai (8)', 'Semua (13)'], 0);
  opsDispatchCard(f, T, 242, 'Ground-check HW-2026-0142', 'Andi Putra \u2022 Regu Alpha-02', 'Menunggu', 'wait', 'Batas 30 mnt', 'Kritis');
  opsDispatchCard(f, T, 364, 'Ground-check HW-2026-0139', 'ranger001 \u2022 Regu Bravo-01', 'Berjalan', 'go', 'Batas 2 jam', 'Waspada');
  opsDispatchCard(f, T, 486, 'Ground-check HW-2026-0131', 'Andi Putra \u2022 Regu Alpha-02', 'Diterima', 'go', 'Batas 6 jam', 'Pantau');

  const fab = addFrame(f, { x: 226, y: 702, w: 144, h: 48, fill: T.primaryFill, radius: 24, shadow: T.shadow ? 0.16 : false, name: 'FAB Buat tugas' });
  plusIcon(fab, 20, 18, T.primaryFg, 12, 2);
  txt(fab, 'Buat tugas', 40, 15, 13.5, T.primaryFg, 'semibold');

  bottomNavFor(f, T, 'operator', 'tugas');
}

function sProfilAdmin(f, T) {
  hero(f, T, { h: 176, kind: 'profile' });

  initialsAvatar(f, T, 195, 178, 84, 'AD', { bg: T.surface, fg: T.brandText, size: 26, stroke: T.sep, strokeWeight: 1.5 });
  ctext(f, 'Admin', 195, 234, 21, T.text, 'bold', { track: -1.5 });
  centeredBadge(f, 195, 268, 'Admin \u2022 Superuser', T.primaryFill, T.primaryFg, { h: 24, size: 11.5 });
  ctext(f, 'Pusdalops Palangka Raya', 195, 302, 12, T.secondary, 'regular');

  card(f, T, 20, 332, 350, 76);
  addFrame(f, { x: 136, y: 346, w: 1, h: 48, fill: T.sep });
  addFrame(f, { x: 254, y: 346, w: 1, h: 48, fill: T.sep });
  const stats = [
    ['6', 'Akun', T.text, 78],
    ['2', 'Menunggu', T.warnText, 195],
    ['3', 'Aktif', T.okText, 312],
  ];
  stats.forEach((s) => {
    ctext(f, s[0], s[3], 342, 20, s[2], 'bold', { track: -1 });
    ctext(f, s[1], s[3], 370, 11, T.secondary, 'regular');
  });

  card(f, T, 20, 424, 350, 272);
  txt(f, 'Kelola Akun', 36, 440, 13.5, T.text, 'medium');
  txt(f, '2 pendaftar menunggu', 36, 461, 11.5, T.warnText, 'medium');
  badgeRight(f, 330, 437, '2', T.warnSoft, T.warnText, { h: 22, size: 11, padX: 8 });
  chevron(f, T, 354, 440);
  divider(f, T, 36, 488, 318);
  profilRow(f, T, 488, 'Semua Laporan');
  divider(f, T, 36, 540, 318);
  profilRow(f, T, 540, 'Pengaturan');
  divider(f, T, 36, 592, 318);
  profilRow(f, T, 592, 'Bantuan');
  divider(f, T, 36, 644, 318);
  txt(f, 'Keluar', 36, 661, 13.5, T.critText, 'medium');

  bottomNavFor(f, T, 'admin', 'profil');
}
// ---------------------------------------------------------------- cover

function cover(parent, T, modeLabel) {
  const f = addFrame(parent, { x: 0, y: 0, w: 800, h: 520, fill: T.bg, radius: 24, stroke: T.sep, name: 'Cover — ' + modeLabel });

  txt(f, 'THE FOREST WATCH', 48, 54, 11.5, T.brandText, 'bold', { track: 10 });
  txt(f, 'UI Design \u2014 Clean', 48, 82, 46, T.text, 'bold', { track: -3 });
  txt(f, 'Light & Dark \u2022 19 layar \u2022 3 peran', 48, 148, 15.5, T.secondary, 'medium');
  txt(f, 'Hierarki lewat tipografi, ruang kosong yang lapang, satu warna aksen, dan pemisah tipis. Konsep kejelasan dan ketenangan \u2014 bukan tiruan UI iOS.', 48, 188, 13.5, T.secondary, 'regular', { w: 400, lh: 21 });

  const cols = [T.primaryFill, T.critFill, T.warnFill, T.infoFill, T.surface, T.sep];
  cols.forEach((c, i) => {
    const e = figma.createEllipse();
    f.appendChild(e);
    e.resize(22, 22);
    e.x = 48 + i * 34;
    e.y = 282;
    e.fills = [solid(c)];
    if (i === 4) {
      e.strokes = [solid(T.sep)];
      e.strokeWeight = 1;
    }
  });

  const chips = ['Login', 'Beranda', 'Detail Hotspot', 'Lapor 1/3', 'Lapor 2/3', 'Lapor 3/3', 'Riwayat', 'Dispatch', 'Sensor', 'Prediksi', 'Profil', 'Pengaturan', 'Notifikasi', 'Daftar Ranger', 'Daftar Operator', 'Kelola Akun', 'Aksi Akun', 'Dispatch Pusdalops', 'Profil Admin'];
  let cx = 48;
  let cy = 334;
  chips.forEach((c) => {
    const p = pill(f, cx, cy, c, T.surfaceAlt, T.secondary, { h: 28, size: 11.5, padX: 9 });
    if (cx + p.width > 472) {
      cx = 48;
      cy += 36;
      p.x = cx;
      p.y = cy;
    }
    cx += p.width + 6;
  });

  txt(f, modeLabel + ' \u2022 Figma plugin: The Forest Watch UI Generator', 48, 486, 11.5, T.tertiary, 'medium');

  const art = addFrame(f, { x: 492, y: 60, w: 260, h: 400, fill: T.heroSky, radius: 30, clip: true, name: 'CoverArt' });
  ring(art, 176, 124, 88, 88, T.heroSun, 0.14, 0, false);
  ring(art, 176, 124, 64, 64, T.heroSun, 0.92, 0, false);
  vectorAt(art, 0, 250, 'M 0 64 C 60 24 130 16 180 44 C 214 64 240 58 260 42 L 260 110 L 0 110 Z', T.heroHill1, 1, null, 0, null, 'HillFar');
  pine(art, 60, 300, 72, 48, T.heroTree1, T.heroTree1);
  pine(art, 206, 300, 62, 42, T.heroTree1, T.heroTree1);
  vectorAt(art, 0, 320, 'M 0 44 C 70 16 140 22 200 38 C 226 44 246 44 260 40 L 260 80 L 0 80 Z', T.heroHill2, 1, null, 0, null, 'HillNear');
  pine(art, 44, 394, 94, 62, T.heroTree2, T.heroTree2);
  pine(art, 100, 396, 62, 42, T.heroTree2, T.heroTree2);
  pine(art, 228, 394, 82, 56, T.heroTree2, T.heroTree2);
  txt(art, 'The Forest Watch', 24, 24, 17, T.heroText, 'bold', { track: -1 });
  txt(art, 'Field companion untuk ranger', 24, 50, 11, T.heroSub, 'medium');

  return f;
}

// ---------------------------------------------------------------- design system page

function dsPanel(parent, T, x, y, title, mode) {
  const p = addFrame(parent, { x: x, y: y, w: 740, h: 900, fill: T.bg, radius: 24, stroke: T.sep, name: 'Panel ' + title });
  txt(p, title, 32, 28, 20, T.text, 'bold', { track: -1 });
  badgeRight(p, 708, 32, mode, T.surfaceAlt, T.secondary, { h: 24, size: 11 });

  // colors
  sectionLabel(p, T, 'WARNA', 32, 76);
  const sw = [
    [T.primaryFill, 'Aksen'],
    [T.brandText, 'Aksen teks'],
    [T.brandSoft, 'Aksen lembut'],
    [T.critText, 'Kritis'],
    [T.warnText, 'Waspada'],
    [T.infoText, 'Info'],
    [T.text, 'Teks'],
    [T.surface, 'Surface'],
  ];
  sw.forEach((s, i) => {
    addFrame(p, { x: 32 + i * 84, y: 100, w: 72, h: 48, fill: s[0], radius: 10, stroke: s[0] === T.surface ? T.sep : null, name: 'Swatch' });
    txt(p, s[1], 32 + i * 84, 154, 10.5, T.text, 'medium');
    txt(p, s[0], 32 + i * 84, 168, 10, T.tertiary, 'regular');
  });

  // typography
  sectionLabel(p, T, 'TIPOGRAFI', 32, 204);
  txt(p, 'Display 30 \u2022 track -3%', 32, 228, 10.5, T.tertiary, 'medium');
  txt(p, 'Ringkasan Pemantauan', 32, 242, 28, T.text, 'bold', { track: -3 });
  txt(p, 'Title 22 \u2022 track -2%', 32, 292, 10.5, T.tertiary, 'medium');
  txt(p, 'Hotspot Terdekat', 32, 306, 22, T.text, 'semibold', { track: -2 });
  txt(p, 'Body 14 \u2022 regular, line-height 1.5', 32, 346, 10.5, T.tertiary, 'medium');
  txt(p, 'Pantau hotspot, lapor ground-check, tetap jalan tanpa sinyal.', 32, 360, 14, T.secondary, 'regular', { w: 420, lh: 21 });
  txt(p, 'Label 11 \u2022 track +6%', 32, 410, 10.5, T.tertiary, 'medium');
  txt(p, 'ID LENCANA', 32, 424, 11, T.secondary, 'semibold', { track: 6 });

  txt(p, 'Tracking mengikuti ukuran: judul besar lebih rapat (-2 s/d -3%), teks kecil lebih renggang (+6%). Line-height rapat untuk judul, lapang untuk paragraf.', 480, 230, 12, T.secondary, 'regular', { w: 228, lh: 18 });

  // components
  sectionLabel(p, T, 'KOMPONEN', 32, 456);
  btnPrimary(p, T, 32, 480, 150, 'Masuk');
  btnSoft(p, T, 196, 480, 140, 'Simpan');
  btnGhost(p, T, 350, 480, 132, 'Batal');

  const q1 = pill(p, 32, 550, 'Terkendali', T.okSoft, T.okText, { h: 34 });
  const q2 = pill(p, 32 + q1.width + 8, 550, 'Butuh Bantuan', T.warnSoft, T.warnText, { h: 34 });
  pill(p, 32 + q1.width + q2.width + 16, 550, 'Evakuasi', T.critSoft, T.critText, { h: 34 });
  pill(p, 32, 594, 'Ada', T.primaryFill, T.primaryFg, { h: 34 });

  tabs(p, T, 32, 646, 420, ['Semua', 'Kritis', 'Waspada', 'Pantau'], 0);

  inputField(p, T, 32, 704, 286, 48, 'Andi Putra');
  toggle(p, T, 344, 714, true);
  toggle(p, T, 404, 714, false);

  card(p, T, 32, 780, 420, 92);
  txt(p, 'HW-2026-0142', 48, 794, 15, T.text, 'semibold');
  badgeRight(p, 436, 792, 'Kritis', T.critSoft, T.critText);
  txt(p, '2.4 km \u2022 1 jam lalu', 48, 816, 11.5, T.secondary, 'regular');
  txt(p, 'Lihat detail', 48, 836, 12.5, T.critText, 'semibold');

  // right column: badges + contrast note + surface sample
  badge(p, 480, 480, 'Kritis', T.critSoft, T.critText);
  badge(p, 540, 480, 'Waspada', T.warnSoft, T.warnText);
  badge(p, 622, 480, 'Pantau', T.okSoft, T.okText);
  badge(p, 480, 514, 'Kritis', T.critFill, '#FFFFFF');
  txt(p, 'Teks semantik memakai warna gelap di light mode dan terang di dark mode. Isi tombol utama selalu kontras tinggi (\u2265 4.5:1).', 480, 552, 12, T.secondary, 'regular', { w: 228, lh: 18 });

  addFrame(p, { x: 480, y: 660, w: 228, h: 96, fill: T.surface, radius: 14, stroke: T.sep, name: 'SurfaceSample' });
  txt(p, 'Surface di atas background', 496, 676, 12, T.text, 'semibold');
  txt(p, 'Kartu memakai surface + hairline, tanpa bayangan. Bayangan hanya untuk elemen mengambang.', 496, 696, 11, T.secondary, 'regular', { w: 196, lh: 16 });

  sectionLabel(p, T, 'PERAN', 480, 784);
  badge(p, 480, 806, 'Admin', T.primaryFill, T.primaryFg);
  badge(p, 544, 806, 'Operator', T.infoSoft, T.infoText);
  badge(p, 628, 806, 'Ranger', T.brandSoft, T.brandText);

  return p;
}

async function setPage(page) {
  if (figma.setCurrentPageAsync) await figma.setCurrentPageAsync(page);
  else figma.currentPage = page;
}

async function buildDesignSystemPage() {
  const page = figma.createPage();
  page.name = 'Design System — Clean';
  await setPage(page);
  page.backgrounds = [solid(T_LIGHT.pageBg)];

  const bg = addFrame(page, { x: 0, y: 0, w: 1600, h: 1140, fill: T_LIGHT.pageBg, radius: 24, name: 'DS Background' });
  txt(bg, 'Design System \u2014 Clean', 40, 34, 36, T_LIGHT.text, 'bold', { track: -2 });
  txt(bg, 'Konsep: hierarki tipografi, ruang kosong, satu aksen hijau, warna semantik lembut, pemisah hairline. Konsep kejelasan \u2014 tidak meniru chrome iOS.', 40, 86, 13.5, T_LIGHT.secondary, 'regular');
  const chips = ['Hierarki', 'Ruang kosong', 'Satu aksen', 'Kontras tinggi', 'Konsisten', 'Tenang'];
  let cx = 40;
  chips.forEach((c) => {
    const p = pill(bg, cx, 118, c, T_LIGHT.surface, T_LIGHT.secondary, { h: 28, size: 11.5, padX: 12, stroke: T_LIGHT.sep });
    cx += p.width + 8;
  });

  dsPanel(bg, T_LIGHT, 40, 176, 'Light Mode', 'Light');
  dsPanel(bg, T_DARK, 820, 176, 'Dark Mode', 'Dark');

  return page;
}

// ---------------------------------------------------------------- build pages

function newPhone(parent, T, name, x, y, builder) {
  txt(parent, name, x + 2, y - 28, 12, T.labelColor, 'semibold');
  const f = addFrame(parent, {
    x: x,
    y: y,
    w: 390,
    h: 844,
    fill: T.bg,
    radius: 32,
    stroke: T.phoneStroke,
    strokeWeight: 1,
    shadow: T.shadow ? 0.12 : false,
    clip: true,
    name: name,
  });
  builder(f, T);
  return f;
}

const SCREENS = [
  ['01 \u2014 Login', sLogin],
  ['02 \u2014 Beranda', sHome],
  ['03 \u2014 Detail Hotspot', sDetail],
  ['04 \u2014 Laporan 1/3', sWizard1],
  ['05 \u2014 Laporan 2/3', sWizard2],
  ['06 \u2014 Laporan 3/3', sWizard3],
  ['07 \u2014 Riwayat Laporan', sRiwayat],
  ['08 \u2014 Tugas Dispatch', sDispatch],
  ['09 \u2014 Sensor IoT', sSensors],
  ['10 \u2014 Prediksi Sebaran', sPrediksi],
  ['11 \u2014 Profil', sProfil],
  ['12 \u2014 Pengaturan', sPengaturan],
  ['13 \u2014 Notifikasi', sNotifikasi],
  ['14 \u2014 Daftar (Ranger)', (f, T) => sRegister(f, T, 'Ranger')],
  ['15 \u2014 Daftar (Operator)', (f, T) => sRegister(f, T, 'Operator')],
  ['16 \u2014 Kelola Akun (Admin)', sKelolaAkun],
  ['17 \u2014 Aksi Akun (Admin)', sAksiAkun],
  ['18 \u2014 Dispatch Pusdalops', sDispatchPusdalops],
  ['19 \u2014 Profil Admin', sProfilAdmin],
];

async function buildModePage(pageName, T, modeLabel) {
  const page = figma.createPage();
  page.name = pageName;
  await setPage(page);
  page.backgrounds = [solid(T.pageBg)];

  cover(page, T, modeLabel);

  const colX = 40;
  const colW = 460;
  const rowH = 960;
  const topY = 700;
  SCREENS.forEach((s, i) => {
    const col = i % 4;
    const row = Math.floor(i / 4);
    newPhone(page, T, s[0], colX + col * colW, topY + row * rowH, s[1]);
  });

  return page;
}

// ---------------------------------------------------------------- main

async function loadFonts() {
  const map = [
    ['regular', 'Regular'],
    ['medium', 'Medium'],
    ['semibold', 'Semi Bold'],
    ['bold', 'Bold'],
  ];
  let ok = true;
  for (const m of map) {
    try {
      await figma.loadFontAsync({ family: 'Inter', style: m[1] });
    } catch (e) {
      ok = false;
    }
  }
  if (ok) {
    font = {
      regular: { family: 'Inter', style: 'Regular' },
      medium: { family: 'Inter', style: 'Medium' },
      semibold: { family: 'Inter', style: 'Semi Bold' },
      bold: { family: 'Inter', style: 'Bold' },
    };
    return;
  }
  const rb = [
    ['regular', 'Regular'],
    ['medium', 'Medium'],
    ['semibold', 'Medium'],
    ['bold', 'Bold'],
  ];
  for (const m of rb) {
    try {
      await figma.loadFontAsync({ family: 'Roboto', style: m[1] });
    } catch (e) {}
  }
  font = {
    regular: { family: 'Roboto', style: 'Regular' },
    medium: { family: 'Roboto', style: 'Medium' },
    semibold: { family: 'Roboto', style: 'Medium' },
    bold: { family: 'Roboto', style: 'Bold' },
  };
}

async function main() {
  try {
    await loadFonts();
    await buildModePage('The Forest Watch — Clean Light', T_LIGHT, 'Light Mode');
    await buildModePage('The Forest Watch — Clean Dark', T_DARK, 'Dark Mode');
    const ds = await buildDesignSystemPage();
    await setPage(ds);
    if (figma.viewport && figma.viewport.scrollAndZoomIntoView) {
      figma.viewport.scrollAndZoomIntoView(ds.children);
    }
    figma.closePlugin('Selesai: ' + SCREENS.length * 2 + ' layar (Clean Light & Dark) + Design System dibuat.');
  } catch (err) {
    figma.closePlugin('Gagal membuat desain: ' + (err && err.message ? err.message : err));
  }
}

main();
