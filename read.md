# Valdoria: Root of the Curse — Story Bible & Alur Cerita (`read.md`)

Dokumen ini merangkum keseluruhan premis, anatomi dunia, alur per babak, rahasia/intrik karakter, pilihan moral, catatan lore, serta cabang ending yang saat ini ada di `data/world_lore_dialogues.json` — siap dipakai sebagai fondasi untuk mengembangkan cerita lebih jauh.

---

## 1. Premis Utama
**Kastil Valdoria adalah sebuah sistem pencernaan raksasa.**
- **Lord Malgoth**, mantan bendahara kerajaan yang meracuni **Ratu Valdoria**, tidak sekadar membunuh sang Ratu — ia **menanamnya** di bawah takhta menjadi **Pohon Kutukan**, lalu memaksanya "memberi makan" dirinya selamanya.
- **Ordo Wabah** pimpinan **Arch-Inquisitor Morvane** membakar lumbung rakyat, menyebut desa-desa kelaparan sebagai "terkena wabah", dan menyerahkan warga kepada akar.
- **Lady Vespera** menyuling getah warga di laboratorium darah menjadi ramuan merah: sebagian dikirim ke Malgoth, sebagian lagi dijual kembali ke rakyat lewat pedagang keliling sebagai **"Healing Potion"**.
- **Kael**, anak miskin yang menyelinap ke kereta pajak demi sekarung gandum untuk adiknya **Lira** yang demam, tanpa sengaja membawa **Liontin Ratu** (benih jantung sang Ratu yang diselipkan di karung).
- Malam itu desanya dibakar dan Lira ditelan akar di depan matanya. Kael bersumpah membawa Lira pulang dan menepati janji kecilnya: **makan roti hangat berkismis**.
- Di tengah perjalanan, Kael menemukan tiga kenyataan pahit:
  1. Lira **belum mati**, melainkan disimpan hidup-hidup di kepompong tertinggi sebagai umpan.
  2. Potion merah yang selama ini ia minum adalah **tetangganya sendiri**.
  3. Hampir semua orang — baik musuh maupun sekutunya — menyembunyikan dosa masa lalu.

**Motif Berulang:**
- **Roti hangat berkismis** — muncul di Prolog I (janji Lira), suara kepompong Act 3–4, hingga penutup setiap ending.
- **Senandung Lira** — dengungan tanpa kata yang terdengar makin jelas dari setiap kepompong akar (`cocoon_act1` → `cocoon_act4`) dan di setiap musik zona.

---

## 2. Anatomi Kastil & Alur Per Babak

| Babak | Zona (Anatomi) | Ruangan | Boss & Mekanik | Konflik Batin / Pilihan Pemain |
|---|---|---|---|---|
| **Prolog** | Desa Kumuh | Cutscene 7 beat (`PROLOG I–VII`) | — | Janji roti hangat, pencurian gandum, malam pembakaran, Lira ditelan akar. |
| **Act 0** | **Harvest Night** (Chaos Escape) | `Burning Slums` → `Square of the Culling` → `Barricade Road` | Dikejar pasukan **Full-Armor Plague Knights** | **Pilihan 1 — Mina (`choice_rescue`)**: Berhenti membebaskan tetangga (-15 HP) atau terus lari menyelamatkan diri? |
| **Act 1** | **The Jaws** (Rahang — tempat korban dijaring) | `Outer Gate Camp` → `Outer Wall Bridge` → `Outer Wall Tower` (+ `Hidden Armory`) → `Warden's Arena` | **Warden Bramble-Husk** (Gate-Root Barriers + ground slam) | **Pilihan 2 — Bramwell (`choice_warden`)**: Warden ternyata bekas letnan Aldric yang kehendaknya dimakan akar. Ampuni (tanpa hadiah) atau habisi (+80 gold)? |
| **Act 2** | **The Stomach** (Lambung — tempat korban disuling) | `Catacomb Well` → `Hall of Tombs` → `Blood Laboratory` | **Lady Vespera** (3 Tong Alkimia pelindung + heal) | **Pilihan 3 — Lapar vs Bersih (`choice_hunger`)**: Terungkap potion merah = warga desa (HUD berubah jadi *Dorin's Draught*, *Senna's Draught*, dst.). Buang semua potion atau simpan demi bertahan hidup? |
| **Act 3** | **The Heart** (Jantung — tempat getah diedarkan) | `Sanctuary Chamber` → `Royal Gallery` → `Clock Tower` → `Inquisitor's Chapel` | **Arch-Inquisitor Morvane** (Ledger Debt 3/3 → Guillotine Wave; Riposte hapus Debt) | **Pilihan 4 — Buku Besar Aldric (`choice_aldric`)**: Terungkap Ratu pernah menandatangani UU Karantina, dan **Sir Aldric** pernah menjual rute kabur Ratu ke Malgoth. Bakar halamannya (maafkan) atau bongkar kebenarannya? |
| **Act 4** | **The Belly** (Perut — tempat Pohon & Takhta) | `Sanctum Gate` → `The Queen's Memory` → `Malgoth's Throne` | **Lord Malgoth** (Fase 1: potong Feeding Root Nodes; Fase 2: tawar-menawar soal Lira + efek Pendant Seal) | **Pilihan 5 — Takdir Liontin (`ending_choice`)**: **PLANT**, **BURN**, **FEED**, atau rahasia **HARVEST**. |

