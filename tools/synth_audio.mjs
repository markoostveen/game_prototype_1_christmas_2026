// Synthesises every sound in the game. usage: node tools/synth_audio.mjs [name-filter]   needs: ffmpeg
import { mkdirSync, writeFileSync, rmSync, mkdtempSync } from 'node:fs'
import { execFile } from 'node:child_process'
import { tmpdir, cpus } from 'node:os'
import { join } from 'node:path'
const SR = 44100, OUT = new URL('../assets/audio/', import.meta.url).pathname, TAU = Math.PI * 2
let seed = 1
const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296)
const nz = () => rnd() * 2 - 1
const buf = s => new Float32Array(Math.round(s * SR))
const mtof = m => 440 * 2 ** ((m - 69) / 12)
const wave = { sin: p => Math.sin(p * TAU), tri: p => 1 - 4 * Math.abs(((p + .25) % 1) - .5), sq: p => (p % 1 < .5 ? 1 : -1), saw: p => 2 * (p % 1) - 1, soft: p => Math.sin(p * TAU) + .28 * Math.sin(2 * p * TAU) + .1 * Math.sin(3 * p * TAU) }
// one note with exponential decay; f may be a function of time; wraps for loops
function note(b, at, len, f, v, w = 'sin', a = .004, dec = 5, wrap = false) {
  const n = Math.round(len * SR), s0 = Math.round(at * SR); let p = 0
  for (let i = 0; i < n; i++) {
    const t = i / SR; p += (typeof f === 'function' ? f(t) : f) / SR
    let j = s0 + i; if (wrap) j %= b.length; else if (j >= b.length) break
    b[j] += wave[w](p) * v * Math.min(1, t / a) * Math.exp(-t * dec) * Math.min(1, (n - i) / 200)
  }
  return b
}
// state-variable filtered noise
function noise(b, at, len, v, f0, f1, q = .7, type = 'bp', a = .003, dec = 8, wrap = false) {
  const n = Math.round(len * SR), s0 = Math.round(at * SR); let lo = 0, bp = 0
  for (let i = 0; i < n; i++) {
    const t = i / SR, k = i / n, f = 2 * Math.sin(Math.PI * Math.min(.24, f0 * (f1 / f0) ** k / SR))
    lo += f * bp; const hi = nz() - lo - bp / q; bp += f * hi
    let j = s0 + i; if (wrap) j %= b.length; else if (j >= b.length) break
    b[j] += (type === 'lp' ? lo : type === 'hp' ? hi : bp) * v * Math.min(1, t / a) * Math.exp(-t * dec) * Math.min(1, (n - i) / 200)
  }
  return b
}
// steady looping noise: render extra and crossfade the end into the start
function bed(s, fn) { const x = .5, b = buf(s + x), o = buf(s); fn(b); const k = Math.round(x * SR); for (let i = 0; i < o.length; i++) o[i] = b[i]; for (let i = 0; i < k; i++) { const f = i / k; o[i] = b[i] * Math.sqrt(f) + b[o.length + i] * Math.sqrt(1 - f) } return o }
const S = {}
const one = (name, s, fn, peak = .7) => (S[name] = { peak, make: () => { const b = buf(s); fn(b); return [b] } })
const loop = (name, s, fn, peak = .5) => (S[name] = { peak, make: () => [bed(s, fn)] })
const seq = (b, ms, step, v = .5, w = 'soft', dec = 6) => ms.forEach((m, i) => note(b, i * step, .9, mtof(m), v, w, .004, dec))

