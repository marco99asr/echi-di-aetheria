# 05 — Direzione Artistica, Grafica e Modelli 3D

---

## 1. Stile: "Stilizzato-painterly eroico"

### 1.1 Definizione
Uno stile **3D stilizzato con texture dipinte a mano e PBR semplificato**, che unisce:
- **met1n2 (ref. 1, 2, 4):** calore orientale, pagode, armature con spuntoni e gemme, palette tramonto, silhouette leggibili dall'alto.
- **Warcraft (ref. 5, 6, 8):** proporzioni esagerate (spallacci e armi grandi), saturazione controllata, fogliame dipinto, biomi con identità cromatica forte.
- **Concept moderni (ref. 12, 15):** illuminazione drammatica, meteo, atmosfera volumetrica, materiali bagnati.

### 1.2 Perché questo stile (scelta consigliata)
1. **Leggibilità tab-target dall'alto:** silhouette chiare a 20–30 m di distanza, fondamentali con 100+ giocatori (ref. 1).
2. **Longevità:** lo stilizzato invecchia molto meglio del realistico.
3. **Performance in Godot:** meno dipendenza da texture ad alta risoluzione e PBR complesso; si scala bene su PC modesti (pubblico met1n2).
4. **Produzione:** variazioni di armature/skin più rapide (palette swap, decal, pezzi modulari).

### 1.3 Regole d'oro
| Regola | Applicazione |
|---|---|
| **Silhouette prima del dettaglio** | Ogni tier di armatura deve essere riconoscibile in nero pieno |
| **Grandi forme, medie forme, piccole forme (70/20/10)** | Il dettaglio fine sta solo nel 10% della superficie (pettorale, cintura, armi) |
| **Valori prima dei colori** | Personaggi più chiari/contrastati dello sfondo; l'ambiente ha valori medi |
| **Saturazione gerarchica** | Massima su VFX e oggetti interattivi, media su personaggi, bassa su ambienti lontani |
| **Contorno luce (rim light)** | Shader dei personaggi con rim light leggera per staccarli dal fondo |
| **Niente rumore** | Texture con pennellate larghe, niente microdettaglio fotografico |

---

## 2. Palette

### 2.1 Palette di Regno

| Regno | Primario | Secondario | Accento | Metallo |
|---|---|---|---|---|
| Solaris | Cremisi `#A3201E` | Avorio `#EADBC0` | Oro sole `#E8B73A` | Bronzo dorato |
| Kharun | Ocra `#B8862F` | Marrone feltro `#5E3B22` | Rosso brace `#C2452A` | Bronzo scuro |
| Lunaris | Giada `#2E8B7A` | Blu notte `#1E3550` | Argento lunare `#C9D6E2` | Argento |

### 2.2 Palette di bioma

| Bioma | Dominante | Luce | Atmosfera |
|---|---|---|---|
| Villaggi e prati | Verdi caldi, legno rosso | Golden hour | Polline, petali |
| Deserto di Sabbiarossa (ref. 15) | Arancio/rosso canyon `#C4643A` | Bianca dura, cielo azzurro | Sabbia sospesa |
| Monte Hakuren (ref. 12) | Grigi-blu, neve | Fredda con squarci dorati | Nebbia, pioggia/neve |
| Foresta Cremisi | Rossi aceri, nebbia viola | Bassa, filtrata | Lucciole, spiriti |
| Sottomondo (ref. 8) | Blu/viola profondi | Bioluminescenza turchese | Spore luminose |
| Arcipelago di Brace | Nero ossidiana, arancio lava | Calda dal basso | Ceneri |
| Regno dell'Eclissi | Nero, viola, bianco "negativo" | Luce nera, rim bianchi | Particelle inverse (cadono verso l'alto) |

### 2.3 Colori funzionali (non negoziabili)
- **Viola/magenta** = Eclissi, Monoliti, nemici corrotti.
- **Turchese** = Aether, portali, cure, interattivo "buono".
- **Rosso a terra** = telegrafo di danno nemico; **arancione** = telegrafo in arrivo (preavviso); **blu** = area alleata.
- **Oro** = ricompensa, rarità leggendaria, +9.
- Rarità oggetti: Comune (bianco) · Non comune (verde) · Raro (blu) · Epico (viola) · Leggendario (arancio/oro) · Mitico (rosso cremisi animato).

---

## 3. Proporzioni dei personaggi