---

## 3. Karakter, Rahasia & Intrik

### Sekutu (NPC) — Masing-masing punya peran gameplay + rahasia
1. **Sir Aldric (Exiled Knight)**
   - *Peran:* Pelatih skill (**Long Backdash**, **Riposte**, **Plunge Strike**) + petunjuk pola boss.
   - *Rahasia:* Ia memang menentang pembakaran desa, tapi bertahun-tahun lalu ia **menjual rute pelarian Ratu** ke Malgoth (tercatat di buku besar Morvane).
   - *Konsekuensi:* Jika dibongkar (`aldric_exposed`), Aldric meninggalkan kemah selamanya. Jika dimaafkan (`aldric_forgiven`), ia bersumpah menjaga pintu Lira sampai mati.
2. **Elara (Wandering Healer)**
   - *Peran:* Heal penuh (15g), hapus *snare* gratis, penyimpan **Book of Names** (tiap catatan lore yang disetor memperhangat dialognya; syarat 7/7 untuk ending *Harvest*).
   - *Rahasia:* Ia sudah curiga soal asal-usul potion merah sejak di kemah, tapi sengaja diam agar Kael tidak menolak makan/minum dan mati sebelum jembatan.
3. **Vex (Hooded Peddler)**
   - *Peran:* Menjual **Healing Potion** murah (25g — jebakan moral karena menaikkan `potions_drunk`) dan **petunjuk rahasia minimap** (40g).
   - *Perubahan:* Setelah Vespera kalah, rasa bersalahnya pecah (`vex_act3`); ia berhenti menjual potion merah dan mulai menjual **Antidote Leaf** dari Elara.
4. **Bram (Old Blacksmith)**
   - *Peran:* Menempa senjata/zirah pakai bahan nyata (**Bridge Iron**, **Secret Relic**, **Wraith Bone**) + **Pendant Seal** (pakai **Behemoth Plate**, memberi heal & kebal 4 detik di Malgoth Fase 2).
   - *Perubahan:* Maju terus mengikuti Kael (`Camp` → `Sanctuary` → `Sanctum Gate`). Sudah lama berhenti menyentuh ramuan merah.

### Antagonis — Bukan penjahat satu dimensi
- **Warden Bramble-Husk (Bramwell):** Mantan letnan Aldric yang bersumpah menutup gerbang sampai mati; akar mengambil sumpahnya secara harfiah.
- **Lady Vespera:** Sebenarnya **saudara perempuan Malgoth** yang terasing dan diam-diam ingin Malgoth mati, tapi terlalu pengecut untuk melawannya sendiri.
- **Arch-Inquisitor Morvane:** Birokrat dingin yang berlindung di balik "prosedur". Ia menyimpan bukti bahwa Ratu sendiri pernah menandatangani Statuta Wabah Tahun 31 saat kelaparan melanda.
- **Lord Malgoth:** Tiran rakus yang setengah menjadi pohon; makin ia makan, makin kosong perutnya. Di Fase 2 ia menawar nyawa Lira demi Liontin Ratu.

