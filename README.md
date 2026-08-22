# Green Guardian — Roblox + Rojo

โปรเจกต์ Green Guardian แบบ source-first: แก้ไฟล์ Luau ใน repo แล้ว sync เข้า Roblox Studio ด้วย Rojo โดยไม่ต้องสร้าง Folder, UI, จุดเกิดขยะ หรือ placeholder map ด้วยมือ

## สิ่งที่ทำงานแล้ว (Phase 8)

- สร้าง City placeholder 3D, อาคาร, ถนน, ต้นไม้, Recycling Hub และจุดเกิดผู้เล่นอัตโนมัติ
- สร้าง cinematic camera anchors และ loading UI 3D cinematic อัตโนมัติ
- HUD การ์ตูนมินิมอล: Eco Points, Coins, Backpack, Zone, Mission และแจ้งเตือน โดยเคารพ device safe area
- PlayerData + DataStore adapter + autosave (ปิดการ save ใน Studio เป็นค่าเริ่มต้น)
- Trash spawn หลายชนิด, ProximityPrompt เก็บด้วย `E`, ตรวจระยะฝั่ง server, respawn
- Inventory capacity พร้อมกระเป๋าแบบ toggle
- Mission chain: เก็บขยะ → รีไซเคิล → ภารกิจถัดไป พร้อมโบนัสอัตโนมัติ
- Recycling Hub ใช้งานจริง: เทขยะทั้งหมด แลก Coins/Eco และอัปเดต Stats
- Zone runtime อัปเดตโซนผู้เล่นจาก volume ที่ bootstrap สร้างให้
- Story Chapter 1 พร้อม NPC มะลิ, dialogue UI และ progression จากสถิติจริง
- World Event: Cleanup Rush แบบตั้งเวลา พร้อมแบนเนอร์นับถอยหลังและโบนัสรางวัล x2
- ร้านอัปเกรด Eco พร้อม UI: เพิ่มความจุกระเป๋าและโบนัส Eco แบบถาวร
- Admin commands แบบ permission-gated (`!gg help`) เปิดทุกคนเฉพาะใน Studio และใช้ UserId whitelist ในเกมจริง
- Save hardening: schema migration, exponential retry และคิวบันทึกซ้ำเมื่อ DataStore ล้มเหลว
- Multi-zone: City, Beach และ Forest พร้อม world bootstrap, trash spawns และ reward multiplier
- ปลดล็อก Beach ที่ 75 Eco และ Forest ที่ 150 Eco ผ่าน portal ซึ่งตรวจฝั่ง Server
- Save schema v3 เก็บโซนที่ปลดล็อก และ mission chain มี objective เฉพาะโซน
- เพิ่ม Factory และ River พร้อมฉาก placeholder 3D, portal, arrival และ trash spawns ที่สร้างอัตโนมัติ
- ขยะอันตรายเฉพาะโซน: ขยะอิเล็กทรอนิกส์และถังน้ำมันรั่ว พร้อมรางวัลตามความยากของพื้นที่
- ปลดล็อก Factory ที่ 250 Eco และ River ที่ 400 Eco พร้อมภารกิจต่อเนื่องและ reward multiplier
- Save schema v4 รองรับ progression ครบ 5 โซน และ HUD อ่านชื่อชนิดขยะจาก Config อัตโนมัติ
- Daily Challenges 3 แบบ: เก็บขยะ, รีไซเคิล และกำจัดขยะอันตราย รีเซ็ตทุกวันแบบ UTC
- Achievements ถาวรจากสถิติจริง พร้อมมอบ Coins/Eco อัตโนมัติและบันทึกใน profile
- Progress UI ธีมการ์ตูนมินิมอล เปิดด้วยปุ่ม `J` หรือปุ่มรายวันข้างกระเป๋า
- Save schema v5 รองรับ Daily/Achievements และ migration จากข้อมูลเดิม
- Story Chapter 2 “สายน้ำปนเปื้อน” เชื่อม City → Factory → River พร้อม objective จากสถิติจริง
- NPC อัตโนมัติ 3 ตัว: มะลิ, ช่างเมฆ และ ดร.ธารา พร้อม dialogue session ที่ตรวจระยะฝั่ง server
- Story tracker แบบ compact อยู่เหนือ mission card และอัปเดตตาม Chapter/Step อัตโนมัติ
- บันทึกจำนวนขยะรายโซน/ขยะอันตราย, รางวัลจบบท 300 Coins + 180 Eco และ Save schema v6
- ใน Studio ใช้ `!gg story2` เพื่อข้ามไปเริ่มทดสอบ Chapter 2 พร้อมปลดล็อก Factory/River ได้ทันที
- อันดับผู้พิทักษ์จาก Eco สะสม: บอร์ด 3D ที่ลานกลางเมือง, panel ปุ่ม `L` และ leaderstats ในรายชื่อผู้เล่น
- ร้านแต่งตัว Guardian: หมวก/รอยทาง/ออร่า 9 ชิ้น ซื้อถาวรด้วย Coins สวม-ถอดได้ และบางชิ้นล็อกด้วย Achievement
- Recycling Hub ครบทุกโซนแล้ว ไม่ต้องเดินกลับเมืองเมื่อกระเป๋าเต็ม
- Save schema v7 เก็บเครื่องแต่งตัวที่ซื้อและที่สวมอยู่
- ใน Studio ใช้ `!gg unlockall` เพื่อปลดล็อก Achievement ทั้งหมด + Coins 20,000 สำหรับทดสอบร้านแต่งตัว
- เสียงตอบสนองครบทุกการกระทำ: เก็บขยะ, ขยะอันตราย, รีไซเคิล, ภารกิจ, achievement, ซื้อของ, เดินทาง และกระเป๋าเต็ม
- เสียงบรรยากาศเปลี่ยนตามโซนอัตโนมัติ พร้อม fade in/out
- ตัวเลขรางวัลลอยขึ้นกลางจอ, particle burst ตรงจุดที่เก็บขยะ และแสงกระพริบตอนจบภารกิจ

