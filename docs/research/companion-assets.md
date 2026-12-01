# Desktop companion art: WoW-looking fish and backdrops outside the client

Date: 2026-12-01 · Status: research

## Summary

- **There are three honest routes, and they are not equal.** Route A is our own art. Route B is Blizzard's official API media. Route C reads the owner's own install at runtime. Only A is clean everywhere. B is the only one Blizzard licenses in writing. C is what every fan tool does, but no Blizzard text authorises it (§2). **V** quotes, **I** reading
- **Read literally, the EULA does not permit route C.** It bars "any unauthorized process or software that ... reads ... information generated or stored by the Platform", and "Platform" includes each Game and its installed components. It also bars copies, derivative works and "any work based on the Platform". Blizzard keeps the discretion to "allow ... certain third-party user interfaces" but publishes no list [S15]. The fan tools' line "your own install; game files not included" is a custom, not a permission [S7][S3]. So C is the owner's decision: opt-in on his own machine, and kept out of public releases (§10). **V/I**
- **Reading the Forever install is technically ordinary CASC.** `.build.info` has one row: product `wowf`, version 1.60.1.71139. `_forever_/.flavor.info` names `wowf` [S24]. wow.export names `wowf` since 0.2.20 (2026-11-02). CascLib and TACTSharp pick the product from `.build.info` generically. No library was run here (§3). **V**
- **A read-only probe of the owner's install worked while `Wow.exe` was running.** It was my own script, and no game data was written to disk. All 25 sampled fileIDs are in Forever's root. The fish icons are local 64×64 DXT BLPs, the Darkspear Islands and Zephras Isle loading screens are local 2992×1684 BLPs, and the sea-life models are local chunked M2s. The catches:
  - The vanilla loading screens and Frenzy's skin are on disk only in their base resolution (512×512 and 256×256). Their larger variants are not.
  - The Drowned City screen is encrypted.
  - So a reader must pick the right root entry and fall back file by file (§3.4). **V**
- **Licences decide what we may reuse in a public MIT repo.** MIT: CascLib, wow.export, TACTSharp, BLPSharp, DBCD, wow.tools.local, three.js. Apache-2.0/MIT: cascette-rs, warcraft-rs. GPL-3.0: WoW Model Viewer, TACT.Net. **No licence, so reference only:** WebWowViewerCpp, CASCExplorer, WoW-Tools/CascLib, WoWFormatLib, wow-model-viewer [S9][S23]. **V**
- **BLP is the easy part.** WoW's BLP2 textures are palettised, DXT1/3/5 or BGRA. wow.export, Pillow and BLPSharp all decode them (§4). **V**
- **3D is the expensive part, and has one MIT path.** wow.export is the only MIT, Forever-aware M2 loader, renderer and glTF exporter found. Its core is M2Loader (888 lines), M2RendererGL (1,952) and GLTFWriter (1,493). WoW Model Viewer is a GPL application, WebWowViewerCpp has no licence, and warcraft-rs stops at the MPQ era (§5). **V/I**
- **Icons do not swim.** Item icons are square inventory art, and an icon tank "read[s] as an inventory grid". The API's creature images are JPEG portraits without alpha, and Forever-only displays 149177 and 143514 return 403. WoW-looking *swimming* fish outside the client therefore need M2 models from the install, or our own art (§6, §8). **V/I**
- **The API route has a written licence, with strings attached.** Its terms let a registered Application "distribute the Data to end users for their personal use". The key must stay confidential. Other conditions: no premiums, Blizzard credited as the source, no Blizzard marks in the title, and data refreshed within 30 days. Its own no-data-mining clause also rules out mixing it with route C. No Forever namespace is documented, though the render CDN answers a `forever-us` prefix (§6). **V**
- **"Affiliated with the game" can only mean paired with the addon.** The companion shows the addon's tank, drawn from the same display, item and file IDs. It must say it is not affiliated with or endorsed by Blizzard, as WoW Model Viewer and wow.export do [S7][S3][S17]. **V/I**
- **The fallback art exists, and the repo rules allow it.** Our own art in Blizzard's palette is allowed (`AGENTS.md:35-38`). CC0 bases exist: Kenney's 2D Fish Pack (120 assets) and Quaternius's rigged 3D fish with a swim animation [S21][S22]. Redrawing Blizzard's icons would be a derivative work, so "WoW-like" means palette and style, never copies (§9). **V**
- **Recommendation (§10):** public releases ship the companion complete with original art. If the owner accepts route C for his own machine, a local module kept out of the public repo adds a "use art from my WoW install" mode. It reads only allow-listed fileIDs, starting with Forever's 2992×1684 backdrops and the icons, then 3D through wow.export's MIT code. Carry the model and texture fileIDs in our data, so it needs no listfile, no runtime DB2 parsing and no CDN. **I**

## How to read this

- **V** VERIFIED: read in a primary source (licence file, source line, official page) or observed by a probe on 2026-12-01. **L** LEAD: a secondary or self-reported claim. **I** INFERRED: my reasoning. None of this is the repo's `client-verified` tier (`AGENTS.md:23-27`).
- `[Sn]` points to Sources. For a repository at a pinned commit, `path:line` is relative to that commit. `SC/` is `/home/corey/.cache/azeroth-aquarium-scratch/companion-assets/`, which holds every fetched page and file cited here. `INST/` is `/mnt/c/Program Files (x86)/World of Warcraft/`.
- Nothing here is legal advice. Where the text is Blizzard's, it is quoted; the reading of it is tagged **I**.

