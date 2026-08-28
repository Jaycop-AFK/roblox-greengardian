# Green Guardian Architecture

## Startup order

```text
ServerMain
  → RemoteService
  → BootstrapService (สร้าง world runtime)
  → PlayerDataService + SaveDataService
  → InventoryService
  → MissionService + EventService + ProgressionService
  → TrashService + ZoneService + RecyclingService
  → StoryService (NPC และ dialogue sessions)
  → ShopService
  → CosmeticService → PetService (ต้องมาหลัง TrashService เพราะเรียก AutoCollect)
  → LeaderboardService
  → AdminCommandService

ClientMain
  → HUDController (รอ remotes/state)
  → StoryController (dialogue + world event banner)
  → ShopController (server-authoritative upgrade shop)
  → CosmeticController (ร้านแต่งตัว)
  → AudioController + FeedbackController (เสียงและเอฟเฟกต์)
  → LoadingController (preload + cinematic, ครอบ pcall กันจอค้าง)
  → เปิด HUD, ProgressionController, LeaderboardController และคืนกล้องให้ตัวละคร
```

`Feedback` remote เป็นช่องทางเดียวสำหรับ "juice" (เสียง/ตัวเลขลอย/particle) — server ยิงผ่าน `PlayerDataService:Feedback(player, payload)`
เท่านั้น และ **ไม่มีผลต่อ state ใด ๆ** ฝั่ง client จึงทิ้ง payload ที่ไม่รู้จักได้อย่างปลอดภัย

Server เป็นผู้ตัดสินผลของการเก็บขยะทั้งหมด: ตรวจระยะ, ตรวจ capacity, เพิ่มของและรางวัล แล้วส่ง snapshot ใหม่ให้ HUD ลูกข่ายไม่สามารถเพิ่มเงินหรือของเองได้

## Runtime objects

`BootstrapService` สร้างสิ่งต่อไปนี้ใต้ `Workspace.GreenGuardianWorld` ตอน server เริ่ม:

- `Zones/City`, `Zones/Beach`, `Zones/Forest`, `Zones/Factory`, `Zones/River` พร้อม map runtime
- `TrashSpawns/Spawn01..Spawn24` ในทุกโซน
- `CinematicAnchors/01_Opening..04_Hero`
- `CitySpawn` และ `RecyclingStation` ครบทั้ง 5 โซน (นอกเมืองใช้เวอร์ชัน compact)
- NPC ครบ 5 โซน: `MaliGuide` (City), `FactoryEngineer`, `RiverScientist`, `BeachFisherman`, `ForestKeeper`
- `EventBeacon`, `UpgradeShop`, `CosmeticShop`, `LeaderboardBoard` (อยู่หน้าจุดเกิด), zone portals, arrivals และ zone volumes
- **Terrain water** ที่ Beach, River, Forest pond และ City canal — `BootstrapService` เรียก `Terrain:Clear()` ก่อนสร้างใหม่ทุกครั้ง เพราะโลกทั้งใบมาจากโค้ด

> `BootstrapService` จะสร้างโลกใหม่ก็ต่อเมื่อ `Config.GeneratedWorldVersion` ไม่ตรงกับ attribute `GeneratedVersion` ของโลกเดิม — **แก้ฉากเมื่อไหร่ต้องเพิ่มเลขนี้เสมอ** ไม่งั้นของใหม่จะไม่โผล่ใน place ที่เคย save ไว้

`TrashService` สร้างของที่ `Workspace.TrashObjects`, เลือกชนิดขยะตาม zone pool และเติมชิ้นใหม่หลังถูกเก็บ จึงไม่มี dependency ต่อ object ที่ต้องวางด้วยมือใน Studio

## Phase extension points

- `Future/ZoneService.lua`: ตรวจ zone volume, Eco unlock rules และ server-authoritative portal travel
- `Future/MissionService.lua`: mission chain, objective progress และ rewards
- `Future/RecyclingService.lua`: เปลี่ยน inventory เป็นเงิน/Eco และอัปเดต mission
- `Future/StoryService.lua`: multi-NPC dialogue session ที่ตรวจ token/ระยะฝั่ง server และ Story Chapter 1–3 (รางวัลจบบทมาจาก session ไม่ใช่ค่าคงที่ แต่ละบทจึงจ่ายของตัวเองได้)
- `Future/EventService.lua`: Cleanup Rush แบบเป้าหมายร่วมทั้งเซิร์ฟเวอร์ นับ contribution รายคน และจ่ายโบนัสเมื่อถึงเป้า
- `Future/PetService.lua`: เกิด/ตามตัว/เก็บขยะอัตโนมัติ อ่านตัวที่สวมจาก `Cosmetics.Equipped.Pet` แบบ poll ทุก 1 วินาที
- `Future/AdminCommandService.lua`: Studio-only-by-default และ production UserId whitelist
- `Future/ShopService.lua`: catalog, proximity/session validation และ server-authoritative purchases
- `Future/ProgressionService.lua`: Daily/Weekly reset แบบ UTC, achievement evaluation, รางวัลเข้าเกมต่อเนื่อง และ Roblox Badge
  (`badgeAttempts` กันการยิง web call ซ้ำ เพราะ `process()` ถูกเรียกทุกครั้งที่เก็บขยะ)
- `Future/CosmeticService.lua`: catalog เครื่องแต่งตัว, achievement gating, ธุรกรรม server-authoritative และการสวมใส่บนตัวละคร
- `Future/LeaderboardService.lua`: OrderedDataStore ranking, leaderstats, บอร์ด 3D และ fallback เป็นผู้เล่นออนไลน์เมื่อ DataStore ปิด
- `SaveDataService.lua`: schema migration ถึง v9, exponential retry และ retry queue

## กติกาที่ต้องรักษาเมื่อเพิ่มของใหม่

1. **Remote ใหม่ต้องประกาศ 3 ที่** — `Config.Remotes`, `src/ReplicatedStorage/Remotes.model.json` และ `RemoteService:Init()` ถ้าขาดที่ใดที่หนึ่ง client จะ `WaitForChild` ค้างตลอดกาล
2. **ตารางที่ key ด้วย Player ต้องเคลียร์ใน `Players.PlayerRemoving`** ไม่งั้น server ที่รันยาวจะ leak
3. **Service ใหม่รับ dependency ผ่าน `Init(dependencies)`** และต่อท้ายใน `ServerMain.server.lua` ตามลำดับ dependency
4. **แก้ฉาก = เพิ่ม `Config.GeneratedWorldVersion`**
5. **เพิ่มฟิลด์ใน profile = เพิ่ม migration block ใหม่ + `Config.Data.ProfileVersion` + `defaultProfile()` + `snapshot()`** (อย่าแก้ migration block เก่า เพราะแต่ละบล็อกเทียบกับ `version` ตัวเดิมโดยตั้งใจ)

เมื่อเริ่ม phase ใหม่ ให้ย้าย service จาก placeholder ไปเป็น implementation จริง โดยรับ dependency ผ่าน `Init(dependencies)` และหลีกเลี่ยง module circular dependency