- Story Chapter 3 “ปลายทางของสายน้ำ”: City → Beach → Forest ปิดวงเรื่องมลพิษด้วยแนวคิดต้นน้ำ-ปลายน้ำ
- NPC ครบทั้ง 5 โซนแล้ว: เพิ่มกัปตันเกลือที่ Beach และยายไพรที่ Forest
- น้ำทุกแห่งเป็น Roblox Terrain water จริง มีคลื่น การหักเหแสง และ**ว่ายน้ำได้** — ทะเลที่ Beach และร่องน้ำที่ River ลงไปว่ายได้จริง
- ขยะทั้ง 6 ชนิดเป็นโมเดลประกอบหลายชิ้น (ขวดมีฝา+ฉลาก, กระป๋องมีขอบ, จอคอมมีหน้าจอ+ขาตั้ง, ถังน้ำมันมีคราบรั่ว)
- ใน Studio ใช้ `!gg story3` เพื่อข้ามไปทดสอบ Chapter 3 พร้อมปลดล็อกครบทุกโซน
- Save schema v8 รองรับ Chapter 3 และย้ายผู้เล่นที่จบ Chapter 2 เดิมมาเริ่มบทใหม่อัตโนมัติ
- Cleanup Rush เป็นภารกิจร่วมของทั้งเซิร์ฟเวอร์: มีเป้าหมายรวมที่ปรับตามจำนวนผู้เล่น แถบความคืบหน้าสด และโบนัสให้ทุกคนที่ช่วยเมื่อทำสำเร็จ
- สัตว์เลี้ยง 3 ตัว (น้องใบไม้ / น้องหยดน้ำ / น้องแสงดาว) ลอยตามตัวและ**เก็บขยะรอบตัวให้อัตโนมัติทุก 3 วินาที** ซื้อได้ในร้านแต่งตัว
- ภารกิจรายสัปดาห์ 3 แบบ เป้าใหญ่รางวัลใหญ่ รีเซ็ตทุกวันจันทร์ UTC
- รางวัลเข้าเกมต่อเนื่อง: ยิ่งเข้าติดกันหลายวันยิ่งได้เยอะ สูงสุด 7 วัน ขาดวันแล้วเริ่มนับใหม่
- Progress UI เปลี่ยนเป็นแบบเลื่อนได้ รองรับ 4 ส่วน (login streak / รายวัน / รายสัปดาห์ / achievement)
- รองรับ Roblox Badge แล้ว — โค้ดพร้อม รอใส่ Badge ID จริงใน `Config.Badges` (ค่า `0` = ปิดไว้)