| Parametro | Valore |
|---|---|
| Altezza | 7,5 teste (eroico); Elfi 7,8; Draconidi 7,7 |
| Mani e piedi | +15% rispetto al realistico (leggibilità dei gesti e delle armi) |
| Spalle (maschio) | 2,4 larghezze di testa (+ spallacci fino a 3,5) |
| Armi | Lunghezza +20–40% rispetto al realistico; spadoni fino a 1,6 m |
| Spallacci high-tier | Fino a 1,5× la larghezza della spalla (ref. 4, 5) |
| Volto | Leggermente stilizzato (occhi +10%), espressivo per le cutscene, leggibile a distanza |

---

## 4. Pipeline 3D (Blender → Godot)

### 4.1 Strumenti consigliati
- **Blender 4.x** (modellazione, rig, animazione) — gratuito, ottimo export glTF.
- **Texturing:** dipinto a mano in Blender/Krita o **ArmorPaint** (economico) per base color + roughness semplice; normal map da bake high→low solo per armature/boss.
- **Godot 4.x import:** glTF 2.0 (`.glb`), script di import automatico (`EditorScenePostImport`) che assegna materiali, LOD, collisioni e nomi standard.
- **Uso dell'AI per concept/texture:** consentito per esplorazione e texture di supporto (come le texture PBR già generate nel prototipo), **sempre ritoccato a mano** e verificato per l'IP. Nessun asset di giochi esistenti.

### 4.2 Scheletro e animazioni
- **Uno scheletro umanoide unico** compatibile con `SkeletonProfileHumanoid` per tutte le razze e generi → retarget automatico delle animazioni.
- Ossa aggiuntive opzionali: `tail_01..04` (Draconidi/Volpidi), `cape_01..06` (mantelli, simulati con spring bone), `weapon_r`, `weapon_l`, `back_weapon`, `mount_seat`.
- **Animazioni per classe/arma (lista minima):**

| Categoria | Animazioni |
|---|---|
| Locomozione | idle, idle_combat, walk, run, sprint, strafe L/R, backpedal, jump (start/loop/land), turn |
| Combattimento | 4 colpi combo, 6 skill + ultimate per spec (14 per classe), hit_front, hit_back, stagger, knockdown (fall/loop/getup), stun loop, death, revive |
| Cavalcatura | mount, dismount, ride idle/run/sprint, 3 skill a cavallo |
| Sociali | 20 emote base (saluto, inchino, ballo di Regno, sedersi, applauso...), pesca, minare, raccogliere |

- **Timing** (cap. 02 §3.8): anticipazione leggibile, frame d'impatto netto, recupero annullabile.
- **Frame rate di authoring:** 30 fps, interpolazione in Godot; **blend tree** in `AnimationTree` con state machine (Locomotion / Combat / Mounted / Dead).

### 4.3 Budget poligonali e texture

| Asset | Tris LOD0 | LOD1 / LOD2 | Texture | Note |
|---|---|---|---|---|
| Personaggio giocatore (corpo + armatura) | 18.000–25.000 | 9k / 3k | 2048² atlas (albedo, normal, ORM) | Modulare per slot |
| Arma | 1.500–4.000 | 50% / 20% | 1024² | +7/+8/+9 tramite shader, non mesh |
| Mob normale | 4.000–8.000 | 50% / 20% | 1024² | Tante istanze: riuso di scheletri |
| Élite / mini-boss | 10.000–20.000 | — | 2048² | Variante di mob con pezzi extra |
| Boss dungeon | 25.000–50.000 | 50% | 2× 2048² | |
| World boss / raid boss (drago) | 50.000–90.000 | 50% / 25% | 2–4× 2048² | Visibile da 200 m: LOD aggressivi |
| Cavalcatura | 10.000–18.000 | 50% / 20% | 2048² | |
| Edificio hub | 5.000–30.000 | 50% / impostor | Atlas di kit | Kit modulari per cultura |
| Props | 200–3.000 | 50% | Atlas condivisi | |

**Budget scena (target PC medio, GTX 1060/RX 580, 1080p, 60 fps):** ≤ 1,5M tris visibili, ≤ 2.500 draw call (con MultiMesh per fogliame), 150 personaggi visibili con LOD e animazioni a frequenza ridotta oltre 40 m.

---

## 5. Armature

### 5.1 Sistema modulare
Slot visibili: **Elmo, Corpo (busto+gambe), Guanti, Stivali, Spallacci (parte del corpo nei tier bassi), Mantello, Arma principale, Arma secondaria/Scudo** + **Costume** (sovrapposizione estetica completa) + **Acconciatura**.

- Ogni pezzo esiste in **6 fit** (3 razze × 2 generi) generati da un fit base + shape key di adattamento + correzioni manuali.
- **Opzione "nascondi elmo/mantello"** per ogni personaggio.
- **Tinture:** 3 canali (primario, secondario, metallo) via maschera RGB nella texture; tinture sbloccabili.