## 1. What the companion must show, and the rules around it

**The ask.** The owner, verbatim: "will we be able to design a virtual tank mod so that 1) the tank can run on a second screen while playing wow and 2) as a screensaver .exe or actual screensaver like there was for insaniquarium?" He added: "for option 1) it would be a second screen actually affiliated with the game too". Insaniquarium's screensaver rotated the owned backdrops (`docs/research/insaniquarium-virtual-tank.md:274-275`), and screensaver idle play may now feed progression within caps (`docs/design/owner-forks.md:162-176`). So one renderer serves both the second screen and the screensaver, and it must show the same fish and backdrops the player owns. **V/I**

**What the companion can know.** An addon can only write data, never pixels: residents become display IDs, item IDs and fileIDs in SavedVariables, which reach disk only on reload or logout (`docs/research/README.md:17`, **L**). The in-game tank draws creatures by display ID and icons by fileID (`docs/research/wow-assets.md` §2-3). So the companion must turn the same IDs into images on its own, and "affiliated" means it is paired with the addon, never with Blizzard. **I**

| Rule | Source | What it means here |
|---|---|---|
| Never extract Blizzard art into the repo | `AGENTS.md:39-41` | Releases must be complete with **zero** Blizzard files |
| Our own art only where the client has nothing, in Blizzard's palette | `AGENTS.md:35-38` | Original art is legitimate, styled like the game |
| Use WoW or WoW-like assets | `docs/design/brief.md:24` | Either route satisfies the brief |
| In-game look: 3D creature models plus exact item icons | `docs/design/owner-forks.md:24-30` | Parity means models, not just icons |
| Public MIT repo | `docs/design/brief.md` (`#decided-public-repo-2026-12-01`) | GPL or unlicensed code cannot be copied in |
| No memory reading, injection or gameplay automation | task rules; EULA "Cheating" [S15] | The companion reads files only, and never touches `Wow.exe` |

## 2. What Blizzard's texts allow

| Text | Quote | Bearing |
|---|---|---|
| EULA, definition of "Platform" [S15] (`SC/dl/eula.txt:10`) | "(3) each of the Games, ... and (5) all features and components of each of them, whether installed or used on a computer" | The installed game data counts as the Platform |
| EULA, Grant of License [S15] (`:37`) | "may use the Platform for your personal and non-commercial entertainment purposes only" | Any route stays free and personal |
| EULA §1.C, Derivative Works [S15] (`:50`) | "Copy or reproduce ... or create derivative works based on or related to the Platform" | Copying icons or models out of the client is a copy |
| EULA §1.C, Cheating: hacks [S15] (`:54`) | "accessing or modifying the software of the Platform in any manner not expressly authorized by Blizzard" | Reading game files is arguably "accessing" |
| EULA §1.C.vi, Data Mining [S15] (`:59`) | "Use any unauthorized process or software that intercepts, collects, reads, or “mines” information generated or stored by the Platform; provided, however, that Blizzard may, at its sole and absolute discretion, allow the use of certain third-party user interfaces." | The clause that most directly covers a CASC reader |
| EULA §1.C, Unauthorized Connections [S15] (`:62`) | "any connection using third-party programs or tools not expressly authorized by Blizzard" | Downloading from Blizzard's CDN with a third-party tool is a second, separate risk |
| EULA, Blizzard's Ownership, last item [S15] (`:125`) | "you will not create any work based on the Platform, except as expressly set forth in this Agreement or otherwise by Blizzard in certain contest rules, Blizzard’s Fan Policies, or addenda" | Redrawn copies of Blizzard art are covered too |
| Legal FAQ, fansite licence [S16] (`SC/dl/faq.txt:21`) | "license to use and display, for home, noncommercial and personal use only, one copy of any material and/or software that you may download from this site" | Covers files from blizzard.com, **not** client files; it also forbids transfer and modification |
| API Terms, licence [S17] (`SC/dl/apitos.txt:13`) | "(3) distribute the Data to end users for their personal use via Your Application" | The only express grant to show Blizzard content in our app |
| API media guide [S18] | "we strongly encourage you to store copies of these resources on your own servers or other storage locations rather than linking directly to Blizzard resources" | Caching API icons is invited, under the 30-day rule below |

**Reading (I).** The letter of the EULA covers route C: a companion that reads CASC is "software that ... reads ... information ... stored by the Platform", and copying textures out of it is a copy. Blizzard's carve-out is discretionary and unpublished. Whole communities nonetheless run such tools openly (§7), and I found no source either way on enforcement against read-only asset viewers, so this document claims neither that it is safe nor that it is pursued. Route B is licensed but conditional. Route A needs no permission.

## 3. Route C: reading the owner's own install

### 3.1 What is on disk

- `INST/.build.info` has a single data row: Active 1, Build Key `7a16decda3672d84db0d34d0784fda98`, CDN Key `3c3def2b9b626e766a04acde614eb5f4`, CDN Path `tpr/wow`, Version `1.60.1.71139`, Product `wowf` [S24]. **V**
- `INST/_forever_/.flavor.info` reads `Product Flavor!STRING:0` / `wowf` [S24]. **V**
- `INST/Data/` holds the shared storage: `config`, `data` (16 `.idx` buckets and `data.000`…; 160 entries, about 51 GB), `indices`, plus per-product folders `wow`, `wow_beta`, `wow_classic`, `wow_classic_era` and `wowf`. Only `wowf` is active in `.build.info` [S24]. **V**
- So the client is a standard Battle.net CASC install, and any reader that takes a product code and a base folder applies. **I**