- **NPC ทั้ง 5 ตัวเป็นตัวละคร R15 จริงแล้ว** ไม่ใช่ตุ๊กตาบล็อก สร้างจาก `HumanoidDescription` ปรับส่วนสูง/ความกว้าง/สีผิวแยกรายตัว และวาง rig ที่แต่งเองทับได้ผ่าน `ServerStorage.StoryNpcModels`
- **คู่มือวิธีเล่นในเกม** เปิดด้วยปุ่ม `H` หรือปุ่ม `?` มุมขวาบน แบ่ง 4 แท็บ และ**เด้งเองครั้งแรกที่เข้าเกม** แล้วจำไว้ว่าอ่านแล้ว
- เนื้อหาคู่มือสร้างจาก `Config` ตอนรัน — แก้ราคา/รางวัล/ตัวคูณเมื่อไหร่ คู่มือในเกมอัปเดตตามเองทันที ไม่มีทางไม่ตรง

> **Badge**: ต้องสร้างเองที่ creator.roblox.com → เลือกเกม → Engagement → Badges → Create Badge
> แล้วเอา ID มาใส่ `Config.Badges` ระบบจะมอบให้อัตโนมัติเมื่อถึงเงื่อนไข (เก็บขยะชิ้นแรก / จบเนื้อเรื่อง / ปลดล็อกครบ 5 โซน)

> เสียงทั้งหมดใช้ไฟล์ built-in ของ Roblox (`rbxasset://sounds/...`) เป็น placeholder ที่การันตีว่ามีจริง
> ถ้าต้องการเสียงจริงจัง อัปโหลดเองแล้วแก้ `Config.Audio` เป็น `rbxassetid://<id>` ได้เลย ไม่ต้องแตะโค้ดส่วนอื่น
> ช่อง `Ambient` ของ City/Forest/Factory ตั้ง `Id = ""` ไว้ (เงียบ) รอใส่เสียงบรรยากาศจริง

## ติดตั้งและเชื่อม Studio

ต้องมี Rojo server และ Rojo 7 Studio plugin ทั้งสองส่วน