one('ui_click', .12, b => { note(b, 0, .1, t => 620 - 1800 * t, .6, 'sin', .002, 40); noise(b, 0, .03, .3, 3000, 1500) })
one('ui_hover', .06, b => note(b, 0, .05, 900, .4, 'sin', .003, 60), .35)
one('ui_open', .28, b => { note(b, 0, .2, t => 380 + 900 * t, .5, 'soft', .01, 14); note(b, .06, .2, 880, .3, 'sin', .005, 18) })
one('ui_close', .22, b => note(b, 0, .2, t => 620 - 1200 * t, .5, 'soft', .008, 16))
one('ui_pick', .25, b => seq(b, [76, 83], .05, .5, 'soft', 18))
one('error', .3, b => { note(b, 0, .12, 196, .5, 'tri', .004, 14); note(b, .1, .18, 165, .5, 'tri', .004, 12) })
one('place', .7, b => { note(b, 0, .3, t => 130 * Math.exp(-t * 9) + 46, .9, 'sin', .002, 11); noise(b, 0, .35, .8, 900, 200, .7, 'bp', .002, 12); note(b, .05, .4, 520, .16, 'tri', .002, 16); note(b, .11, .4, 780, .13, 'tri', .002, 16) })
one('belt', .4, b => { for (let i = 0; i < 5; i++) { noise(b, i * .045, .05, .5, 2200, 1200, 2, 'bp', .001, 60); note(b, i * .045, .05, 300 + i * 70, .35, 'tri', .001, 50) } })
one('dismantle', .55, b => { note(b, 0, .3, t => 340 - 800 * t, .5, 'tri', .003, 10); noise(b, .03, .45, .7, 1800, 300, .8, 'bp', .005, 8) })
one('upgrade', 1.3, b => { noise(b, 0, .4, .25, 600, 6000, 3, 'bp', .2, 2); seq(b, [67, 71, 74, 79, 83], .075, .42, 'soft', 5) })
one('pump', .3, b => { noise(b, 0, .2, .7, 500, 1600, 2.5, 'bp', .02, 14); note(b, 0, .2, t => 150 + 500 * t, .5, 'sin', .01, 14) })
one('ratchet', .07, b => { noise(b, 0, .03, .7, 2600, 1600, 3, 'bp', .001, 90); note(b, 0, .05, 420, .4, 'tri', .001, 70) }, .45)
one('knock', .25, b => { note(b, 0, .2, t => 420 * Math.exp(-t * 6), .8, 'tri', .001, 24); note(b, 0, .2, 1250, .22, 'sin', .001, 30) })
one('miss', .25, b => note(b, 0, .2, t => 190 - 300 * t, .7, 'tri', .004, 15))
one('ping', .5, b => { note(b, 0, .45, 660, .6, 'soft', .003, 9); note(b, 0, .3, 1320, .2, 'sin', .003, 14) })
one('stir', .5, b => noise(b, 0, .45, .8, 380, 900, 1.6, 'bp', .16, 3), .4)
one('churn', .25, b => { noise(b, 0, .2, .7, 420, 240, 1.5, 'bp', .01, 14); note(b, 0, .15, 110, .6, 'sin', .003, 18) })
one('bellows', .5, b => noise(b, 0, .45, .8, 260, 1100, .8, 'bp', .14, 4), .5)
one('moo', 1.3, b => { let l = 0; const x = buf(1.3); note(x, 0, 1.25, t => 118 + 34 * Math.sin(Math.min(1, t * 1.3) * Math.PI) + 2 * Math.sin(t * 34), .7, 'saw', .12, .9); for (let i = 0; i < b.length; i++) { const t = i / SR, c = .04 + .07 * Math.sin(Math.min(1, t) * Math.PI); l += c * (x[i] - l); b[i] = l } }, .6)
one('critter_btn', .5, b => { note(b, 0, .1, t => 240 - 700 * t, .5, 'sin', .002, 34); noise(b, 0, .025, .35, 2600, 1400, 1.5, 'bp', .001, 90); note(b, .03, .42, 392, .5, 'soft', .005, 8); note(b, .03, .3, 784, .16, 'sin', .004, 12) }, .55)
one('critter_chirp', .42, b => { note(b, 0, .15, t => 640 + 2600 * t, .5, 'tri', .012, 7); note(b, .17, .2, t => 980 + 620 * Math.sin(t * 18), .5, 'tri', .012, 8) }, .5)
one('critter_happy', .8, b => { [0, .13, .26, .42].forEach((a, i) => note(b, a, .2, t => [660, 830, 990, 1320][i] * (1 + .9 * t) + 22 * Math.sin(t * 90), .5, 'tri', .01, 8)) }, .55)
one('critter_purr', 1.5, b => { for (let i = 0; i < 30; i++) noise(b, .05 + i * .045, .05, .5 * Math.sin((i + 1) / 31 * Math.PI), 240, 190, 1.4, 'bp', .008, 30); note(b, .1, 1.3, t => 330 + 60 * Math.sin(t * 5), .13, 'soft', .25, 1.4) }, .55)
one('critter_munch', .16, b => { noise(b, 0, .06, .7, 1700, 800, 1.2, 'bp', .002, 40); noise(b, .07, .06, .5, 1200, 600, 1.2, 'bp', .002, 45) }, .5)
one('trip_whistle', 1.0, b => { note(b, 0, .28, t => 1500 + 1500 * t, .5, 'sin', .02, 3); note(b, .32, .55, t => 2350 - 900 * t + 30 * Math.sin(t * 60), .55, 'sin', .02, 3.5); noise(b, 0, .85, .06, 3500, 3000, 2, 'bp', .03, 2) }, .5)
one('trip_call', 1.1, b => { for (const [a, f, l] of [[0, 330, .32], [.4, 392, .55]]) { note(b, a, l, t => f * (1 + .25 * Math.sin(Math.min(1, t * 4) * Math.PI)) + 9 * Math.sin(t * 70), .4, 'saw', .03, 3); note(b, a, l, t => f * 2 + 9 * Math.sin(t * 70), .2, 'tri', .03, 4) } lp(b, 2200) }, .55)
one('trip_wing', .5, b => noise(b, 0, .45, .9, 220, 620, .8, 'bp', .12, 6), .55)
one('trip_cheer', 1.8, b => { for (let i = 0; i < 26; i++) { const f = 300 + rnd() * 420, a = rnd() * .5; note(b, a, 1.0, t => f * (1 + .35 * Math.sin(Math.min(1, t * 1.6) * Math.PI)) + 8 * Math.sin(t * 40 + i), .1, 'saw', .1, 2.2) } noise(b, 0, 1.6, .25, 1100, 1700, .9, 'bp', .2, 2); lp(b, 2600) }, .5)
one('mg_ok', .6, b => seq(b, [67, 72], .1, .5, 'soft', 7))
one('mg_good', .8, b => seq(b, [67, 72, 76], .09, .5, 'soft', 6))
one('mg_perfect', 1.3, b => { seq(b, [72, 76, 79, 84, 88], .075, .42, 'soft', 5); for (let i = 0; i < 8; i++) note(b, .35 + i * .05, .3, mtof(96 + [0, 4, 7, 12][i % 4]), .1, 'sin', .002, 14) })
one('pick', .3, b => { noise(b, 0, .12, .5, 2500, 5000, 1, 'bp', .01, 20); note(b, .03, .2, t => 500 + 1500 * t, .5, 'sin', .004, 18) })
one('seed', 1.6, b => { seq(b, [76, 80, 83, 88, 92, 95], .08, .38, 'sin', 3.6); noise(b, 0, 1.0, .08, 5000, 9000, 4, 'bp', .2, 3) })
one('hum', 1.2, b => { note(b, 0, 1.2, 880, .4, 'sin', .4, 2.4); note(b, 0, 1.2, 1320, .25, 'sin', .5, 2.4) }, .4)
one('crate', 1.2, b => { noise(b, 0, .3, .8, 1200, 300, 1, 'bp', .002, 10); note(b, 0, .25, 90, .8, 'sin', .002, 12); seq(b.subarray(Math.round(.22 * SR)), [72, 76, 79, 84], .07, .4) })
one('goal', 1, b => seq(b, [74, 79, 83], .1, .45, 'soft', 5))
one('hearts', 1, b => seq(b, [79, 83, 86, 91], .07, .38, 'sin', 5))
one('fanfare', 3.4, b => { const t = [[0, 60], [.16, 64], [.32, 67], [.5, 72], [.95, 67], [1.12, 72], [1.3, 76]]; for (const [a, m] of t) for (const [d, v] of [[0, .3], [-12, .16], [7, .1]]) note(b, a, 1, mtof(m + d), v, 'saw', .02, 4); for (const m of [60, 64, 67, 72, 76, 79]) note(b, 1.5, 1.9, mtof(m), .2, 'soft', .03, 1.6); for (let i = 0; i < 14; i++) note(b, 1.5 + i * .07, .5, mtof(84 + [0, 4, 7, 12, 16][i % 5]), .09, 'sin', .003, 8); lp(b, 3800) })
one('crumb', .08, b => note(b, 0, .07, t => 520 + 900 * Math.sin(t * 40), .5, 'tri', .006, 26), .4)
one('splash', .9, b => { noise(b, 0, .85, .9, 2600, 500, .6, 'bp', .01, 5); for (let i = 0; i < 7; i++) note(b, .15 + rnd() * .5, .1, t => 500 + rnd() * 5 + 3000 * t, .2, 'sin', .004, 30) })
one('land', .25, b => { note(b, 0, .15, t => 95 - 200 * t, .8, 'sin', .002, 22); noise(b, 0, .15, .5, 700, 250, .7, 'bp', .002, 22) })
one('jump', .2, b => noise(b, 0, .17, .7, 500, 1500, 1, 'bp', .03, 15), .4)
one('jet', .22, b => { noise(b, 0, .22, .8, 700, 900, .6, 'bp', .03, 4); note(b, 0, .2, 70, .3, 'saw', .02, 5) }, .5)
const step = (n, f0, f1, q, d, low) => one('step_' + n, .16, b => { noise(b, 0, .14, .8, f0, f1, q, 'bp', .004, d); if (low) note(b, 0, .08, low, .5, 'sin', .002, 40) }, .5)
step('grass', 1700, 900, .7, 26, 0); step('sand', 2600, 1500, .5, 20, 0); step('stone', 1100, 600, 1.6, 45, 130); step('wood', 500, 300, 2.4, 40, 170); step('metal', 1900, 1500, 5, 38, 230)
one('rocket', 7.5, b => { let l = 0, l2 = 0; for (let i = 0; i < b.length; i++) { const t = i / SR; l += .035 * (nz() - l); l2 += .2 * (nz() - l2); const e = Math.min(1, t / .25) * (t < 3 ? 1 : Math.exp(-(t - 3) * .85)); b[i] = (l * 5 + l2 * .55 + Math.sin(TAU * 41 * t) * .35 * (1 + l * 2)) * e }; note(b, 0, 1.4, t => 120 + 260 * t, .25, 'saw', .1, 1.6); fade(b, .5) }, .85)
function lp(b, f) { const k = 1 - Math.exp(-TAU * f / SR); let l = 0; for (let i = 0; i < b.length; i++) { l += k * (b[i] - l); b[i] = l } }
function fade(b, s) { const n = Math.round(s * SR); for (let i = 0; i < n; i++) b[b.length - 1 - i] *= i / n }