### 3.2 CASC/TACT readers

Licence, stars and last push are from the GitHub API on 2026-12-01 [S9]. "Forever" grades: **named** (the code lists `wowf`); **generic** (the code selects any product from `.build.info`, so `wowf` should load, but it was not run here); **unknown**. Cells are **V** (read in the cited file or API) unless tagged.

| Library | Language | Licence | Maturity | Forever | Notes |
|---|---|---|---|---|---|
| CascLib [S1] | C/C++ (DLL or static) | MIT (`LICENSE`) | Since 2014; 506★; pushed 2026-10-25 | **Generic.** It takes the active `.build.info` row whose `Product` matches the caller's code name, or else the first active row (`src/CascFiles.cpp:634-718`). It picks the root handler by file signature, not by product (`src/CascOpenStorage.cpp:938-975`) | Its source comments show the product code passed along with the path (`src/CascOpenStorage.cpp:1405,1543`). WebWowViewerCpp uses it as a submodule [S6] |
| wow.export [S2] | JavaScript app (Bun, NW.js) | MIT (`LICENSE`, `package.json`) | Since 2019; 607★; 0.2.21 on 2026-11-06 | **Named:** `{ product: 'wowf', title: 'World of Warcraft Forever', tag: 'Forever' }` (`src/js/constants.js:126`). 0.2.20 "Added support for World of Warcraft: Forever"; 0.2.21 "Fixed issue with CDN fallback for local builds for wowf" (`CHANGELOG.md:1-5`) | An application, not a library. Its local loader keeps only known products (`src/js/casc/casc-source-local.js:48-49`), and fetches a file from a CDN when it is not stored locally (`:335-340`) |
| TACTSharp [S4] | C# (.NET 10/11) | MIT | Since 2024-12; `0.3.0-alpha`; its README lists "Stabilize and lock-in API usage" as a 1.0 TODO | **Generic:** it maps each `.build.info` product to a folder through `.flavor.info` (`TACTSharp/BuildInfo.cs:27-35,66-72`), and the CLI takes `-p <product>` (`README.md`) | Memory-mapped, built for low RAM (`README.md`). wow.tools.local builds on it (`wow.tools.local.csproj:139`) [S8] |
| cascette-rs [S10] | Rust (compiles to WASM) | Apache-2.0 or MIT | 23★; "Under active development"; CLI tools "planned" | **Unknown** | Lists "Local CASC storage (IDX/KMT indices, data archives, shared memory IPC)" |
| TACT.Net | C# | GPL-3.0 | 14★; pushed 2024-10 | Unknown | GPL: reference only [S9] |
| CASCExplorer, WoW-Tools/CascLib | C# | **none** | 445★ / 48★ | Unknown | No licence: "no one may reproduce, distribute, or create derivative works" [S23] |
| wow-casc-dbc | Node | MIT | 7★ | Takes a product code | Reads from Blizzard's CDN, not a local install (README) [S9], so it falls under the connection risk in §2 |
| wow.tools.local [S8] | C# local web app | MIT | 222★; 0.10.0 on 2026-11-29 | Knows Forever: "Added WoW Forever (Retail) to downloadable hotfix list" (`CHANGELOG.md:7`) | Needs "at least ~4-5GB of free RAM" (`README.md:5`): far too heavy to run beside the client |

### 3.3 What a reader alone does not give us

- **Names and tables.** Tools resolve names through a community listfile; WoW Model Viewer downloads "about 150 MB" of it (`readme.md:34`) [S7]. Creature skins live in DB2 tables, decoded with WoWDBDefs definitions, which cover build 1.60.1.71139 for CreatureDisplayInfo, CreatureModelData, ItemSparse and LoadingScreens (`definitions/CreatureDisplayInfo.dbd:793`, `CreatureModelData.dbd:945`, `ItemSparse.dbd:2765`, `LoadingScreens.dbd:182`) [S5]. The definitions are CC BY-SA 4.0 and the code BSD-3-Clause (`LICENSE.md:5-19`). DBCD is an MIT C# DB2 reader [S9]. **V**
- **We can skip all three.** `wow-assets.md` already traces the fileIDs we use to the 71139 tables. The same CSVs give each display's model and skins: display 245 → CreatureModelData 76 → model fileID 124004 (`Frenzy.m2`), skin 124005, scale 1.25; display 149177 → model 4035893, skin 4036745 (`SC/../wow-assets/dl/CreatureDisplayInfo_71139.csv`, `CreatureModelData_71139.csv`). If the addon's data carries these IDs, the companion reads files by fileID alone: no listfile, no DB2 parser and no CC BY-SA definitions at runtime. **V** data, **I** design
- **No CDN.** wow.export's local mode quietly downloads missing files (`casc-source-local.js:335-340`) [S2]. A companion should read the local install only, and show a placeholder when a file is absent (the §2 connection clause). **V/I**
- **Beside a running client.** Read access works while `Wow.exe` holds the storage open (§3.4). The lookup tables are large, though: the encoding table alone is 141.6 MB and the root 50.5 MB, and even my lazy probe peaked at 191 MB. So the companion should decode once per build into its own cache, keyed by the `.build.info` Version, close the storage, and leave it alone until the next patch. That is unlike full loaders such as wow.tools.local. **V** sizes, **I** design

