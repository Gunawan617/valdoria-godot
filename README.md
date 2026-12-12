# Castlevania: Rise from Rags — Godot 4 Asset Pack & Starter Project

Paket aset 2D pixel art bergaya *Castlevania: Symphony of the Night* yang sudah diproses menjadi **PNG transparan dengan grid seragam** dan siap langsung dibuka di **Godot 4.x**.

## Cara Bermain di Godot 4
1. Buka **Godot 4** -> klik **Import** -> pilih `d:/recompiled/castlevania_godot/project.godot`.
2. Tekan **F5** untuk memulai dari **Title Screen** (`res://scenes/title_screen.tscn`):
   - **Mulai Cerita (Prolog -> Act 1)**: Menonton Mini-Scene Prolog -> otomatis masuk ke dunia 4 babak penuh (`res://scenes/main_game.tscn`) -> kalahkan **Lord Malgoth** di Act 4 untuk memicu **Mini-Scene Ending**!
   - **Langsung Main**: Langsung mulai di Sanctuary Camp Act 1.
   - **Lihat Mini-Scene Ending**: Langsung menonton cutscene penutup.
3. Kontrol Permainan:
   - `A` / `D` atau Panah Kiri/Kanan: Gerak
   - `W` / `Space` / Panah Atas: Lompat *(Double Jump terbuka otomatis saat Tier 3 Gothic Paladin!)*
   - `S` / `Panah Bawah`: Jongkok (*Crouch*) — tahan **`S + Space`** untuk **turun menembus platform one-way**!
   - `J` / `Z`: Serang (*Tebasan Perak / Emas Suci*) / Lanjut dialog
   - `K` / `Shift`: **Backdash** (menghindar cepat + efek *afterimage* & kebal sesaat)
   - `E` / `F`: Bicara / Tempa Armor di **Bram**, Heal di **Elara**, Beli Potion di **Vex**, Tips di **Sir Aldric**
   - `H` / `Q`: Minum Potion penyembuh
   - `M`: Buka / tutup **Peta Kastil Besar (*Full Castle Map*)** ala *Castlevania: Symphony of the Night*!
   - `R`: Bangkit di Checkpoint / Altar Save terakhir saat Game Over
   - `U`: Shortcut uji coba ganti Tier Armor instan
   - **Kode Cheat `1945`**: Ketik angka `1` `9` `4` `5` saat bermain untuk mengaktifkan/mematikan **Mode Cheat 1945** (Kebal damage & akar, auto Tier 3 Gothic Paladin, 3x Damage, `+1945 Gold`, `+19 Potion`, & aura emas!)

## Arsitektur Metroidvania 14 Ruangan (`data/castle_rooms.json`)
Bukan lagi jalan lurus datar! Kastil Valdoria kini tersusun dari **14 ruangan terhubung** dengan **transisi fade antar pintu**, kamera terkunci per ruangan, **tangga miring (slope 45°)**, **menara vertikal 3 lantai**, **dinding rahasia menuju ruang harta tersembunyi**, **gerbang besi boss**, **Altar Save**, dan **Minimap SotN**:
- **Act 1 — Tembok Luar**: `Perkemahan Gerbang Luar` (Save + 4 NPC) -> `Jembatan Tembok Luar` (bertingkat + tangga miring) -> `Menara Tembok Luar` (vertikal 3 lantai + **Dinding Rahasia** ke `Gudang Senjata Rahasia` berisi Armor Relic & Wall Chicken!) -> `Arena Penjaga Gerbang` (**Boss 1: Warden Bramble-Husk**).
- **Act 2 — Catacombs**: `Sumur Catacombs` (turun 3 lantai + duri) -> `Aula Makam` (tangga miring + tembok retak rahasia + peti harta) -> `Laboratorium Darah` (**Boss 2: Lady Vespera**).
- **Act 3 — Galeri & Menara Jam**: `Ruang Suaka` (Save + Vex + Bram) -> `Galeri Kerajaan` (bertingkat + Medusa Head) -> `Menara Jam` (naik 3 lantai + roda gigi raksasa berputar!) -> `Kapel Inkuisitor` (**Boss 3: Arch-Inquisitor Morvane**).
- **Act 4 — Overgrown Root Sanctum**: `Gerbang Sanctum` (Save + Elara + Bram) -> `Ruang Takhta Malgoth` (**Final Boss: Lord Malgoth, The Root-Gorged Overlord** -> **Ending Cutscene**!).

## Musik Latar & Audio Dialog (`assets/audio/`)
- `bgm_prologue_tragedy.wav` — Musik Prolog (Harpsichord & Church Organ D minor melankolis)
- `bgm_dialogue_sanctuary.wav` — Musik Dialog NPC (Harpa & Flute tenang ala sanctuary)
- `bgm_boss_root_overlord.wav` — Musik Bossfight (148 BPM Castlevania Baroque-Metal synth + drum)
- `bgm_ending_dawn.wav` — Musik Ending (Fajar D mayor yang megah & mengharukan)
- `sfx_text_blip.wav` & `sfx_dialogue_next.wav` — Efek suara ketik dialog retro & lonceng lanjut percakapan

## Daftar Aset & Ukuran Grid (`hframes` x `vframes`)

