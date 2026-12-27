// The scene of a tank across several displays (panes.js), as numbers. The page on the primary display runs the tank and writes
// one of these in every frame. Main checks every number of it and passes it on (src/main/bridge.js and screensaver.js), and the
// other pages read it and only draw. Every message holds all of the scene, and Electron delivers them in the order they were
// sent, so a page draws whatever it heard last.

import { ARCHETYPES } from '../draw.js';

// The message: waiting, waterOnly and posed, each 0 or 1; the clock in seconds; how many fish there are; then for each fish item,
// quality, body (its place in ARCHETYPES, or -1), x, y, z and facing as the simulation gives them, and how the look has it:
// turned and beat (moonbell/fish.js, poses), or 0 and 0 where posed is 0, for a frame in 2D. bridge.js holds the range of each.
const HEAD = 5;
const PER_FISH = 9;
const [WHO, WHERE, HOW] = [0, 3, 7]; // where in a fish's numbers each of the three parts begins

// writeScene({ time, waiting, waterOnly, residents, positions, poses }) -> the message. poses is null in 2D.
export function writeScene({ time, waiting, waterOnly, residents, positions, poses }) {
  const message = new Float64Array(HEAD + PER_FISH * residents.length);
  message.set([Number(waiting), Number(waterOnly), Number(poses !== null), time, residents.length]);
  residents.forEach(({ item, q, archetype }, i) => {
    const at = HEAD + PER_FISH * i;
    message.set([item, q, ARCHETYPES.indexOf(archetype)], at + WHO);
    message.set(positions.subarray(4 * i, 4 * i + 4), at + WHERE);
    if (poses) message.set(poses.subarray(2 * i, 2 * i + 2), at + HOW);
  });
  return message;
}

// readScene(message, residents) -> { time, waiting, waterOnly, residents, positions, poses }. residents are the fish that the page
// has: while the scene is of the same ones it has that same list, by which the look knows them (moonbell/index.js).
export function readScene(message, residents) {
  const [waiting, waterOnly, posed, time, count] = message;
  const fish = Array.from({ length: count }, (_, i) => message.subarray(HEAD + PER_FISH * i, HEAD + PER_FISH * (i + 1)));
  const bodyOf = (body) => ARCHETYPES[body] ?? null;
  const isSame = count === residents.length
    && fish.every(([item, q, body], i) => item === residents[i].item && q === residents[i].q && bodyOf(body) === residents[i].archetype);
  const listOf = (from, length) => Float64Array.from(fish.flatMap((numbers) => [...numbers.subarray(from, from + length)]));
  return { time, waiting: waiting === 1, waterOnly: waterOnly === 1, positions: listOf(WHERE, 4), poses: posed ? listOf(HOW, 2) : null,
    residents: isSame ? residents : fish.map(([item, q, body]) => ({ item, q, archetype: bodyOf(body) })) };
}