### 3.4 Local probe on the owner's install

**Method.** `SC/tools/casc_probe.py` is about 200 lines of my own Python, modelled on CascLib's structures (`src/CascStructs.h`, `src/CascIndexFiles.cpp:350-454`, `src/CascRootFile_WoW.cpp:40-60,261-367`, `src/common/RootHandler.h:20`) [S1]. It reads `.build.info` and the build config, the needed `.idx` buckets, the parts of the encoding table it needs, the root, and the first frame of each target file. Decoded bytes are parsed for headers in memory and discarded; the only output is text (`SC/probe-out.txt`, `probe-out2.txt`, `probe-out3.txt`, `probe-rss.txt`) [S25]. `tasklist.exe` showed `Wow.exe` running (PID 72736) before and after. A targeted run took about 3 s and the full-root scan under 30 s, with a peak of 191 MB RSS (measured on a targeted run). **V**

**Storage facts.** Build config `build-name = WOW-71139patch1.60.1_Retail`, `build-uid = wowf`. The encoding table is 141,588,179 bytes in 7 BLTE frames, with 20,649 CKey pages of 4 KB. The root starts `TSFM`, is version 2, and lists 2,433,307 files (231,047 with name hashes) in 50,530,129 bytes. CascLib's root parser accepts this version (`src/CascRootFile_WoW.cpp:183,274-288`) [S1]. All 25 targets resolve in the root for enUS. **V**

| fileID | What (names from `wow-assets.md`) | Result on 2026-12-01 |
|---|---|---|
| 133887, 133889 | `INV_Misc_Fish_01`, `_03` | Local; BLP2 64×64 DXT1, 17 mip levels |
| 237319, 970852 | `INV_Misc_Fish_68` (Whimsyfin), worm lure | Local; BLP2 64×64 DXT5 |
| 4777763 | `INV_MagicalFishPet` (Fish Bowl) | Local; BLP2 64×64 DXT1 |
| 8423398, 7950679 | Darkspear Islands and Zephras Isle loading screens (Forever) | Local; BLP2 **2992×1684** DXT5, no mips, 5,039,700 bytes |
| 3008537 | Nazjatar loading screen (retail, "Listed") | Local; BLP2 2992×1684 DXT5 |
| 4723316 | Dragonflight fishing profession art | Local; BLP2 1024×1024 DXT5 |
| 7963741 | The Drowned City loading screen (Forever) | Local but **encrypted**: a BLTE `E` frame, and its root entry carries the Encrypted flag 0x08000000 (`CascLib.h:131`) |
| 131823, 131834, 131872 | Blackfathom Deeps, Deeprun Tram, Sunken Temple screens (vanilla) | Base variant local: BLP2 **512×512** DXT1. The larger variant (2,797,388 bytes, flag 0x1) is **not local** |
| 397151 | Throne of the Tides loading screen | Base variant local: BLP2 1024×1024 DXT5. The larger variant is **not local** |
| 123947, 124004, 915392, 125837 | `Fish.m2`, `Frenzy.m2`, `FishPiranha01.m2`, `SeaTurtle.M2` | Local; chunked M2: `MD21` wrapping `MD20` version 272 |
| 4035893, 1570694 | `fishpterois.m2`, `manaray.m2` | Local; `MD21`/`MD20` version 274 |
| 4036745, 1570713 | Their skins | Local; BLP2 512×512 DXT5 |
| 124005 | Frenzy's blue skin (display 245) | Base variant local: BLP2 256×256 DXT3. The larger variant (1,399,300 bytes, flag 0x1) is **not local** |
| 571916, 377247 | `Goldfish.M2`, Seahorse (no Forever table references them) | Local; `MD21`/`MD20` version 274 |

**One file, several entries.** My first run kept the first enUS root entry it met. For five files that entry was a larger variant missing from disk, so I first misreported them as absent. A full scan (`SC/probe-out3.txt`) shows each of the four loading screens with four entries:
- one with content-flag bit 0x1, the larger variant, not local;
- a zhCN (0x40) and a zhTW (0x100) variant, not local;
- a base entry for the install's locale mask (0x173f6), local.

Frenzy's skin has two entries: the 0x1 variant (not local) and the base (local).

CascLib and wow.export do not name bit 0x1 (`CascLib.h:122-135`; `src/js/casc/content-flags.js`). The community TACT page calls it "HighResTexture" [S26], so the high-resolution reading is **L**. wow.export picks an entry by locale and skips LowViolence (`src/js/casc/casc-source.js:86-95`) [S2]. A companion must also prefer the variant that is actually on disk. **V** scan

**What this proves, and what it does not.** It proves the storage layout, the presence and format of these files, and shared read access beside the running client. It does not prove that CascLib, TACTSharp or wow.export open `wowf`, because none was run. A failure of my parser would have proved nothing about them either. **V/I**

**Implications.**
- A local-only reader cannot assume that every variant is present. High-resolution variants were missing here, and some files are encrypted. The root flags mark encrypted files and the larger variants before any read, and the local indices say which data is on disk. Each image therefore needs a fallback to original art. **V** facts, **I** design
- The vanilla screens exist locally only at 512×512, which is too small for a second-screen backdrop. Forever's own 2992×1684 screens are the usable ones. **V** sizes, **I** fit
- The `wow-assets.md` §3.2 "presence UNKNOWN" for the goldfish and seahorse models is now answered for this install: both files are present (**V**). Whether the client can skin them is still unknown.

