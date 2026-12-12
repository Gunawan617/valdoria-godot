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

## 6. Ide Pengembangan Alur Berikutnya (Untuk Dikembangkan)
Beberapa celah cerita yang sudah disiapkan bibitnya dan siap diperluas:
1. **Mini-Boss Opsional (`Tax Wraith` & `Tax Behemoth`)**: Dialognya sudah pernah disiapkan; bisa dijadikan boss sampingan penjaga bahan `Wraith Bone` dan `Behemoth Plate` agar cerita penagihan gandum Kael makin terasa.
2. **Sisi Kelam Ratu Valdoria**: Statuta Wabah Tahun 31 yang ditandatangani sang Ratu bisa dibuatkan kilas balik ke-4 (*Memory IV*) di `The Queen's Memory` agar dilema Kael terhadap Ratu makin tajam.
3. **Aliansi Sementara dengan Vespera**: Karena Vespera adalah adik Malgoth yang ingin kakaknya mati, bisa ditambah pilihan bersekutu sementara atau membiarkannya hidup untuk membuka jalan rahasia ke `Heart`.
4. **Konfrontasi Langsung dengan Aldric**: Setelah mendapat halaman buku besar dari Morvane, pemain bisa kembali ke `Camp` untuk menghadapkan halaman itu langsung ke wajah Aldric sebelum memilih memaafkan atau membongkarnya.
