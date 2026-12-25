'use strict';
// Scenes for drawTank (src/renderer/draw.js) that between them use everything it draws.

// One fish of every body and quality, spread over the tank, some near and some far, half of them facing left.
function everyFish() {
  const residents = [];
  const positions = [];
  const bodies = ['smallfish', 'frenzy', 'piranha', 'lionfish', 'shark', 'hammerhead', 'manaray', 'seasnake', 'crab', null];
  bodies.forEach((archetype, i) => {
    for (let q = 0; q <= 5; q += 1) {
      residents.push({ archetype, q, scale: 1, item: 6000 + i, name: 'x', style: 'midwater' });
      positions.push(0.1 + 0.08 * i, 0.15 + 0.13 * q, (i + q) % 10 / 10, q % 2 ? 1 : -1);
    }
  });
  return { residents, positions: Float64Array.from(positions) };
}

// sceneList() -> scenes by name.
function sceneList() {
  const size = { width: 640, height: 400 };
  const none = { residents: [], positions: new Float64Array(0) };
  const banner = (text, tone) => ({ text, tone });
  return {
    'every fish by day': { ...size, night: false, time: 12.5, ...everyFish(), banner: banner('As of 14:05', 'info') },
    'every fish by night': { ...size, night: true, time: 33.25, ...everyFish(), banner: banner('Damaged', 'error') },
    'an empty tank': { ...size, night: false, time: 0, ...none, banner: banner('Made by a newer addon', 'warn') },
    'an empty tank on a large display': { width: 3840, height: 2160, night: true, time: 7.3, ...none, banner: null },
    'an empty tank in the smallest window': { width: 240, height: 160, night: false, time: 100, ...none, banner: null },
    'water alone': { ...size, night: true, time: 1, ...none, waterOnly: true, banner: null },
    'the least a scene can hold': size,
  };
}

module.exports = { everyFish, sceneList };