## 4. BLP decoding

Cells are **V** (read in the cited file or page) unless tagged.

| Decoder | Language | Licence | What it decodes | Notes |
|---|---|---|---|---|
| wow.export `blp.js` [S2] | JavaScript | MIT | Encoding 1 palettised, 2 DXT1/DXT3/DXT5 (chosen from alpha depth and alpha encoding), 3 BGRA (`src/js/casc/blp.js:10-14,58-60,131-134,329`) | No JPEG branch at all; outputs PNG or WebP (`:125,157`) |
| Pillow `BlpImagePlugin` [S13] | Python | MIT-CMU | "Pillow supports reading JPEG Compressed or raw BLP1 images, and all types of BLP2 images." | Also writes BLP |
| BLPSharp, formerly SereniaBLPLib [S12] | C# (NuGet) | MIT | DXT through TinyBCSharp; "support for BLPs containing JPEG-encoded data was removed" | wow.tools.local uses it (`wow.tools.local.csproj:129`) [S8] |
| `wow-blp` in warcraft-rs [S11] | Rust | Apache-2.0/MIT | "Compressed texture format with DXT and palette support" | |
| Pinta365/blp | TypeScript | MIT | Reading and converting BLP (repository description) | 5★ [S9] |

- A DXT decoder is a few hundred lines in any of these (`blp.js` is 525 lines including palette, BGRA and mipmaps). The cost of 2D is policy, not code. **V/I**
- **Sizes on this install (§3.4).** The fish icons are 64×64 DXT1/DXT5, which is tiny on a second screen, so they work as labels, not as swimmers. Forever's loading screens are 2992×1684 DXT5, a 16:9 image larger than 1440p; on a 4K screen it would be upscaled about 1.28×. The local vanilla screens are 512×512. The creature skins sampled are 256×256 to 512×512. **V** sizes, **I** fit

## 5. M2 creature models

### 5.1 What one swimming fish needs

1. The model file by fileID (for example `Frenzy.m2` 124004), plus its external skin-profile and animation files.
2. The display's replaceable skin textures. wow.export maps each display ID to `ModelID` and `TextureVariationFileDataID` (`src/js/db/caches/DBCreatures.js:37-38`) [S2]; our data could carry them instead (§3.3).
3. Skeletal animation (a swim loop), blend modes and texture animation. wow.export's renderer holds up to 256 bone matrices and an animation clock (`src/js/3D/renderers/M2RendererGL.js:48-49,352-357`) [S2].
4. A renderer: WebGL in a web-tech companion, or glTF handed to a general engine.

### 5.2 Open-source code that renders M2

Cells are **V** (read in the cited file or API) unless tagged.

| Project | Licence | Forever | What we could use | Fit |
|---|---|---|---|---|
| wow.export [S2] | MIT | Named | `M2Loader.js` (888 lines), `M2RendererGL.js` (1,952), `GLTFWriter.js` (1,493, with bones and animations: `:111-163`), M2 shaders. A Creatures tab exports NPCs "with both custom and character models" since 0.2.14 (`CHANGELOG.md:73-74`); GLB export since 0.2.3-0.2.4 (`CHANGELOG.md:267-272`) | **The only MIT path found.** Either vendor the loader and renderer (keeping the MIT notice), or bake each fish to glTF once per build and draw it with three.js (MIT [S9]) |
| WebWowViewerCpp [S6] | **None** (the tree holds only third-party licences) | Unknown | Nothing: unlicensed. Its README's web viewer "runs on https://wow.tools/mv/" (`README.md:10`), which now returns 404 [S19]; wow.tools.local calls wow.tools "long defunct" (`README.md:2`) [S8] | Reference only |
| WoW Model Viewer 1.1 [S7] | GPL-3.0 | **Not named**: an unknown product code becomes `Unknown` (`Source/core/ClientProfile.h:62-73`) | A Windows application (Qt, wxWidgets, an embedded Unity renderer), not a library (`readme.md:3-7,106-136,146`) | Not embeddable in an MIT companion |
| warcraft-rs [S11] | Apache-2.0/MIT | No | Its version table covers 1.12.1 to 5.4.8 only | Forever's sea-life models are chunked `MD21` files (§3.4), so the MPQ-era parser does not apply. **V** format, **I** fit |
| wow-model-viewer (npm) [S14] | **None** | — | Wraps Wowhead's minified viewer and pulls data through a CORS-bypass proxy to `wow.zamimg.com` (`README.md:6-16,42-57`) | **Avoid:** third-party-hosted Blizzard data, not the user's install |

**Effort (I).** Porting the M2 subset (about 2,800 lines of loader and renderer plus shaders) and wiring skins, a swim loop and a camera is weeks, not days. Particles (bubbles) and per-patch format drift come on top. Baking to glTF moves the complexity to a first-run step but keeps the same dependency on wow.export's code.

## 6. Route B: Blizzard's official API media

- **What exists.** The WoW Classic Game Data API documents `/data/wow/media/item/{itemId}` and `/data/wow/media/creature-display/{creatureDisplayId}` [S18]. A media document returns asset URLs such as `https://render-us.worldofwarcraft.com/icons/56/inv_sword_39.jpg` [S18]. **V**
- **Namespaces.** The Classic namespaces guide lists only Classic Era (`static-classic1x`), Mists of Pandaria Classic (`static-classic`) and Burning Crusade Classic Anniversary (`static-classicann`). There is no Forever namespace [S18]. **V**
- **Probes (HEAD requests, 2026-12-01) [S19]:**

