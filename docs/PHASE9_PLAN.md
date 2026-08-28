# Phase 9 Plan — Economy & Social Loop

สถานะ: **ทำเสร็จแล้ว** — build ผ่าน, selene 0 warnings, save schema v7, world version 8
เหลือเพียง Play Test จริงใน Studio (ดูเช็กลิสต์ท้ายเอกสาร)

## ทำไมต้องเป็น Phase 9 นี้

จากการตรวจโค้ด Phase 1–8 ทั้งหมด พบ "ช่องโหว่เชิงดีไซน์" 3 จุดที่กระทบ retention โดยตรง และควรปิดก่อนเพิ่มเนื้อเรื่องใหม่

| ปัญหาที่พบจริงในโค้ดปัจจุบัน | ผลกระทบ |
|---|---|
| Coins ใช้ได้แค่ 2 อัปเกรด (Backpack 4 ระดับ + EcoBonus 3 ระดับ ≈ 1,400 Coins) หลังจากนั้น Coins ไร้ประโยชน์ถาวร | ผู้เล่นหมดเป้าหมายหลังเล่นไม่กี่ชั่วโมง — เศรษฐกิจตาย |
| ไม่มีปฏิสัมพันธ์ระหว่างผู้เล่นเลยแม้แต่จุดเดียว ทั้งที่เป็นเกม Roblox | ไม่มีแรงจูงใจให้กลับมาเล่นหรือชวนเพื่อน |
| Recycling Hub มีแค่ใน City (`Zones.City.RecyclingStation`) โซนอื่นต้องเดินกลับผ่าน ReturnPortal ทุกครั้งที่กระเป๋าเต็ม | ยิ่งโซนไกล ยิ่งน่าเบื่อ — ขัดกับ reward multiplier ที่ตั้งใจให้โซนไกลคุ้มกว่า |

Phase 9 แก้ทั้ง 3 จุดนี้ โดยไม่แตะ gameplay loop เดิม

---

## 9.1 LeaderboardService — อันดับผู้พิทักษ์

**ไฟล์ใหม่**: `src/ServerScriptService/Services/Future/LeaderboardService.lua`

- ใช้ `OrderedDataStore` ชื่อ `GreenGuardian_EcoLeaderboard_v1` เก็บ EcoPoints สะสม
- เขียนอันดับตอน autosave (ทุก 90 วิ ตาม `Config.Data.AutoSaveSeconds`) และตอน `PlayerRemoving` — เกาะจังหวะเดียวกับ `SaveDataService:Save` เพื่อไม่เพิ่ม DataStore budget
- อ่าน top 10 ทุก 60 วินาที cache ไว้ แล้ว broadcast ผ่าน remote ใหม่ `Leaderboard`
- ต้องเคารพ `canUseDataStore()` แบบเดียวกับ `SaveDataService` (ปิดใน Studio เป็นค่าเริ่มต้น) — ไม่งั้น Play Test จะ error
- เพิ่ม `leaderstats` folder (Eco + Coins) ให้ขึ้นในรายชื่อผู้เล่นของ Roblox ด้วย

**BootstrapService**: เพิ่ม `makeLeaderboardBoard(city)` — ป้ายไม้ 3D ที่ลาน Plaza ใกล้ `GuardianEmblem` แสดง top 10 ผ่าน `SurfaceGui`

**Client**: `LeaderboardController.lua` — panel เปิดด้วยปุ่ม `L` ธีมเดียวกับ `ProgressionController`

## 9.2 CosmeticService — ทางออกของ Coins

**ไฟล์ใหม่**: `src/ServerScriptService/Services/Future/CosmeticService.lua`

โครงสร้างเลียนแบบ `ShopService.lua` ทั้งหมด (proximity + session token + server-authoritative purchase) เพื่อให้ pattern เดียวกัน แก้ง่าย

- `Config.Cosmetics.Catalog` — 3 หมวด หมวดละ 3 ชิ้น ราคา 500–3,000 Coins
  - `Hat` — หมวกนักสำรวจ / หมวกกันน็อครีไซเคิล / มงกุฎใบไม้
  - `Trail` — รอยเท้าใบไม้ / ประกายน้ำ / สายรุ้ง Eco
  - `Aura` — ออร่าสีเขียว / ฟองสบู่ / หิ่งห้อย
