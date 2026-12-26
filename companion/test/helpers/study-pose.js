'use strict';
// The swim motion of the art study (art/moonbell-hd/build_fish.py, pose()), written to use a fish's `joint` and `reach`
// (src/renderer/look/moonbell/fish-mesh.js) where the study measures them from the vertex again. fish-mesh.test.js holds it
// against numbers from the study's own Python. The picture check's page uses it too, so it needs nothing of Node.
const axes = (f) => [0, 1, 2].map(f);
const clamp = (v) => Math.max(0, Math.min(1, v));
const SWAY = { 6308: 0.34, 13890: 0.24, 8959: 0.215, 6361: 0.32, 251524: 0.59 }; // how far each spine swings; others 0.5
const STEP = 0.005; // the length of the spine's straight pieces

function spineCurve(model, joint, phase) {
  const eel = model === 13757;
  const curve = [[joint, 0, 0]];
  for (let i = 1; i <= 400; i += 1) {
    const [x, y] = curve[i - 1];
    const t = i * STEP;
    const turn = (eel ? 0.27 + 0.45 * t : SWAY[model] ?? 0.5) * Math.min(1, t * 2.5) * Math.sin(phase - t * (eel ? 6.7 : 3.7));
    curve.push([x - STEP * Math.cos(turn), y + STEP * Math.sin(turn), turn]);
  }
  return curve;
}

function swimSpine([x0, y0, z0], reach, curve, model, phase) {
  const u = reach / STEP;
  const j = Math.trunc(u);
  const [x, y, turn] = axes((k) => curve[j][k] + (curve[j + 1][k] - curve[j][k]) * (u - j));
  let z = z0 + 0.046 * Math.max(0, Math.abs(y0) - 0.18) * Math.sin(phase * 2 + x0 * 7.5);
  let sideways = y;
  if (model === 251524) z += 0.095 * Math.max(0, -x0 - 0.205) * Math.sin(phase * 2 - 5 * x0 + 6 * y0);
  if (model === 13759) z += 0.052 * Math.max(0, z0 - 0.33) * Math.sin(phase - 5 * x0);
  if (model === 8959) sideways += 0.062 * Math.min(1, Math.max(0, Math.abs(z0) - 0.19) * 4) * Math.sin(phase - 10 * x0 + z0);
  if (model === 13757) z += 0.04 * reach * Math.sin(phase - 4 * reach);
  return [(reach === 0 ? x0 : x) + y0 * Math.sin(turn), sideways + y0 * Math.cos(turn), z];
}

function swimSquid([x, y, z], reach, phase) {
  const pulse = clamp(-x * 9) * 0.087 * Math.sin(phase + 2 * x);
  const skirt = Math.max(0, Math.abs(y) - 0.16);
  return [x + 0.016 * pulse, y * (1 + pulse) + reach * reach * 0.178 * Math.sin(phase - 9 * reach + 4 * z),
    z * (1 + pulse) + 0.27 * reach * reach * Math.sin(phase - 7 * reach + 6 * y) + skirt * 0.23 * Math.sin(phase + x * 5)];
}

function swimLobster([x, y, z], reach, joint, phase) {
  const turned = (px, pz, angle) => [px + (x - px) * Math.cos(angle) - (z - pz) * Math.sin(angle), y,
    pz + (x - px) * Math.sin(angle) + (z - pz) * Math.cos(angle)];
  if (reach > 0) return turned(joint, 0, 0.27 * Math.sin(phase - 3 * x) * Math.min(1, reach * 7));
  if (x > 0.321 && Math.abs(y) > 0.246 && z < 0.26) return turned(0.321, -0.12, 0.128 * Math.sin(phase + 4 * y));
  if (Math.abs(y) > 0.237 && x < 0.24 && z < 0) return turned(x, -0.01, 0.207 * Math.sin(phase + 7 * y + 13 * x));
  return [x, y, z > 0.226 ? z + Math.max(0, x - 0.272) * 0.061 * Math.sin(phase + 5 * y) : z];
}

// studyPose(model, fish, phase) -> (i) => where the fish's vertex i swims to at that phase of the beat, as the study has it.
// fish is what buildFish(model) gives.
function studyPose(model, { positions, reach, joint, motion }, phase) {
  const curve = motion === 'spine' ? spineCurve(model, joint, phase) : null;
  return (i) => {
    const rest = [positions[3 * i], positions[3 * i + 1], positions[3 * i + 2]];
    if (motion === 'squid') return swimSquid(rest, reach[i], phase);
    if (motion === 'lobster') return swimLobster(rest, reach[i], joint, phase);
    return swimSpine(rest, reach[i], curve, model, phase);
  };
}

// studyBeat(model, fish) -> (phase) -> where all of the fish's vertices swim to at that phase, three numbers each. The study kept
// eight poses of a beat and blended them, each into the next two (build_fish.py's keys).
function studyBeat(model, fish) {
  const poses = Array.from({ length: 8 }, (_, k) => {
    const pose = studyPose(model, fish, k * Math.PI / 4);
    return Float64Array.from(Array.from(fish.reach, (_, i) => pose(i)).flat());
  });
  return (phase) => {
    const swum = new Float64Array(poses[0].length);
    for (const [k, pose] of poses.entries()) {
      const away = Math.abs((phase / (Math.PI / 4) - k + 12) % 8 - 4); // round the beat, the shorter way
      const share = away <= 1 ? (4 - 6 * away ** 2 + 3 * away ** 3) / 6 : Math.max(0, 2 - away) ** 3 / 6;
      if (share > 0) for (let i = 0; i < swum.length; i += 1) swum[i] += share * pose[i];
    }
    return swum;
  };
}

module.exports = { studyPose, studyBeat };
