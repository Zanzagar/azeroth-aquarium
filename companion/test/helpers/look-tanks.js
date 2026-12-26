'use strict';
// Tanks for pictures of the Moonbell look: residents as the simulation returns them, and where each is: x, y, z and facing.
// Each holds fish that face either way.
const swimmer = (item, q = 1) => ({ item, q, style: q > 1 ? 'darter' : 'midwater' });
const tank = (fish) => ({ residents: fish.map(([item, q]) => swimmer(item, q)), positions: Float64Array.from(fish.flatMap(([, , ...place]) => place)) });

const TANKS = Object.freeze({
  // The fish of golden.js's G2.
  'two-fish': tank([[6291, 1, 0.3, 0.6, 0.2, 1], [6358, 2, 0.68, 0.45, 0.35, -1]]),
  // The study's twelve, where its pictures show them: Sim/Motion.lua's places for the study's seed, 18846.
  'twelve-fish': tank([
    [6291, 1, 0.1898, 0.8267, 0.2103, 1], [6643, 2, 0.4825, 0.8407, 0.3983, 1], [13755, 1, 0.6838, 0.8144, 0.8348, 1],
    [13888, 1, 0.873, 0.6328, 0.8251, -1], [6308, 1, 0.3346, 0.3043, 0.2381, 1], [6359, 1, 0.7533, 0.3643, 0.4936, 1],
    [13757, 1, 0.9353, 0.794, 0.2843, 1], [13890, 1, 0.2864, 0.5408, 0.7075, 1], [13759, 1, 0.7671, 0.6216, 0.8568, 1],
    [6361, 1, 0.0976, 0.6272, 0.8884, -1], [251524, 1, 0.8883, 0.39, 0.225, -1], [8959, 1, 0.087, 0.4724, 0.7435, 1]]),
  // What a new player catches first: Smallfish, Slitherskin Mackerel and Longjaw Mud Snapper, most of them more than once.
  starter: tank([
    [6291, 1, 0.12, 0.72, 0.15, 1], [6291, 1, 0.24, 0.6, 0.5, 1], [6291, 1, 0.55, 0.78, 0.3, -1], [6291, 1, 0.86, 0.5, 0.75, -1],
    [6291, 1, 0.42, 0.36, 0.6, 1], [6303, 1, 0.34, 0.82, 0.7, 1], [6303, 1, 0.72, 0.62, 0.2, -1], [6303, 1, 0.18, 0.4, 0.35, 1],
    [6289, 1, 0.62, 0.4, 0.1, -1], [6289, 1, 0.9, 0.76, 0.45, 1], [6289, 1, 0.47, 0.55, 0.85, -1]]),
});

module.exports = { TANKS };