- `profile.Cosmetics = { Owned = {}, Equipped = { Hat = nil, Trail = nil, Aura = nil } }`
- ซื้อครั้งเดียวถาวร + สวมใส่/ถอดได้ตลอด — ต่างจาก `Upgrades` ที่เป็น level
- ใส่จริงบนตัวละครตอน `CharacterAdded` (Accessory + `Trail` + `ParticleEmitter`)
- ของบางชิ้น **ต้องปลดล็อกด้วย Achievement ก่อนถึงจะซื้อได้** เพื่อผูกกับระบบ Phase 7 ที่มีอยู่

**BootstrapService**: เพิ่ม `makeCosmeticShop(city)` — ร้านแต่งตัวข้าง `UpgradeShop` ที่ตำแหน่งประมาณ `(36, _, 34)`

**Client**: `CosmeticController.lua`

## 9.3 Recycling ทุกโซน

- `BootstrapService`: แก้ `makeRecyclingStation(parent)` ให้รับ `offset` แล้วเรียกในทั้ง 5 โซน (เวอร์ชันโซนนอกทำให้เล็กลงได้)
- `RecyclingService:Init`: เปลี่ยนจาก hardcode `Zones.City.RecyclingStation.Intake` เป็น loop ทุกโซนแล้ว bind prompt ให้ทุก `Intake` ที่เจอ
  ```lua
  for _, zone in ipairs(zonesFolder:GetChildren()) do
      local station = zone:FindFirstChild("RecyclingStation")
      local intake = station and station:FindFirstChild("Intake")
      if intake then bindIntake(intake) end
  end
  ```
- `busy[player]` เดิมเป็น guard ระดับผู้เล่นอยู่แล้ว จึงยังกันกดรัวข้ามสถานีได้ ไม่ต้องแก้

---

## Save schema v7

เพิ่มใน `SaveDataService:Migrate` ต่อจากบล็อก v6 (**อย่าแก้บล็อกเก่า** — แต่ละบล็อกเทียบกับ `version` ตัวเดิมโดยตั้งใจ)

```lua
if version < 7 then
    profile.Cosmetics = profile.Cosmetics or {
        Owned = {},
        Equipped = { Hat = nil, Trail = nil, Aura = nil },
    }
    profile.Version = 7
    print("[SaveData] Migrated profile schema to v7")
end
```

แล้วอัปเดต:
- `Config.Data.ProfileVersion = 7`
- `defaultProfile()` ใน `PlayerDataService` ให้มี `Cosmetics` ตรงกัน (เพราะ `reconcile` ใช้ template นี้เติมคีย์ที่ขาด)
- `snapshot()` ให้ส่ง `Cosmetics` ไปให้ client

---

## เช็กลิสต์ที่ห้ามลืม (จากบทเรียนโค้ดปัจจุบัน)

1. **Remote ใหม่ต้องประกาศ 3 ที่เสมอ** — ไม่งั้น client จะ `WaitForChild` ค้างตลอดกาล
   - `Config.Remotes` ใน `src/ReplicatedStorage/Shared/Config.lua`
   - `src/ReplicatedStorage/Remotes.model.json`
   - `RemoteService:Init()` (`ensure(...)`)
2. **ต้องเพิ่ม `Config.GeneratedWorldVersion` เป็น 8** เพราะ 9.1–9.3 แก้ฉาก — ถ้าไม่เพิ่ม โลกเดิมที่ถูก save ไว้ใน place จะไม่ถูกสร้างใหม่ และของใหม่จะไม่โผล่
3. **Service ใหม่ต้องรับ dependency ผ่าน `Init(dependencies)`** และต่อท้ายใน `ServerMain.server.lua` ตามลำดับ — `CosmeticService` ต้องมาหลัง `PlayerDataService`
4. **เก็บกวาดตารางที่ key ด้วย Player** — ทุก service ที่มี `sessions[player]` / `busy[player]` ต้อง `Players.PlayerRemoving:Connect(...)` เคลียร์ (Phase 1–8 เคยพลาดจุดนี้ 3 ไฟล์ แก้แล้ว)
5. **`OrderedDataStore` ต้องกันไว้ด้วย `RunService:IsStudio()`** แบบเดียวกับ `SaveDataService.canUseDataStore()`
6. อัปเดต `README.md` (ตาราง roadmap) และ `docs/ARCHITECTURE.md` (startup order + extension points) เมื่อจบเฟส

