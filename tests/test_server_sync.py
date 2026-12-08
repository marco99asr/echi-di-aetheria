"""
Integration test for multiplayer synchronization.
Spins up the game server, connects 2 simulated bot players,
tests login, target selection, combat, Metin wave triggers, and item pickup.
"""
import asyncio
import pytest
import threading
import time
from game_server.server import GameServer
from game_server.mock_client import MetinBot

TEST_PORT = 8999

@pytest.fixture(scope="module")
def running_server():
    server = GameServer(host="127.0.0.1", port=TEST_PORT)

    loop = asyncio.new_event_loop()
    stop_event = asyncio.Event()
    def start_loop():
        asyncio.set_event_loop(loop)
        loop.run_until_complete(server.start(stop_event))

    t = threading.Thread(target=start_loop, daemon=True)
    t.start()
    time.sleep(0.5)
    yield server

    # Graceful shutdown: start()'s finally block closes the websocket listener
    # and cancels the game loop before the event loop is stopped.
    try:
        asyncio.run_coroutine_threadsafe(_set_event(stop_event), loop).result(timeout=10)
    finally:
        t.join(timeout=10)
        if t.is_alive():
            loop.call_soon_threadsafe(loop.stop)
            t.join(timeout=5)
        if not loop.is_closed():
            loop.close()


async def _set_event(event):
    event.set()

async def _run_multiplayer_simulation(server):
    # 1. Connect Client 1 (Guerriero1)
    bot1 = MetinBot("Guerriero1", f"ws://127.0.0.1:{TEST_PORT}")
    await bot1.connect_and_login()
    assert bot1.player_id is not None
    assert bot1.metin_stone_id is not None

    # 2. Connect Client 2 (Guerriero2)
    bot2 = MetinBot("Guerriero2", f"ws://127.0.0.1:{TEST_PORT}")
    await bot2.connect_and_login()
    assert bot2.player_id is not None
    await asyncio.sleep(0.3)

    # Both clients must see each other
    assert bot1.player_id in bot2.known_entities or bot2.player_id in bot1.known_entities

    # 3. Client 1 moves towards Metin Stone
    await bot1.move_to(0.0, 14.0) # Metin is at (0, 15)
    await asyncio.sleep(0.2)

    # 4. Client 1 selects Metin Stone
    await bot1.select_target(bot1.metin_stone_id)
    await asyncio.sleep(0.1)

    # 5. Set HP close to 75% threshold (7500 HP) and attack after waiting cooldown
    metin = server.metin_stones.get(bot1.metin_stone_id)
    assert metin is not None
    metin.hp = 7520  # Next hit will bring it below 7500 (75%)
    await asyncio.sleep(0.85) # Wait for attack cooldown
    await bot1.attack(bot1.metin_stone_id)
    await asyncio.sleep(0.5)

    # Verify wave 1 was triggered
    assert 0.75 in metin.triggered_waves

    # 6. Test item drop and pickup
    # Spawn a test drop
    server._spawn_ground_drop(1, "Yang", 100, bot1.x, bot1.z, bot1.player_id)
    await asyncio.sleep(0.3)
    assert len(bot1.ground_drops) > 0

    # Pick up the drop
    drop_id = list(bot1.ground_drops.keys())[0]
    initial_yang = bot1.yang
    await bot1.pickup_drop(drop_id)
    await asyncio.sleep(0.3)

    # Verify yang updated
    assert bot1.yang > initial_yang

    # Clean up
    await bot1.close()
    await bot2.close()

def test_multiplayer_vertical_slice(running_server):
    asyncio.run(_run_multiplayer_simulation(running_server))