const L = 4
loop('loop_motor', L, b => { for (let i = 0; i < b.length; i++) { const t = i / SR; b[i] = .5 * wave.tri(t * 62) + .2 * Math.sin(TAU * 124 * t) * (1 + .4 * Math.sin(TAU * 4 * t)) }; noise(b, 0, L + .5, .25, 500, 500, 1, 'bp', .001, 0) })
loop('loop_soft', L, b => { for (let i = 0; i < 9 * 2; i++) { noise(b, i * .25, .07, .5, i % 2 ? 1500 : 1100, 700, 2, 'bp', .002, 40); note(b, i * .25, .08, i % 2 ? 210 : 170, .3, 'tri', .002, 35) } }, .35)
loop('loop_wood', L, b => { for (let i = 0; i < 9; i++) { noise(b, i * .5, .42, .6, 300, 420, 1.2, 'bp', .16, 4); note(b, i * .5 + .1, .12, 140 + 20 * (i % 2), .5, 'tri', .003, 30) } })
loop('loop_water', L, b => { noise(b, 0, L + .5, .3, 1500, 1500, .6, 'bp', .001, 0); for (let i = 0; i < 34; i++) { const f = 350 + rnd() * 600; note(b, rnd() * 4.3, .09, t => f + 3500 * t, .3, 'sin', .006, 26) } })
loop('loop_bubble', L, b => { noise(b, 0, L + .5, .14, 350, 350, .8, 'lp', .001, 0); for (let i = 0; i < 46; i++) { const f = 130 + rnd() * 330; note(b, rnd() * 4.3, .1, t => f + 1900 * t, .4, 'sin', .006, 24) } })
loop('loop_fire', L, b => { noise(b, 0, L + .5, .6, 260, 260, .7, 'lp', .001, 0); for (let i = 0; i < 60; i++) noise(b, rnd() * 4.4, .02, rnd() * .9, 2500, 1500, 2, 'bp', .001, 120) })
loop('loop_wind', L, b => { let l = 0; for (let i = 0; i < b.length; i++) { const t = i / SR; l += (.03 + .015 * Math.sin(TAU * .75 * t)) * (nz() - l); b[i] = l * 3 * (.6 + .4 * Math.sin(TAU * .75 * t)) } })
loop('amb_day', 24, b => { let l = 0; for (let i = 0; i < b.length; i++) { const t = i / SR; l += .035 * (nz() - l); b[i] = l * .5 * (.6 + .4 * Math.sin(TAU * t / 12)) } for (let k = 0; k < 26; k++) { const at = rnd() * 23, f = 2100 + rnd() * 2300, n = 2 + Math.floor(rnd() * 5), v = .03 + rnd() * .09, up = rnd() < .5 ? 1 : -1; for (let j = 0; j < n; j++) note(b, at + j * (.09 + rnd() * .05), .09, t => f * (1 + up * t * 3.2) + 120 * Math.sin(t * 160), v, 'sin', .012, 20) } }, .32)
loop('amb_night', 16, b => { let l = 0; for (let i = 0; i < b.length; i++) { const t = i / SR; l += .02 * (nz() - l); b[i] = l * .5; const c = t % 1.0; if (c < .42) b[i] += Math.sin(TAU * 4300 * t) * .035 * (Math.sin(c * TAU * 19) > 0 ? 1 : 0) * Math.sin(c / .42 * Math.PI); const d = (t + .37) % 1.6; if (d < .5) b[i] += Math.sin(TAU * 3650 * t) * .022 * (Math.sin(d * TAU * 24) > 0 ? 1 : 0) * Math.sin(d / .5 * Math.PI) } for (let k = 0; k < 5; k++) { const at = 1 + k * 3.1; note(b, at, .35, t => 390 - 60 * t, .1, 'sin', .05, 5); note(b, at + .5, .5, t => 370 - 70 * t, .1, 'sin', .05, 4) } }, .3)
loop('amb_water', 12, b => { let l = 0, m = 0; for (let i = 0; i < b.length; i++) { const t = i / SR; const n = nz(); l += .09 * (n - l); m += .012 * (n - m); b[i] = (l - m) * (.55 + .45 * Math.sin(TAU * t / 6 + Math.sin(TAU * t / 4))) } }, .35)