---

## เช็กลิสต์ Play Test สำหรับ Phase 9 + 10

รัน `.\scripts\serve.ps1` → Studio → Connect `localhost:34873` → Sync → Play

| # | ขั้นตอน | ผลที่ควรได้ |
|---|---|---|
| 1 | ดู Output ตอนเริ่ม | เห็น `[Green Guardian] Phase 9 ready`, `[Cosmetic] Phase 9 cosmetic shop ready`, `[Leaderboard] Phase 9 eco ranking ready`, `[Recycling] Phase 9 hubs ready in 5 zones` |
| 2 | ดูรายชื่อผู้เล่นมุมขวาบน | มีคอลัมน์ `Eco` และ `Coins` อัปเดตทุก 5 วินาที |
| 3 | เดินไปลานกลางเมืองทิศตะวันตกเฉียงเหนือ | เห็นบอร์ด 🏆 อันดับผู้พิทักษ์ แสดงชื่อตัวเอง |
| 4 | กดปุ่ม `L` | panel อันดับเปิด แถวของตัวเองมีขอบเขียวไฮไลต์ |
| 5 | พิมพ์ `!gg unlockall` | ได้ Coins 20,000 + ปลดล็อก Achievement ครบ |
| 6 | เดินไปร้านสีม่วงฝั่งตะวันตก กด `E` | ร้านแต่งตัวเปิด เห็น 9 ชิ้นแบ่ง 3 หมวด ไม่มีชิ้นไหนขึ้น 🔒 |
| 7 | ซื้อหมวก 1 ชิ้น | Coins ลด, ปุ่มเปลี่ยนเป็น "ถอดออก", **หมวกโผล่บนหัวตัวละครทันที** |
| 8 | ซื้อ Trail + Aura | เห็นรอยทางตอนวิ่ง และอนุภาครอบตัว |
| 9 | กด "ถอดออก" แล้วกด "สวมใส่" ใหม่ | ของหายและกลับมาถูกต้อง |
| 10 | เดินออกจากร้านเกิน 15 studs แล้วกดซื้อ | ขึ้น "เดินกลับเข้าใกล้ร้าน..." (server ปฏิเสธถูกต้อง) |
| 11 | เก็บขยะจนกระเป๋าเต็มใน Beach/Forest/Factory/River | มี Recycling Hub ในโซนนั้นให้กด `E` ได้เลย ไม่ต้องกลับเมือง |
| 12 | ตาย/เกิดใหม่ | เครื่องแต่งตัวที่สวมอยู่กลับมาเองครบ |

### Phase 10 — เสียงและเอฟเฟกต์

| # | ขั้นตอน | ผลที่ควรได้ |
|---|---|---|
| 13 | ดู Output ตอนเริ่ม | เห็น `[Audio] SFX and zone ambience ready` และ `[Feedback] Reward popups and effects ready` |
| 14 | เก็บขยะ 1 ชิ้น | ได้ยินเสียง ping, มีตัวเลข `+n ♻  +n ●` ลอยขึ้นกลางจอ และ particle เขียวแตกตรงจุดที่เก็บ |
| 15 | เก็บขยะอันตรายใน Factory (EWaste/OilDrum) | เสียงต่ำกว่าปกติ และ particle เป็นสีส้มแดงแทนเขียว |
| 16 | เก็บจนกระเป๋าเต็มแล้วกดเก็บอีก | ได้ยินเสียง "ปฏิเสธ" ต่ำ ๆ และไม่มีตัวเลขลอย |
| 17 | รีไซเคิล | เสียงน้ำ + ตัวเลขสีฟ้า |
| 18 | ทำภารกิจให้จบ 1 อัน | เสียง bass + ตัวเลขสีทอง + **จอกระพริบเขียวสั้น ๆ** |
| 19 | เดินทางไป Beach หรือ River ผ่าน portal | เสียง switch + ป้าย `📍 ชื่อโซน` ลอยขึ้น และ**เสียงบรรยากาศน้ำค่อย ๆ fade เข้ามา** |
| 20 | เดินทางกลับ City | เสียงบรรยากาศ fade ออกจนเงียบ (City ตั้ง `Id = ""` ไว้ = ยังไม่มีเสียง) |
| 21 | ซื้อของในร้านแต่งตัว | เสียง snap + ป้าย `✨ ชื่อของ` ลอยขึ้น |
| 22 | เก็บขยะรัว ๆ ติดกัน 5-6 ชิ้น | ตัวเลขเรียงซ้อนลงมาไม่ทับกัน และไม่มี lag (Sound pool ใช้ instance ซ้ำ) |