---

## 4. 7 Catatan Lore & 14 Nama Warga (Book of Names)
Mengumpulkan semua 7 catatan dan menyetorkannya ke **Elara** melengkapi 14 nama warga desa:

| # | ID Catatan | Lokasi | Cara Ambil | Nama Warga |
|---|---|---|---|---|
| 1 | `note_tax_ledger` | `secret` (Hidden Armory) | Peti Harta | **Dorin**, **Senna** |
| 2 | `note_warden_oath` | `warden` (Warden's Arena) | Gulungan Lore | **Tarun**, **Hesti** |
| 3 | `note_crypt_recipe` | `crypt` (Hall of Tombs) | Peti Harta | **Galen**, **Ruma** |
| 4 | `note_vespera_journal` | `vespera` (Blood Lab) | Gulungan Lore | **Pip**, **Hobb** |
| 5 | `note_gallery_ladies` | `gallery` (Royal Gallery) | Gulungan Lore | **Nara**, **Salma** |
| 6 | `note_morvane_orders` | `chapel` (Inquisitor's Chapel) | Gulungan Lore | **Bima**, **Orin** |
| 7 | `note_malgoth_diary` | `approach` (Sanctum Gate) | Gulungan Lore | **Margit**, **Teo** |

---

## 5. Sistem 4 Ending + Epilog Pilihan

| Ending | Syarat | Nasib Dunia & Motif Roti |
|---|---|---|
| **PLANT (Tanam)** | `potions_drunk < 10` *(jika ≥ 10, Ratu menolak di `ending_plant_locked`)* | Benih kembali ke tanah; Ratu pulih sebagai pohon, Lira bangun, tunas gandum tumbuh. Lira makan **roti hangat berkismis** dan menyisakan separuh untuk Kael. |
| **BURN (Bakar)** | Selalu tersedia | Pohon dan kastil dibakar habis. Lira selamat, tapi tanah mandul bertahun-tahun. Di jalan pengungsian, Kael membelah **sepotong roti basi**. |
| **FEED (Makan)** | Selalu tersedia | Kael menggantikan Malgoth di takhta akar agar Lira bebas. Panen kembali, dan tiap pagi **roti hangat berkismis** di akar takhta selalu hilang. |
| **HARVEST (Panen — Rahasia)** | **7/7 catatan disetor ke Elara** DAN `potions_drunk <= 3` | Ratu memanggil pulang **ke-14 warga dengan nama mereka** (termasuk Bu Senna, Dorin, dan Bramwell). Seluruh desa makan roti hangat bersama di meja panjang. |

**Epilog Tambahan Berdasarkan Pilihan (`flag_epilogues`):**
- `warden_spared` → Bramwell menahan gerbang terakhir terbuka bagi para pengungsi.
- `rescued_neighbor` → Mina selamat, menjadi pembuat roti, dan selalu menyisakan roti untuk Kael.
- `potions_purged` → Elara mengenang Kael yang membuang botol merah terakhirnya dan memilih bertahan dengan daun & air.
- `aldric_forgiven` vs `aldric_exposed` → Aldric menjaga pintu Lira seumur hidup, atau pergi dari kemah dan menghilang di istana lama.
- `cheat_1945_used` → Kael berkomentar meta bahwa semuanya terasa terlalu mudah (`[ENDING NOT RECORDED]`).

---

## 6. Update v2.5 — Inspirasi *Soul of Darkness* & Ekspansi 28 Ruangan
- **7 Zona Anatomi Kastil (28 Ruangan):** `Prologue` → `The Jaws` → `The Throat` → `The Stomach` → `The Veins` → `The Heart` → `The Belly`.
- **7 Boss & Mini-Boss (Pergerakan Fluid + Telegraph Putih/Merah):**
  1. **Toll-Keeper Hale** (`bridge_keep`, Mini-Boss) — pelayan pajak pemungut tol gandum.
  2. **Warden Bramble-Husk** (`warden`, Boss) — gerbang akar & pilihan ampuni/habisi.
  3. **Hunter Captain Varro** (`throat_2`, Mini-Boss) — perintah rahasia Morvane: *"biarkan pembawa liontin lewat"*.
  4. **Lady Vespera** (`vespera`, Boss) — 3 tong alkimia + pengungkapan rahasia saudara Malgoth.
  5. **Arch-Inquisitor Morvane** (`chapel`, Boss) — *Ledger Debt* 3/3 + halaman buku besar Aldric.
  6. **Root Gardener Oswin** (`gardener_arena`, Mini-Boss) — mantan tukang kebun Ratu yang setengah menjadi pohon.
  7. **Lord Malgoth** (`throne`, Final Boss) — Fase 1 (potong Feeding Root Nodes + Sap Hunger), Fase 2 (tawar-menawar Lira + Pendant Seal).
- **Tema "Dark Power vs Humanity" (ala *Soul of Darkness*):**
  - **3-Hit Sword Combo + Hitstop Mikro** (`[J]`) + **Backdash & Riposte** (`[K]`) + **Pendant Sear Shockwave** (`[L/C]`, 25% Charge).
  - **Sap Hunger (`red_hp`)**: Minum potion merah menambah kekuatan serang tapi menggerogoti Max HP & Charge Liontin; menuliskan 14 nama di **Book of Names** Elara meringankan beban merah (*atonement*).
  - **10 Catatan Lore** (7 catatan nama warga + 3 catatan intrik: *Order Requisition Bram*, *Hunter Dispatch Morvane*, *Dosing Table Elara E.R.*).
  - **Destructible Corridor Props + Magnetic Orbs**: Lilin/guci gotik di sepanjang lorong bisa ditebas sambil berlari dan otomatis menarik koin/heart ke Kael.

---

## 7. Daftar Perbaikan & Pengembangan Mendatang (Improvement Checklist)

### A. Prioritas Utama — Perbaikan Desain **Lord Malgoth** (Visual + Arena + Bossfight)
- [x] **Redesign Visual Sprite & Portrait (`assets/sprites/final_boss_root_overlord.png`, `assets/sprites/character_dialogue_portraits.png`)**:
  - Ganti konsep "raksasa botak perut telanjang" menjadi **Gothic Root-Gorged Sovereign / Dark Usurper** (jubah/zirah kerajaan rusak yang dililit akar berduri & mahkota retak menyatu dengan tanduk kayu, wajah mengerikan/bertopeng separuh kayu, serta rongga dada/perut yang terbuka oleh akar bercahaya bukan sekadar pusar beranting) agar setara kualitas & tone gotiknya dengan Morvane, Vespera, dan Warden Bramble-Husk.
  - Perbaiki *frame* spritesheet agar tidak ada *edge-bleed* / potongan objek di tepi kiri sel (terlihat di baris 2 kolom 2 dan kolom 4).
- [x] **Desain Ulang Arena `throne` (`data/castle_rooms.json`)**:
  - Ruang `throne` saat ini hanya kotak datar kosong (`40x12`). Tambahkan platform one-way (`=`) di kiri/kanan untuk manuver menghindari *Root Sweep* & *Belly Crush*, prop **Takhta Berakar**, dan visual **Kepompong Lira** di latar belakang agar emosi pertarungan terasa.
- [x] **Upgrade Mekanik & Telegraph (`scripts/final_boss_root_overlord.gd`)**:
  - Tambahkan **telegraph flash Putih (bisa di-Riposte) & Merah (unblockable/Backdash)** seperti yang sudah ada di `scripts/story_boss.gd`.
  - Tambahkan reaksi **Pendant Sear** (menghancurkan perisai/node akar), **Pendant Ward** (menahan serangan *Swallow* di Fase 2), **Pendant Lantern** (menyingkap jantung asli), dan **apply_freeze()** untuk *Ice Spear*.
  - Implementasikan **Fase 3 (`Hollow Throne`)**: arena berubah lebih sempit/berbahaya dan Kael bisa memanggil ke-14 nama warga untuk men-*stagger* Malgoth.

### B. Desain Level, Puzzle & World Systems (`data/castle_rooms.json`, `scripts/main_game.gd`, `scripts/save_point.gd`)
- [x] **Implementasikan entity `chase` & `puzzle_sequence`**: di `scripts/main_game.gd` (`_spawn_entities`), tipe `chase` (`veins_chase_1`, `veins_chase_2` — *The Cull Line*) dan `puzzle_sequence` (`vat_order` urutan tong merah-hijau-biru di `vat_hall`) sudah ada di JSON tetapi belum di-spawn/dijalankan.
- [x] **Perbaiki `vein_current` (`scripts/main_game.gd`)**: ubah dari dorongan satu kali saat `body_entered` menjadi dorongan kontinu selama Kael berada di dalam area arus.
- [x] **Save/Load Permanen ke Disk (`scripts/save_point.gd`, `scripts/story_state.gd`)**: simpan state run (`potions_drunk`, `red_hp`, `notes_collected`, `bosses_defeated`, `flags`, posisi ruangan) ke `user://save.json` dan tambahkan tombol *Continue* di Title Screen.
- [ ] **Jebakan & Variasi Ruangan**: manfaatkan tile guillotine/pendulum di `tileset_03_catacombs_clocktower.png` dan flora karnivora di `tileset_04_overgrown_root_sanctum.png` sebagai *hazard* aktif, serta tambah jalur rahasia berbasis *Double Jump* / *Plunge Strike*.

### C. Cerita, Pilihan Moral & Sub-Boss (`data/world_lore_dialogues.json`, `scripts/story_boss.gd`, `scripts/main_game.gd`)
- [x] **Perkuat Motivasi & Ideologi Antagonis (Terutama Malgoth)**: jangan jadikan Malgoth sekadar monster lapar satu dimensi; tegaskan visinya sebagai mantan bendahara yang mengubah paceklik menjadi "lumbung manusia" (*"sebagian dimakan agar sisanya kenyang"*), sehingga bentrok ideologi dengan Kael terasa berat.
- [ ] **Hadirkan Lira Secara Aktif via Gema Liontin**: buat suara/senandung Lira merespons jumlah `potions_drunk` di tiap zona (jika Kael bersih, Lira lemah namun jernih; jika Kael kecanduan *Sap Hunger*, suara Lira ikut berubah dan memudar).
- [ ] **Perdalam Dilema Moral Ratu Valdoria**: eksplorasi rasa bersalah Ratu karena menandatangani Statuta Karantina Tahun 31 sebelum dikhianati Malgoth, agar pilihan *PLANT vs BURN vs HARVEST* benar-benar menguji pemain.
- [ ] **Show, Don't Tell Sebelum Konfrontasi**: sebar petunjuk fisik lebih awal (mis. tas obat berinisial `E.R.` milik Elara atau reaksi gemetar terhadap botol merah) sebelum adegan pengakuan besar di `approach`.
- [ ] **Prolog Playable 1 Menit & Penyeragaman Bahasa**: jadikan adegan rumah bersama Lira dapat dimainkan singkat sebelum api membakar desa, serta seragamkan bahasa UI & dialog (penuh Indonesia gotik puitis atau Inggris sastra penuh).
- [x] **Pertarungan Nyata untuk `wave_defense` (`alcove_siege` di `throat_3`)**: ubah dari langsung memicu dialog `siege_intro` → `siege_choice` menjadi pertempuran 3 gelombang nyata menjaga Bram vs Aldric di dua sisi ruangan.
- [ ] **Mekanik Khas Sub-Boss Sesuai `mechanics_v2.json`**:
  - **Warden Bramble-Husk**: berlutut di 10% HP untuk pilihan ampuni/habisi di tengah arena (bukan setelah `[J] FINISH!`).
  - **Lady Vespera**: urutan pecah tong sesuai resep dan mekanik menyedot `red_hp` jika `potions_drunk >= 5`.
  - **Arch-Inquisitor Morvane**: Fase 2 klon bertopeng (*mirror masks*) dan Fase 3 membakar halaman buku besar yang harus diselamatkan.
  - **Cage Rescue (`distillery`)**: event penyelamatan real-time untuk sekutu yang tertawan di atas tong alkimia.

### D. Karakter, Skill, Pendant & Perks (`scripts/player.gd`, `scripts/story_state.gd`)
- [x] **Lengkapi Ability Liontin**: implementasikan **Pendant Lantern** (25% charge — membuka segel/menyingkap dinding rahasia & nama asli *Gift Bottle*) dan **Pendant Ward** (50% charge — menyerap 1 serangan & memantulkan *shockwave*).
- [x] **Aktifkan 14 Perk Nama Warga (`data/mechanics_v2.json`)**: aktifkan efek pasif tiap nama yang disetor ke Elara (mis. *Galen* = bertahan 1 HP sekali per ruangan, *Bima* = indikator serangan musuh elit, *Teo* = *stagger* gratis per bos).
- [x] **Perbaiki Konsistensi `max_hp` (`scripts/player.gd`)**: ubah `heal_hp()` dan `use_leaf()` agar memakai `StoryState.get_effective_max_hp(...)` seperti `use_potion()`, bukan `TIER_STATS[current_tier]["max_hp"]`.
- [ ] **Ekspansi Skill & Senjata**: pertimbangkan *Wall Slide / Wall Jump* untuk menara vertikal dan senjata ke-3 / sub-weapon (mis. *Cross* atau *Holy Whip*).

### E. Enemy Roster & Sistem Kombat (`scripts/enemy_minion.gd`, `scripts/new_enemy.gd`)
- [x] **Beri AI Unik untuk 15 Musuh v2**: saat ini di `scripts/main_game.gd` (`v2_new_map`), 15 jenis musuh baru (`BARK_SENTRY`, `VAT_LEECH`, `CHOIR_WRAITH`, `SEED_EATER`, `ORDER_CROSSBOW`, `STONE_HANDMAIDEN`, dll.) masih di-mapping ke 6 kelas lama di `NewEnemy` dengan perbedaan `modulate` warna. Buat behavior unik masing-masing (mis. `VAT_LEECH` menempel & menguras HP jadi `red_hp`, `CHOIR_WRAITH` stun sinkronisasi 3 serangkai, `ORDER_CROSSBOW` laser telegraph yang bisa di-*riposte*).
- [x] **Sistem `kin` & Stagger Bar**: tambahkan flag `kin: true` (musuh akar yang rentan terhadap `Pendant Sear` dan berubah *aggro*-nya berdasarkan charge) serta *stagger gauge* di semua musuh/bos.

### F. Arsitektur Components & UI/HUD (`scripts/game_hud.gd`, `scripts/main_game.gd`)
- [ ] **Refactor Component-Based**: pecah `scripts/main_game.gd` (1.400+ baris) menjadi modul/komponen terpisah (`HealthComponent`, `HurtboxComponent`, `StatusEffectComponent`, `RoomBuilder`, `MusicManager`, `SaveManager`) agar status seperti *Freeze*, *Root Snare*, dan *Stagger* seragam di Player, Minion, dan Boss.
- [x] **Upgrade `GameHUD` & Pause Menu**:
  - Tambahkan segmen merah **Sap Hunger** yang tumbuh dari sisi kanan `HpBar` beserta animasi detak jantung saat status *Gorged/Hollow*.
  - Tambahkan **Pause Menu / Codex** untuk melihat *Debt List* (daftar nama warga dari potion yang terminum), daftar *14 Name Perks*, *Bestiary* musuh, dan kontrol/skill aktif.
