/**
 * Dynamic Feature Registry for "Echi di Aetheria" Node.js Server.
 * Automatically discovers, loads, and executes feature modules generated
 * by the Autonomous Multi-Agent Studio during continuous development sprints.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

export class FeatureRegistry {
  constructor() {
    this.features = new Map(); // featureId -> module
  }

  /**
   * Dynamically loads all feature_*.js modules in game_server/src/features/
   */
  async loadAllFeatures() {
    if (!fs.existsSync(__dirname)) return;
    const files = fs.readdirSync(__dirname).filter(
      f => f.startsWith('feature_') && f.endsWith('.js')
    );

    for (const file of files) {
      const fullPath = path.join(__dirname, file);
      try {
        const fileUrl = pathToFileURL(fullPath).href + `?t=${Date.now()}`;
        const mod = await import(fileUrl);
        const feat = mod.default || mod.featureModule;
        if (feat && feat.id) {
          this.features.set(feat.id, feat);
        }
      } catch (err) {
        console.warn(`[FeatureRegistry] Warning loading ${file}: ${err.message}`);
      }
    }
  }

  /**
   * Executes a feature action triggered by a player via C2S_FEATURE_ACTION.
   */
  handleFeatureAction(player, packet, server) {
    const featureId = packet.feature_id;
    const action = packet.action || 'execute';
    const payload = packet.payload || {};

    const feat = this.features.get(featureId);
    if (!feat) {
      return {
        success: false,
        feature_id: featureId,
        reason: `Modulo feature '${featureId}' non trovato`
      };
    }

    if (typeof feat.handleAction === 'function') {
      return feat.handleAction(player, action, payload, server);
    }

    return {
      success: true,
      feature_id: featureId,
      status: 'EXECUTED',
      message: `Azione '${action}' eseguita su ${feat.title || featureId}`
    };
  }

  /**
   * Runs self-tests on all loaded feature modules during QA verification.
   */
  async runAllFeatureTests(server, bot) {
    await this.loadAllFeatures();
    const results = [];
    for (const [id, feat] of this.features.entries()) {
      if (typeof feat.runSelfTest === 'function') {
        const res = await feat.runSelfTest(server, bot);
        results.push({ id, title: feat.title || id, ...res });
      }
    }
    return results;
  }
}