| URL on `render.worldofwarcraft.com` | Result |
|---|---|
| `/us/icons/56/inv_misc_fish_01.jpg`; `/classic-us/…`; `/forever-us/…`; `/forever-eu/…` | 200 `image/jpeg` |
| `/us/icons/56/inv_misc_fish_68.jpg` (Whimsyfin's icon) | 200 |
| `/bogus-us/icons/56/inv_misc_fish_01.jpg`; `/zzz/…`; a made-up icon name | 403 (so neither the prefix nor the name is a wildcard) |
| `/us/npcs/zoom/creature-display-4878.jpg`; `/classic1x-us/…-4878`; `/forever-us/…-4878`; `/us/…-245` | 200 |
| `…/creature-display-149177.jpg` (lionfish) and `-143514` (piranha), each tried in `us`, `classic1x-us` and `forever-us` | 403 |

- **Reading (I).** The `forever-us` prefix suggests that Forever data is published somewhere, but it is undocumented, so building on it is not a sanctioned path. The images are JPEG, so they have no alpha. Icons are 56 px. Forever-only sea life has no render.
- **Conditions [S17].** The Application must be registered (`apitos.txt:13`). "Premium" versions and paid downloads are banned (`:20`). "You shall keep Your API Key confidential, and not share it with any third party" (`:40`), which a downloadable app cannot do unless each user registers their own key or we run a server. Blizzard must be credited "as the source of the Data" without implying endorsement, and the Application "shall not contain any of Blizzard’s trademarks as a part of its title or URL" (`:42`; the marks are listed on [S20]). Data may be kept for 30 days at most (`:56`). **V** quotes, **I** for what a download can do
- **It conflicts with route C.** The API licensee agrees not to "use any other similar methods or tools to gather or extract data ... from Blizzard or any Blizzard game or service" (`:52`). One application should not do both. **V** quote, **I** reading

## 7. How fan tools frame the IP question

- **WoW Model Viewer:** "It is not affiliated with or endorsed by Blizzard Entertainment"; "The viewer reads game data from your own World of Warcraft installation; the game's files are not included." (`readme.md:150-155`) [S7]. **V**
- **wow.export:** "World of Warcraft and related trademarks are registered trademarks of Blizzard Entertainment whom this application is not affiliated with." [S3]. It extracts "from the game client or public CDN servers" (`README.md:5`) [S2]. **V**
- **cascette-rs:** "not affiliated with Blizzard Entertainment. It is an independent implementation based on reverse engineering" (`README.md`, final note) [S10]. **V**
- **The pattern.** Each tool ships code only. It reads the user's own files (or Blizzard's CDN) at run time, disclaims affiliation and names the trademarks. None cites a Blizzard permission, and the EULA's carve-out for "third-party user interfaces" names no tools [S15]. **I**
- **The counter-example.** wow-model-viewer leans on Wowhead's hosted copies, and warns "The gaming data belongs to Wowhead" (`README.md:12`) [S14]. That is a third party's redistribution, so it is a worse footing than reading one's own install. **V/I**

## 8. 2D versus 3D: effort and risk

| Visual | Source | Effort (I) | Running cost (I) | Route | Parity with the in-game tank |
|---|---|---|---|---|---|
| Item icons, as labels, journal entries and toasts | Install BLP (for example 133887 `INV_Misc_Fish_01`), or a 56 px API JPEG | Small: a reader and a BLP decoder | Trivial | C or B | Exact, but icons are not swimmers: they "read as an inventory grid" (`docs/research/competitor-addons.md:192`) |
| Loading-screen backdrops | Install BLP (`docs/research/wow-assets.md:351-356`). Local at 2992×1684: 8423398 Darkspear Islands, 7950679 Zephras Isle. Local only at 512×512: 131823 Blackfathom Deeps, 131834, 131872. Encrypted: 7963741 The Drowned City (§3.4) | Small | One image per scene | C only | The same fileIDs could back the in-game tank (`wow-assets.md:374`, **I**) |
| Creature portraits | API creature-display JPEG | Small | Trivial | B | Partial: no alpha, and Forever-only displays are missing (§6) |
| Swimming 3D fish | Install M2, skins and animations | Large: weeks (§5.2) | One WebGL scene of about 30 models | C only | Exact where the files are local: the same models as the addon's ModelScene |
| Original 2D sprites | Ours, or CC0 bases | Art time | Trivial | A | By species: each species maps to a sprite |
| Original 3D fish | CC0 rigged fish, restyled | Medium | One WebGL scene | A | By body type |

- **Risk by route (I).** A carries no IP risk, and only the risk of looking less like WoW. B carries API-terms compliance work and a Forever data gap. C carries the EULA risk of §2 on the owner's own account, plus breakage risk at each patch (and, for 3D, at each M2 format change). 3D under C multiplies the engineering, not the legal exposure: the reading is the same act.

## 9. Route A: our own art, always shipped

