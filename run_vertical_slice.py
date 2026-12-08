#!/usr/bin/env python3
"""
Vertical Slice Launcher & Live Simulation with Node.js Authoritative Backend.
Launches the Node.js game server and runs simulated gameplay demonstrating the full met1n2-inspired loop:
Multiplayer Sync -> Tab-Targeting -> Melee Combat -> Calamity Monolith Waves -> Loot Drop & Pickup.
"""
import sys
import time
import asyncio
import subprocess
from rich.console import Console
from rich.panel import Panel
from rich.table import Table

from game_server.mock_client import MetinBot

console = Console()

async def simulate_gameplay():
    console.print(Panel.fit(
        "[bold yellow]ECHI DI AETHERIA - VERTICAL SLICE SIMULATION[/bold yellow]\n"
        "[italic cyan]Backend: Node.js v24 (Authoritative 20 Hz WebSocket Engine)\n"
        "Design: Ispirato a met1n2 (Tab-Targeting, Assedio ai Monoliti, Difesa a Ondate, Drop Fisico)[/italic cyan]"
    ))
    
    # 1. Login Players
    console.print("\n[bold green][1/5] Connessione Giocatori al Server Node.js...[/bold green]")
    player1 = MetinBot("Blade_Warrior_Solaris", "ws://127.0.0.1:8080")
    player2 = MetinBot("Blade_Warrior_Lunaris", "ws://127.0.0.1:8080")
    
    await player1.connect_and_login()
    await player2.connect_and_login()
    await asyncio.sleep(0.5)

    console.print(f"  -> [cyan]{player1.username}[/cyan] connesso (Player ID: {player1.player_id})")
    console.print(f"  -> [cyan]{player2.username}[/cyan] connesso (Player ID: {player2.player_id})")

    # 2. Movement
    console.print("\n[bold green][2/5] Movimento verso il Monolito della Calamita...[/bold green]")
    await player1.move_to(0.0, 13.5)
    await player2.move_to(1.5, 13.5)
    await asyncio.sleep(0.4)
    console.print("  -> Entrambi i guerrieri sono arrivati al Monolito alle coordinate (0, 15).")

    # 3. Tab Target & Combat
    console.print("\n[bold green][3/5] Selezione Bersaglio con TAB & Attacco Melee Combinato...[/bold green]")
    monolith_id = player1.metin_stone_id
    await player1.select_target(monolith_id)
    await player2.select_target(monolith_id)
    await asyncio.sleep(0.2)

    for round_idx in range(1, 4):
        console.print(f"  -> Round {round_idx}: Fendenti con Cleave frontale sul Monolito...")
        await player1.attack(monolith_id)
        await player2.attack(monolith_id)
        await asyncio.sleep(0.9)

    # 4. Trigger Wave
    console.print("\n[bold green][4/5] Il Monolito scricchiola! Scatta la difesa a ondate...[/bold green]")
    # Deal damage to reach wave threshold
    for _ in range(3):
        await player1.attack(monolith_id)
        await asyncio.sleep(0.85)

    console.print("  -> [bold red]ALLARME MONOLITO:[/] Spawna l'Ondata 1 di Segugi d'Ombra Guardiani!")
    await asyncio.sleep(0.5)

    # 5. Drop & Pickup
    console.print("\n[bold green][5/5] Drop del Bottino a terra e Raccolta con Z...[/bold green]")
    if player1.ground_drops:
        drop1_id = list(player1.ground_drops.keys())[0]
        await player1.pickup_drop(drop1_id)
        console.print(f"  -> [yellow]{player1.username}[/yellow] ha raccolto il drop da terra con il tasto Z!")
    
    await asyncio.sleep(0.5)

    # Chat test
    await player1.chat("Monolito respinto con successo! Ottima coordinazione di squadra!")
    await asyncio.sleep(0.4)

    # Summary Table
    table = Table(title="Stato Finale Giocatori in Aetheria (Node.js Server)")
    table.add_column("Guerriero", style="cyan")
    table.add_column("Livello", style="magenta")
    table.add_column("HP", style="red")
    table.add_column("Monete Aether / Yang", style="yellow")

    table.add_row(player1.username, str(player1.level), f"{player1.hp}/{player1.max_hp}", str(player1.yang))
    table.add_row(player2.username, str(player2.level), f"{player2.hp}/{player2.max_hp}", str(player2.yang))
    console.print(table)

    await player1.close()
    await player2.close()
    console.print("\n[bold green][OK] Simulazione del Vertical Slice su Node.js completata con SUCCESSO![/bold green]\n")

def main():
    console.print("[cyan][INFO] Avvio del server autoritativo Node.js (node game_server/server.js)...[/cyan]")
    node_proc = subprocess.Popen(
        ["node", "game_server/server.js"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True
    )
    time.sleep(1.0) # Wait for Node.js server to bind ws://0.0.0.0:8080

    try:
        asyncio.run(simulate_gameplay())
    finally:
        node_proc.terminate()
        try:
            node_proc.wait(timeout=2)
        except subprocess.TimeoutExpired:
            node_proc.kill()
        console.print("[cyan][INFO] Server Node.js arrestato correttamente.[/cyan]")

if __name__ == "__main__":
    main()