| File | Grid (`hframes` x `vframes`) | Ukuran Cell | Isi |
|---|---|---|---|
| `assets/sprites/hero_progression_spritesheet.png` | `6 x 3` | `224 x 256` | 3 Tier Hero (Miskin -> Petualang -> Paladin) x 6 pose (Idle 1-2, Walk 1-2, Jump, Attack) |
| `assets/tilesets/gothic_castle_tileset.png` | `8 x 4` | `128 x 128` | **Core Gothic Props (31 tile)**: Batu kastil, pilar, lengkungan gotik, kaca patri, platform kayu/besi, tangga, obor, rantai, duri, pintu, gargoyle |
| `assets/tilesets/tileset_01_castle_architecture.png` | `8 x 4` | `128 x 128` | **Castle Architecture (32 tile)**: 9-slice masonry sudut/tepi, slope 45°, secret breakable wall, lantai karpet merah kerajaan, dinding latar gelap, jendela panah, tangga besi/kayu, jeruji portcullis, pintu bos |
| `assets/tilesets/tileset_03_catacombs_clocktower.png` | `8 x 4` | `128 x 128` | **Catacombs & Clock Tower (32 tile)**: Dinding tengkorak, batu selokan berlumut, air asam beracun, peti mati, kerangka gantung, duri langit-langit, guillotine, jamur racun, blok besi paku keling, 3 ukuran roda gigi jam emas, jam Romawi, platform cogwork, pendulum, katrol, pipa tembaga |
| `assets/tilesets/tileset_04_overgrown_root_sanctum.png` | `8 x 4` | `128 x 128` | **Overgrown Root Sanctum (32 tile — Arena Final Boss)**: Batu retak dililit akar, blok kulit pohon, dinding urat hijau bercahaya, jembatan akar horizontal, sulur panjat vertikal, atap akar, spora, jebakan duri, bunga pemakan daging, pilar berakar, **Takhta Kerajaan Berakar (2 bagian)**, altar checkpoint hijau, kepompong akar, tirai sulur, panji bos, kristal segel |
| `assets/sprites/minion_enemies_spritesheet.png` | `4 x 4` | `256 x 256` | Skeleton Soldier, Ghoul/Zombie, Crimson Vampire Bat, Cursed Armored Imp |
| `assets/sprites/mid_bosses_spritesheet.png` | `4 x 2` | `336 x 360` | Spectral Scythe Wraith & Cursed Bone-Armored Behemoth Knight |
| `assets/sprites/final_boss_root_overlord.png` | `4 x 2` | `336 x 360` | Final Villain **The Root-Gorged Overlord** (Idle, Walk, Heavy Slam, Belly Crush, Root Windup, Root Cast, Root Barrage, Hurt) |
| `assets/sprites/vfx_roots_and_items_spritesheet.png` | `6 x 3` | `224 x 240` | Row 1: 6-frame Skill Akar Pohon; Row 2: VFX Tebasan & Proyektil; Row 3: Drop Item & Upgrade |
| `assets/sprites/hero_extra_actions_spritesheet.png` | `4 x 3` | `256 x 256` | Pose ekstra Kael (3 Tier): Crouch, Backdash, Hurt, Defeated Kneel |
| `assets/sprites/npc_allies_spritesheet.png` | `4 x 4` | `256 x 256` | 4 NPC Pembantu: Bram (Blacksmith), Elara (Herbalist), Vex (Peddler), Sir Aldric (Mentor) |
| `assets/sprites/villains_lieutenants_spritesheet.png` | `4 x 3` | `288 x 288` | 3 Sub-Villain Cerita: Arch-Inquisitor Morvane, Lady Vespera (Blood Alchemist), Warden Bramble-Husk |
| `assets/sprites/elite_minions_root_infected_spritesheet.png` | `4 x 4` | `256 x 256` | 4 Musuh Cerita: Root-Infected Peasant, Medusa Head, Malgoth Cultist Acolyte, Bramble Thorn Hound |
| `assets/sprites/character_dialogue_portraits.png` | `4 x 3` | `256 x 256` | 12 Potret Wajah RPG berbingkai gotik (Kael Tier 1-3, 4 NPC, Roh Ratu, Lord Malgoth & 3 Boss) |

## Resource & Script Siap Pakai
- `assets/tilesets/master_castlevania_tileset.tres`: **Master `TileSet` Godot 4 (127 tile dari 4 atlas biome)** lengkap dengan collision box tanah, polygon tangga miring 45°, dan one-way platform.
- `scenes/tileset_level_sandbox.tscn`: Scene siap cat dengan 3 `TileMapLayer` (`BackgroundLayer`, `GroundCollisionLayer`, `ForegroundPropsLayer`) yang sudah terhubung ke `master_castlevania_tileset.tres`.
- `assets/tilesets/gothic_castle_tileset.tres`: `TileSet` khusus pack dasar 31 tile.
- `scripts/player.gd`: Kontrol karakter + sistem progresi 3 Tier Armor & senjata.
- `scripts/enemy_minion.gd`: AI patroli dasar untuk 4 jenis musuh keronco.
- `data/world_lore_dialogues.json`: Database cerita 4 babak Kerajaan Valdoria, dialog dinamis NPC sesuai Tier Kael, dan monolog intro seluruh Boss.
- `scenes/dialogue_box.tscn` & `scripts/dialogue_box.gd`: Kotak dialog RPG ala Castlevania dengan pemanggilan potret otomatis.
- `scenes/world_cast_showcase.tscn`, `scripts/npc_ally.gd`, & `scripts/story_boss.gd`: Scene showcase seluruh karakter (NPC pembantu + 3 Sub-Villain + musuh berakar).
- `scripts/final_boss_root_overlord.gd`: AI state machine Final Boss (Basic Slam, Belly Crush, Skill Akar Pohon, & Fase 2).
- `scripts/root_spike.gd`: Hazard akar pohon berduri dengan telegraph retakan tanah + efek *snare* (slow).