// --- music: three stems of the same length, layered by the game -------------------------------
const BPM = 82, BEAT = 60 / BPM, BARS = 16, LEN = BARS * 4 * BEAT
// F major, gentle sevenths
const CH = [[53, 57, 60, 64], [50, 57, 60, 65], [46, 57, 62, 65], [48, 55, 58, 64], [53, 57, 60, 64], [45, 55, 60, 64], [46, 53, 58, 62], [48, 55, 60, 65],
  [50, 57, 60, 65], [55, 58, 62, 65], [48, 55, 58, 64], [53, 57, 60, 64], [46, 57, 62, 65], [45, 55, 60, 64], [43, 58, 62, 65], [48, 55, 58, 64]]
const st = () => [buf(LEN), buf(LEN)]
function pan(o, tmp, p) { const a = Math.cos((p + 1) * Math.PI / 4), c = Math.sin((p + 1) * Math.PI / 4); for (let i = 0; i < tmp.length; i++) { o[0][i] += tmp[i] * a; o[1][i] += tmp[i] * c } }
function echo(o, t, fb, wet) { const d = Math.round(t * SR); for (let r = 0; r < 2; r++) { const x = o[r], src = o[1 - r].slice(), n = x.length; let g = wet; for (let k = 1; k < 5; k++) { for (let i = 0; i < n; i++) x[(i + d * k) % n] += src[i] * g; g *= fb } } }
const music = (n, peak, fn) => (S[n] = { peak, make: () => { const o = st(); fn(o); return o } })
music('music_pad', .5, o => { for (const [dt, p] of [[-.05, -.7], [.05, .7]]) { const t = buf(LEN); CH.forEach((c, b) => c.forEach((m, i) => { const n = Math.round((4 * BEAT + 1.2) * SR), s0 = Math.round(b * 4 * BEAT * SR), f = mtof(m + dt + (i ? 0 : 0)); let ph = rnd(); for (let k = 0; k < n; k++) { const q = k / SR; ph += f * (1 + .0025 * Math.sin(q * 4.4 + i)) / SR; const e = Math.min(1, q / 1.1) * Math.min(1, (n - k) / (1.2 * SR)); t[(s0 + k) % t.length] += (Math.sin(ph * TAU) + .3 * wave.tri(ph * 2) + .08 * Math.sin(ph * 3 * TAU)) * e * (i ? .16 : .24) } })); pan(o, t, p) } })
music('music_pluck', .55, o => {
  seed = 77; const hi = buf(LEN), lo = buf(LEN), pat = [0, 2, 3, 1, 2, 3, 1, 2]
  CH.forEach((c, b) => { for (let e = 0; e < 8; e++) { if ((e === 3 || e === 6) && rnd() < .45) continue; const m = c[pat[(e + b) % 8]] + 12, at = (b * 4 + e / 2) * BEAT + (e % 2 ? .02 : 0); note(lo, at, 1.6, mtof(m), .2 + .06 * (e % 4 === 0), 'soft', .003, 3.6, true); note(lo, at, .1, mtof(m) * 4, .03, 'sin', .001, 40, true) } })
  // a little tune that breathes: [bar, beat, midi, beats]
  const T = [[0, 0, 72, 1.5], [0, 1.5, 76, .5], [0, 2, 77, 2], [1, 1, 76, .5], [1, 1.5, 72, .5], [1, 2, 69, 2], [2, 0, 70, 1.5], [2, 1.5, 74, .5], [2, 2, 77, 1], [2, 3, 74, 1], [3, 0, 72, 3], [4, 0, 72, 1.5], [4, 1.5, 76, .5], [4, 2, 79, 1.5], [4, 3.5, 77, .5], [5, 0, 76, 1], [5, 1, 72, 1], [5, 2, 67, 2], [6, 0, 70, 1], [6, 1, 69, 1], [6, 2, 65, 1], [6, 3, 67, 1], [7, 0, 72, 3],
    [9, 2, 74, 1], [9, 3, 77, 1], [10, 0, 76, 1.5], [10, 1.5, 74, .5], [10, 2, 72, 2], [11, 0, 69, 3], [12, 0, 74, 1.5], [12, 1.5, 77, .5], [12, 2, 81, 1.5], [12, 3.5, 79, .5], [13, 0, 76, 2], [13, 2, 72, 2], [14, 0, 70, 1], [14, 1, 74, 1], [14, 2, 77, 2], [15, 0, 76, 3]]
  for (const [b, q, m, l] of T) { note(hi, (b * 4 + q) * BEAT, l * BEAT + .7, mtof(m), .26, 'sin', .012, 2.2, true); note(hi, (b * 4 + q) * BEAT, .5, mtof(m + 12), .06, 'sin', .004, 7, true) }
  pan(o, lo, -.25); pan(o, hi, .25); echo(o, BEAT * .75, .45, .26) })