> ถ้าข้อ 14-21 ไม่มีเสียงเลย ให้เช็กว่า Volume ของ Studio เปิดอยู่ (ปุ่มลำโพงมุมขวาล่างของ viewport) ก่อนสรุปว่าโค้ดพัง

### Phase 11 — Chapter 3, น้ำจริง, โมเดลขยะใหม่

| # | ขั้นตอน | ผลที่ควรได้ |
|---|---|---|
| 23 | เกิดใหม่แล้วมองตรงไปข้างหน้า | **บอร์ดอันดับอยู่หน้าจุดเกิด** หันหน้าเข้าหาผู้เล่น อ่านออกทันที ไม่ต้องเดินหา |
| 24 | กดปุ่ม `L` | ไม่มีอะไรเกิดขึ้น (panel ถูกถอดออกแล้วตามที่สั่ง) |
| 25 | ดูขยะแต่ละชนิดใกล้ ๆ | ขวดมีฝา+ฉลาก, กระป๋องมีขอบบน-ล่าง+แถบสี, กระดาษเป็นกองซ้อนเอียง, จอคอมมีหน้าจอ+ขาตั้ง+ไฟแดง, ถังน้ำมันมีคาดเหล็ก+คราบเขียวรั่ว |
| 26 | เดินลงทะเลที่ Beach | **ว่ายน้ำได้จริง** มีคลื่นและแสงหักเห ไม่ใช่แผ่นกระจกแบน ๆ |
| 27 | ที่ River เดินข้ามสะพาน 2 แห่ง | สะพานข้ามร่องน้ำได้จริง และตกลงไปว่ายน้ำได้ |
| 28 | เดินทางมา River ผ่าน portal | **โผล่บนตลิ่งซ้าย ไม่ใช่กลางแม่น้ำ** |
| 29 | พิมพ์ `!gg story3` | เริ่ม Chapter 3 พร้อมปลดล็อกครบทุกโซน |
| 30 | คุยมะลิ → ไป Beach คุยกัปตันเกลือ | tracker เปลี่ยนเป็น "บท 3 • ช่วยกัปตันเกลือที่ Beach" และเขาบอกให้เก็บขยะ 8 ชิ้น |
| 31 | เก็บขยะที่ Beach ครบ 8 แล้วคุยใหม่ | เขาส่งต่อไปหายายไพรที่ Forest |
| 32 | เก็บที่ Forest ครบ 8 แล้วคุยยายไพร | แกอธิบายเรื่องต้นน้ำ แล้วส่งกลับไปหามะลิ |
| 33 | กลับไปคุยมะลิ | **ได้ 500 Coins + 300 Eco** (ไม่ใช่ 300/180 ของบท 2) จอกระพริบทอง และ tracker ขึ้น "เรื่องราวจบบริบูรณ์ 🌏" |

### Phase 12-13 — Co-op, สัตว์เลี้ยง, Live Ops

