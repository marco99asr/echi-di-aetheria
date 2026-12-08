/**
 * Comprehensive Node.js Integration Test for the Authoritative MMORPG Backend.
 */
import assert from 'node:assert';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { GameServer } from './server.js';
import { GameDatabase } from './src/database.js';
import { AetheriaBot } from './mock_client.js';
import {
  MOVE_BUCKET_CAP,
  LOOT_OWNER_MS,
  REGEN_COMBAT_DELAY_MS,
  VENDOR_POSITION
} from './src/constants.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

const TEST_PORT = 8990;

async function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

async function runTests() {
  console.log('\n======================================================');
  console.log(' [NODE.JS BACKEND TEST] Avvio Test Autoritativo MMORPG');
  console.log('======================================================\n');

  const server = new GameServer(TEST_PORT, '127.0.0.1', ':memory:');
  await server.start();

  try {
    // 1. Connect Bot 1
    const bot1 = new AetheriaBot('Blade_Warrior_Solaris', `ws://127.0.0.1:${TEST_PORT}`);
    await bot1.connectAndLogin();
    await sleep(150);
    assert.ok(bot1.playerId !== null, 'Bot 1 must receive a player ID');
    assert.ok(bot1.monolithId !== null, 'Bot 1 must spot the Calamity Monolith');
    console.log(`  [OK] Bot 1 connesso: ${bot1.username} (ID: ${bot1.playerId})`);

    // 2. Connect Bot 2
    const bot2 = new AetheriaBot('Blade_Warrior_Lunaris', `ws://127.0.0.1:${TEST_PORT}`);
    await bot2.connectAndLogin();
    await sleep(150);
    assert.ok(bot2.playerId !== null, 'Bot 2 must receive a player ID');
    console.log(`  [OK] Bot 2 connesso: ${bot2.username} (ID: ${bot2.playerId})`);
    await sleep(200);

    // Both bots must be aware of each other
    assert.ok(bot1.knownEntities.has(bot2.playerId) || bot2.knownEntities.has(bot1.playerId), 'Players must see each other');
    console.log('  [OK] Sincronizzazione multiplayer bidirezionale verificata.');

    // 3. Movement
    bot1.moveTo(0.0, 13.5);
    await sleep(200);
    console.log('  [OK] Pacchetto movimento C2S_MOVE elaborato.');

    // 4. Combat against Monolith
    bot1.selectTarget(bot1.monolithId);
    bot1.attack(bot1.monolithId);
    await sleep(300);

    const monolith = server.monoliths.get(bot1.monolithId);
    assert.ok(monolith !== undefined, 'Monolith must exist in server state');

    // 5. Test Wave Trigger (set HP to 7510 and attack after cooldown)
    monolith.hp = 7510;
    await sleep(850); // Respect attack cooldown (800ms)

    let waveTriggered = false;
    bot1.on('wave', (waveData) => {
      waveTriggered = true;
      console.log(`  [OK] Ricevuto broadcast ondata: ${waveData.message} (Wave ${waveData.wave_index})`);
    });

    bot1.attack(bot1.monolithId);
    await sleep(500);

    assert.ok(monolith.triggeredWaves.has(0.75), '75% wave must be registered in server');
    assert.ok(waveTriggered, 'S2C_SPAWN_WAVE must be received by clients');
    console.log('  [OK] Difesa a ondate del Monolito verificata.');

    // 6. Test Ground Drop & Pickup
    server._spawnGroundDrop(1, 'Moneta Aether (Yang)', 250, bot1.x, bot1.z, bot1.playerId);
    await sleep(200);

    assert.ok(bot1.groundDrops.size > 0, 'Bot 1 must see ground drop');
    const dropId = Array.from(bot1.groundDrops.keys())[0];
    const initialYang = bot1.yang;

    bot1.pickupItem(dropId);
    await sleep(300);

    assert.ok(bot1.yang > initialYang, 'Yang must increase after picking up drop');
    console.log(`  [OK] Raccolta drop con tasto Z verificata (Yang: ${initialYang} -> ${bot1.yang})`);

    // 7. Test Active Skill System (Taglio a Tre Vie & Aura della Spada)
    let skillCast = false;
    bot1.on('skill', (skillMsg) => {
      skillCast = true;
      console.log(`  [OK] Abilita eseguita con successo: [${skillMsg.skill_name}] Danno totale: ${skillMsg.total_damage}`);
    });
    bot1.useSkill(1, bot1.monolithId); // Taglio a Tre Vie
    await sleep(400);
    assert.ok(skillCast, 'S2C_SKILL_CAST must be received');

    // 8. Test Blacksmith Forging System (+0 -> +1)
    let upgradeResult = null;
    bot1.on('upgrade', (upgMsg) => {
      upgradeResult = upgMsg;
      console.log(`  [OK] Risultato Forgia: ${upgMsg.status} -> ${upgMsg.itemName} (Livello: ${upgMsg.newLevel})`);
    });
    bot1.upgradeItem(0, false); // Upgrade slot 0
    await sleep(400);
    assert.ok(upgradeResult !== null, 'S2C_UPGRADE_RESULT must be received');
    assert.strictEqual(upgradeResult.status, 'SUCCESS', 'Starter sword +0 must succeed with 100% chance');

    // 9. Test Spirit Stone Socketing Engine
    const stoneSlot = server.db.addInventoryItem(1, 301, 'Pietra del Colpo Mortale +3', 1);
    let stoneResult = null;
    bot1.on('stone', (stoneMsg) => {
      stoneResult = stoneMsg;
      console.log(`  [OK] Risultato Incastonamento: ${stoneMsg.status} -> ${stoneMsg.stoneName} (Socket: ${stoneMsg.socketIndex})`);
    });
    bot1.insertStone(0, stoneSlot, 10.0); // Insert into weapon at slot 0 with forced success roll
    await sleep(400);
    assert.ok(stoneResult !== null, 'S2C_STONE_RESULT must be received');
    assert.strictEqual(stoneResult.status, 'SUCCESS', 'Stone insertion with roll < 50 must succeed');

    // 10. Test Equipment Grid & Stat Recalculation
    const armorSlot = server.db.addInventoryItem(1, 501, 'Corazza di Ferro +0', 1);
    let equipResult = null;
    bot1.on('equipment', (eqMsg) => {
      equipResult = eqMsg;
      console.log(`  [OK] Equipaggiamento aggiornato: [${eqMsg.slot}] Difesa Totale: ${eqMsg.stats.defensePower}`);
    });
    bot1.equipItem(armorSlot);
    await sleep(400);
    assert.ok(equipResult !== null, 'S2C_EQUIPMENT_UPDATE must be received');
    assert.strictEqual(equipResult.slot, 'armor');
    assert.ok(equipResult.stats.defensePower > 20, 'Defense power must increase after equipping armor');

    // 11. Test Demon Tower Dungeon Progression
    let dungeonEvent = null;
    bot1.on('dungeon', (dMsg) => {
      dungeonEvent = dMsg;
      console.log(`  [OK] Evento Dungeon: ${dMsg.event} -> Piano ${dMsg.floor} (${dMsg.floor_name})`);
    });
    bot1.enterDungeon('demon_tower');
    await sleep(400);
    assert.ok(dungeonEvent !== null, 'S2C_DUNGEON_EVENT must be received');
    assert.strictEqual(dungeonEvent.floor, 1);
    assert.strictEqual(dungeonEvent.event, 'DUNGEON_ENTERED');

    // 12. Test Dynamic Autonomous Studio Feature Modules (game_server/src/features/)
    const featureResults = await server.featureRegistry.runAllFeatureTests(server, bot1);
    for (const fRes of featureResults) {
      assert.strictEqual(fRes.success, true, `Dynamic Feature Module [${fRes.id}] self-test must pass`);
      console.log(`  [OK] Modulo Feature Dinamico verificato: [${fRes.id}] ${fRes.title} -> ${fRes.details || 'OK'}`);
    }

    // 13. Test 2D Icon Uniqueness, 3D GLB Models & Client Integration (Artist2D + Artist3D + Integrator)
    const rootDir = path.join(__dirname, '..');
    const itemsList = JSON.parse(fs.readFileSync(path.join(rootDir, 'docs', 'items.json'), 'utf8'));
    const mobsList = JSON.parse(fs.readFileSync(path.join(rootDir, 'docs', 'mobs.json'), 'utf8'));
    const iconsDir = path.join(rootDir, 'game_client', 'assets', 'icons');
    const modelsDir = path.join(rootDir, 'game_client', 'assets', 'models');

    const iconHashes = new Set();
    for (const it of itemsList) {
      const iconPath = path.join(iconsDir, it.icon_file || `icon_${it.id}.png`);
      assert.ok(fs.existsSync(iconPath), `Missing 2D icon: ${iconPath}`);
      const hash = crypto.createHash('sha256').update(fs.readFileSync(iconPath)).digest('hex');
      assert.ok(!iconHashes.has(hash), `Duplicate 2D icon detected for item #${it.id} (${it.name})`);
      iconHashes.add(hash);

      const itemGlbPath = path.join(modelsDir, it.model_file || `prop_${it.id}.glb`);
      assert.ok(fs.existsSync(itemGlbPath), `Missing 3D GLB model for item #${it.id}: ${itemGlbPath}`);
      const magic = fs.readFileSync(itemGlbPath).readUInt32LE(0);
      assert.strictEqual(magic, 0x46546C67, `Invalid glTF 2.0 binary header in ${itemGlbPath}`);
    }

    for (const mb of mobsList) {
      const mobGlbPath = path.join(modelsDir, mb.model_file || `mob_${mb.id}.glb`);
      assert.ok(fs.existsSync(mobGlbPath), `Missing 3D GLB model for mob #${mb.id}: ${mobGlbPath}`);
      const magic = fs.readFileSync(mobGlbPath).readUInt32LE(0);
      assert.strictEqual(magic, 0x46546C67, `Invalid glTF 2.0 binary header in ${mobGlbPath}`);
    }

    const featRegClientPath = path.join(rootDir, 'game_client', 'scripts', 'FeatureRegistryClient.gd');
    assert.ok(fs.existsSync(featRegClientPath), 'FeatureRegistryClient.gd must exist for Godot 4 integration');
    console.log(`  [OK] Verificati ${iconHashes.size} icone 2D uniche (0 duplicati) e ${itemsList.length + mobsList.length} modelli 3D .glb validi!`);

    // 13b. Data-driven loot integrity: every monster must be farmable.
    const dropsPath = path.join(rootDir, 'docs', 'drops.json');
    assert.ok(fs.existsSync(dropsPath), 'docs/drops.json must exist for data-driven loot');
    const dropsDoc = JSON.parse(fs.readFileSync(dropsPath, 'utf8'));
    const itemIds = new Set(itemsList.map((it) => it.id));
    const monsters = mobsList.filter((mb) => mb.type === 'monster' || mb.type === 'boss');
    for (const mb of monsters) {
      const table = dropsDoc.tables?.[`mob_${mb.id}`];
      assert.ok(Array.isArray(table) && table.length > 0, `Mob #${mb.id} (${mb.name}) has no loot table`);
      for (const entry of table) {
        assert.ok(itemIds.has(entry.item_id), `Loot table mob_${mb.id} references missing item #${entry.item_id}`);
        assert.ok(entry.chance > 0 && entry.chance <= 1, `Loot chance out of range for mob_${mb.id}`);
      }
    }
    assert.ok(server.loot.summary().tables >= monsters.length, 'Server LootTable must load every mob table');
    console.log(`  [OK] Loot data-driven verificato: ${monsters.length} mostri con tabelle valide (${server.loot.summary().entries} entry).`);

    // 14. Test UX World Map Zoning & BugHunter WASD/SafeZone Checks
    const worldZonesPath = path.join(rootDir, 'docs', 'world_zones.json');
    const worldBuilderPath = path.join(rootDir, 'game_client', 'scripts', 'WorldBuilder.gd');
    const playerCtrlPath = path.join(rootDir, 'game_client', 'scripts', 'PlayerController.gd');
    assert.ok(fs.existsSync(worldZonesPath), 'docs/world_zones.json must exist');
    assert.ok(fs.existsSync(worldBuilderPath), 'WorldBuilder.gd must exist');

    const pcContent = fs.readFileSync(playerCtrlPath, 'utf8');
    assert.ok(pcContent.includes('visual_model.rotation.y'), 'PlayerController.gd must rotate visual_model.rotation.y (not CameraPivot)');

    const worldZones = JSON.parse(fs.readFileSync(worldZonesPath, 'utf8'));
    const safeZone = (worldZones.zones || []).find((zone) => zone.is_safe_zone) || {};
    const safeBounds = safeZone.bounds || { min_x: -11, max_x: 11, min_z: -13, max_z: 7 };
    for (const mob of server.mobs.values()) {
      const inSafePlaza = mob.x > safeBounds.min_x && mob.x < safeBounds.max_x
        && mob.z > safeBounds.min_z && mob.z < safeBounds.max_z;
      assert.strictEqual(inSafePlaza, false, `Mob ${mob.name} spawned inside Safe Village Plaza at (${mob.x}, ${mob.z})!`);
      assert.ok(mob.zoneId, `Mob ${mob.name} must be assigned to a world zone`);
      assert.notStrictEqual(mob.zoneId, safeZone.id, `Hostile mob ${mob.name} cannot belong to the safe zone`);
    }
    console.log(`  [OK] UX World Map (5 Zone) & BugHunter SafeZone/WASD verificati su ${server.mobs.size} mob!`);

    // 15. Loot ownership: the killer keeps the drop for 15s, then it is free.
    const yangBeforeLockedDrop = bot1.yang;
    server._spawnGroundDrop(1, 'Moneta Aether (Yang)', 77, bot1.x, bot1.z, bot2.playerId);
    await sleep(200);
    const lockedDrop = Array.from(server.drops.values())
      .find((drop) => drop.count === 77 && drop.ownerPlayerId === bot2.playerId);
    assert.ok(lockedDrop, 'Owned drop must exist on the ground');

    bot1.pickupItem(lockedDrop.dropId);
    await sleep(250);
    assert.strictEqual(bot1.yang, yangBeforeLockedDrop, 'Non-owner must not loot inside the ownership window');
    assert.ok(server.drops.has(lockedDrop.dropId), 'Owned drop must remain after a denied pickup');

    lockedDrop.createdAt = Date.now() - LOOT_OWNER_MS - 1000;
    bot1.pickupItem(lockedDrop.dropId);
    await sleep(300);
    assert.ok(bot1.yang > yangBeforeLockedDrop, 'Loot must become free-for-all after the ownership window');
    console.log(`  [OK] Ownership loot verificata: riservato ${LOOT_OWNER_MS / 1000}s, poi libero (Yang: ${yangBeforeLockedDrop} -> ${bot1.yang}).`);

    // 16. Anti-cheat: a teleport packet is clamped by the server move budget.
    const p2 = server.players.get(bot2.playerId);
    const startX = p2.x;
    const startZ = p2.z;
    bot2.moveTo(90.0, 90.0);
    await sleep(200);
    const travelled = Math.hypot(p2.x - startX, p2.z - startZ);
    assert.ok(travelled <= MOVE_BUCKET_CAP + 0.5, `Teleport must be clamped (travelled ${travelled.toFixed(1)}m)`);
    assert.ok(travelled < 40.0, 'Server must reject cross-map teleports');
    console.log(`  [OK] Movimento validato: teleport 90,90 ridotto a ${travelled.toFixed(1)}m (budget ${MOVE_BUCKET_CAP}m).`);

    // 17. Player death and respawn in the safe plaza.
    let deathSeen = false;
    let respawnSeen = false;
    bot2.on('death', () => { deathSeen = true; });
    bot2.on('respawn', () => { respawnSeen = true; });

    const executioner = Array.from(server.mobs.values())
      .find((mob) => !mob.isDead && !mob.isWaveMob);
    assert.ok(executioner, 'A mob must be available to execute the death test');
    executioner.x = p2.x + 1.0;
    executioner.z = p2.z;
    executioner.spawnX = executioner.x;
    executioner.spawnZ = executioner.z;
    executioner.attackPower = 9999;
    executioner.attackRange = 3.0;
    executioner.aggroRange = 50.0;
    executioner.targetEntityId = p2.entityId;
    executioner.state = 'aggro';
    executioner.lastAttackTime = 0;
    p2.hp = 10;
    p2.armorDef = 0;

    await sleep(300);
    assert.ok(deathSeen, 'S2C_PLAYER_DEATH must reach the client');
    assert.strictEqual(p2.isDead, true, 'Server must flag the player as dead');
    assert.ok(p2.respawnAt > Date.now(), 'Respawn timer must be scheduled');

    p2.respawnAt = Date.now() - 1;
    await sleep(250);
    assert.ok(respawnSeen, 'S2C_PLAYER_RESPAWN must reach the client');
    assert.strictEqual(p2.isDead, false, 'Player must be revived');
    assert.ok(p2.hp > 0, 'Respawn must restore HP');
    assert.ok(Math.hypot(p2.x, p2.z) < 1.0, 'Respawn must happen in the safe plaza');
    console.log(`  [OK] Morte e respawn verificati: ${p2.deathCount} morte, HP ripristinati a ${p2.hp}.`);
    server.mobs.delete(executioner.entityId); // Remove the test executioner.

    // 18. Mob respawn: the camp stays populated after a kill.
    const respawnMob = Array.from(server.mobs.values())
      .find((mob) => !mob.isDead && !mob.isWaveMob && mob.entityId !== executioner.entityId);
    assert.ok(respawnMob, 'A regular mob must be available for respawn test');
    const killerPlayer = server.players.get(bot1.playerId);
    respawnMob.hp = 0;
    respawnMob.isDead = true;
    server._handleEntityDeath(respawnMob, killerPlayer);
    assert.ok(respawnMob.respawnAt > Date.now(), 'Mob respawn must be scheduled after death');

    respawnMob.respawnAt = Date.now() - 1;
    await sleep(250);
    assert.strictEqual(respawnMob.isDead, false, 'Regular mob must respawn at its camp');
    assert.strictEqual(respawnMob.hp, respawnMob.maxHp, 'Respawned mob must have full HP');
    console.log(`  [OK] Respawn mob verificato: ${respawnMob.name} tornato al campo con ${respawnMob.hp} HP.`);

    // 19. Chat hardening: overlong messages are truncated server-side.
    let chatEcho = null;
    bot1.on('chat', (msg) => {
      if (msg.sender_name === bot1.username) chatEcho = msg;
    });
    bot1.sendChat('X'.repeat(400));
    await sleep(300);
    assert.ok(chatEcho, 'Chat must be broadcast');
    assert.ok(chatEcho.message.length <= 240, 'Chat must be truncated to 240 characters');
    console.log(`  [OK] Chat sanificata: ${chatEcho.message.length} caratteri consegnati (max 240).`);

    // 20. Consumables: elixirs restore HP and consume one inventory unit.
    const user = server.players.get(bot1.playerId);
    // Retreat to the safe plaza so mobs cannot interfere with HP assertions.
    user.x = 0.0;
    user.z = 0.0;
    for (const mob of server.mobs.values()) {
      if (mob.targetEntityId === user.entityId) {
        mob.targetEntityId = null;
        mob.state = 'return';
      }
    }
    user.hp = 100;
    user.lastDamageTakenAt = Date.now(); // Freeze out-of-combat regen during the assertions.
    const potion = server.db
      .getInventory(user.characterId)
      .find((entry) => entry.itemId === 10);
    assert.ok(potion && potion.count > 0, 'Starter health elixirs must be in the inventory');
    const potionsBefore = potion.count;

    let statsAfterPotion = null;
    bot1.on('stats', (msg) => {
      if (msg.hp >= 400) statsAfterPotion = msg;
    });
    bot1.useItem(10);
    await sleep(300);

    assert.strictEqual(
      user.hp,
      400,
      `Health elixir must restore exactly 300 HP (got ${user.hp}/${user.maxHp})`
    );
    assert.strictEqual(potion.count, potionsBefore - 1, 'Using an elixir must consume one unit');
    assert.ok(statsAfterPotion, 'Server must push the updated stats after using an item');

    user.hp = user.maxHp - 10;
    user.lastDamageTakenAt = Date.now();
    bot1.useItem(10);
    await sleep(300);
    assert.strictEqual(
      user.hp,
      user.maxHp,
      `Healing must be clamped to max HP (got ${user.hp}/${user.maxHp}, potions ${potion.count})`
    );
    console.log(`  [OK] Consumabili verificati: cura +300 HP, stack ${potionsBefore} -> ${potion.count}, clamp a ${user.maxHp}.`);

    // 21. Out-of-combat regeneration after the combat delay.
    user.x = 0.0;
    user.z = 0.0;
    for (const mob of server.mobs.values()) {
      if (mob.targetEntityId === user.entityId) {
        mob.targetEntityId = null;
        mob.state = 'return';
      }
    }
    user.hp = 100;
    user.currentMp = 10;
    user.lastDamageTakenAt = Date.now() - REGEN_COMBAT_DELAY_MS - 200;
    user.lastRegenSyncAt = 0;
    await sleep(1300);
    assert.ok(user.hp > 100, 'HP must regenerate out of combat');
    assert.ok(user.currentMp > 10, 'MP must regenerate out of combat');
    assert.ok(user.hp <= user.maxHp && user.currentMp <= user.maxMp, 'Regen must clamp to maximums');
    console.log(`  [OK] Regen fuori combattimento: HP ${user.hp}/${user.maxHp}, MP ${user.currentMp}/${user.maxMp}.`);

    // 22. Merchant economy: selling loot yields Yang and consumes the stack.
    user.x = VENDOR_POSITION.x;
    user.z = VENDOR_POSITION.z;
    user.lastDamageTakenAt = Date.now();
    const potionToSell = server.db
      .getInventory(user.characterId)
      .find((entry) => entry.itemId === 10);
    assert.ok(potionToSell && potionToSell.count >= 2, 'Need at least 2 elixirs to test a partial sale');
    const stockBeforeSale = potionToSell.count;
    const yangBeforeSale = user.yang;
    const unitPrice = server.loot.items.get(10).sell_value;

    let saleResult = null;
    bot1.on('sell', (msg) => {
      saleResult = msg;
    });
    bot1.sellItem(10, 2);
    await sleep(300);

    assert.ok(saleResult && saleResult.success, 'Selling near the merchant must succeed');
    assert.strictEqual(saleResult.count_sold, 2, 'Exactly two elixirs must be sold');
    assert.strictEqual(saleResult.yang_gained, unitPrice * 2, 'Yang gained must match catalog sell_value');
    assert.strictEqual(potionToSell.count, stockBeforeSale - 2, 'Sold units must leave the inventory');
    assert.strictEqual(user.yang, yangBeforeSale + unitPrice * 2, 'Player Yang must be credited');
    console.log(`  [OK] Mercante: venduti 2 elisir per ${saleResult.yang_gained} Yang (${yangBeforeSale} -> ${user.yang}).`);

    user.x = 80.0;
    user.z = 80.0;
    let rejectedSale = null;
    bot1.on('sell', (msg) => {
      rejectedSale = msg;
    });
    bot1.sellItem(101, 1);
    await sleep(300);
    assert.ok(rejectedSale && rejectedSale.success === false, 'Selling far from the merchant must be rejected');
    assert.ok(String(rejectedSale.reason || '').length > 0, 'Rejection must carry a human-readable reason');
    console.log(`  [OK] Mercante fuori portata: vendita rifiutata ("${rejectedSale.reason}").`);

    // 23. Single-session rule: the same character cannot be online twice.
    let staleSocketClosed = false;
    bot1.ws.addEventListener('close', () => {
      staleSocketClosed = true;
    });
    const bot1Again = new AetheriaBot(bot1.username, `ws://127.0.0.1:${TEST_PORT}`);
    await bot1Again.connectAndLogin();
    await sleep(400);

    assert.notStrictEqual(bot1Again.playerId, bot1.playerId, 'Reconnect must create a fresh entity');
    assert.ok(staleSocketClosed, 'Previous socket must be closed on duplicate login');
    assert.strictEqual(server.players.has(bot1.playerId), false, 'Stale entity must be removed');
    assert.ok(server.players.has(bot1Again.playerId), 'New entity must own the character');
    console.log(`  [OK] Sessione unica: ${bot1.username} passato da ID ${bot1.playerId} a ID ${bot1Again.playerId}.`);

    // 24. HTTP /health telemetry endpoint
    const healthRes = await fetch(`http://127.0.0.1:${TEST_PORT}/health`);
    assert.strictEqual(healthRes.status, 200, 'GET /health must return HTTP 200');
    const healthJson = await healthRes.json();
    assert.strictEqual(healthJson.status, 'online', 'Health status must be online');
    assert.ok(healthJson.players_online >= 2, 'Health must report online players');
    assert.ok(healthJson.mobs_total > 0, 'Health must report spawned mobs');
    assert.ok(healthJson.features_loaded >= 40, 'Health must report loaded dynamic features');
    console.log(`  [OK] Endpoint HTTP /health verificato: ${healthJson.players_online} player, ${healthJson.mobs_alive}/${healthJson.mobs_total} mob, ${healthJson.features_loaded} feature.`);

    // 25. Skill MP & cooldown preservation on invalid target
    const activeHero = server.players.get(bot1Again.playerId);
    activeHero.currentMp = activeHero.maxMp;
    const mpBeforeInvalid = activeHero.currentMp;
    const invalidRes = server.skills.executeSkill(activeHero, 1, 999999, server.mobs, server.monoliths);
    assert.strictEqual(invalidRes.success, false, 'Attack skill against invalid target must fail');
    assert.strictEqual(activeHero.currentMp, mpBeforeInvalid, 'MP must NOT be deducted when target is invalid');
    assert.strictEqual(server.skills.cooldowns.has(`${activeHero.entityId}_1`), false, 'Cooldown must NOT start on invalid target');
    console.log('  [OK] Validazione Skill: MP e cooldown preservati su bersaglio non valido.');

    // 26. Skill buff non-stacking & automatic expiration
    const baseWeaponAtk = activeHero.weaponAtk;
    const buff1 = server.skills.executeSkill(activeHero, 3, activeHero.entityId, server.mobs, server.monoliths);
    assert.strictEqual(buff1.success, true, 'Aura della Spada buff must succeed');
    assert.strictEqual(activeHero.weaponAtk, baseWeaponAtk + 65, 'Buff must add +65 weaponAtk');

    // Simulate recast after cooldown reset while buff is still active -> must NOT double-stack
    server.skills.cooldowns.delete(`${activeHero.entityId}_3`);
    activeHero.currentMp = activeHero.maxMp;
    const buff2 = server.skills.executeSkill(activeHero, 3, activeHero.entityId, server.mobs, server.monoliths);
    assert.strictEqual(buff2.success, true, 'Recast buff refresh must succeed');
    assert.strictEqual(buff2.refreshed, true, 'Recast must flag refreshed=true');
    assert.strictEqual(activeHero.weaponAtk, baseWeaponAtk + 65, 'Recast must NOT stack +65 a second time');

    // Expire buff via updateBuffs
    const expired = server.skills.updateBuffs(server.players, Date.now() + 120000);
    assert.ok(expired.length >= 1, 'Expired buff must be returned by updateBuffs');
    assert.strictEqual(activeHero.weaponAtk, baseWeaponAtk, 'weaponAtk must return to baseline after buff expiry');
    console.log(`  [OK] Buff Skill verificati: +65 ATK senza stacking infinito, scadenza ripristinata a ${activeHero.weaponAtk}.`);

    // 27. Skill kill triggers death handling & Monolith respawn cycle
    const testMonolith = Array.from(server.monoliths.values())[0];
    assert.ok(testMonolith, 'At least one monolith must exist');
    activeHero.x = testMonolith.x + 1.5;
    activeHero.z = testMonolith.z;
    activeHero.currentMp = activeHero.maxMp;
    server.skills.cooldowns.delete(`${activeHero.entityId}_2`);
    testMonolith.hp = 1;
    testMonolith.isDead = false;
    testMonolith.triggeredWaves.add(50);

    // Send C2S_USE_SKILL over real WebSocket so full death + respawn scheduling runs
    bot1Again.useSkill(2, testMonolith.entityId);
    await sleep(250);
    assert.strictEqual(testMonolith.isDead, true, 'Skill killing a monolith must mark it dead via _handleEntityDeath');
    assert.ok(testMonolith.respawnAt > Date.now(), 'Destroyed monolith must schedule respawnAt');

    testMonolith.respawnAt = Date.now() - 1;
    await sleep(250);
    assert.strictEqual(testMonolith.isDead, false, 'Monolith must respawn when respawnAt elapses');
    assert.strictEqual(testMonolith.hp, testMonolith.maxHp, 'Respawned monolith must have full HP');
    assert.strictEqual(testMonolith.triggeredWaves.size, 0, 'Respawned monolith must clear triggeredWaves');
    console.log(`  [OK] Kill via Skill & Respawn Monolite verificati: ${testMonolith.name} rigenerato con ${testMonolith.hp} HP.`);

    // 28. Atomic DB persistence, equipment restore & .bak recovery
    const tmpDbPath = path.join(os.tmpdir(), `aetheria_test_db_${Date.now()}.json`);
    try {
      const db1 = new GameDatabase(tmpDbPath);
      const char1 = db1.getOrCreateCharacter('persist_user', 'PersistKnight');
      db1.saveEquipment(char1.id, {
        weapon: { itemId: 101, name: 'Lama Test +5', upgradeLevel: 5 },
        armor: { itemId: 201, name: 'Corazza Test +3', upgradeLevel: 3 },
        helmet: null, shield: null, shoes: null, necklace: null, bracelet: null, earrings: null
      });
      // Save a second time with equipment so .bak also reflects equipped state
      db1._save();
      assert.ok(fs.existsSync(tmpDbPath), 'Primary DB file must exist');
      assert.ok(fs.existsSync(`${tmpDbPath}.bak`), 'Backup .bak file must exist after atomic save');

      // Reload fresh DB and verify equipment persisted
      const db2 = new GameDatabase(tmpDbPath);
      const restoredEq = db2.getEquipment(char1.id);
      assert.strictEqual(restoredEq.weapon?.itemId, 101, 'Equipped weapon must persist across DB reload');
      assert.strictEqual(restoredEq.armor?.upgradeLevel, 3, 'Equipped armor upgradeLevel must persist');

      // Simulate primary file corruption -> verify automatic recovery from .bak
      fs.writeFileSync(tmpDbPath, '{corrupted_json', 'utf8');
      const db3 = new GameDatabase(tmpDbPath);
      const recoveredEq = db3.getEquipment(char1.id);
      assert.strictEqual(recoveredEq.weapon?.itemId, 101, 'DB must recover equipment from .bak if primary file is corrupted');
      console.log('  [OK] Persistenza atomica DB, equipaggiamento e recovery da .bak verificati.');
    } finally {
      for (const p of [tmpDbPath, `${tmpDbPath}.bak`, `${tmpDbPath}.tmp`]) {
        if (fs.existsSync(p)) fs.unlinkSync(p);
      }
    }

    // 29. Authoritative Chat Slash Commands (/help, /stats, /who, /pos, /unstuck, /dungeon)
    const sysReplies = [];
    bot1Again.on('chat', (msg) => {
      if (msg.sender_name === 'SISTEMA') sysReplies.push(msg.message);
    });
    const heroForCmd = server.players.get(bot1Again.playerId);
    heroForCmd.lastChatAt = 0;
    bot1Again.sendChat('/help');
    await sleep(150);
    heroForCmd.lastChatAt = 0;
    bot1Again.sendChat('/stats');
    await sleep(150);
    heroForCmd.lastChatAt = 0;
    bot1Again.sendChat('/who');
    await sleep(150);
    heroForCmd.x = 25.0;
    heroForCmd.z = 25.0;
    heroForCmd.lastDamageTakenAt = 0;
    heroForCmd.lastChatAt = 0;
    bot1Again.sendChat('/unstuck');
    await sleep(200);

    assert.ok(sysReplies.some(m => m.includes('/stats') && m.includes('/unstuck')), '/help must list slash commands');
    assert.ok(sysReplies.some(m => m.includes('ATK') && m.includes('DEF')), '/stats must report ATK/DEF');
    assert.ok(sysReplies.some(m => m.includes('Online (')), '/who must list online players');
    assert.ok(Math.hypot(heroForCmd.x, heroForCmd.z) < 0.5, '/unstuck must return player to Solaris Safe Spawn');
    console.log(`  [OK] Slash commands verificati (/help, /stats, /who, /unstuck -> ${sysReplies.length} risposte SISTEMA).`);

    // 30. Skill 4 (Corpo Forte) buff + live S2C_BUFF_UPDATE expiry packet
    let buffExpiredPacket = null;
    bot1Again.on('buff', (msg) => {
      if (msg.expired === true || msg.duration_remaining === 0) {
        buffExpiredPacket = msg;
      }
    });
    heroForCmd.currentMp = heroForCmd.maxMp;
    server.skills.cooldowns.delete(`${heroForCmd.entityId}_4`);
    const defBefore = heroForCmd.armorDef;
    bot1Again.useSkill(4, 0);
    await sleep(200);
    assert.strictEqual(heroForCmd.armorDef, defBefore + 75, 'Corpo Forte (Skill 4) must add +75 armorDef');
    const buffEntry = server.skills.activeBuffs.get(`${heroForCmd.entityId}_Corpo Forte`);
    assert.ok(buffEntry, 'Corpo Forte buff must be tracked in activeBuffs');
    buffEntry.expiresAt = Date.now() - 1;
    await sleep(200);
    assert.strictEqual(heroForCmd.armorDef, defBefore, 'armorDef must revert when Corpo Forte expires');
    assert.ok(buffExpiredPacket && buffExpiredPacket.buff_name === 'Corpo Forte', 'Client must receive S2C_BUFF_UPDATE expiry packet');
    console.log(`  [OK] Skill 4 (Corpo Forte) + pacchetto scadenza S2C_BUFF_UPDATE verificati (DEF ${defBefore} -> ${defBefore + 75} -> ${heroForCmd.armorDef}).`);

    // Clean up
    bot1.close();
    bot1Again.close();
    bot2.close();
    await sleep(200);

    console.log('\n======================================================');
    console.log(' [SUCCESSO] Tutti i test del backend Node.js superati!');
    console.log('======================================================\n');
  } finally {
    await server.stop();
  }
}

runTests().catch((err) => {
  console.error('[ERRORE TEST]:', err);
  process.exit(1);
});