music('music_beat', .6, o => {
  seed = 5; const k = buf(LEN), h = buf(LEN), s = buf(LEN), bs = buf(LEN)
  CH.forEach((c, b) => { const B = b * 4
    for (const q of b % 4 === 3 ? [0, 2, 2.5, 3.5] : [0, 2, 2.5]) note(k, (B + q) * BEAT, .28, t => 105 * Math.exp(-t * 22) + 45, .8, 'sin', .002, 11, true)
    for (const q of [1, 3]) { noise(s, (B + q) * BEAT, .16, .3, 1900, 1300, 1, 'bp', .002, 22, true); note(s, (B + q) * BEAT, .1, 420, .22, 'tri', .001, 34, true) }
    for (let e = 0; e < 8; e++) noise(h, (B + e / 2) * BEAT + (e % 2 ? .02 : 0), .05, e % 2 ? .22 : .13, 7000, 8000, 1, 'hp', .001, 70, true)
    const r = c[0] - 12 < 36 ? c[0] : c[0] - 12
    for (const [q, d, l] of [[0, 0, 1.3], [1.5, 0, .4], [2, 7, .8], [3, 0, .4], [3.5, 12, .4]]) note(bs, (B + q) * BEAT, l * BEAT, mtof(r + d), .42, 'soft', .008, 2.6, true) })
  pan(o, k, 0); pan(o, bs, 0); pan(o, s, .15); pan(o, h, -.35) })

