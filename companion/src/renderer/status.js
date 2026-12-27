// The status panel's page: its controls on the real document and the preload's bridge.
import { createPanel } from './status-panel.js';

if (window.aaq) createPanel(document, window.aaq);