### 5.2 Linguaggio visivo dei tier (da T1 a T15)

| Fascia | Materiali | Forme | Effetti |
|---|---|---|---|
| T1–T3 (1–20) | Stoffa, cuoio, corda | Semplici, aderenti | Nessuno |
| T4–T6 (30–50) | Lamellare, bronzo, tabarri dei colori del Regno | Spallacci medi, primi elmi caratteristici | T6: prime gemme (turchese, ref. 4) |
| T7–T10 (55–90) | Cristalli, chitina, acciaio brunito | Spallacci grandi, mantelli lunghi | Gemme che brillano leggermente (emissive) |
| T11–T13 (95–130) | Ossidiana, oro, ossa di drago | Silhouette spettacolari, corna, ali decorative | Particelle leggere, rune emissive |
| T14–T15 (135–150) | Materiali "impossibili" (luce solida, vuoto) | Scenografiche | Rune animate (UV scroll), aura ai piedi |

### 5.3 Armi e upgrade visibile
Già implementato nello shader `weapon_upgrade_aura.gdshader` del prototipo:
- +0–+3 acciaio; +4–+6 riflesso freddo sul bordo; **+7** bagliore azzurro; **+8** rune viola scorrevoli; **+9** aura oro-fuoco con scintille.
- Dal Risveglio ★: trail colorata durante gli attacchi.

---

## 6. Skin premium (shop) — specifiche di produzione

Le skin devono essere **"ancora più scenografiche"** delle armature di gioco, ma **diverse**, non "migliori": le armature di gioco raccontano progressione e potere, le skin raccontano **temi e fantasie** (stagioni, culture, mitologie). Le armature mitiche di raid restano **esclusive** e non replicabili nello shop (preserva il prestigio).

| Tier skin | Contenuto | Specifiche tecniche |
|---|---|---|
| **Comune** | Costume tematico (abiti da festa, kimono, uniformi) | Mesh nuova, 1 variante colore |
| **Eroica** | Armatura tematica completa con elmo e mantello | Mesh complessa, 3 varianti colore, mantello fisico |
| **Mitica** | Come Eroica + emissive animate + **idle personalizzata** + suono di passi | Shader dedicato, animazione extra |
| **Leggendaria (bundle)** | Costume + skin arma + skin cavalcatura + **animazione di teletrasporto e di level-up** + effetto ai piedi | Pacchetto coordinato con VFX dedicati |

**Linee tematiche esempio:** "Imperatore Fenice" (Solaris), "Khan dei Grifoni" (Kharun), "Spirito del Lago" (Lunaris), "Cavaliere dell'Eclissi" (stagionale dark), "Festa delle Lanterne", "Samurai di Ciliegio", "Pirata di Brace", "Guardiano di Cristallo".

**Regola di leggibilità PvP:** in Fenditura e Arena la silhouette del costume deve **mantenere la classe riconoscibile** (arma sempre visibile, colore di Regno sul nameplate e su un elemento obbligatorio del costume, es. fascia o stendardo).

---

## 7. Cavalcature

### 7.1 Scheletri condivisi
Per contenere i costi, le cavalcature usano **5 scheletri base**:
| Scheletro | Cavalcature |
|---|---|
| Equino | Cavalli, unicorni, cervi, destrieri scheletrici |
| Felino grande | Tigri, leoni celesti (ref. 5), pantere |
| Orso/bestia pesante | Orsi corazzati (ref. 5), cinghiali giganti |
| Canide | Lupi, volpi spirituali |
| Rettile/drago terrestre | Drakeling, lucertole corazzate, draghi terrestri (ref. 9 riadattato senza volo) |

Ogni scheletro ha un set di animazioni condiviso (idle, walk, run, sprint, jump, salto ostacoli, morte/smonta, emote) → nuove cavalcature = nuova mesh + texture + VFX.

### 7.2 Draghi senza volo
I draghi (ref. 9) sono cavalcature **terrestri di prestigio**: corrono con le ali semichiuse, saltano più in alto (+1,5 m), e hanno una **planata non controllabile di 2 s** dopo un salto da un'altura (solo estetica/traversata breve, disattivata in Fenditura). Le ali aperte si vedono nelle animazioni di idle e di arrivo.

---

## 8. Mostri e Boss