- **The repo already allows it.** "Our own art is allowed only where the client has nothing, and then in Blizzard's palette" (`AGENTS.md:37-38`). Outside the client, nothing Blizzard-made can ship (`:39-41`), so original art is the only art a release can contain. **V/I**
- **What "WoW-like" may mean.** Palette, painterly texture, silhouettes and camera. Never traced or redrawn copies of specific Blizzard icons or models, which would be "work based on the Platform" [S15]. **V/I**
- **CC0 bases to restyle:**
  - Kenney "Fish Pack": "CC0 License", 120 assets, 2D, version 2.0 of 2025-05-14 [S21]. **V**
  - Quaternius "Lowpoly Animated Fish": "CC0 License"; "Each fish only has a swimming animation! But they are rigged so you can easily make your own in Blender. Each model is in FBX, OBJ and Blend format." [S22]. **V**
  - Both are cartoony, so they need restyling to Blizzard's palette before they read as WoW-like. **I**
- **Coverage.** The tank's bodies are few: Forever has about 8 fish-shaped models plus crabs, turtles, murlocs and others (`docs/research/wow-assets.md:82-121`). One original sprite or mesh per body, tinted per species, covers the roster. **I**

## 10. Recommendation

1. **Make the companion art-agnostic.** It renders each resident from the addon's IDs through one lookup, and the default art set is original (route A). Every release is then complete with zero Blizzard files, and the companion works for any player out of the box (`AGENTS.md:39-41`). **I**
2. **Ask the owner two separate questions, because the risk falls on different people.** (a1) May route C run on his own machine? The risk is his account. (a2) May public builds carry it? Then the risk falls on every user who enables it, and on a public repo that would "make available" a tool for "accessing ... the software of the Platform", under the EULA's widest reading (`SC/dl/eula.txt:51,54`) [S15]. I recommend yes to (a1) if he accepts the risk, and no to (a2) for now. That means a local module outside the public repo and releases, behind a setting "Use art from my WoW install" that says it reads his own game files and that Blizzard has not authorised such tools. The module should:
   - Read local files only, with no CDN fallback. Use the reader that matches the companion's stack: CascLib (C/C++), TACTSharp (C#) or wow.export's MIT CASC modules (JavaScript).
   - Read only an allow-list of fileIDs shipped as data: the fish icons, the Forever loading screens, and the M2, skin and texture IDs for our displays (§3.3).
   - Decode into a cache under the user's local app data, keyed by the `.build.info` Version. Never upload, sync, commit or share it.
   - Choose the root entry whose data is on disk (§3.4). When a file is absent or encrypted, fall back per file to the original art. Never fetch the file and never look for keys.
3. **Under route C, do 2D first.** Forever's 2992×1684 loading-screen backdrops and exact icons on labels and toasts cost little and prove the pipeline. Then move to 3D by vendoring wow.export's M2 loader and renderer (MIT, with notices kept), or by baking glTF for three.js. If 3D is likely, this favours a web-tech companion, because the only MIT M2 renderer is JavaScript. **I**
4. **Leave route B out of v1.** It has no Forever namespace, no alpha, a key that cannot be kept confidential in a public download, and a clause that conflicts with route C. Revisit it if Blizzard documents Forever. **I**
5. **Disclaim like the fan tools.** State "not affiliated with or endorsed by Blizzard Entertainment" and credit the trademarks; "affiliated with the game" means paired with the addon. **V/I**
6. **Never** copy GPL code (WoW Model Viewer, TACT.Net) or unlicensed code (WebWowViewerCpp, CASCExplorer, WoW-Tools/CascLib, WoWFormatLib, wow-model-viewer). Never fetch from Wowhead or zamimg, and never read game memory. **V/I**

**Owner forks this raises:**
- (a1) Run route C on his own install, knowing the EULA's text? Recommended: yes, if he accepts the risk to his own account.
- (a2) Ship route C in public builds or the public repo? Recommended: not now. Revisit only if Blizzard publishes an allowance.
- (b) If route C is refused: original art in Blizzard's palette for the companion, while the real models stay in-game?
- (c) 2D first, or commit to 3D now?

## 11. Open questions

- Does Blizzard publish a Forever API namespace? Only the render prefix was observed (§6).
- Why are some referenced files absent locally (§3.4), and does the client keep them once it has displayed them? If it does, the addon showing a backdrop in-game would make that file readable for the companion. This is **I** only and needs a client check.
- How does a WebGL tank of about 30 animated M2 fish perform on the owner's second screen while the client runs? No measurement exists yet.
- Which companion technology the sibling design picks (web-tech, .NET or native) decides the reader in step 2.

## Sources

Repositories were read at the commit shown, with files fetched raw into `SC/src/`.