| # | ขั้นตอน | ผลที่ควรได้ |
|---|---|---|
| 34 | ดู Output ตอนเริ่ม | `[Green Guardian] Phase 12 ready`, `[Pet] Phase 12 companion pets ready`, `[Event] Phase 12 co-op Cleanup Rush ready`, `[Progression] Phase 13 ...` |
| 35 | เข้าเกมครั้งแรกของวัน | ขึ้น "เข้าเกมต่อเนื่องวันที่ 1! รับ +40 Coins +25 Eco" พร้อมจอกระพริบทอง |
| 36 | กดปุ่ม `J` | panel **เลื่อนได้** มี 4 ส่วน: แถบ streak สีเหลือง / รายวัน / รายสัปดาห์ / achievement |
| 37 | รอ 20 วินาทีให้ Cleanup Rush เริ่ม (หรือ `!gg event`) | แบนเนอร์สูงขึ้นมีแถบความคืบหน้า + ข้อความ "ช่วยกันเก็บ 0 / N" |
| 38 | เก็บขยะระหว่างอีเวนต์ | ตัวเลขและแถบขยับขึ้นทันที (เล่นคนเดียวเป้าคือ 32) |
| 39 | เก็บให้ครบเป้าก่อนหมดเวลา | จบอีเวนต์แล้วได้ "เป้าหมายร่วมสำเร็จ! คุณช่วยเก็บ N ชิ้น รับโบนัส +150 Coins +90 Eco" |
| 40 | ปล่อยให้หมดเวลาโดยไม่ครบเป้า | ได้ข้อความ "หมดเวลา!" แทน ไม่ได้โบนัส |
| 41 | `!gg unlockall` แล้วเปิดร้านแต่งตัว | หมวด **🐾 สัตว์เลี้ยง** อยู่บนสุด มี 3 ตัว |
| 42 | ซื้อน้องใบไม้ | สัตว์เลี้ยงโผล่ลอยข้างตัว มีตา 2 ข้างและใบไม้ 2 ใบ ลอยขึ้นลงเบา ๆ |
| 43 | เดินไปใกล้ขยะโดย**ไม่กด E** | ภายใน 3 วินาทีสัตว์เลี้ยงเก็บให้เอง ได้รางวัลและเสียงครบเหมือนกดเอง |
| 44 | ลองซื้อน้องหยดน้ำแล้วสวม | ตัวเดิมหายไป ตัวใหม่มาแทน (สวมได้ทีละตัว) |
| 45 | กด "ถอดออก" | สัตว์เลี้ยงหายไปภายใน 1 วินาที |
| 46 | วิ่งไกล ๆ เร็ว ๆ | สัตว์เลี้ยงตามทันแบบนุ่มนวล ไม่กระตุก ไม่หลุดหาย |

> DataStore ปิดใน Studio เป็นค่าเริ่มต้น อันดับจึงมาจากผู้เล่นที่ออนไลน์อยู่ (ทดสอบหลายคนได้ด้วย Test → Clients and Servers → 2 Players)
> ส่วนการซื้อของจะ **ไม่ถูกบันทึกข้ามรอบ Play** จนกว่าจะเปิด `EnableStudioSave` หรือทดสอบใน place จริง

## Roadmap หลังจากนี้

| Phase | ธีม | เนื้อหาหลัก |
|---|---|---|
| ~~10~~ | ~~Audio & Game Feel~~ | **ทำเสร็จแล้ว** — `Feedback` remote, AudioController (SFX 9 ชนิด + ambient รายโซน), FeedbackController (ตัวเลขลอย, particle burst, screen flash) |
| ~~11~~ | ~~Story Chapter 3~~ | **ทำเสร็จแล้ว** — Chapter 3 “ปลายทางของสายน้ำ”, NPC ครบ 5 โซน, Terrain water, โมเดลขยะประกอบหลายชิ้น, save v8 |
| ~~12~~ | ~~Co-op & Pets~~ | **ทำเสร็จแล้ว** — Cleanup Rush เป้าหมายร่วม + โบนัสผู้ร่วมเก็บ, สัตว์เลี้ยง 3 ตัวที่เก็บขยะอัตโนมัติ |
| ~~13~~ | ~~Live Ops~~ | **ทำเสร็จแล้ว** — ภารกิจรายสัปดาห์, รางวัลเข้าเกมต่อเนื่อง, Roblox Badge (รอใส่ ID), Progress UI แบบเลื่อนได้ |

**ครบทุกเฟสตามแผนแล้ว** — ส่วนขยายถัดไปที่เป็นไปได้: โหมดแข่งขัน, ระบบ trade ระหว่างผู้เล่น, เนื้อเรื่องบทที่ 4, การแปลหลายภาษา