### 8.1 Famiglie di mob (riuso scheletri)
Quadrupedi (lupi, cani, orsi, cinghiali), insettoidi (ragni, scorpioni, chitinei — ref. 8), umanoidi (banditi, non-morti, orchi, culto — ref. 4), elementali, costrutti (golem), draghi. Ogni famiglia: 1 scheletro + 4–8 varianti (mesh/texture/scala/colore).

### 8.2 Principi per i boss
- **Scala:** boss di dungeon 2–4× il giocatore; world boss/raid 8–20× (ref. 2).
- **Silhouette iconica** riconoscibile in miniatura (icona sulla mappa) e da lontano.
- **Telegrafi chiari:** decal a terra con riempimento progressivo (shader), animazioni di anticipazione di 1,0–2,0 s con "pose" esagerate.
- **Punti deboli visivi** (cristalli che si illuminano quando il boss è vulnerabile, coerenti con la barra Stagger).
- **Cambio di fase visibile:** la mesh si rompe/si trasforma, cambia la palette, cambia la musica.

---

## 9. Ambienti

- **Kit modulari per cultura:** Solaris (pagode, tetti curvi — già prototipati con `OrientalArchitectureBuilder`), Kharun (fortezze ocra, tende, totem), Lunaris (palafitte, ponti, lanterne), Culto (obelischi, catene, cristalli viola), Nanico (pietra e rame), Eclissi (architettura capovolta).
- **Terreno:** heightmap + splatmap a 4–8 layer con anti-tiling (già nello shader `terrain_pbr_splat.gdshader`), triplanar sulle pendici.
- **Fogliame:** MultiMesh con shader di vento (già `grass_wind.gdshader`), LOD e fade a distanza; densità scalabile nelle opzioni.
- **Acqua:** shader stilizzato con foam ai bordi (già `water_stream.gdshader`).
- **Cielo:** sky procedurale con ciclo giorno/notte, nuvole stilizzate, eventi (cielo viola nelle zone Corrotte).
- **Illuminazione:** DirectionalLight con ombre a 4 cascate, SDFGI **solo su preset Alto/Ultra**, VoxelGI/LightmapGI per interni e dungeon, nebbia volumetrica su preset Medio+.

---

## 10. VFX

| Categoria | Linee guida |
|---|---|
| Skill | Colore per grado (Novizio bianco → Maestro azzurro → Gran Maestro oro → Leggendario viola); forma coerente con l'area reale dell'effetto (ciò che vedi è ciò che colpisce) |
| Fendenti | Mesh ad arco con shader additivo (già `slash_ribbon.gdshader`, ref. 11) |
| Telegrafi | Decal con bordo pulsante e riempimento temporale |
| Ambientali | Fasci di luce per eventi (ref. 6), polvere, petali, spore |
| Leggibilità di massa | Gli effetti di altri giocatori al 40% di opacità e particelle ridotte del 60% (opzione); i propri al 100% |
| Performance | GPUParticles3D con limiti per emitter, pool di VFX riutilizzati, LOD dei VFX oltre 40 m |

---

## 11. UI Art
- Cornici in **bronzo antico e ossidiana** con rifiniture oro (già impostate in `MetinUITheme.gd`), ma più pulite e piatte per la leggibilità (stile "moderno con dettagli orientali").
- **Icone dipinte** 128–192 px con sfondo trasparente e glow per rarità (pipeline già attiva con `tools/build_aaa_assets.py`).
- Font: un serif decorativo per i titoli + un sans-serif leggibile per i numeri e i testi lunghi.

---

## 12. Ottimizzazione specifica per Godot 4

| Tecnica | Uso |
|---|---|
| **Renderer** | Forward+ (PC); preset "Basso" con Mobile renderer per PC vecchi |
| **LOD automatici** | Import con mesh LOD di Godot + HLOD manuale per edifici |
| **Visibility ranges** | `visibility_range_end` su props e fogliame |
| **Occlusion culling** | `OccluderInstance3D` nelle città e nei dungeon |
| **MultiMesh** | Fogliame, rocce, folle di NPC distanti |
| **Animazioni** | Frequenza di aggiornamento ridotta per personaggi lontani (`AnimationTree` a 15 Hz oltre 40 m), nessuna animazione oltre 80 m (posa statica) |
| **Nameplate** | Pool di `Label3D`/billboard con LOD e cap (30 visibili); in massa solo nomi dei bersagli e del proprio gruppo |
| **Shader** | Pre-compilazione degli shader al caricamento della zona (evita stutter); varianti limitate |
| **Streaming** | Caricamento a celle della zona in background (`ResourceLoader.load_threaded_request`) |
| **Texture** | Compressione VRAM (BPTC/S3TC), mipmap, atlas |