- [S1] CascLib, `ladislav-zezula/CascLib` at `6b889ec8f421cbc9baccec296c582362ab917887` (2026-10-25): https://github.com/ladislav-zezula/CascLib/tree/6b889ec8f421cbc9baccec296c582362ab917887
- [S2] wow.export, `Kruithne/wow.export` at `81cc25e4c500d2153c503b381eba82a906f52ba8` (2026-11-06): https://github.com/Kruithne/wow.export/tree/81cc25e4c500d2153c503b381eba82a906f52ba8. The release 0.2.20 is dated 2026-11-02.
- [S3] wow.export website: https://www.kruithne.net/wow.export/ (`SC/dl/wowexport-site.txt:15`)
- [S4] TACTSharp, `wowdev/TACTSharp` at `25fcdefa9e189543b9ff62bee51cca6f4335f47d` (2026-11-28): https://github.com/wowdev/TACTSharp/tree/25fcdefa9e189543b9ff62bee51cca6f4335f47d
- [S5] WoWDBDefs, `wowdev/WoWDBDefs` at `9ef0a7950b2ec07be100c9ecba915b58c22fe956`: https://github.com/wowdev/WoWDBDefs/tree/9ef0a7950b2ec07be100c9ecba915b58c22fe956
- [S6] WebWowViewerCpp, `Deamon87/WebWowViewerCpp` at `1a8cccbeffc46231c6497e6b3f5bfbf3507d8071` (2026-09-14): https://github.com/Deamon87/WebWowViewerCpp/tree/1a8cccbeffc46231c6497e6b3f5bfbf3507d8071. The recursive tree listing (`SC/src/wwvc/tree.txt`) has no project licence file.
- [S7] WoW Model Viewer, `wowmodelviewer/wowmodelviewer` at `ab6060333415dbcc31328447896ea33c2a36a4f6` (2026-10-28): https://github.com/wowmodelviewer/wowmodelviewer/tree/ab6060333415dbcc31328447896ea33c2a36a4f6. Release 1.1 is dated 2026-10-11.
- [S8] wow.tools.local, `Marlamin/wow.tools.local` at `f8252daa803e2d1c16b8e77bf8cbfddeeed9de7a` (2026-11-30): https://github.com/Marlamin/wow.tools.local/tree/f8252daa803e2d1c16b8e77bf8cbfddeeed9de7a
- [S9] GitHub REST API `GET /repos/{owner}/{repo}` (licence SPDX, stars, last push), 2026-12-01, for: wowdev/TACT.Net, WoW-Tools/CASCExplorer, WoW-Tools/CascLib, wowemulation-dev/cascette-rs, wowemulation-dev/warcraft-rs, LiangYuxuan/wow-casc-dbc, wowdev/BLPSharp, wowdev/DBCD, Marlamin/WoWFormatLib, Pinta365/blp, Miorey/wow-model-viewer and mrdoob/three.js. Output: `SC/repos2.tsv` (all repositories in this document) and `SC/repos1.tsv`.
- [S10] cascette-rs README: https://github.com/wowemulation-dev/cascette-rs (`SC/src/cascette/README.md`)
- [S11] warcraft-rs README: https://github.com/wowemulation-dev/warcraft-rs (`SC/src/warcraft-rs/README.md`)
- [S12] BLPSharp README: https://github.com/wowdev/BLPSharp (`SC/src/blpsharp/README.md`)
- [S13] Pillow, "Image file formats: BLP": https://pillow.readthedocs.io/en/stable/handbook/image-file-formats.html#blp (raw HTML in `SC/dl/pillow-formats.html`); licence: https://github.com/python-pillow/Pillow/blob/main/LICENSE
- [S14] wow-model-viewer README: https://github.com/Miorey/wow-model-viewer (`SC/src/wmvnpm/README.md`)
- [S15] Blizzard End User License Agreement, last revised 2024-03-21: https://www.blizzard.com/en-us/legal/fba4d00f-c7e4-4883-b8b9-1b4500a402ea/blizzard-end-user-license-agreement (text in `SC/dl/eula.txt`)
- [S16] Blizzard Legal FAQ: https://www.blizzard.com/en-us/legal/28d5ebbf-c245-4408-8ba9-043dd5f056bf/ (`SC/dl/faq.txt`)
- [S17] Blizzard Developer API Terms of Use, last updated 2019-10-01: https://www.blizzard.com/en-us/legal/a2989b50-5f16-43b1-abec-2ae17cc09dd6/blizzard-developer-api-terms-of-use (`SC/dl/apitos.txt`)
- [S18] Battle.net developer portal content: https://community.developer.battle.net/api/pages/content/documentation/world-of-warcraft-classic/guides/namespaces.json, `.../world-of-warcraft-classic/game-data-apis.json` and `.../world-of-warcraft/guides/media-documents.json` (copies in `SC/dl/`)
- [S19] HEAD probes of `https://render.worldofwarcraft.com/...` (the URLs in §6; the last three in `SC/render-probe2.txt`) and of `https://wow.tools/mv/` (404), 2026-12-01
- [S20] Blizzard Trademark Usage Guidelines: https://www.blizzard.com/legal/38fd0408-8431-469a-99bc-2cd9eb9462c8
- [S21] Kenney, "Fish Pack": https://kenney.nl/assets/fish-pack
- [S22] Quaternius, "Lowpoly Animated Fish": https://quaternius.itch.io/lowpoly-animated-fish (`SC/dl/quaternius-fish.txt:18-19`)
- [S23] GitHub Docs, "Licensing a repository": https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository
- [S24] The owner's install, read-only: `INST/.build.info`, `INST/_forever_/.flavor.info` and a listing of `INST/Data/`, 2026-12-01
- [S25] The probe: `SC/tools/casc_probe.py` and its full-root variant `SC/tools/casc_probe_all.py`, with their outputs `SC/probe-out.txt`, `SC/probe-out2.txt`, `SC/probe-out3.txt` and `SC/probe-rss.txt`. It ran 2026-12-01 against `INST/` while `Wow.exe` (PID 72736) was running, per `tasklist.exe`
- [S26] wowdev.wiki, "TACT", root content flags ("HighResTexture = 0x1"; a community page, so **L**): https://wowdev.wiki/TACT
- Project files: `AGENTS.md`, `docs/design/brief.md`, `docs/design/owner-forks.md`, `docs/research/README.md`, `docs/research/wow-assets.md`, `docs/research/competitor-addons.md`, `docs/research/insaniquarium-virtual-tank.md`
