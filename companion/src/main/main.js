'use strict';
// The companion's entry: Electron runs this file first (asap-plan.md section 3.5). launch.js does the rest, with
// Electron handed to it, so everything behind this line also runs in Node's tests.
const electron = require('electron');
const { launch } = require('./launch.js');

launch(electron);