1. ติดตั้ง [Rokit](https://github.com/rojo-rbx/rokit) แล้วเปิด PowerShell ในโฟลเดอร์นี้:

   ```powershell
   rokit install
   rojo plugin install
   ```

   `rokit.toml` ในโปรเจกต์ pin เวอร์ชันไว้แล้ว (`rojo 7.7.0`, `selene 0.31.0`) จึงไม่ต้อง `rokit add` เอง
   หากเจอ error `has not been marked as trusted` ให้รัน `rokit trust rojo-rbx/rojo` และ `rokit trust Kampfkarren/selene` ก่อน

2. เปิด Roblox Studio ด้วย Baseplate เปล่า แล้วรัน:

   ```powershell
   rojo serve default.project.json
   ```

   หรือดับเบิลคลิก/รัน:

   ```powershell
   .\scripts\serve.ps1
   ```

3. ใน Studio เปิดปลั๊กอิน **Rojo 7** → `Connect` ที่ `localhost:34873` → `Sync In` แล้วกด **Play**

หลังจากเชื่อมครั้งแรก ให้แก้ไฟล์ใน `src/`; Rojo จะ sync script ต่อเนื่อง ส่วนแมพ/UI runtime ถูก bootstrap จาก Luau ทุกครั้งที่กด Play จึงไม่ต้องวางวัตถุเอง

เอกสารติดตั้งทางการ: [Rojo Installation](https://rojo.space/docs/v7/getting-started/installation/) และ [Project Format](https://rojo.space/docs/v7/project-format/)

## คำสั่งที่ใช้บ่อย

```powershell
# live sync
.\scripts\serve.ps1

# build เป็น place file สำหรับเปิด/ส่งต่อ
.\scripts\build.ps1

# ตรวจ JSON + สร้าง sourcemap + lint Luau ทั้งโปรเจกต์
.\scripts\check.ps1

# lint อย่างเดียว (baseline คือ 0 warnings)
selene src
```

ไฟล์หลักคือ `default.project.json`; `config/dev.project.json` เป็น project mapping แบบ source-only สำรอง และเรียกได้ด้วย `rojo serve config/dev.project.json`

> Rojo บังคับว่าไฟล์ project ต้องลงท้ายด้วย `.project.json` เท่านั้น ชื่อ `config/project.json` แบบเดิมจึงใช้ไม่ได้และถูกเปลี่ยนชื่อแล้ว

## โครงสร้าง

```text
src/
├── ReplicatedStorage/
│   └── Shared/Config.lua
├── ServerScriptService/
│   ├── ServerMain.server.lua
│   └── Services/
│       ├── BootstrapService.lua
│       ├── RemoteService.lua
│       ├── SaveDataService.lua
│       ├── PlayerDataService.lua
│       ├── InventoryService.lua
│       ├── TrashService.lua
│       └── Future/
└── StarterPlayerScripts/
    ├── ClientMain.client.lua
    └── Controllers/
        ├── LoadingController.lua
        └── HUDController.lua
```

## Roadmap ที่เตรียมโครงไว้

| Phase | ระบบ | สถานะ |
|---|---|---|
| 1 | Bootstrap, cinematic loading, HUD, PlayerData, Trash/Collect/Inventory | ใช้งานได้ |
| 2 | Zone progression, Mission engine, Recycling loop | ใช้งานได้ |
| 3 | Story/NPC/dialogue, world events | ใช้งานได้ |
| 4 | Shop/economy, admin commands, save migration/hardening | ใช้งานได้ |
| 5 | Beach/Forest expansion, zone unlocks, portals, zone missions | ใช้งานได้ |
| 6 | Factory/River expansion, hazardous trash, advanced zone rewards | ใช้งานได้ |
| 7 | Daily challenges, achievements, persistent progression UI | ใช้งานได้ |
| 8 | Story Chapter 2, multi-zone NPC quests, story tracker | ใช้งานได้ |
| 9 | Leaderboard, cosmetics (Coin sink), recycling ทุกโซน | ใช้งานได้ |
| 10 | เสียง SFX/ambient รายโซน, ตัวเลขรางวัลลอย, particle burst | ใช้งานได้ |
| 11 | Story Chapter 3, NPC ครบทั้ง 5 โซน, Terrain water, โมเดลขยะใหม่ | ใช้งานได้ |
| 12 | Cleanup Rush แบบร่วมมือทั้งเซิร์ฟเวอร์, สัตว์เลี้ยงเก็บขยะอัตโนมัติ | ใช้งานได้ |
| 13 | ภารกิจรายสัปดาห์, รางวัลเข้าเกมต่อเนื่อง, Roblox Badge | ใช้งานได้ |
| 14 | NPC เป็นตัวละคร R15 จริง, คู่มือวิธีเล่นในเกม | ใช้งานได้ |

ดูจุดต่อขยายและ dependency flow ที่ [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), แผนเฟสถัดไปที่ [docs/PHASE9_PLAN.md](docs/PHASE9_PLAN.md), วิธีเสียบโมเดล/เสียงของคุณเองที่ [docs/ASSETS.md](docs/ASSETS.md) และวิธีออกแบบตัวละคร NPC ที่ [docs/NPC_GUIDE.md](docs/NPC_GUIDE.md)

## DataStore ใน Studio

ค่าเริ่มต้น `EnableStudioSave = false` ใน `src/ReplicatedStorage/Shared/Config.lua` เพื่อไม่ให้ข้อมูลทดสอบปนกับข้อมูลจริง หากต้องการทดสอบการ save ให้เปิด **Game Settings → Security → Enable Studio Access to API Services** และเปลี่ยนค่านี้เป็น `true` เฉพาะ place ทดสอบ
# roblox-greengardian