function wav(ch) { const n = ch[0].length, c = ch.length, o = Buffer.alloc(44 + n * c * 2); o.write('RIFF', 0); o.writeUInt32LE(36 + n * c * 2, 4); o.write('WAVEfmt ', 8); o.writeUInt32LE(16, 16); o.writeUInt16LE(1, 20); o.writeUInt16LE(c, 22); o.writeUInt32LE(SR, 24); o.writeUInt32LE(SR * c * 2, 28); o.writeUInt16LE(c * 2, 32); o.writeUInt16LE(16, 34); o.write('data', 36); o.writeUInt32LE(n * c * 2, 40); for (let i = 0; i < n; i++) for (let k = 0; k < c; k++) o.writeInt16LE(Math.round(Math.max(-1, Math.min(1, ch[k][i])) * 32767), 44 + (i * c + k) * 2); return o }
mkdirSync(OUT, { recursive: true })
const tmp = mkdtempSync(join(tmpdir(), 'plenty-')), jobs = []
for (const [name, d] of Object.entries(S)) {
  if (process.argv[2] && !name.includes(process.argv[2])) continue
  seed = 1 + [...name].reduce((a, c) => a * 31 + c.charCodeAt(0) >>> 0, 7)
  const ch = d.make(); let pk = 1e-9
  for (const x of ch) for (const v of x) { if (!Number.isFinite(v)) throw new Error('bad sample in ' + name); pk = Math.max(pk, Math.abs(v)) }
  for (const x of ch) for (let i = 0; i < x.length; i++) x[i] *= d.peak / pk
  const f = join(tmp, name + '.wav'); writeFileSync(f, wav(ch))
  jobs.push(() => new Promise((ok, no) => execFile('ffmpeg', ['-y', '-loglevel', 'error', '-i', f, '-c:a', 'libvorbis', '-q:a', '4', join(OUT, name + '.ogg')], e => e ? no(e) : ok())))
}
const total = jobs.length
await Promise.all(Array.from({ length: Math.min(6, cpus().length) }, async () => { while (jobs.length) await jobs.pop()() }))
rmSync(tmp, { recursive: true })
console.log(total + ' sounds written')
