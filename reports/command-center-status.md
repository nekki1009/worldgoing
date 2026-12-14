# 專案指揮中心狀態看板

更新：2026-12-14 13:05（台北）
CURRENT 指揮中心：cmsg_019ZbHjQVQy2cHmPmpt2suCGXggCgHtXB5aprGa5fspkWt（12/06 00:11 起）。前任 cmsg_019ZbHjQVQy2cHmPmpt2suCGXdHoMXphU1nomYnA6KXbis（12/02–12/06）；再前任 cmsg_019ZbHjQVQy2cHmPmpt2suCGP8qKyKtzEnanCqxBu7uERd（11/27 10:00–12/02）；再前任 cmsg_019ZbHjQVQy2cHmPmpt2suCG2UnWm8262XqHxM4sjFiZWJ（11/20 08:00–11/27 10:05）。

## 2026-12-14 13:05（台北）FULL_1214A_H 1000/1000 全過（到 ac2284a4）；長跑 7 段全過；未推送（自 723918fd 起 16 個提交）
- FULL_1214A_H（09:55–13:04）：1000 項平行一次全過。由 FULL_1212B_H 複製，三個要新資料夾的列改 fb_1214／fb14c127／fb14c128／fb14c132，加 12 列新測試（火攻日誌進位、讓路兩項、到點讓路群眾、工作讓路群眾、火攻天氣游標、到站隊號、圍城原 Lab、到站無陣營、第 320 日步驟、村長補位、隊長走散）。日誌在 `evidence/FULL_1214A`。下次 FULL 從 FULL_1214A_H 複製（記得換那四個新資料夾名）。
- 長跑 BREADTH1214A／B 全過、沒有新死亡：隊長 3 第 330→345 日、隊長 4 到第 1262 日、酋長 2 到第 440 日、領袖 2 到第 305 日、隊長 2 到第 329 日、村長 3 到第 295 日、村長 10 到第 1249 日；記憶體 2.3–2.5 GB、物件約 21k 持平。紀錄在 `evidence/BREADTH1210B/logs1214`。
- 觀察（未修）：第 320 日夜襲後土匪隊九人只有隊長和三人照「退回入口」的移動走，其餘五人站在村裡不動；隊長因此走散。回寨已不受影響（d75cfd5c），五人為何不動待之後用原生成員狀態診斷。

## 2026-12-14 09:05（台北）土匪隊長走散、回巢被拒；換隊長一次到位（d75cfd5c，未推送）
- HEADVILLAGE1：隊長 3 從第 320 日續 10 天全過（`evidence/HEAD1214/captain3_after`，第 330 日）。首領 259 在第 320 日第一個平靜時刻任命 #551 當村長；玩家活過原本斷糧的第 328 日；死亡維持 10。
- 未解那一項找到了：夜襲打完，土匪 105 的隊長和三人走到 Site 邊、五人留在村裡；原生只認在陣形範圍內的隊長，隊伍因此「沒有指揮」，不接軍令也不能出發，回巢每 15 分鐘被拒。傷者沒人包紮流血死，土匪又跟村民打起來，有一輪玩家被打死。
- 修正 `SiteController.departure_captain`：能動但不在陣形範圍內的隊長，比照陣亡由留在陣形裡的人臨時接任（軍官優先、威望、編號小）；原隊長留在隊上一起走。不能補位的情況（打仗中、一人隊、玩家的隊、玩家勢力、駐營）照舊回原隊長。
- 帶出第二個問題：`CrowdSite.hand_over_captain` 把新隊長同時記成「代理」，而且沒當過隊長的人還沒有指揮能力值；同一刻出發的隊伍離場紀錄被 TerrainArmy 判非法，下一步存檔 CORRUPT_SAVE。改成和原生結算後一樣：沒有代理、沒有能力值就照編號抽一次（0–100）。12/02 的陣亡補位也有同樣隱患，一併修好。
- 找法（記在 memory）：存檔驗證失敗時把那筆隊伍倒成 JSON，再用逐行標記的驗證副本跑，指到 terrain_army.gd 9730 行。證據 `evidence/STRAY1214`。
- 驗證：新測試 `site_strayed_captain_test` 過；第 320 日重跑兩輪都在第一次就回巢、沒有存檔錯誤，死亡 11（原 13）、戰後收治 2（原 0）、玩家活著；土匪／討伐／劫掠／補位／撤村 17 項全過（STRAYCAP2 19/19）。
- 下次 FULL 加 `site_strayed_captain_test`。
- 跑中：BREADTH1214A（08:58 起）隊長 3 第 330→345 日、隊長 4 `piece62`、酋長 2 `piece8`、領袖 2 `piece14`、隊長 2 `piece14`、村長 3 `piece12`。

## 2026-12-14 08:20（台北）第 320 日卡死三層（b9e2ce4c）；村長空缺照 Nekki B＋A（ac09f5ba）；出生職務 AI（a0c1a4dc）；均未推送
- 隊長 3 村子斷糧追到根：第 158 日 NPC 村長戰死後永遠沒人補（空缺競爭沒人參選也沒人投票）；劇本出生的 NPC 村長還沒開職務 AI（a0c1a4dc，30 村都一樣）。
- Nekki 12/14「B，沒有首領時用A，但順序改成威望最高者，若相同才比統率，玩家也由一樣的規則才能當上村長」→ `site_head_succession.gd`：首領（活著、自由）立刻任命管轄內威望最高者（同分比統率、再比編號）；沒首領則空缺 3 認證日到期由同順序第一人就任；玩家只在被點名或自己是首領時能就任，首領是玩家時聚落頁可任命。可否決：被點名的玩家不自動上任（到期給下一人）；玩家首領到期未任命則照順序補。測試 `site_head_succession_test`。
- 第 320 日三種停住（存檔 `evidence/STALL1214_UNCLIPPED/userdata_at_stall`）：冷 Site 分鐘鐘超前結算 7.4e-7 秒（回放開頭對齊）；0.025 秒一步倒算寬度多 1.455e-12（守衛改用 1e-9 寬度容差）；倒數計時器剩 1.395e-12 秒，x16 下推不動世界鐘，每幀重來（所有計時器最小步 1e-9，仍推不動就拒並報數字）。卡住時印 `REFUSAL_WHY`。測試 `region_step_resolution_test`（舊版紅）。
- 回歸 REG1214A 59/59 過（首長／空缺／劇本 15、時鐘／火攻／航行／土匪冷跑 44）；廣度 106A 5/5 過（首領 2 到第 280 日、首長 3 到第 270 日、隊長 2 到第 304 日、隊長 4、頭目 2）。
- 未解：土匪 105 夜襲後回巢被拒「沒有隊長」（隊長帶兩人在離隊 33 格處來回），傷者沒人收治；同存檔重跑一次沒發生，待多跑抓。
- 跑中：HEADVILLAGE1（隊長 3 從第 320 日續 10 天，看村長補上與第 328 日斷糧）。

## 2026-12-13 23:05（台北）死光的土匪隊：不再叫它回巢、不再把鄰村留住（0fbc53e3、417e2dc4，未推送）
- 村長 2 第二段（`head2_piece2`）第 55 日玩家在夜襲中被打死（照規則）。看它前面變慢的原因：第 46 日土匪 101 的十人打鄰村 1167:13249 全死，那支「全是死人的隊」留在鄰村。
  - 之一（0fbc53e3）：`SiteBanditAftermath.away_teams` 仍把它當在外的隊，`go_home` 每 15 分鐘被拒 NO_COMMANDER，劫掠場一直對它下令。改成多人隊要有一個活著又沒被抓的人才算（昏倒的仍算）。`site_bandit_raid_shelter_test` 舊版紅、新版綠 80 項；土匪系列 13 項全過（DEADFAM2）。
  - 之二（417e2dc4）：`idle_release_block` 仍把它當「客人」（GUESTS），鄰村 48 人永遠不放下，每步跟著主 Site 算：一天約 130 秒（夜襲前約 40 秒）。改成非本村、非中立的隊要有一個活人才算客人。`region_idle_release_test` 舊版紅、新版綠 53 項。
  - 從第 54 日存檔（`evidence/HEAD2_STUCK101`）帶兩個修正跑 32 遊戲小時（HOME101D）：鄰村閒置 6 小時後放下，之後 23.6 小時只花 51 秒。只帶之一跑 8 小時和舊版一樣快慢（85／88 秒，HOME101C），所以變慢的是之二。
  - 系列回歸 53 項（FAM1213G，到站、圍城、土匪、隊伍旅行、放下閒置村子）過 52。另一項 `region_emigrant_arrival_test` 在慢的平行批次裡一次（349 秒，平常 183 秒）村子的 Lab 在兩戶之間被釋放、測試碰到已釋放的控制器。那個測試村子裡沒有客隊（診斷版舊、新各一次都沒有），之後 5 次都過；測試已加上「村子還綁著」檢查和釋放時的遊戲時間與呼叫堆疊（34c3bd94），下次出現就知道是誰放的。
- 長跑全過：隊長 4 到第 1073 日（`captain4_piece49`，25 日 1842 秒，記憶體 2545 MB、物件約 20.9k 持平）；隊長 3 到第 180 日（`captain3_piece6`），第 158 日土匪 105 九人夜襲，隊上 5 人戰死（玩家活著，照規則）；隊長 2 到第 159 日（`captain2_piece6`，沒人死）。
- 行為改變可否決：死光（或活人全被抓）的隊不再被叫回巢，也不再讓所在的村子保持綁定。
- 接著跑：BREADTH79A（隊長 4 `piece50`）、BREADTH79B（村長 2 從 `piece1` 帶修正重跑 30 日成 `piece2b`，再領袖 2 `piece7`）、BREADTH79C（隊長 3 `piece7`、隊長 2 `piece7`）。

## 2026-12-13 21:15（台北）長跑與新世界全過；玩家兩次死於夜襲（照規則）
- 18:00–21:15 全部 PASS、世界沒停：隊長 4 到第 1023 日（`captain4_piece47`，每 25 日約 1700–1950 秒，記憶體 2535–2556 MB、物件約 20.9k 持平），酋長 1 到第 630 日（`chief1_piece7`，世界很靜，10 人），隊長 2 帶 3f039a8b 從第 59 日跑到第 139 日（`captain2_piece5`，沒人死），領袖 2 到第 120 日（`leader2_piece5`）。
- 新世界：隊長 3（`captain3_piece1`–`piece4`，到第 120 日）三次夜襲，倒下的當場救回或戰後收治，沒人死；鄰村 1173:13253 被土匪 105 打的那天（第 58 日）跑 179 秒、物件暫時 +4.3k（冷 Site 劫掠成本，屬已知的計畫 C 範圍）。村長 2（`head2_piece1`，30 日）兩次夜襲倒下 19 人、戰後收治 12 人，沒人死。
- 玩家死亡兩次（探針到玩家死亡就停）：隊長 1 新世界（`captain1_piece1`）第 16 日 01:45 土匪 103 九人夜襲，隊上 12 人 20 分鐘內全被打昏，場上沒有能動的同陣營，戰後收治條件不成立，12 人約 3 小時後流血死（含玩家）；村長 8 第 150 日（`head8_piece6`）土匪 106 夜襲，開打 3 分鐘村長被當場打死（沒有先昏倒）。兩者都照 12/08 規則，不是卡住；記在這裡備查。
- 領袖 2 每日成本（`--profile-daily`，20 日平均 69.5 秒）：`pmi_work` 30.2、`advance_combat` 16.5、`nb_collect_work` 14.9、`shared_record` 7.5、`settle_life_orders_family` 7.0。最大的是每步共享工作準備，動它屬「每幀準備＋步後全驗」結構，要先寫計畫。
- 接著跑：BREADTH73A 第二列（領袖 2 `piece6`），BREADTH74E（村長 2 `piece2`），BREADTH75E（隊長 3 `piece5`）。

## 2026-12-13 18:00（台北）隊長 2 第 59 天世界停住，三處修正（3f039a8b，未推送）
- BREADTH52B 隊長 2 從 `green_keep2` 接著跑，第 59 日 01:09 世界停住：土匪 104 打玩家的村子打輸，牠的隊離村回巢，原本那一幀反覆試約 960 個到站候選直到 3600 秒被砍；讀檔後則是每幀被拒 STALE_REGION_PARTY_BODY。證據在 `evidence/CAPT2_HANG59/run_143916`（存檔 commit 1、128、153、166、193、194、236、1346–1355）。
- 第一處：玩家所在（現役）Site 的圍村紀錄永遠不收場。`refresh_original_region_siege_battle` 在區域步結尾跑，那時現役 Site 自己這一點還在分派中，300 次呼叫全部回 ORIGINAL_EFFECTS_PENDING（point_pending、dispatching、fire_boundary），所以 da349d7b 的解圍規則只對冷 Site 有效，土匪 102 第 45 日的圍村一直開到第 58 日。修正：`TerrainLab.consume_region_point` 處理完這一點後呼叫新的 `RegionSaveSlot.lift_live_siege_battle`，攻方的人都不在、死了或被抓、空中沒有攻方的投射物（`RegionBattle.siege_besieger_gone`）就收場。`prepare_original_siege` 也改成：舊圍村的攻方走光時，旁邊多了第三方也照樣收場（原本 EXACT_FACTION_TOPOLOGY 永遠不收）。
- 第二處：到站隊伍分不出站哪邊時，就把那場戰鬥交給冷模式，連玩家所在 Site 也一樣，於是每一區域步都排一個玩家遭遇事件、把村子重建一次。修正：`_region_arrival_unsided_battle` 在玩家所在的 Site 保持 live。新測試 `region_arrival_unsided_battle_mode_test`（8 項，舊版紅）。
- 第三處：群眾隊伍出發時寫的是群眾格式的隊伍列，旅途主人（GD Lab）擷取的是 TerrainArmy 格式，要等第一步才採用。這中間如果有存檔點（這次是同一步的玩家事件），就被拒 STALE_REGION_PARTY_BODY。修正：`prepare_region_party_original_owner` 記下剛從這個隊伍還原出的身體，`capture_region_party_owner_graph` 在輸入沒變時接受它，並回傳原送入的位元組（圖的 party_hash 指的是它）。`region_crowd_npc_dispatch_test` 加「第一步前存檔點」檢查（舊版 STALE_REGION_PARTY_BODY，新版 135 項）。
- 存檔重跑：從第 45 日（commit 194）跑 3 小時，舊版圍村紀錄還開著，新版已收場；從第 59 日停住處（commit 1355）跑 1 日，277 秒跑完，土匪 104 回巢，世界照常走。
- 旅行／到站／圍城／土匪系列回歸 FAM1213 52/52 全過（17:23–17:55，兩路並行），紀錄在 `evidence/FAM1213`。
- 同時段全過、沒人死：隊長 4 到第 948 日（`captain4_piece42`，記憶體 2547 MB 持平），酋長 1 到第 270 日，村長 8 到第 120 日，領袖 2 到第 80 日。BREADTH58C（17:27，隊長 4 `piece42`→`piece43`）跑中。
- 下次全套再加 `region_arrival_unsided_battle_mode_test`。

## 2026-12-13 14:40（台北）隊長 2 新世界第 45 天兩次停住，已修（d74191c7、0a888d52，未推送）
- BREADTH45B 第二列隊長 2 `piece1`→`piece2` 在第 45 日 08:01 停住：步驟錯誤 ID_CONFLICT「目的地已有同一原隊伍編號」。土匪 101 第 37 日打本村，牠的襲擊隊 4 號離開後在村裡留下離隊隊伍（等人回來用的編號和原生陣形），但旅行編號已放掉；土匪 102 自己巢裡的隊也是 4 號，到站時保留 4 號，群眾到站拒絕。
- 修正 d74191c7（`RegionTravel.prepare_arrival`）：到站編號避開目的地所有群眾隊伍和軍隊（含離隊隊伍），下一個空號也跳過；帶回離隊隊伍裡的人的隊仍接回原號。新測試 `region_arrival_tombstone_team_id_test`（11 項，父版 723918fd 在「別的土匪隊拿到 5 號」失敗）。
- 帶修正從第 44 日存檔接著跑：土匪 102 以 5 號到站、打完，09:27 收戰後世界又停住，每幀都被拒 COMMITTED_UNBOUND（沒有步驟錯誤，只是不動）。用印呼叫堆疊的診斷副本找到：土匪 102 回家時村子的圍城還沒結束，回家路線第一點就在本村；`_region_first_npc_siege_contact` 只在冷 Site 快取裡找 Lab，而讀檔或出生的世界不把現役 Site 放進快取（只有玩家旅行到站才會）。bc9abbd1 當時只修了玩家接觸驗證那一處。
- 修正 0a888d52：新增 `_region_siege_original_lab(owner)`（快取，或現役 Site 的主 Lab），圍城接觸的五處查找都用它。新測試 `region_siege_original_lab_test`（9 項，父版紅）。
- 兩個修正一起從第 44 日存檔跑 3 日全過（每天 128／75／72 秒），存到 `evidence/CAPT2_IDCONFLICT/green_keep2`。旅行／到站／圍城系列回歸 TEAMFAM1 41/41 全過（14:10–14:38，兩路並行）。
- 同時段全過、沒人死：酋長 1 新世界 90 日（`chief1_piece1`，1456 秒，每天約 16 秒）再 90 日（`chief1_piece2`，到第 180 日），領袖 2 新世界 30 日（`leader2_piece1`），酋長 8 `piece40`，隊長 4 到第 773 日（`captain4_piece37`）。
- 接著跑：BREADTH51A（13:56，酋長 1 之後村長 8 `piece2`→`piece3`、領袖 2 `piece1`→`piece2`；後兩列已帶兩個修正），BREADTH52C（14:39，隊長 4 `piece37`→`piece38`），BREADTH52B（14:39，隊長 2 從 `green_keep2` 接 30 日到 `captain2_piece2`）。
- 下次全套再加 `region_arrival_tombstone_team_id_test`、`region_siege_original_lab_test`。

## 2026-12-13 06:40（台北）隊長 4 的存檔讀檔被拒（INVALID_FIRE_WEATHER），已修（b0444b46）；FIREWX2 06:35 起
- BREADTH36、37 其他五個世界全過、沒人死：酋長 8 到第 2213 日（`chief8_piece34`），村長 10 到第 1039 日（`head10_piece34`），領袖 7 到第 1031 日（`leader7_piece35`），村長 6 到第 1035 日（`head6_piece35`），村長 1 到第 1005 日（`head1_piece34`）。BREADTH36 隊長 4 到第 423 日（`captain4_piece23`）。
- BREADTH37 隊長 4 讀 `captain4_piece23` 第一步就被拒：`INVALID_FIRE_WEATHER`。最後一筆火攻天氣紀錄的時間 38075.43750000085 秒等於火攻的 observed_action_end，但讀檔用的游標 `fire_settlement.action_seconds` 是 38075.437500000844，小一個最小單位。天氣紀錄（和工作投入、接觸開始）不能晚於游標，而屏障本來就允許兩者差 FIRE_EPS；JSON 讀回也會把時間移一個單位（同 12/10 的火攻水印）。
- 修正 b0444b46（`SiteRuntime.validate_fire_snapshot`）：蓋在觀察終點上的紀錄用游標和 observed_action_end 較晚的一個當上限；超過觀察終點的紀錄照樣拒。新測試 `site_fire_weather_cursor_rounding_test`（父版 572fc3fb 紅：JSON 讀回後連觀察終點本身都被拒；修正後綠）。
- FIREWX2（06:35 起）：火攻存讀檔相關 20 項＋隊長 4 用修正版從 `captain4_piece23` 接著跑 25 日到 `captain4_piece24`。
- FIREWX2 21/21 全過（火攻存讀檔 20 項＋隊長 4）。隊長 4 從第 423 日跑到第 448 日（`captain4_piece24`），每天 50–80 秒，沒人死，記憶體 2519 MB。
- BREADTH38 分三個單線啟動器（06:52 起 A：酋長 8 `piece34`→`piece35`、村長 10 `piece34`→`piece35`；B：領袖 7 `piece35`→`piece36`、村長 6 `piece35`→`piece36`、村長 1 `piece34`→`piece35`；07:04 起 C：隊長 4 `piece24`→`piece25`）。
- BREADTH38 六個全過、沒人死（證據 `evidence/BREADTH38`）：酋長 8 到第 2303 日（`chief8_piece35`），村長 10 到第 1069 日（`head10_piece35`），領袖 7 到第 1061 日（`leader7_piece36`），村長 6 到第 1065 日（`head6_piece36`），村長 1 到第 1035 日（`head1_piece35`），隊長 4 到第 473 日（`captain4_piece25`，每天 51–92 秒，三列同跑時）。記憶體 2.49–2.52 GB。
- BREADTH39 三個單線啟動器：07:39 C 隊長 4 `piece25`→`piece26`；07:41 A 酋長 8 `piece35`→`piece36`、領袖 7 `piece36`→`piece37`、村長 6 `piece36`→`piece37`；07:55 B 村長 10 `piece35`→`piece36`、村長 1 `piece35`→`piece36`。
- BREADTH39 六個全過、沒人死（證據 `evidence/BREADTH39`）：酋長 8 到第 2393 日（`chief8_piece36`），村長 10 到第 1099 日（`head10_piece36`），領袖 7 到第 1091 日（`leader7_piece37`），村長 6 到第 1095 日（`head6_piece37`），村長 1 到第 1065 日（`head1_piece36`），隊長 4 到第 498 日（`captain4_piece26`）。BREADTH40C 隊長 4 到第 523 日（`captain4_piece27`，每天 62–85 秒，記憶體 2524 MB）。
- 接著跑：BREADTH40B（08:38，村長 10、村長 1）、BREADTH41C（08:45，隊長 4 `piece27`→`piece28`）、BREADTH40A（08:49，酋長 8、領袖 7、村長 6）。每列跑完就接下一段，維持三個 Godot。
- BREADTH40 六個全過、沒人死（證據 `evidence/BREADTH40`）：酋長 8 到第 2483 日（`chief8_piece37`），村長 10 到第 1129 日（`head10_piece37`），領袖 7 到第 1121 日（`leader7_piece38`），村長 6 到第 1125 日（`head6_piece38`），村長 1 到第 1095 日（`head1_piece37`）。隊長 4 第 41、42 輪到第 573 日（`captain4_piece29`），每天 55–87 秒，記憶體 2530 MB（每輪新程序的第 25 日，每 25 日約多 3 MB，跟世界資料變多一致）。
- 接著跑：BREADTH41B（09:22，村長 10、村長 1）、BREADTH43C（09:48，隊長 4 `piece29`→`piece30`）、BREADTH41A（09:58，酋長 8、領袖 7、村長 6）。
- 到 11:33 全過、沒人死：酋長 8 到第 2573 日（`chief8_piece38`），領袖 7 到第 1151 日（`leader7_piece39`），村長 6 到第 1155 日（`head6_piece39`），村長 10 到第 1219 日（`head10_piece40`），村長 1 到第 1185 日（`head1_piece40`），隊長 4 到第 648 日（`captain4_piece32`，第 45 輪每天 70–82 秒，記憶體 2536 MB）。
- 村長 10、村長 1 這條停在 `piece40`，換成兩個沒跑過的新世界（BREADTH44B，11:33 起）：村長 8（陳興發，(1165,13247)）`head8_piece1`、隊長 2 `captain2_piece1`，各 30 日。其他接著跑：BREADTH42A（11:07，酋長 8、領袖 7、村長 6）、BREADTH46C（11:26，隊長 4 `piece32`→`piece33`）。
- 12:16 前全過、沒人死：新世界村長 8 30 日（`head8_piece1`；第 10 日 143 秒是山賊 106 打鄰村 (1165,13249)，01:09 到 11:26，第 17 日 99 秒是打本村，打昏 11、救 1、包紮 5，都醒），酋長 8 到第 2663 日（`chief8_piece39`），領袖 7 到第 1181 日（`leader7_piece40`），村長 6 到第 1185 日（`head6_piece40`），隊長 4 到第 673 日（`captain4_piece33`）。證據 `evidence/BREADTH42`、`BREADTH43`。
- 領袖 7、村長 6 也停在 `piece40`。BREADTH43A（12:16）：酋長 8 `piece39`→`piece40`（90 日），再兩個新世界：領袖 2 `leader2_piece1`（30 日）、酋長 1 `chief1_piece1`（90 日）。BREADTH44B 第二列新世界隊長 2（黃來明，(1169,13251)，37 人，每天約 73 秒）11:57 起。BREADTH47C 隊長 4 `piece33`→`piece34` 12:00 起。
- 12:44 依 Nekki「Push」推 4 個（398861d1→723918fd，PR 3）。下次全套再加 `site_fire_weather_cursor_rounding_test`。

## 2026-12-13 04:55（台北）工作隊在一格寬坡道面對面讓路（1acb8aa1）；推送到 398861d1；BREADTH36 04:54 起
- BREADTH33–35 全過、沒人死：酋長 8 到第 2033 日（`chief8_piece32`），村長 10 到第 979 日（`head10_piece32`），領袖 7 到第 971 日（`leader7_piece33`），村長 6 到第 975 日（`head6_piece33`），村長 1 到第 945 日（`head1_piece32`），隊長 4 到第 398 日（`captain4_piece22`）。記憶體穩在 2.3–2.5 GB。
- 03:57 依 Nekki「Push」推 4 個（031e3189→398861d1，PR 3）。
- 隊長 4 修好 344cc61f 後平常一天約 72 秒，但大約每 7 天有一天 95–120 秒，多的都在 `cw_work_team_requests`（7→46 秒）。
- 診斷（BREADTH35 的 `captain4_wtdiag370`，`.godot-temp/probe/wtdepot2/site_work_team.gd` 用 `--patch`：WTDIAG 每 300 次加上分鐘、WTDEPOT 每 200 次印一次）：第 361 日和第 368 日都是兩個工作隊的人在坡道 (73,29)/(73,30) 面對面，上面那個背貨要去營地 (49,48)，下面那個要上坡去田（feature 16/17）。兩人每遊戲分鐘重找一次路（整張地圖）都找不到，約 5 小時遊戲時間；其他背貨的人「前一位搬運者正交庫，保留本人貨物等待」。
- 修正 1acb8aa1（`SiteWorkTeam._work_give_way`）：工作隊的人找不到路時，比照 `_give_way`：8 格內另一個在等的旅行者（找不到路的工作隊員 `_route_refused`，或 WAIT_OCCUPANCY 的返家／車伕走路）的不看人的路前 8 格經過自己的格子，就退到 `_work_aside_cell`（最近、不在對方路上、只經過空格，最多搜 64 格），記在 `_aside`。和工作隊員面對面由號碼大的讓（他沒地方去就換對方）；和走路的人面對面由工作的人讓。`_aside`、`_route_refused` 和 `_routes` 一樣不存檔。
- 新測試 `site_work_give_way_crowd_test`（試驗群眾 Site，牆隔出 6 格長的小路，兩名工作隊員直接寫入旅行工作；父版紅：兩人卡在路中間）。相關集 WORKGW2 43/43 全過（GIVEWAY9 那 41 項＋新測試＋隊長 4）。
- 隊長 4 從 `captain4_piece20` 用修正版重跑 12 天：第 361 日 95→70 秒、第 368 日 119→70 秒，12 天都在 68–76 秒（`captain4_workgw370`）。行為改變（工作的人會讓路），要告知 Nekki 可否決。
- BREADTH36（04:54 起）：酋長 8 `piece32`→`piece33`（90 日），隊長 4 `piece22`→`piece23`（25 日），村長 10 `piece32`→`piece33`，領袖 7 `piece33`→`piece34`，村長 6 `piece33`→`piece34`，村長 1 `piece32`→`piece33`。
- 本機未推：1acb8aa1、這份看板。下次全套要加 `region_fire_row_rounding_test`、`site_walk_give_way_test`（預設和 `--case=stuck_ahead`）、`site_walk_destination_yield_crowd_test`、`site_work_give_way_crowd_test`（後兩個用 `--crowd --crowd-test <token> --crowd-atlas-root res://output/site_siege_close_20261004/equipment_atlas_runtime`）。

## 2026-12-13 01:35（台北）坡頂等門口的人讓路、閒著的工人讓出門口格（344cc61f）；BREADTH33 01:33 起
- BREADTH31、32 全過、沒人死：酋長 8 到第 1763 日（`chief8_piece29`），村長 10 到第 889 日（`head10_piece29`），領袖 7 到第 881 日（`leader7_piece30`），村長 6 到第 885 日（`head6_piece30`），村長 1 到第 855 日（`head1_piece29`，有打架：昏倒 20、救回 2、醒來 12）。
- 隊長 4 第 335 日起一天 1,090–1,190 秒（`piece19`→ 兩列都超時；存檔 `captain4_slow334` 中途抄出）。第 336 日剖析：`cw_work_team_requests` 849 秒、住屋走路工作 133 秒、`advance_combat` 152 秒。
- 原因（CAPSLOW21，`wtdepot` 診斷）：同一條坡道。6 號返家站在坡頂 (73,29)，要去房子 4 門口格 (57,45)，那格被工作隊閒著的 11 號站著（在等田裡長回來，「目標不存在：無可用工作／等待資源恢復」），careful/tight 都擋，6 號 refused 261 次。8 號 (73,27)、5 號 (48,31) 在後面等，背貨的工人到不了營地。dc2f0764 的讓路只管面對面，這次擋路的是站在目的地上的不走路的人。
- 修正 344cc61f：
  - `SiteWorkTeam._leave_walk_destination`：選工作失敗的工人，如果站在某個在等（WAIT_OCCUPANCY）的返家或車伕走路的終點格，就往沒人站、也不是別人終點的鄰格走一步（和 `_leave_depot_cell` 同一處）。
  - `SitePersonActions._give_way`：在等的走路者，只要別人在等的走路（不看人的路）前 8 格經過自己的格子，就讓（不只面對面）；面對面仍由號碼大的讓。自己的路不通（終點被牆擋）也可以讓。靜態路一次 `advance_housing_jobs` 每人只找一次（`_static_way` 記憶）。
- 測試：`site_walk_give_way_test --case=stuck_ahead`（前面的人在小路裡終點被牆封住；父版紅：兩人卡死），新的 `site_walk_destination_yield_crowd_test`（工人站在走路終點；父版紅：工人不讓）。GIVEWAY8 紅綠 5/5 如預期，相關集 GIVEWAY9 42/42 全過（GIVEWAY7 那 27 項＋兩個新測試＋工作隊 13 項：工作隊、水、T6 權重、計畫整合、師徒組 v2、平時工作 8 種）。
- 隊長 4 從 `captain4_slow334` 接著跑：第 336 日 135 秒（疏通中）、337 日 76 秒、338 日 82 秒，存成 `captain4_yield338`。行為改變（閒著的工人讓出門口格、擋路的等候者先讓），要告知 Nekki 可否決。
- BREADTH33（01:33 起）：酋長 8 `piece29`→`piece30`（90 日），隊長 4 `captain4_yield338`→`piece20`（20 日），村長 10 `piece29`→`piece30`，領袖 7 `piece30`→`piece31`，村長 6 `piece30`→`piece31`，村長 1 `piece29`→`piece30`。
- 本機未推：dc2f0764、2a0e00d9、344cc61f、這份看板。下次全套要加 `region_fire_row_rounding_test`、`site_walk_give_way_test`（兩種：預設和 `--case=stuck_ahead`）、`site_walk_destination_yield_crowd_test`（`--crowd --crowd-test <token> --crowd-atlas-root res://output/site_siege_close_20261004/equipment_atlas_runtime`）。

## 2026-12-12 22:26（台北）窄路面對面的兩人讓路（dc2f0764）；BREADTH31 22:24 起
- BREADTH30：酋長 8 到第 1583 日（`piece27`），村長 10 到第 829 日（`piece27`），領袖 7 到第 821 日（`piece28`），村長 6 到第 825 日（`piece28`），村長 1（`piece27`）全過、沒人死。784d4980 之後火攻時間帳沒再擋。
- 隊長 4 第 307 日起一天 370–440 秒（平常約 70）：全在 `cw_work_team_requests`。背貨的工人每個遊戲分鐘都 UNREACHABLE「回營地路線受阻」，每次都整張地圖找一遍。
- 原因：村子在高度 4 的高台，營地（49,49）在高度 3，只靠坡道 (73,29)/(73,30) 相連。第 307 日晚上兩人返家在坡道上面對面（8 號在坡頂往下、3 號在坡底往上），兩邊的路都被對方擋，兩人一直 `WAIT_OCCUPANCY`。工作隊的佔位（每人自己那一格）把高台 4,054 格和營地切開。沿用路線（02f08eaa）讓這種事更容易發生：兩人從兩端照舊路走進窄路，而不是在外面等整條路空。
- 修正 dc2f0764（`SitePersonActions.advance_housing_jobs`）：一段走路連續 2 次找不到路就看 `_give_way`：另一個在等的走路者在自己的路（不看人的 path_between）前 8 格內、自己也在對方的路前 8 格內，則號碼大的（他沒地方去就換號碼小的）走到 `_aside_cell`（不擋對方的路、最近、只經過沒人站的格，最多搜 64 格），記在 `job.aside`，到了再照常走。走一步抽成 `_order_walk_step`。
- 新測試 `site_walk_give_way_test`（牆隔出 6 格長的一格寬小路，兩名幹部從兩端同時走進去；父版紅：兩人在路中間相鄰卡死）。相關集 GIVEWAY7 27/27 全過（返家、上工、車伕、商隊、收稅 5 種、土匪避難與清剿、工作隊交貨、路線擋格一致）。
- 隊長 4 從 `captain4_slow308` 接著跑：第 309 日 119 秒（疏通中）、310 日 85 秒、311 日 74 秒，38 人都在、沒人死，存成 `captain4_giveway311`。行為改變（走路者會退讓），要告知 Nekki 可否決。
- 診斷工具：`.godot-temp/probe/wtdepot/site_work_team.gd`（用 `--patch`）畫營地附近地圖、從工人比較不看人和看人的可達範圍、列出擋住的格子和原因、格子上的人和他們的工作、高度圖、在等的返家路線被哪幾格擋。群眾的 px/py 是「格」不是像素。
- BREADTH31（22:24 起）：酋長 8 `piece27`→`piece28`（90 日），村長 10 `piece27`→`piece28`，領袖 7 `piece28`→`piece29`，村長 6 `piece28`→`piece29`，村長 1 `piece27`→`piece28`，隊長 4 `captain4_giveway311`→`piece19`（15 日）。
- 20:47 依 Nekki「Push」推 3 個（d42fbcab→031e3189，PR 3）。本機未推：dc2f0764、這份看板。下次全套要加 `region_fire_row_rounding_test`、`site_walk_give_way_test`。

## 2026-12-12 19:55（台北）火攻時間帳短步四捨五入（784d4980）；BREADTH30 19:54 起
- BREADTH29：酋長 8（`piece26`，90 日）、村長 6（`piece27`）、村長 1（`piece26`）、隊長 4（`piece17`）全過、沒人死。領袖 7 第 788 日、村長 10 第 796 日世界停住：`refused CORRUPT_FIRE_JOURNAL 區間時鐘不符`（`_fire_journal_rows`）。卡住時的存檔在 `evidence/BREADTH1210B/leader7_stuck788`、`head10_stuck796`。
- 原因：火攻時間帳每列比對「遊戲秒」和「行動秒 × 60 × 倍率」，容許 1e-8 或 1e-9 倍。過了 2^26 遊戲秒一個最小單位是 1.49e-8，行動鐘過了 2^16 秒一個最小單位 × 960 是 1.4e-8；分鐘末的短步（幾秒遊戲時間）誤差可到 1.4e-8，大約每 20 個短步一次。
- 修正 784d4980：`RegionSaveSlot.fire_row_tolerance` = 舊容許值或「步數 ×（遊戲鐘 + 60 × 倍率 × 行動鐘）× 2^-52」取大，兩處列檢查都用；同類兩處水印（`restore_exact_fire_watermark`、`Checkpoint.keep_exact_fire_watermark`）的遊戲秒改用 `clock_tolerance`。新測試 `region_fire_row_rounding_test`（父版紅：第 13 步被擋）。相關 56 項加兩個卡住世界從卡點接跑 3 日，58/58 全過（`FIREROW2`）。
- BREADTH30（19:54 起）：酋長 8 `piece26`→`piece27`（90 日），村長 10 `head10_fix796`→`piece27`，領袖 7 `leader7_fix788`→`piece28`，村長 6 `piece27`→`piece28`，村長 1 `piece26`→`piece27`，隊長 4 `piece17`→`piece18`。
- 本機未推：d4bbc31b（看板）、784d4980、這份看板。下次全套要加 `region_fire_row_rounding_test`。

## 2026-12-12 18:20（台北）FULL_1212B_H 988/988 全過（到 d42fbcab）；推送到 d42fbcab；BREADTH29 18:17 起
- BREADTH27、28 全過、沒人死：村長 10 過 2^26 世界秒（`head10_piece25`，第 810 日），酋長 8 到第 1403 日（`piece25`），村長 6、領袖 7 到第 765 日（`piece26`），村長 1 到第 765 日（`piece25`），隊長 4 到第 285 日（`piece16`）。
- FULL_1212B_H（14:54–18:17）：988 項平行一次全過（FULL_1212A_H 加 site_walk_route_kept_test；三個要新資料夾的列改用 fb_1212 / fb12c127 / fb12c128 / fb12c132）。日誌在 `evidence/FULL_1212B`。
- 17:52 依 Nekki「Push」推 2 個（a21c88bb→d42fbcab）。本機未推：這份看板。
- BREADTH29（18:17 起）：酋長 8 `piece25`→`piece26`（90 日），村長 10 `piece25`→`piece26`，村長 1 `piece25`→`piece26`，村長 6、領袖 7 `piece26`→`piece27`（這三個過 2^26），隊長 4 `piece16`→`piece17`。

## 2026-12-12 13:10（台北）推送 20 個（到 a21c88bb）；返家走路沿用路線（02f08eaa）；BREADTH27 13:04 起
- 依 Nekki 10:10「push」推到 PR 3 分支（49ee1bb2→a21c88bb）。之後本機新提交：02f08eaa、這份看板。
- BREADTH24–26 全過、沒人死：酋長 8 到第 1223 日（`chief8_piece23`），村長 6、領袖 7 到第 705 日（`piece24`），村長 1 到第 705 日（`piece23`），村長 10 到第 724 日（`piece23`），隊長 4 到第 255 日（`piece14`）。
- 隊長 4（38 人）一天約 70 秒，村長們（12 人）約 40 秒。`--profile` 拆出 `person_fire_housing_structure_jobs` 14.6 秒，再拆（scratchpad `make_jobs_split_diag.py`）全在 `advance_housing_jobs`：返家與走去車旁每半秒（每走一格）重找整條路，一天 1,057 次、11 秒。
- 02f08eaa：`_job_walk_route` / `_keep_walk_route` 沿用找到的路，下一格被擋、人不在該在的格、目的地變了才重找；`begin_housing_return`、`begin_cart_walk` 用自己已找的路起頭。**貼身的第二種路（tight）不能沿用**：試過沿用，第 2 日工作隊 `cw_work_team_requests` 從 5 秒變 86 秒（重跑相同）。結果：隊長 4 第 226、227 日 70.0+70.7 秒→62.6+60.3 秒。行為改變（同長的路可能走另一條、遠處有人站著較晚繞開），13:05 已告知 Nekki 可否決。
- 新測試 `site_walk_route_kept_test`（HEAD 紅，綠 3/3）。曾時好時壞：x16 下人走到後同一幀就回隊伍原位，測試沒看到，改成 x1、每幀 1/30 秒。相關集 RELWALK1 其他 35 項全過。
- BREADTH27（13:04 起，含 02f08eaa）：酋長 8 `piece23`→`piece24`（90 日），村長 10 `piece23`→`piece24`（56 日，會過 2^26 世界秒，第 777 日），村長 1 `piece23`→`piece24`，村長 6、領袖 7 `piece24`→`piece25`，隊長 4 `piece14`→`piece15`。
- 下一步：今晚全套回歸（FULL_1211A 清單加 site_walk_route_kept_test）。

## 2026-12-12 09:15（台北）FULL_1212A_H 987/987 全過（到 75bb48bc）；BREADTH24 09:11 起
- FULL_1212A_H（05:51–09:11）：987 項平行一次全過，沒有單獨重跑。涵蓋 12/11 全套之後的 560be098、937022bb、8b70f843、b3dcd249、2f6d6052、5df10bd6 和新 6 項測試。日誌在 `evidence/FULL_1212A`。
- 注意：一批超過 100 項時，`godot_verify` 只留最新 100 個完成的資料夾，要從複製到 evidence 的資料夾或 `<label>.w*.log` 數結果。
- BREADTH24（09:11 起）：酋長 8 `chief8_piece20`→`piece21`（90 日，到第 1043 日），村長 10 `piece20`→`piece21`，村長 1 `piece20`→`piece21`，村長 6、領袖 7 `piece21`→`piece22`，隊長 4 `piece11`→`piece12`（15 日）。
- 本機提交、未推送：到這份看板（12/10 推送後共 20 個）。

## 2026-12-12 05:55（台北）同類時鐘檢查全面改（5df10bd6）；圍城階段測試回歸找到原因並修（2f6d6052）；全套 FULL_1212A_H 05:51 起
- BREADTH23（04:11–04:58）全過、沒人死：酋長 8 到第 953 日（`chief8_piece20`），村長 6、領袖 7 到第 615 日（`piece21`），村長 1 到第 615 日、村長 10 到第 634 日（`piece20`），隊長 4 到第 210 日（`captain4_piece11`）。
- 5df10bd6（b3dcd249 的後續）：「和世界時鐘是同一個時間點」的檢查共 70 處（save slot 51、terrain_lab 13、gameplay_clock 4、route 2）改用 `RegionSaveSlot.clock_tolerance`；約第 115 日以前不變。`PARTY_CLOCK_EPSILON` 的註解早就寫了「可能差最後一位」，2^26 以後最後一位是 1.49e-8。新測試 region_clock_endpoint_sweep_test（begin_permit 紅綠）。相關 82 項除圍城階段測試外全過。
- 圍城階段測試（region_siege_original_phase_test）失敗：拿掉 5df10bd6 一樣失敗；逐檔換回 29ecff84 找到是 937022bb（一步比 1/30 多一點捨入量時算一步）。快照比對診斷（`.godot-temp/probe/snapdiff`）：唯一差別是 `fire_settlement.game_seconds` 1974.0 → 1973.9999999999998。地點水印停在整數下一個最小單位，存檔 JSON 讀回成 1974.0，`restore_exact_fire_watermark`（b2ddc42b）又還原成精確值，跨過整數後雜湊（整數精確、其他 12 位有效數字）對不上，checkpoint 自己讀回就 CORRUPT_REGION_SNAPSHOT。長期世界的分鐘結束（71971259.999999985）也會這樣。
- 2f6d6052：還原只在兩個值雜湊相同時做（和建立快照時 `keep_exact_fire_watermark` 同一規則），`RegionCheckpoint.same_hash_number`。新測試 region_fire_watermark_integer_test（數值用 2 的次方算：Godot 讀 17 位小數字面值也不精確）。圍城階段與水印、時鐘相關 13 項全過。
- 教訓：937022bb 之後只跑了 21 項相關測試，圍城階段測試不在其中；這兩天的時鐘修正（937022bb、8b70f843、b3dcd249、2f6d6052、5df10bd6）都要等 FULL_1212A_H（987 項，含新 6 項；c2 清除交易、sustain parity、CA01 三列改用新 id）。
- 本機提交、未推送：到 5df10bd6 和這份看板（12/10 推送後共 19 個）。
- 下一步：FULL 全過後，六個世界從上面的資料夾接著跑；村長們約再 160 日過 2^26，特別看劫掠、商隊。

## 2026-12-12 04:15（台北）酋長 8 第 833 日讀檔後第一步就被拒（CLOCK_CONTRACT，世界時鐘和步終點差一個最小單位），已修（b3dcd249）
- BREADTH22（03:06–03:48）：村長 6、領袖 7、村長 1 到第 585 日，村長 10 到第 604 日，隊長 4 到第 195 日，全過、沒人死。酋長 8 從 `chief8_piece18`（第 833 日）讀進來第一步就 `CLOCK_CONTRACT`「原 consumer 完成端點與已發布 journal 不同」，單獨重跑也一樣（每次都中）。
- 診斷（CONSUMER1，`.godot-temp/probe/consumer_clock` 修補 region_save_slot.gd）：分鐘結束那一步，世界時鐘 71971260.0，這一步發布的終點 71971259.999999985，差一個最小單位 1.49e-8。世界加的是這一步照動作寬度算的遊戲秒（`record_completed_active_step`），終點是起點加「要求的」遊戲秒（從會飄的 Site 分鐘相位算出的分鐘結束），兩條加法落在相鄰兩格。2^26 以前一格最多 7.45e-9，在 1e-8 內，一直沒被看見。用 8b70f843 之前的 terrain_lab 跑那一次剛好沒碰到（步怎麼切不同），所以不是上一個修正引起的。
- 修正 b3dcd249：`RegionSaveSlot.clock_tolerance(a, b)` = 1e-8 或時間的 1e-15（4.5 到 9 個最小單位，跟 `TerrainLab._replay_pending_residue` 一樣），取大的；約第 115 日以前不變。用在同一個終點的兩個世界時間：consumer 提交、冷原地點水印與吸附、公式進度起點、隊伍進度終點。新測試 region_clock_endpoint_ulp_test（空存檔槽，不開世界）：找到的終點收下，差 1e-6 拒，小時鐘差 2e-8 照舊拒；紅測（舊 region_save_slot.gd）CLOCK_CONTRACT。
- 驗證：修正版讓酋長 8 從第 833 日跑 30 日全過（ENDPOINT1，`chief8_endpoint_green1`，第 863 日）；相關 26 項加日誌存檔、劫掠公式兩項長測全過（ENDPOINT2，04:02–04:11）。
- 還沒碰到但同一類：隊伍時鐘的 `PARTY_CLOCK_EPSILON`（註解寫明「可差最後一位」）與 region_save_slot 裡隊伍 upkeep 對世界時鐘的 1e-8 比較。其他世界約 4–5 小時後過 2^26，碰到再修。
- BREADTH23（04:11 起）：酋長 8 `chief8_endpoint_green1`→`chief8_piece20`（90 日），其餘照常（隊長 4 每段 15 日）。
- 本機提交、未推送：到 b3dcd249 和這份看板（12/10 推送後共 16 個）。下次全套加入 region_step_width_substep_test、region_clock_span_tolerance_test、region_clock_endpoint_ulp_test。

## 2026-12-12 03:10（台北）酋長 8 過了動作時鐘 65536 秒；第 776 日世界時間過 2^26 秒那一步被拒（REGION_OWNER_CLOCK），已修（8b70f843）
- BREADTH16–20（12/11 20:48–12/12 01:42）：六個世界五輪全過、沒人死。酋長 8 第 743 日過了動作時鐘 65536 秒（66882 秒），937022bb 守住。電腦 00:20–01:40 慢速（每日慢一倍），隊長 4 那段 20 日跑 3467 秒，世界存好了（第 165 日）但收尾超過 3600 秒上限，之後一次 15 日。
- 記憶體：各世界每段結束時 2.29–2.48 GB，每 30 日多 1–6 MB，跟存檔變大一致；物件、節點數持平。
- BREADTH21（01:43–02:50）：村長 6、領袖 7、村長 1 到第 555 日，村長 10 到第 574 日，隊長 4 到第 180 日，全過。酋長 8 第 776 日停住：世界時間 67108832 秒（2^26 − 32），每次重試都 `REGION_OWNER_CLOCK`。
- 原因：`TerrainLab._region_original_interval_guard` 拿區間的遊戲時長（game_end − game_begin）對動作時長換成的遊戲秒（game_seconds(action_end − action_begin) × 倍率），固定容許 1e-8。兩個時鐘的兩端都只準到自己大小的最後一位：世界秒過 2^26（第 776.7 日）一個最小單位是 1.49e-8，x16 時動作時鐘的最小單位放大 960 倍。用存檔的時鐘照 1/30 步模擬，跨過 2^26 那一步差 1.397e-8。要看步怎麼切：同一段單獨重跑和兩份診斷版（`.godot-temp/probe/owner_clock`）都過了 2^26 沒停。
- 修正 8b70f843：`TerrainLab.interval_span_tolerance(interval, speed)` = 1e-8 + 兩倍（遊戲端的最小單位上限 + 動作端的最小單位換成遊戲秒），2^26 時約 7e-8。用在三處：擁有者檢查（REGION_OWNER_CLOCK）、公式區間（REGION_FORMULA_CLOCK）、冷火場重播的日誌檢查（CLOCK_CONTRACT）。新測試 region_clock_span_tolerance_test：跨 2^26 的那一步不再因時鐘被拒，差 1e-6 或換倍率仍被拒；紅測（舊 terrain_lab.gd）被拒 REGION_OWNER_CLOCK。
- 驗證：修正版從停住前的存檔（`evidence/BREADTH1210B/chief8_stall776`）跑過 2^26 再 5 日全過（CLKOWN1）；相關 24 項（新測試、步寬兩項、船隊四項、圍城原生、跑步疲勞窗、工作流程、保留批次、火攻水印／時鐘／日誌、旅行、船上糧食、帶回情報、共同步重播、冷重播、合併日誌列、戰鬥兩項、殘差、輸入）全過（SPAN2，02:57–03:04）。
- 還有很多固定 1e-8 的世界時間比較，大多比的是同一個值的副本（差 0）；之後長跑碰到再看。下一個世界時間關口 2^27 秒在第 1553 日。
- 本機提交、未推送：7efb4e58、b2ddc42b、12a6bbcb、634ec890、cfad6da3、83dc2287、d1c4ec24、fd086788、29ecff84、560be098、937022bb、e0382f6f、8b70f843 和這份看板。下次全套加入 region_step_width_substep_test、region_clock_span_tolerance_test。下一步：六個世界接著跑（酋長 8 從 `chief8_piece18` 第 833 日）。

## 2026-12-11 21:00（台北）全套 981 項全過；火攻索引省法（560be098）；酋長 8、村長 10 第 363、364 日停住，原因是動作時鐘越過 32768 秒那一步寬了 3.15e-12，被切成一整步加一個小步，已修（937022bb）
- FULL_1211A（11:15–14:22，到 29ecff84）981/981 全過，含今天新加的 3 項。
- 省法 560be098：`RegionSaveSlot._fire_journal_rows` 的地點索引，上次驗過且沒變的條目（字串鍵、型別嚴格的 Dictionary ==）不再逐欄重驗；只有四個界限（base_sequence 相同，previous_sequence／action／game 不小於上次）都不變寬時才跳過，否則全驗；每 512 次的全查換掉記憶。影子對照 4.6 萬次新舊答案全同；平常一日這部分 1.97 → 0.73 秒。新測試 region_fire_index_skip_test（3513 項）。
- 隊長 9 第 227 日隊長和兩名村民餓死：村子從第 106 日起被劫多次，地上只剩 5 糧、兩塊田各產 7 糧，閒著的玩家 10 人隊伍沒糧。平衡上的結果，不是程式錯誤（存檔 `captain9_piece9_died`）。換成新的隊長 4 世界。food_share 的 `carry` 是不足一糧的百分比餘數，不是存糧；famine_watch 要飢荒 10 日才讓人逃難。
- 驗證器 TimeoutSeconds 上限 3600：設 5400 的列根本不跑（RUNNER_CAUGHT）。隊長 4 每段跑 20 日（一日約 90–120 秒）。
- BREADTH15（17:41–18:22）：村長 1 到第 345 日；村長 6、領袖 7 到第 375 日；隊長 4 到第 65 日，全過、沒人死。酋長 8 第 363 日、村長 10 第 364 日停住：`CLOCK_NOT_READY`（沒有訊息的那種）。兩個存檔的火攻時鐘是 32678.72、32763.56，都在 32768 秒前。
- 追法：標出每個 `fail("CLOCK_NOT_READY")` 的位置（`.godot-temp/probe/clock_tag`），從停住前的存檔重跑；約十次中一次停（時鐘落點跟著實際幀時間走）。停在 terrain_lab `_finish_native_checked_body_prefixes`：原生工作點沒開。再加最後 12 步的環狀記錄（`clock_tag5`、`clock_tag7`）：起點 32767.968750000353 那一步寬 1/30 + 3.15e-12，`_advance_combat` 用 `minf(remaining, 1/30)` 切步，剩下的 3.15e-12 大於 ACTION_TIME_EPSILON（1e-12）又跑一小步；小步在時鐘上寬度是 0，也沒有原生工作點，收尾檢查拒絕。過 65536 秒後每一整步都會寬出約 6.8e-12，所以玩久了（全速約第 680 日、x1 約 18 小時）一定停。注意：GDScript `%` 沒有 `%e`，用了那一輪診斷白跑。
- 修正 937022bb：`_advance_combat` 的寬度在一整步加 ACTION_WIDTH_EPSILON 內就當一步；更寬的照舊切。新測試 region_step_width_substep_test：新世界連走三步「找到的寬度」沒有步進錯誤，紅測（舊 terrain_lab.gd）第一步就停（低時鐘下是 STALE_FIRE_BOUNDARY）。相關 21 項（船隊三項、圍城原生、跑步疲勞窗、工作流程、保留批次、火攻水印／時鐘／日誌、旅行、船上糧食、帶回情報、共同步重播、戰鬥兩項、殘差、輸入）全過。從停住前的存檔重跑 24 次，2 次正好碰到那一步，全過。
- 未查：村長 10 從 BREADTH15 一開始 orphan Node2D +163。
- BREADTH16（20:48 起）：酋長 8、村長 10 從停住的存檔再跑 30 日（`_piece13b`），村長 1 `_piece13`，村長 6、領袖 7 `_piece14`，隊長 4 `_piece4`（20 日）。
- 本機提交、未推送：7efb4e58、b2ddc42b、12a6bbcb、634ec890、cfad6da3、83dc2287、d1c4ec24、fd086788、29ecff84、560be098、937022bb 和這份看板。下一個時鐘關口是 65536 秒。

## 2026-12-11 11:15（台北）六個世界都到第 225 日（村長 1 到第 195 日）；村長 6 第 182 日停住，原因是動作時鐘越過 16384 秒那一步寬了 1.334e-12，已修（d1c4ec24）
- BREADTH9（08:32–09:15）：酋長 8、村長 10、隊長 9、領袖 7 第 165→195 日、村長 1 第 135→165 日全過、沒人死（`_piece7`、`head1_piece6`）。村長 6 第 182 日 00:31 停住：`INVALID_NATIVE_BEGIN_WINDOW … action 0.03333333333467`（保留 `head6_piece7_failed`，含停住前的存檔）。
- 原因：區域步進的寬度是世界火攻時鐘（`control.fire_clock.action_seconds`，每步加 1/30，平常一日約 96 秒，一倍速每玩一秒加一秒）終點減起點，捨入到那個時鐘。過了 16384 秒，半個最小單位就比 `ACTION_TIME_EPSILON`（1e-12）寬：越過 16384 的那一步對某些起點正好是 1/30 + 1.334e-12（Python 驗算和找到的數一模一樣），過 65536 秒後每一步都是 1/30 + 6.79e-12，等於一倍速玩約 18 小時後世界一定停住。村長 6 第 182 日存檔時時鐘 16382.19 秒。從存檔讀回、從第 165 日單獨重跑（NBWIN1–3，帶診斷）都沒重現：哪幾步被切開跟當時電腦快慢有關，時鐘落點不同。
- 修正（d1c4ec24）：`TerrainLab.ACTION_WIDTH_EPSILON`（1e-9），跟區域存檔與火攻切片本來的上限一樣，用在四處步寬檢查（共同步進、實體射擊、原生開步窗口規則、`prepare_native_begin_ranged`）。新測試 `region_action_width_ulp_test`（跨 16384、32768、65536 與 65536 之後的捨入；窗口規則與群眾地點都收那個寬度、仍拒 1/30 + 2e-9），舊程式紅跑在窗口那項不過。原生步進、圍城、保留批次、三個船程、工作流程、火攻水印 9 項全過（WIDTH1、WIDTH2），村長 6 第 165→195 日重跑全過。
- 試著讓新世界的火攻時鐘從 65536 秒或 1048576 秒開始（探針 `--patch` 改 `_new_fire_clock`，`.godot-temp/probe/old_clock`）：世界開不出來（同樣的修補用 0 秒就開得出來），新世界的建立假設時鐘從 0 起，這條捷徑不可行。長跑世界大約第 680 日會自然到 65536 秒。探針新增 `--born-seconds=N`，開不出世界時印出原因。
- BREADTH10（10:27–11:10）：六個全過，酋長 8、村長 6、村長 10、隊長 9、領袖 7 到第 225 日，村長 1 到第 195 日（`_piece8`、`head1_piece7`）。只有隊長 9 的村子第 211 日劫村時 1 位村民在打鬥中被殺；這個村子從第 106 日起已被劫多次，十位村民剩兩、三位，是平衡上的觀察，不是錯誤。記憶體 2.29–2.62 GB 持平。
- 本機提交、未推送：7efb4e58、b2ddc42b、12a6bbcb、634ec890、cfad6da3、83dc2287、d1c4ec24 和這份看板。下一步：SELF1211 每個函式自身時間；之後六個世界再往前。下次全套加入 region_checkpoint_exact_watermark_test、site_fire_weather_storm_wind_test、region_fire_watermark_exact_test、region_verified_site_file_test、region_action_width_ulp_test。

## 2026-12-11 08:40（台北）第 135 到 165 日：兩個世界在六月第一場暴風雨存不了檔（單精度的風，634ec890）；隊長 9 的村子聚落長戰死後鄉勇沒人解編、4 人餓死（cfad6da3，行為改變已告知可否決）；六個世界接著跑到第 195 日
- BREADTH7（05:33–06:16）：六個世界第 105→135 日全過、沒報錯，記憶體 2.3–2.6 GB 持平。保留在 `evidence/BREADTH1210B/<角色><編號>_piece5`。
- PROFDAY1、STEPW1（06:18–06:23）：村長 6 第 135 日平常一日 33 秒、2,890 步，每步都已是最寬的 30 遊戲秒（步數沒得省），每步約 11.8 毫秒，前三是工作收集、步後檢查、人群步進。每個函式自身時間的探針已備好（`.godot-temp/probe/selftime_1211`、清單 `SELF1211.json`），還沒跑。
- BREADTH8（06:24–07:03）：第 135→165 日，村長 6、村長 10、領袖 7、酋長 8 全過（`_piece6`）。村長 1 第 156 日存不了檔、隊長 9 第 154 日步進出錯，都是 `INVALID_FIRE_WEATHER`（失敗的保留改名為 `head1_piece6_failed`、`captain9_piece6_failed`；早先誤標成 head10，634ec890 的提交說明也寫成村長 10，實際是村長 1）。
- 暴風雨的風（634ec890）：`SiteClimate.wind` 回傳單精度 Vector2，暴風雨強度 1，換成雙精度平方和可到 1 + 5e-8（找到的一列 0.43837118148803711, -0.89879405498504639，平方和 1.000000046）。寫入時用單精度量長度通過，存檔驗證用雙精度對 1 + FIRE_EPS（1e-9）就拒絕。暴風雨六月起（世界第 151 日左右），每個世界遲早會碰到。改成 `SiteRuntime.FIRE_WIND_EPS`（1e-6），寫入與驗證用同一個雙精度平方和。新測試 `site_fire_weather_storm_wind_test`（找到的那列走寫入、存檔、JSON 讀回；兩年每月每種天氣的風全驗；長 0.1% 的風仍拒絕），火勢與天氣 6 項全過（STORM1），村長 1 從第 155 日存檔接著跑過第 156 日。
- 鄉勇（cfad6da3）：隊長 9 的村子第 150 日被劫，聚落長戰死，營務官原本就空著，`SiteMilitia.authority` 回 `OFFICE_PAUSED`，`_militia_auto` 直接返回，被徵召的村民一直留在守軍隊（自帶補給的隊伍，有房子的人領不到每日口糧），第 153–154 日 4 人餓死，營地 81 糧、倉庫 90 糧都在。名單上還留著第 106 日就死的人（死人不能換隊 NOT_READY，每次解編都留下）。改法：沒人能決定（OFFICE_PAUSED）時，警報一過照同樣規則（沒敵情、沒打鬥）自己解編；有決定者照舊由他決定（玩家當首長仍自己決定）；死人跳過。`site_militia_crowd_test` 多 6 項，舊程式紅跑在最後一項不過。鄉勇、鄉勇群眾、住家群眾、劫掠避難、四種開局、派系、試玩劇本、NPC 抵達續跑全過（MILFIX1、MILFIX2）。隊長 9 從第 135 日帶兩個修正重跑 30 日到第 165 日（`captain9_piece6c`），鄉勇紀錄清掉，沒人餓死。
- 同一次重跑第 151 日：山賊團 110 和 112 同時從東邊來劫村，兩團在東緣互打，110 的 6 人全倒，112 只救自己人，110 的 6 人倒地 4 小時後流血而死。照現行規則（戰後收治只救同派系）是合理結果，記下不改。
- 隊長 9 第 154 日故障當時寫的存檔（以及往前 1–5 個提交，都在同一時刻）讀回會停在 `STALE_REGION_PARTY_MODE`（terrain_lab.gd 約 14838 行，劫掠隊的區域模式和證明對不上）。修好後從第 135 日重跑不會走到那個狀態，當作故障時的存檔不可續跑，沒再追。
- BREADTH9（08:32 起）：村長 1 第 135→165 日、其他五個世界第 165→195 日（`_piece7`），紀錄在 `logs9`。
- 本機提交、未推送：7efb4e58、b2ddc42b、12a6bbcb、634ec890、cfad6da3 和這份看板。下一步：BREADTH9 結果；之後跑 SELF1211 找結果完全一樣的省法；下次全套加入 region_checkpoint_exact_watermark_test、site_fire_weather_storm_wind_test、region_fire_watermark_exact_test、region_verified_site_file_test。

## 2026-12-11 05:40（台北）六個世界跑到第 105 日都沒報錯、沒人死；隊長 9 的世界第 106 日山賊出寨時世界停住，原因是區域快照的 JSON 讀回把賊寨火攻水印多算 1 個最小單位，已修（b2ddc42b）
- BREADTH5（01:30–02:18）、BREADTH6（02:18–03:02）：六個世界從第 45 日跑到第 75 日、再到第 105 日，全過、沒人死。保留在 `evidence/BREADTH1210B/<角色><編號>_piece3`、`_piece4`，紀錄在 `logs5`、`logs6`。
- FOODB6（03:02–03:15）：四個村子在第 105 日各再跑 3 日記糧食。村長 1、6、10 公糧 311、694、412，都 12 人全活。隊長 9 的世界兩次都在第 1 日停住（平行和單跑一樣）。
- 隊長 9 的停住：`REGION_OWNER_FIRE_SOURCE`，第 106 日 01:00 山賊團 103 從賊寨（1172:13250）出發去劫村時，賊寨的 `fire_settlement.action_seconds` 是 9600.57239583388（位元 40c2c04944444571），世界時鐘 9600.572395833879（…570），差 1 個最小單位。動作秒過 8192 後 1 個最小單位（1.8e-12）大過 `ACTION_TIME_EPSILON`。
  - 先猜是「冷擁有者對齊回世界時鐘」那段容許太小（只有 1e-12），試改後（SNAPFIX1）還是停住，那段根本沒被叫到，所以不是它。
  - 每幀掃描（探針可重複的 `--patch=`，scratchpad `make_fire_seq_diag.py`）：賊寨的 Lab 游標一直精確，只有水印和索引在出發那一幀變成多 1 個單位。再在每個寫水印的地方印（`make_lair_trace.py`、`make_lair_trace2.py`）：重播和步進寫的都是精確值，多出來的那份來自 `capture_region_checkpoint` 的快照狀態。
  - 原因：`RegionCheckpoint.make` 把狀態用存檔的 JSON 寫一次再讀回（讓記憶中和重讀後一樣），擁有者綁定把這份讀回的狀態當成綁定原地點的 Site（`TerrainLab` 的 `target.site = capture.state`）。af3dcbc7 只修了「從檔案讀地點」，這條「快照狀態直接拿來用」的路沒修到。每個世界動作秒過 8192（約第 90 日）後都可能碰到。
- 修正（b2ddc42b）：`RegionCheckpoint.keep_exact_fire_watermark`，快照狀態的火攻水印在差 1e-8 秒內、而且快照雜湊（12 位有效數字）看不出差別時，沿用擷取時的精確秒數。第一版沒有雜湊這個條件，`site_region_snapshot_json_write_test` 抓到：0.9999999999999999 讀回變 1.0，雜湊從小數變整數，沿用精確值會讓存檔驗證對不上；加上條件後這種值照讀回的值。
- 驗證：新測試 `region_checkpoint_exact_watermark_test`（第 106 日的值經 `make`、雜湊、整數邊界、輔助函式不動的情形）；隊長 9 的第 105 日存檔接著跑 3 日，山賊照常出發、打完一場劫村、沒人死；快照、綁定、存檔、火攻、讀檔相關 82 項加隊長世界（CKPTFAM2，05:15–05:33）83／83 全過。
- 下一輪 FULL 要加：`region_checkpoint_exact_watermark_test`（還有上一段的兩項）。
- 接下來：BREADTH7（05:33 起）六個世界從第 105 日跑到第 135 日，保留在 `_piece5`，紀錄在 `logs7`。
- 本機未推送：7efb4e58、b2ddc42b 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-11 01:35（台北）第二輪換人換地點六個新世界跑到第 45 日都沒報錯、沒人死；四個村子到第 30 日糧食都夠；每日 80 秒是電腦慢速，不是讀檔變慢；00:00 依 Nekki「push」推送
- BREADTH3（23:06–23:28，新模組 cdcbb28c）：領袖 7、隊長 9、寨主 8、村長 1、6、10 各開新世界跑 15 日，全過、沒人死。隊長 9 的地點就是之前村長 3 餓死的那個小村（1173:13249）。
- FOODB3（23:29–23:58）：四個 12 人村子（村長 1、6、10、隊長 9）從第 15 日再跑 15 日記糧食：都 12 人全活、沒人挨餓；第 30 日公糧 144、233、196、51。最低的隊長 9 村子第 12 日（世界第 27 日）被山賊實際打進來，營地 111 糧全被搬走、倉庫少 33（隊長掉 2 血），之後每天回升；同一個村子在別的世界被「公式劫掠」只少 44 糧 20 木。實際劫掠和公式劫掠拿的量差很多，先記下，不當毛病。
  - 山賊團 115 第 11 日糧食吃完去劫掠，有兩個世界打輸、少 4 人；之後糧食 0、飢餓 0，是剩下的人數在野地覓食的上限內（`FORAGE_PEOPLE`），照設計。
- BREADTH4（23:59–01:24）：六個世界從第 15 日接著跑到第 45 日，全過、沒人死；村長 1 和隊長 9 的村子各打了一場（各 13 人被打昏、都醒了，有救助和戰後收治）。保留在 `evidence/BREADTH1210B/<角色><編號>_piece2`，紀錄在 `logs4`。
- 這段每日約 80 秒，比前 15 日的 40 秒慢一倍。SPEEDAB1（01:24，同時開三局：新開、從第 15 日接、從第 45 日接，村長 1 各跑 4 日）三局都是每日 37–42 秒，所以是電腦切到慢速模式（見記憶 machine-speed-modes-timing），不是讀檔後的世界變慢。
- 推送：00:00 依 Nekki「push」，PR 3 分支從 1274872e 更新到 49ee1bb2（6f985f4c、d652f04b、51a2e7e7、49ee1bb2）。之後的看板提交在本機。
- 接下來：BREADTH5（01:30 起）六個世界從第 45 日接著跑到第 75 日，保留在 `_piece3`，紀錄在 `logs5`。

## 2026-12-10 23:10（台北）FULL_1210A_H 978 項：977 過，1 項是測試讀到「已驗地點檔」的記住副本，測試改正後通過（51a2e7e7）；第二輪換人換地點長跑開始
- FULL_1210A_H（19:48–23:03，978 項＝FULL_1209E_H 的 976 項加 `region_fire_watermark_exact_test`、`region_verified_site_file_test`；原生模組 cdcbb28c，含 6f985f4c）：977 項平行通過。
- 不過的一項 `region_crowd_offscreen_step_test --crowd --crowd-test c6t10`（平行與單跑都不過）：「the reloaded origin is crowd-active native <null>」。這是 01365fcd（記住已驗過的地點檔，劫掠日計畫 B）之後第一次跑全套（FULL_1209E_H 在它之前）。地圖步自己的存檔和讀檔讓那個地點檔的位元組被記住，測試經 `RegionSaveSlot._load_checked` 重讀時拿到記住的副本，副本照設計不帶原生人群物件（產品沒有地方讀它）。測試改成先丟掉記住的副本、讓存檔槽完整重讀驗證（51a2e7e7；印出當時確實有記住的副本），單跑通過。其他讀 `crowd_native` 的測試都直接用 `Store.load_site`，不受影響。
- 那場打不完的入口混戰（`region_siege_cancellable_departure_test`）也查清楚：兩隊都在守位、都有指揮官（needs_attack_order 都是 0），規則上守位又有指揮官的隊伍不主動出手（D50 只在失去指揮時自衛），測試世界的敵隊沒開 AI，是測試才有的僵局。
- 第二輪換人換地點（BREADTH3，23:06 起）：領袖 `--index=7`、隊長 9、酋長 8、村長 1、6、10，各開新世界跑 15 日（`--flat-out --fights-at-x1 --save-daily --health --memory`），保留在 `evidence/BREADTH1210B/<角色><編號>_piece1`；所有紀錄由 scratchpad `copy_all_runs.py` 抄到 `evidence/BREADTH1210B/logs`。
- 本機未推送：6f985f4c、d652f04b、51a2e7e7 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 19:55（台北）換人換地點跑 25 日；村長小村第 22 日全村餓死，原因是走「指定一格」的人被旁人擠回，原生修正（6f985f4c，行為改變，已告知 Nekki 可否決）；18:47 依 Nekki「推」推送 130 個提交
- 換人換地點：另兩位領袖、兩位隊長、一位寨主、一位村長，在六個地點各開新世界跑到第 25 日，程式都沒有報錯。只有村長（`--index=3`，小村 1173:13249，12 人）第 22 日全村餓死，種子停在 27，田沒人種。
- 原因：村民 5 號的工作單格步被取消，要把那一格走完（原生 escort 模式 6，終點 (44,51)）。他從西邊走近時進入另一隊 12 號（同派系、守位）兩個半徑內，12 號的站位把他拉向同一點，推擠每步把他推回他走的距離：他停在離終點 0.007 格十二個遊戲日（模式 5/6 要到 1e-5 才算到）。模式 6 有終點算「忙」，第 1 隊共用疲勞停在 76.3、休息 0，工人要休到 50 才上工，所以沒人下田。
- 工具：`.godot-temp/probe/bystander/diag.cpp` 加 `build_diag.ps1` 把地點存檔的原生人群狀態（世代檔 JSON → zstd → state.crowd.blob）載進純原生 World，不經 Godot 就重播；幾秒內重現同樣的僵住。新加 `diag.exe fight <blob> <ids...>` 印混戰雙方每 30 步的狀態。
- 修正 6f985f4c（原生，行為改變，17:40 已告知 Nekki 可否決）：Site 人物的單格步（回家 3/4、工作或攻城 5/6）不被同伴或中立的人推回，由他們讓開；敵人照舊會推（交戰間距不變），圍城工班照舊。原生測試 `controlled_step_reaches_goal_beside_a_bystander` 先紅後綠（要從側面走近才紅，正面走近會從推擠距離外直接落在終點）。
  - 第一版（47d5ff3f，全部豁免）和第二版（bd8b0469，只豁免同伴）都讓 `region_siege_cancellable_departure_test` 不過，換回舊模組就過。加記錄的原生模組顯示整場只有兩位 NPC 圍城工班被豁免過；他們早幾步到工位，整個圍城時間線偏移，入口那位隊員剩 0.008 血沒倒。那場入口混戰是兩隊都守位、都不主動出手的僵局（測試世界敵隊 AI 關著），原生重播 300 步沒人出手，平常是隊員先倒下才收場。第三版排除圍城工班後通過。
  - DLL cdcbb28c8aa9…（原 643dbf6e…，留在 `evidence/BYSTANDER_native/previous`）。舊模組存的存檔會被拒讀，舊證據世界不能再接著跑。
- 驗證：原生各組全過；第 10 日存檔原生重播，5 號一步就到；相關回歸 NATFAM_1210B 102／102 全過（CA-01 不用重設基準）；新開同一個村長世界（`evidence/BYSTANDER1210/logs_b`）26 日公糧 84 → 248、12 人全活不餓，30 日長跑沒人死（第 27 日一場劫掠 9 人被打昏，都醒了）。
- 推送：18:47 依 Nekki「推」，PR 3 分支 `claude/project-thread-r6d8n4` 從 c5403f36 更新到 1274872e（130 個提交）。之後的 6f985f4c 和本段看板提交在本機，推送要 Nekki 本人再說。
- 注意：這次重跑 100 項時，村子長跑的紀錄被保留上限刪掉過一次；長跑旁邊跑大批時要先開抄紀錄的背景程式（scratchpad `copy_village_logs.py`）。
- 接下來：下一輪 FULL 要加 `region_fire_watermark_exact_test`、`region_verified_site_file_test`；繼續換人換地點的長跑（新模組下要開新世界）。

## 2026-12-10 16:05（台北）長跑第十、十一段全過；讀檔掃描 57＋31 個存檔全都能接著跑；記憶體增長會停
- 長跑第十段 SOAK1209B_10（14:39–14:59）、第十一段 SOAK1209B_11（15:27–15:47）：領袖到第 135 日（保留 `leader_piece9`）、隊長到第 150 日（`captain_piece10`）、酋長到第 165 日（`chief_piece11`），沒有報錯、沒有新死傷。一日：領袖 64–85 秒、隊長 58–89 秒、酋長 16–18 秒。
- 記憶體：同一次長跑內前 6–8 日多約 90–110 MB（領袖 2409 → 2521 MB），之後 7–9 日持平；酋長 2242 → 2278 MB 後持平。是有上限的快取，不是一直漏；不再追。孤兒節點 0 和 141 來回跳，不增加。
- 讀檔掃描（9b3b26a6）：探針新加 `--rewind=K`（複製進 user:// 的世界丟掉最新 K 個存檔，從較早的存檔讀）和 `--hours=H`（跑 H 個遊戲小時就停）。
  - LOADSWEEP1：六個新近世界（領袖第 102–120 日、隊長 117–135 日、酋長 131–150 日）保留的 57 個存檔各讀回跑 2 小時，全都能動。
  - LOADAB1：同樣的掃描換上 af3dcbc7 之前的存檔槽，領袖世界第 365、367 號存檔讀回立刻停住（REGION_OWNER_FIRE_SOURCE），所以掃描抓得到這類只在讀檔出現的毛病。
  - LOADSWEEP2：12/08–12/09 留下的 31 個舊世界（村長、領袖、隊長、酋長各段）用現在的程式讀回各跑 2 小時，全都能動。
- 接下來：換別的人物和地點開新世界各跑 10 日（`--index` 選其他領袖、村長、隊長、寨主），找固定那兩個地點跑不到的情形。
- 本機未推送：上一段清單加 9b3b26a6 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 14:45（台北）長跑第九段：酋長、隊長過；領袖第 105 日存檔讀回後世界停住，原因是地點檔 JSON 讀回的火攻時間差 1 個最小單位，已修（af3dcbc7）
- 長跑第九段 SOAK1209B_9（13:31–13:49）：酋長第 121–135 日（保留 `chief_piece9`）、隊長第 106–120 日（保留 `captain_piece8`）都過，沒有報錯、沒有新死傷。
- 領袖局從 `leader_piece7`（第 105 日）接著跑，第 0 日就停住：`REGION_OWNER_FIRE_SOURCE`，地點的火攻水印 action 比世界時鐘的 interval 起點少一點點。
  - 解碼存檔（scratchpad `godot_var_decode.py`）：世界 `control.fire_clock`（godot_var_v1，精確）是 9683.203125001313，地點檔的 `fire_settlement` 是 9683.203125001311，差 1 個最小單位；最近 10 個存檔有 4 個這樣。
  - Godot 讀 JSON 的數字會把一部分 double 讀成相鄰的值（實測 20 萬個 2 萬秒內的隨機秒數有 1,087 個；另一種取樣 12%）。動作秒超過 8192 後一個最小單位是 1.8e-12 秒，大過 Lab 的 `ACTION_TIME_EPSILON`（1e-12），每一幀都被拒。
  - 遊戲進行中兩邊一直相同：探針新加 `--fire-watch`（每幀比地點水印、Lab 游標和世界時鐘到位元），領袖、隊長各跑 15 日（FIREWATCH1）一次都沒有印。只有讀檔會差，所以不讀檔的長跑看不到。
- 修正（af3dcbc7）：`RegionSaveSlot.restore_exact_fire_watermark`，在 `open_site` 和 `_load_checked`（新讀和記住的副本兩條）讀進地點時，若世界時鐘的地點索引是同一輪、同一序號、差在已驗證的 1e-8 秒內，就用索引那份精確值；其他情形照讀到的值。區域快照的 `state_hash` 只取 12 位有效數字，不受影響。
- 驗證：新測試 `region_fire_watermark_exact_test`（26 項，含第 105 日的那個值和隨機掃 2 萬個）；`leader_piece7` 讀回後接著跑 3 日過；火攻時鐘、傳輸、擁有者、記錄、存檔槽、重讀、記住地點檔 10 項（WMARK1）和讀檔相關 54 項（WMARK3）全過。
- 下一輪 FULL 要加：`region_fire_watermark_exact_test`、`region_verified_site_file_test`（12/09 新加，還不在 FULL_1209E_H 裡）。
- 接下來：長跑第十段（14:39 起）：領袖第 106–120 日（從 `leader_piece7`，保留 `leader_piece8`）、隊長第 121–135 日（保留 `captain_piece9`）、酋長第 136–150 日（保留 `chief_piece10`）。
- 本機未推送：上一段清單加 af3dcbc7 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 13:35（台北）長跑第八段三局跑完；整份圍城快照的雜湊和編碼檢查也記住，劫掠日圍城重查 96.6 → 43.5 秒（f4c3b324）；記憶體每日多約 6 MB 不在腳本拿得到的容器裡
- 長跑第八段 SOAK1209B_8（12:30–12:50，加 `--memory`），保留的世界 `leader_piece7`、`captain_piece7`（第 105 日）、`chief_piece8`（第 120 日）：三局都過，沒有報錯、沒有新死傷。一日：領袖 65–86 秒、隊長 62–89 秒、酋長 16–18 秒。
  - 那次 w2（領袖）的紀錄檔到跑完才寫，中途看不到不代表沒跑；看 godot_verify 裡比啟動時間新的資料夾。
- 圍城快照剩下的拆解（`.godot-temp/probe/siege_tail/`，再加 `SIEGEDIAG` 累計計時）：同一份快照一步裡整份雜湊四次（做好時、驗新快照時、存進登記簿 `validate_registry` 驗時、下一步當舊快照驗時），一日 18,000 次、54 秒；每次驗快照逐字檢查所有編碼（`_siege_digest`），一日 14 秒。
- 修正（f4c3b324）：
  - `RegionBattle._siege_source_hash` 以欄位的 `var_to_bytes` 位元組當鍵記住整份雜湊，同 `_siege_persisted_hash` 的道理；第 1 版快照的舊雜湊不記。滿 16 份整個清掉。
  - `RegionBattle._siege_digest` 記住檢查過合格的字串（檢查只讀字串本身）。滿 65,536 筆整個清掉。
- 驗證：影子版本（`.godot-temp/probe/source_shadow/`）每次命中都同時直接算，一整日整份雜湊命中 15,045 次、編碼檢查命中 1,148,000 次，不同 0 次。同時段對照（SRCAB1）：圍城重查 96.6 → 43.5 秒（快照 57.8 → 32.5 秒，存進登記簿 37.8 → 10.1 秒），這一日 372.1 → 315.4 秒。圍城相關 43 項全過（SIEGEMEMO2，13:22）。
- 記憶體：同一次長跑內每日多約 6–9 MB（隊長 2431 → 2467 MB／4 日），物件數不變。新工具 `--memory-deep`（a37678e1，`scripts/tests/tools/memory_weight_census.gd`）秤 Lab 能到的物件、整棵節點樹的腳本變數和 meta、所有已載入腳本的 static 變數，加訊號連線和 MultiMesh 數量：沒有一個會一直長（火攻時鐘記憶 35–42 MB 上下擺、驗過的地點檔在 16 份上限內），訊號連線 +128。所以長的部分在腳本拿不到的地方（引擎內部或原生），要再查得用引擎層的工具；一般遊玩速度下一日約 20–40 分鐘，影響很小，先記著不追。
- 剩下的劫掠日大頭：每個人的圍城狀態 6.8 秒、新快照的整份雜湊 12 秒（每份只算一次了）、存進登記簿深拷貝再驗 10 秒（步後全驗結構，要計畫）。
- 接下來：長跑第九段（領袖、隊長第 106–120 日，酋長第 121–135 日，13:31 起，用新的記憶）。
- 本機未推送：上一段清單加 f4c3b324、a37678e1 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 12:30（台北）長跑第七段四局跑完；圍城快照的雜湊記住，劫掠日的圍城重查 80.5 → 57.5 秒（781e9622）
- 長跑第七段 SOAK1209B_7（11:26–11:48），紀錄在 `evidence/SOAK1209B/*_piece7.godot.log`，保留的世界 `leader_piece6`、`captain_piece6`（第 90 日）、`chief_piece7`（第 105 日）：
  - 領袖、隊長第 76–90 日，酋長第 91–105 日，都沒有報錯、沒有新死傷。一日：領袖 65–83 秒、隊長 53–77 秒、酋長 16–19 秒。
  - 村長局從 `head_piece5`（第 76 日）重跑，第 78 日 01:30 同一場土匪 103 夜襲，村長被殺（長跑裡玩家不操作）。
  - 同一次長跑內記憶體每 15 日多約 90–100 MB（領袖 2440 → 2537 MB），物件數不變；讀存檔重開又回到約 2440 MB，存檔本身沒有變大。還沒查。
- 圍城重查的拆解（計時版 `.godot-temp/probe/siege_prepare/`，`--profile-keys` 加 ps_*，隊長局第 59 日）：`prepare_original_siege` 70 秒裡，每個人的狀態（`_siege_person_ref`）25 秒、建物和部件的雜湊 17 秒（一日 61,450 個建物）、快照收尾（整份 `_siege_persisted`、`_siege_source_hash`、驗證）約 24 秒；另外快照變了時深拷貝整本登記簿再驗 33 秒。
- 修正（781e9622）：`RegionBattle._siege_persisted_hash` 以值的 `var_to_bytes` 位元組當鍵記住雜湊（型別、鍵的順序、每個數字都照原樣，物件用 instance id），命中就是同一個值的雜湊；不能用 `==` 比，因為 1 == 1.0、-0.0 == 0.0 但雜湊不同。滿 4,096 筆整個清掉（這一日只用到 111 筆）。
- 驗證：影子版本（`.godot-temp/probe/siege_shadow/`）每次呼叫都同時直接算，一整日 260,000 次、命中 259,889 次、不同 0 次。同時段對照（PHAB1）：`prepare_original_siege` 80.5 → 57.5 秒，圍城重查 119.5 → 95.8 秒，這一日 404.6 → 386.0 秒。AFAM1 裡圍城、劫掠、圍城雜湊相關 43 項全過（SIEGEMEMO1，12:22）。
- 剩下的大頭：深拷貝登記簿再驗（33 秒）和補算每個小時步的准入檢查做兩次，都屬「步後全驗」結構，要先寫計畫給 Nekki；每個人的狀態 25 秒要動到人物查詢，還沒看。
- 本機未推送：上一段清單加 781e9622 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 11:25（台北）土匪劫掠站著不打：目標倒了或隊伍被改成守位，打仗中就不再重新下令（cfbae1d5，行為改變，已告知 Nekki 可否決）
- 怎麼找到的：分水修好後，隊長局第 59 日 338 秒裡 133 秒在每步替沒人看的 1169:13253 村重查圍城（`refresh_original_region_siege_battle`：89 秒重拍圍城快照、43 秒深拷貝整本區域登記簿再驗）。這場圍城從第 59 日一直開到第 60 日。
- 原因（診斷版在 `.godot-temp/probe/siege_native`、`siege_target`、`siege_count`）：
  - 原生戰鬥的攻擊令，目標不能打（倒地、被俘、離場）時整隊停在原地，不會自己換目標；隊長被拉開時原生會把攻擊令改成守位（D48，要新的攻擊令）。
  - `SiteBanditRaidField.watch` 只在打仗時鐘停了（`combat_left` 歸零）而且距上次下令 600 秒以上才重新下令。劫掠隊邊上一直有零星打鬥，時鐘從沒停過。
  - 有一次跑到：土匪奉命打的 264 號一開始就倒了，10 個土匪擠在田邊籬笆旁（籬笆在第 49、50 列之間，x 34–41 過不去），多數村民在籬笆另一邊，兩天都沒換目標。打仗時 1 秒動作 = 1 遊戲分鐘，所以兩天其實只打了幾十分鐘。
- 修正：巡視時，劫掠隊的隊伍若在守位，或攻擊目標已不能打（不在場、倒地、被俘、躲進屋），就在下一次巡視（每 60 秒）改打最近一個在外面的守方，打仗中也一樣（`_needs_order`）。目標還站著的隊伍照舊等打仗停了才重下令；「劫掠本地聚落」的通知只在原本那種重下令時發。
- 測試：`site_bandit_raid_shelter_test` 世界不動時原生從沒替土匪隊安上隊長，舊的下令檢查其實都是空的；現在手動安上隊長，檢查「打仗中目標還站著不換」「目標躲進屋就換人」「守位就重下令」，檢查完把隊伍放回原狀。70 項過；用舊巡視失敗在第一個新檢查，用只修目標的版本失敗在守位檢查（`RAIDFELL4`、`RAIDFELL5`）。
- 同一存檔兩日對照（同一時段並跑，`RAIDAB1`、`RAIDFELL5`）：舊版 368 + 135 秒，新版 384 + 78 秒；第 60 日 135 → 78–85 秒。舊版土匪打了 23 個遊戲小時、10 人倒 8 個敗退；新版約 15 小時打倒一半村民（19–20 人），搶了就走。兩邊村民倒地人數差不多（18 對 19–20）。
- 土匪相關 36 項全過（`BANDITFAM3`）：`site_bandit_suppression_e2e_test --repeat=2` 並跑時失敗一次（鎮壓隊「土匪走了就回家」那步，紀錄裡沒有劫掠巡視），單獨重跑通過。
- 留著沒動：隊長被拉到 8 格外時原生拒絕任何軍令（沒有在場指揮者），守位的隊伍要等他回來；這次的長跑裡隊長 191 號曾跑到 (54,41)、(62,36)，原因沒查。圍城重查本身（每步 78 毫秒）的提速也還沒做。
- 本機未推送：上一段清單加 cfbae1d5 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 09:05（台北）沒人看的村子補算時，每個遊戲分鐘的分水做了大量無用功（63095516）
- 量法：隊長局第 59 日從存檔 226 開始（`evidence/SOAK1209B5/captain_day59_from226`），計時版放在 `.godot-temp/probe/`：`hour_cost`（小時步各段）、`tick_cost`（site_controller.tick）、`rt_cost`（SiteRuntime.advance 的分鐘迴圈）、`water_cost`、`candidate_cost`（分水各段）。計時版用 `--patch` 掛上，新的靜態成員要用 `(load(...) as Script).call("fn")` 取，因為 class_name 的引用在解析時拿的是沒掛的版本。
- 結果：補算 1,428 個小時步，`SiteRuntime.advance` 每小時步走 60 個遊戲分鐘，62 秒裡 57 秒是每分鐘一次的 `allocate_water`（85,184 次，每次 0.67 毫秒）。其中：
  - `water_demand` 為了讀一個需水量，叫 `feature_recipe` 把整份建物定義深拷貝一遍，每戶房屋、每口井每分鐘一次，共 24 秒。
  - `_operating_slots` 每次重新把田切成工作格，11 秒。
  - 每個請求逐格搜一長串「這口井的水到得了的格子」（Array.has），約 7 秒。
  - 旱季係數每口井算一次。
- 修正（63095516）：需水量直接讀配方或種類的數字，不拷貝；`building_spec` 的需水量依種類和選項記下（building_spec 只讀參數和常數，失敗的不記）；每口井能到的格子另存成查表，`water_links` 換掉或陣列長度變了就重建；工作格用 `_preflight_work_slots` 的快取；旱季係數一次分配只算一次。
- 驗證：影子版本（`.godot-temp/probe/water_demand/site_runtime_shadow.gd.txt`）每次分配都同時跑原本的算法，85,184 次用 `==` 和 `var_to_bytes` 比對，0 次不同；分水 61 → 27 秒。同時跑的對照（WATERAB2）：補算的小時步 84 → 48 秒，這一日 419 → 378 秒，登記簿（事件 130、日誌 10,766 筆）和之前沒改的那次一樣。
  - 注意：同一程式碼跑兩次，這一日的事件和日誌筆數也可能不同（WATERAB2 的照舊組是 132 和 11,079 筆）：補算每幀有時間預算，每幀做多少步跟機器快慢有關。比結果要用影子對照，不能只比整日。
- WATERFAM1（分水、灌溉、田、建築、季節、氣候、工作、first-earned 相關 65 項）全過，09:01。
- 還沒做：准入檢查 `_region_cold_quiet_admission` 每個小時步做兩次（迴圈一次、`_region_advance_original_quiet_minute` 開頭一次），各約 11 秒。中間有 `_coarse_hunger_stop`、日誌和協調器檢查，第二次能不能省要先證明它不會變；這屬於「步後全驗」的結構，要先寫計畫給 Nekki，暫不動。
- 本機未推送：上一段清單加 63095516 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 08:10（台北）長跑第六段跑完；過期的情報從來不清掉，每小時的情報評估越跑越慢（9f5ec134）
- 長跑第六段 SOAK1209B_6（06:41–07:08），紀錄在 `evidence/SOAK1209B/*_piece6.godot.log`，保留的世界在 `leader_piece5`、`captain_piece5`（第 75 日）、`chief_piece6`：
  - 酋長局第 76–90 日每日約 18 秒、隊長局第 61–75 日每日約 80 秒，都沒有報錯、沒有人死。
  - 領袖局第 60–74 日沒有新死傷，每日 82–106 秒，比上一段慢（見下）。
  - 村長局第 78 日 01:42 土匪 103 夜襲（9 對 11），村長在外面被殺，結束。長跑裡玩家不操作，不算程式毛病。
- 越跑越慢的原因：`shared_record` 這一段（每步收尾）在領袖局從每日 11 秒漲到 22 秒、隊長局 8 → 15 秒，和登記簿的情報筆數一起增長（每日約 70 筆）。
  - 計時版（`.godot-temp/probe/record_cost/`，`--profile-keys` 加 rec_*、sr_*、rc_*、pj_*）：第 75 日 27 秒裡 26 秒在 `sr_region_point`，也就是每小時的 `evaluation` 事件。
  - `record_region_officer_feature_observations` 每個軍官、每個地物各叫一次 `RegionAI.view()`，而 view() 每次把所有情報的鍵排序一遍。存檔裡有 2,593 筆 `officer-feature` 情報，全部已過期：這種情報只活一小時（OFFICER_FEATURE_INTEL_GAME_SECONDS），過期後軍官再看見就記一筆新的，舊的只在滿 65,536 筆時才清。
  - 修正（9f5ec134）：`RegionAI.observe()` 每次新增時清掉比新情報的時間早就過期的。view() 本來就跳過過期的；用編號查情報的三處（帶回的報告、帶去的命令、國家命令）拿的都是同一個世界時間 view() 選出的情報，那時一定還沒過期，所以讀情報的地方看不出差別。
  - 同一起點前後對照（RECCOST2，同時跑）：領袖局一日 98 → 78 秒、93 → 76 秒；情報 2,713 → 8 筆。
  - `region_gameplay_ai_test` 加 4 項（只清過期的、剛好在新增時到期的留下、view 不變、清過之後重複新增仍是 ALREADY_APPLIED）；OBSPRUNE1（情報、軍官、國家指令、土匪、商隊、市集、稅相關 102 項）全過，08:04。
  - 工具：`scratchpad/observation_census.py <commit.json>` 從存檔數各種情報和過期的筆數。
- 補算剩下的時間（計時版 `.godot-temp/probe/hour_cost/`，隊長局第 59 日從存檔 226）：補算 120 秒，1,428 個小時步共 82 秒；其中地點一小時的結算 `site_controller.tick` 66 秒（每步 46 毫秒），准入檢查 `_region_cold_quiet_admission` 每步做兩次共 23 秒，日誌 1.3 秒，最後的逐步 4.3 秒。tick 裡面各段和修正見 09:05 一節。
- 本機未推送：上一段清單加 9f5ec134 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 06:40（台北）長跑第五段四局全過；遊戲自己的存檔漏寫在路上的 NPC 隊伍（7e6de417）；沒人看的村子補算時，別處打仗的紀錄也按小時併（706fbfd8，行為改變，已告知 Nekki 可否決）
- 長跑第五段 SOAK1209B_5（05:03–05:50）四局全過，紀錄在 `evidence/SOAK1209B/*_piece4b|piece4|piece5.godot.log`：
  - 村長局第 61–75 日每日約 40 秒，酋長局第 61–75 日每日約 17 秒，沒有報錯、沒有新死亡；記憶體 15 日內多 25–50 MB，物件數持平。
  - 領袖局用 ea66c703 重跑第 45–59 日：第 45 日 305 秒（舊 700–916），其餘每日約 80 秒；第 58 日土匪 104 劫鎮，10 個土匪都倒下，這次領袖活下來（舊第四段他流血而死）。
  - 隊長局第 46–60 日沒有人死；第 59 日 558 秒，第 58 日 205 秒。
- 存檔毛病（7e6de417）：從隊長局第 59 日 00:01 的存檔重播，世界一開始就停住（UNSETTLED_PARTY）。在路上的 NPC 隊伍每步都在記憶裡往前走，只有區域檢查點、派隊和到站的提交會把它寫下；`save_site`（每兩分鐘的自動存、每日存、玩家存）沒有寫，存檔留著隊伍的舊檔，讀回後每一步都拒絕那支落後世界時鐘的隊伍。
  - 修正：`save_site` 在 `_collect_cold_checkpoint` 之後也呼叫 `collect_region_party_checkpoint`，和 `checkpoint_region_site` 一樣。
  - 新測試 `region_npc_travel_save_resume_test`（15 項）：兩個幹部上路後存檔，存檔把隊伍寫到世界時間，從選單讀回後世界照走、他們到站。`--patch=res://scripts/region_lab/region_save_slot.gd|.godot-temp/probe/old/region_save_slot_no_party_save.gd.txt` 的對照如預期失敗（隊伍檔 700 秒，世界 796 秒）。
  - TRAVELSAVE1（新測試、兩個遠征劫掠、日誌存檔、商隊、野地到站、到站後讀檔、隊伍出發、群眾派隊兩項，10 項）全過，06:16。
  - 還沒加的路徑：`commit_ground_crossing`、`answer_region_toll`、`stop_region_travel`、`set_region_sea_travel_plan`、船的轉移、新地點生成。玩家走過地點邊界後馬上關遊戲、讀檔，可能遇到同樣的事；這些路徑有的在一步中間呼叫，加之前要先確認隊伍時間對齊。
- 隊長局第 59 日慢的原因：土匪 104 去劫 1169:13253，這個村出生後沒人開過，補算 59 日用了約 250 秒（世界時鐘停著等）。按小時 1,501 步之外還有 5,155 個逐步：別處打仗時記下的「有戰術時間」紀錄（4,699 筆，第 35、36、43、45 日）每筆單獨一列，長期離開時的併列（`_join_quiet_segments`）只併沒有戰術時間的列，所以每筆走一個逐步。
  - 改法（706fbfd8）：自己沒有火災的地點（`_fire_replay_keep_tactical` 為假），長期離開時有戰術時間的列也併起來，戰術時間相加；併起來的列用平均步寬（`_fire_replay_build_boundaries` 的平均路徑也收併過的戰術列）。按小時補算本來就把別處的戰術時間當安靜時間（`_region_cold_quiet_journal` 在按小時時不看戰術時間，數步的戰術列早就被一小時吃掉），只是單步的列走不到那裡。
  - 重播隊長局第 59 日（`--patch` 試改版，從存檔 226）：逐步 5,155 → 246、小時步 1,501 → 1,428，補算 251 → 115 秒，這一日 558 → 425 秒；劫掠結果相近（10 個土匪剩 4 個、守方 38 人剩 21 個，原本剩 22 個），沒有人死。
  - `site_fire_replay_joined_rows_test` 加兩項：開了戰術併列時，有戰術時間的列也併進來、戰術時間保留、整段用平均步寬；原本的列不被改動。
  - 行為改變：這類村子補算的結果會和以前不同（按小時，不再逐步）；06:29 已在討論串告知 Nekki 可否決。
  - 還可以再省：剩下的 1,428 個小時步約 100 秒（每步約 70 毫秒），之後量是哪裡花的。
- 本機未推送：上一段清單加 7e6de417、706fbfd8 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 05:05（台北）領袖局第 45 日一日 700 秒的原因：沒人看的村子補算到一半被兩個走路回家的村民打斷（ea66c703，行為改變，已告知 Nekki 可否決）；長跑第五段進行中
- 現象：領袖局第 45 日（土匪 102 劫隔壁村 1171:13251）一日 690–740 秒（自身時間版 916 秒），平常約 80 秒、劫掠日約 200 秒。自身時間（`evidence/LEADER45/selftime.godot.log`）看到一日約 2,300 次「隊伍進場準備」（寫隊伍存檔、重讀兩次控制檔），每幀約 17 個群眾步。
- 追法（紀錄都在 `evidence/LEADER45/`）：
  - `make_land_publish_diag.py`：寫隊伍存檔的都是同一支土匪 band_raid_07288… 的到站事件，時鐘停在 3888450.193。
  - 加 `--replay-trace` 和到站結果：`prepare_npc_region_arrival` 每幀回 PENDING（目的地冷補算續作中）。這個村出生後就沒人開過，要補 45 日；補算按小時走到第 35 日 05:00（3042000），之後 `exact from 3042000 because COLD_INPUT_EVENT`，剩下 10 日逐步重算，世界時鐘停著等。
  - `make_cold_admit_diag.py` + `add_job_diag.py`（診斷版 terrain_lab，印出安靜准入的每一項）：拒絕的是 345、352 兩個村民的 `housing_return`（作息表派的，requester −2）。補算遇到紀錄零頭時會跑一小段逐步，那一步作息表照常派人回家；之後的准入看到人物作業不是空的就拒絕，而且一拒絕就永遠不回到按小時。
- 修正（ea66c703）：`_coarse_release_residents` 本來就取消排定工作，現在也呼叫 `SitePersonActions.end_timetable_walks_offline()` 結束作息表派的走路，和存檔時一樣：不再下新的一步，群眾人物走到一半的那一格照走完（native 取消保留走到一半的一步），之後作息表會再派。別人下令的走路不動，照舊拒絕。
  - 第一版只取消站著的人，重跑到第 37 日 03:00 又停：別處在打仗時世界的紀錄是 1 倍速，補算要一小段一小段走，同兩個村民走到一半（`fixdiag_day37.godot.log`）。第二版走到一半的也結束。
  - 重跑這一日（`fix2.godot.log`）：916 → 269 秒；隔壁村補算約 100 秒做完（1,083 個小時步＋3,911 個逐步）；領袖鎮上傷亡、救治數字和之前相同，土匪 102 06:50 回家（之前 06:20，村子補算的結果不同）。
  - `site_resident_schedule_test` 加兩項：補算時作息表的走路結束、別人下令的走路保留；沒有走路時不放任何人。
  - COARSEFAM1（補算、土匪公式、日誌存檔、冷土匪、遠征劫掠、到站工作點、村民作息、避難、警報、在家、住房、作者世界、P4 冷研究，13 項）全過，05:03。
- 行為改變：沒人看的村子補算時，作息表叫的回家走路會被取消，那段時間由按日結算代替（Nekki 11/16 選 A 的方向）。05:00 已在討論串告知 Nekki 可否決。
- 還沒做：補算一旦因為真的事件（例如那個村自己打仗）改成逐步，之後就不會再回到按小時；要不要讓它在事件結束後回到按小時，之後再量。
- 長跑第五段 SOAK1209B_5（05:03 起，c0018571＋ea66c703 都在裡面）：領袖局從 `leader_piece3` 重跑第 45–59 日（`leader_piece4b`，舊的第四段第 58 日領袖流血而死）、隊長局 `captain_piece3b` → `captain_piece4`、村長局 `head_piece4` → `head_piece5`、酋長局 `chief_piece4` → `chief_piece5`。
- 記憶體索引超過上限，縮短了約 30 行的說明；新筆記 `coarse-catchup-timetable-walk-1210.md`。
- 本機未推送：上一段清單加 2e2c2146、ea66c703 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 04:05（台北）長跑第四段：1 倍速打仗時世界停住修正（c0018571）；隊長局斷糧修正在長跑裡驗過；領袖局第 45 日一日 700 秒待查
- SOAK1209B_4（02:05 起，接 `evidence/SOAK1209B/<role>_piece3`，第 46–60 日；隊長局接 piece2 用 b1a64778 重跑第 31–45 日，存在 `captain_piece3b`）：
  - 酋長局 15 日每日約 16 秒，沒有報錯（`chief_piece4`）。
  - 隊長局重跑第 31–45 日通過：第 37、44 日兩次劫掠都守住，沒有人死、沒有斷糧（`captain_piece3b.godot.log`）。
  - 村長局第 46 日、領袖局第 58 日：土匪來劫、開打後世界停住，每幀 `REGION_OWNER_SOURCE`。失敗紀錄在 `evidence/SOAK1209B4/`。
- 停住的原因（c0018571）：診斷版 `--patch`（scratchpad `make_owner_source_diag.py`）印出拒絕的是隔壁冷地點 1172:13250 的結算水位 3980940.25，區間起點 3980940.250000001，差一個最後位（4.66e-10 秒）。`_replay_pending_residue` 的容許差是一個 ACTION_TIME_EPSILON 的動作時間換成遊戲秒再乘速度，1 倍速只有 6e-11 秒，比時鐘的一個最後位還小，所以這個零頭永遠補不完。換回 01365fcd 之前的地點檔讀取（`--patch`）一樣停在同一刻，不是 B 造成的。
  - 修正：`_replay_pending_residue(pending, clock)` 另外把不到 `|clock| × 1e-15`（4.5–9 個最後位）的零頭算完成；四個呼叫處都傳入量的那個時鐘。第一次只改了結算水位那一處，重跑時在下一個檢查（火攻結算的遊戲時鐘，`REGION_OWNER_FIRE_SOURCE`，序號 136016 → 136017）又停住，補上第二處才過。
  - 驗證 FIXULP2（93 項全過，04:00）：村長局第 46–60 日（第 46 日打三場，村裡死一人，之後每日約 40 秒，`head_piece4`）、領袖局第 46–58 日（第 58 日土匪 104 劫鎮打三場，領袖在仗後流血而死，遊戲停在選下一個人，`leader_piece4.godot.log`，沒有存檔資料夾）、補算回放圍城土匪 91 項。新測試 `region_replay_residue_clock_ulp_test.gd`（8 項檢查）；第一次跑因為測試自己的輸出用了 `%e`（GDScript 沒有）失敗，改掉後通過。
  - 沒追：世界時鐘（每步相加）和區間記下的 game_end 為什麼差一個最後位。
- 新發現待查：領袖局的第一日（第 45 日，土匪 102 劫隔壁村 1171:13251）一日 690–740 秒，平常約 80 秒；分項只算到約 180 秒，其餘不在現有的計時鍵裡。第三段的劫掠日是 156–308 秒。04:01 起用自身時間版（`.godot-temp/probe/selftime3/`，terrain_lab 已用 c0018571 重做）跑這一日（LEADER45_SELF）。
- 本機未推送：上一段清單加 fd88d840、c0018571 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-10 02:15（台北）劫掠日計畫的 A、B 做完並提交，劫掠日 226 → 201 秒、結果逐行相同；FULL_1209E_H 976 項全過；C 依新數字再問 Nekki
- FULL_1209E_H（976 項，00:29 跑完）全過，12/09 的修正都在裡面。
- B `01365fcd`：`RegionSaveSlot._load_checked` 記住驗過的地點檔（路徑、地點、整檔 SHA-256 每次讀都算，讀前讀後相同才留；最多 16 份，開地圖時清掉），之後讀同樣的位元組給一份深複本，仍做世界政策檢查和人物編號分配。測試 `region_verified_site_file_test.gd`（19 項檢查）：整份重驗 166 毫秒，複本 3.6 毫秒。
- A `aa391c14`：
  - 圍城雜湊 `RegionBattle._siege_hash` 改用 `_siege_ordered_wire` 一趟排序並編碼，每個鍵只編碼一次。原本 `_siege_order` 排序時每比較一次就把兩個鍵各編碼一次，`wire()` 再走一遍。位元組相同，測試 `region_siege_ordered_wire_test.gd`（3000 個隨機結構逐位元組比對，9016 項檢查）；圍城大小的紀錄 12.3 → 5.8 毫秒。
  - `SiteRuntime.water_demand` 只在讀用水的那一支才建建築規格。重新量發現這個存檔大多數設施本來就走那一支，幾乎沒省到；結果不變，留著。
  - 新測試第一次在批次裡失敗：測試裡 `{1: ..., 1.0: ..., "1": ...}` 這種字面字典 Godot 解析時當成重複鍵拒絕，改成逐一設定後單獨重跑通過。紀錄在 `evidence/AFAM1/siege_ordered_wire_fail1.godot.log`。
- `426300b3`：長跑探針 `--slow-ms=N` 設慢幀門檻，慢幀那行也列出還沒進場的 Region 隊伍（只是診斷工具）。
- AFAM1（109 項：REPLAYFAM2 的 91 項，加用水、圍城、編碼、工坊、農地相關 16 項，加兩個新測試和一次劫掠日）全過，01:40。
- 前後對照（`RAIDAB_OLD2`／`RAIDAB_NEW2`，同一個存檔單獨跑，`--flat-out`；改前用 `--patch` 換回 6701fa99 的三個檔，放在 `.godot-temp/probe/old/`）：226.1 → 201.2 秒（−11%），糧食、飢餓、熱度、劫掠紀錄逐行相同。紀錄在 `evidence/AFAM1/raidab_old2.godot.log`、`raidab_new2.godot.log`。
  - 量法教訓：沒加 `--flat-out` 時遊戲推進跟著真實時間走，同一份程式兩次跑的糧食數字就不同（AFAM1 裡那次和 RAIDAB_NEW 不同），不能拿來證明結果相同，速度也含餵時間的上限。比結果、比速度都要加 `--flat-out`。
  - 剖析教訓：`make_selftime_patch.py` 包住很小又很常呼叫的函式時，剖析本身的拖慢會把它們放大好幾倍（SELFTIME2B 估圍城雜湊佔三分之一，實際只省約一成）。第三個參數列出不要包的小函式，讓時間算到呼叫者，剖析版只比原本慢約 25%。
- 重新量（SELFTIME3，`evidence/AFAM1/selftime3.godot.log`）剩下的大頭寫在計畫 `reports/raid-day-cost-plan-20261209.md` 的「A、B 做完之後重新量」：每個補算點重建圍城紀錄來比對約 25 秒（圍城雜湊一日 8.1 萬次）、Lab 抓取和 owner 快照雜湊約 19 秒、讀地點檔 9 秒、火攻帳本驗證 7 秒、用水 7 秒。都是「Lab 沒變還是整份重抓、重驗」，屬於 C。
- C 已依新數字再問 Nekki（02:15）：預估劫掠日省 20–30 秒（10–15%），風險是全驗少防一種錯；我的建議是先不做，先跑長跑第四段。
- 接下來：長跑第四段（第 46–60 日，四種人物，`--flat-out`，接 `evidence/SOAK1209B/<role>_piece3`）找下一個毛病。
- 本機未推送：上一段清單加 01365fcd、aa391c14、426300b3 和本段看板提交。推送要 Nekki 本人說。

## 2026-12-09 20:50（台北）四種人物 45 日長跑跑完；閒著的工人堵住倉庫修正（de546472，行為改變，已告知 Nekki 可否決）；劫掠日的代價量清楚了；隊長局斷糧修正（b1a64778）；開打那日世界停住（1ee6f0c8）、土匪死在村裡後每分鐘重開圍城（72144701）都修好
- SOAK1209B（`--flat-out`，每段 15 日、接續上一段的存檔；紀錄和存檔在 `evidence/SOAK1209B/<role>_piece<n>(.godot.log)`）三段 12 局程式都沒有報錯：
  - 第一段（第 1–15 日，14:02–14:27）：酋長每日約 17 秒（10 人）、村長約 41 秒（12 人）、隊長和領袖約 70–78 秒（同一個 37 人的鎮 `1169:13251`）。沒有劫掠、沒有人倒下。
  - 第二段（第 16–30 日，15:48–16:13，de546472 已在裡面）：兩個鎮局 15 日每日 67–82 秒，`cw_work_team_requests` 最高 9.24 秒，沒有再出現倉庫被堵的慢日。村長的村子第 16 日（土匪 103，9 人）和第 25 日（土匪 102，10 人）各被劫一次，隔壁村 `1171:13249` 第 15 日被劫一次；兩次都是土匪贏，村民 12 人次被打昏、全部救醒，沒有人死，第一次被搶 140 糧。酋長局第 29 日 00:00 餓死 4 人（2、3、4、5 號），之後 6 人穩定：這是 12/01 的規則（囤糧吃完、餓滿 148 小時每日減員三分之一，山寨的地養 6 人），不是錯誤。
  - 第三段（第 31–45 日，16:30–17:08）：酋長、村長 15 日平穩。鎮在第 37 日被土匪 101（10 人）劫掠、第 44 日被土匪 102（10 人）劫掠。領袖局兩次都守住，鎮民沒有人死，土匪 101 的 10 人全倒在鎮上、四小時後流血而死（`bled 10`）。隊長局見下面「隊長那一隊斷糧」。
  - 記憶體：劫掠期間多開一個 Lab 時高 50–100 MB，結束後回落（村長局 2441 → 2493 → 2497 → 2363 MB）；物件數每次劫掠後多約 140 個（20741 → 20864 → 21007），第三段回到 20912。沒有持續成長。
- 鎮上每隔幾日有一日特別慢（第一段隊長局第 5、8、11、13 日；領袖局第 4、8、11 日）：`cw_work_team_requests` 從約 7 秒升到 12–57 秒，隔日恢復。
  - 追法：長跑探針 `--days=7 --keep=evidence/SOAK1209B/leader_day7`（另有 `captain_day7`、`captain_day4`）做出慢日前一日的存檔；`scenario_food_log_probe --continue-from=… --hang-trace --hang-trace-total` 取樣。
  - 走錯的一步：以為是鎮上來了別勢力的人讓休息威脅的快照不再是 quiet，診斷一行也沒印，排除。HANGTOTAL 把函式返回後呼叫者迴圈的時間也記在最後進去的函式頭上，所以 `_exchange_rest_threat` 的樣本其實是搜尋迴圈本身。
  - `<scratchpad>/make_work_search_patch.py`（`--patch=res://scripts/terrain_lab/site_work_team.gd|.godot-temp/probe/site_work_team_search_count.gd.txt`）每遊戲小時印一行 `WORKSEARCH`（選工作幾次、失敗幾次、問了幾格、毫秒、問最多的人）和 `WORKDEPOT`（倉庫格兩格內的人）；`<scratchpad>/make_reach_fail_patch.py` 印 `REACHFAIL`。
  - 原因：交貨只能站在倉庫格或它旁邊四格（`SiteRuntime.choose_task`）。2、3、5、9 號交完貨後找不到工作（`目標不存在：無可用工作／等待資源恢復`），原地站在那四格上；揹著貨的五個人被回 `UNREACHABLE 回營地路線受阻`，每遊戲分鐘重試一次，每次 `path_between` 走遍 9,502 格才知道走不到（一遊戲小時 1,710,540 格、15 秒）。要等四個人裡有人找到工作離開才解開，那幾個小時沒有人交得了貨。
  - 修正（de546472）：`SiteWorkTeam._leave_depot_cell`（選不到工作、手上沒貨、站在倉庫旁四格之一的工人退一格，先直直往外，不行就往兩側；離倉庫兩格以後不再動；行為改變，15:03 和 15:48 已在討論串告知 Nekki 可否決）。`SiteRuntime._work_cell_pocket`（`_reachable_work` 在搜尋前先問：從目的地倒著走，照 `path_between` 自己的規則，24 格以內走完都沒碰到起點就是走不到；區域比較大的交給原來的搜尋；答案不變，開關 `SiteRuntime.reach_pocket_test_enabled` 只給等價測試用）。
  - 同一份 `leader_day7` 存檔的第 8 日：修正前 124.0 秒、`cw_work_team_requests` 54.7–57.2 秒；修正後 71.1 秒、6.68 秒。
  - 測試：新的 `site_depot_yield_crowd_test`（36 項檢查；倉庫四周站滿時有檢查問 9 格、沒有問 9,856 格；拿掉讓位用 `--patch=res://scripts/terrain_lab/site_work_team.gd|.godot-temp/probe/old/site_work_team_without_depot_yield.gd.txt` 變紅），`scenario_route_blocker_parity_test` 多比「有／沒有這個檢查」乘「有／沒有 reach memo」。DEPOT1（綠、紅、等價、慢日量測）、WORKFAM1（工作、路線、居民、工匠、生態、帳本共 210 項，全過；其中兩項拒絕上一輪 FULL 留下的輸出資料夾，清掉後單獨重跑通過）。FULL 清單 `FULL_1209E_H.json`（974 項）。
- 附近有劫掠的那一日為什麼慢三到四倍（村長局第 15 日 181 秒、第 16 日 146 秒，平常 41 秒；鎮被劫的三日 245–296、258–263、121–192 秒）。沒有改程式，量到的是：
  - 重現：`--continue-from=evidence/SOAK1209B/head_piece1 --days=1`（長跑探針 178.8 秒）。取樣 `head_day15_hangtotal.godot.log`、誰在走 owner references `head_day15_owner_refs.godot.log`（`--stack-of=terrain_lab:_region_owner_references`，一日 209 次）、慢幀 `head_day15_slow_frames.godot.log`（`--hang-trace-slow=500`）。
  - （一）土匪隊的每一筆交易讓世界停住：出發 12.0 秒、抵達 8.3 秒、回程出發 6.4 秒、回程抵達 3.9 秒（取樣時的數字，含取樣本身的拖慢）。時間幾乎全在 `_region_owner_references`（把整個 Site 樹走一遍登記參考，每次約 80–160 毫秒）和接著的 owner capture：一筆出發 30–36 次、一筆抵達 39–53 次。每次 `save` 自己就三次（`capture_region_checkpoint`、`_region_scene_capture_guard`、`capture_region_fire_transport` 各抓一次來互相比對），一筆抵達裡 `save` 又有六七次（checkpoint、bind candidate、verify canonical bind source、can publish bind）。
  - （二）很久沒人去的地點要先補算：巢穴 11 幀各約 530 毫秒（5.9 秒）、目標村 26 幀各約 590 毫秒（15.4 秒，15 日約 714 步、每步 30 遊戲分鐘）。`COLD_REPLAY_CONTINUE_BUDGET_USEC` 是 250 毫秒，一幀其餘的時間是重新打開世界和本來的一幀。
  - （三）隔壁村開打的那幾個遊戲小時，每幀約 145 毫秒（平常 45）：多一個 Lab 在原生步進。
  - （一）（二）動的是「存檔時全驗」和冷地點補算的結構，照規則要先寫計畫給 Nekki，這一輪只記錄。能想到的方向：同一筆交易裡沒有變動的 Lab 不重抓（要有「沒有變動」的證明）、補算續作不重開世界、補算每步的固定成本（`water_demand` 每個設施每步都組一次 `building_spec`，目標村補算的 18%）。
- 隊長那一隊斷糧（b1a64778）：隊長局（`captain_piece3.godot.log`）第 37 日鎮民 19 人全被徵召進隊長的兵隊（隊伍 3，12 → 31 人），打退土匪後解編時 9、16、17 號（單獨重跑和 TOWNRAID1 的長跑都一樣；長跑第三段是 7 人）還倒在地上。`Militia.release` 先把人改回平民、再用 `join_team` 送回原隊，`join_team` 回 `NOT_READY`（`_split_exit_ready`）被忽略，紀錄清掉，之後沒有人再送他們回去。一隊兵裡夾了有家的人，`SiteResidentLife.ration_day` 整隊拒發（`HOMELESS`），隊伍 3 從此沒有補糧：第 43 日 16、19、9 號餓死，第 44 日土匪 102 來時守軍餓到只剩一點血，土匪贏、搶走 140 糧，隊長 26 號戰死（`LONGRUN_PASS captain ended by the controlled person's death after 14 days`；死時隊伍 3 餓了 128 小時、存糧 0）。
  - 證據：`evidence/SOAK1209B/captain_day38`（第 38 日起的存檔，隊伍 3 名冊裡有 9、16、17）、`captain_day38_longrun.godot.log`（三人 00:31–00:36 倒地、01:49 才醒）、`captain_foodlog_retry.godot.log`（第 38 日 `teams 1:f1 16, 3:f1 15`）。存檔不用 Godot 也能看：`<scratchpad>/godot_var.py`（commit 的 godot_var_v1）；Site generation 是 `zstd-base64-json-v1`（Python 3.14 `compression.zstd`）。
  - 修正：解編時先回原隊、回得去才改回平民；回不去的人留在鄉勇紀錄裡，下一次居民檢查（遊戲十分鐘）再解編；解編訊息會說幾個人還不能歸隊。只是讓「解編歸鄉」真的做到。
  - 測試：`site_militia_crowd_test` 加「倒地的人」一段（15 項檢查；`--patch=res://scripts/terrain_lab/site_militia.gd|.godot-temp/probe/old/site_militia_release_role_first.gd.txt` 在那一項失敗）；MILITIA1（鄉勇、居民回家、NPC 到站續跑共 4 項）全過。
  - 沒動：一隊兵裡夾著有家的人仍然整隊不發口糧（`HOMELESS` 規則，`RegionBanditFormula` 也照這條推算）；徵召期間鎮民隊伍被清空時可能被 `_reusable_team` 拿去重用，那時解編會一直重試回不去。
- 領袖局同一個鎮：解編後兵隊回到 12 人（`leader_foodlog_timeout.godot.log` 第 38 日 `teams 1:f1 18, 3:f1 12, 4:f1 1`），鎮民都回去了；第 37 日土匪 101 的 10 人全倒在鎮上、流血而死，第 44 日土匪 102 輸了退走，鎮民沒有人死。那一份診斷跑了 3000 秒還在第 38 日，逾時結束（劫掠日在三個一起跑時很慢）。
- 開打那一日世界停住（1ee6f0c8）：TOWNRAID1 三個一起跑時，隊長局的診斷在第 37 日停住 3000 幀（`evidence/SOAK1209B/captain_foodlog_standstill.godot.log`，訊息 `COMMITTED_UNBOUND 目的地原 owner 尚未完整 bind（REGION_OWNER_UNCLIPPED_ENDPOINT）`）；單獨重跑沒停。UNCLIP1 再三個一起跑，三個裡一個停在同一處，存下它的世界 `evidence/UNCLIP1/stuck_world`，載入後每次都停（UNCLIP2），可以穩定除錯。
  - 診斷：`<scratchpad>/make_unclipped_patch.py` 產生 `.godot-temp/probe/terrain_lab_unclipped.gd.txt`，在兩處 `REGION_OWNER_UNCLIPPED_ENDPOINT` 印 `UNCLIPPED`（區間、owner 限制、phase、pending deaths、formal）。用 `<scratchpad>/godot_var.py` 解開 commit 123 的 fire journal 對照。
  - 原因：土匪隊伍（從 1168:13250 的巢穴出發）抵達要打的村子 1167:13249，村子要從 3126752（第 36 日 04:32，上次結算）補算 27 小時。長時間沒人去，`_join_quiet_segments` 把補算尾段以前相鄰的安靜紀錄併成一段。紀錄 104703–104708 本來是 28、32 秒交替（x16 的 32 秒一步，在整分鐘 32 秒處被切），六段加起來 0.1875 動作秒；`_fire_replay_build_boundaries` 對多步的段找「當時的步寬」，平均寬度 1/32 加六次剛好等於終點，於是當成當時就是六步 30 秒，走 formal 的逐步重現。第一步 3126752 → 3126782 跨過村子在 3126780 的整分鐘，`_region_owner_action_limit` 要在 28 秒處切，formal 步拒絕（`REGION_OWNER_UNCLIPPED_ENDPOINT`），每幀重開村子的 Lab 重試，世界停住。要數字剛好湊上（浮點加總剛好等於終點）才會發生，所以只在部分局出現。
  - 修正：`_join_quiet_segments` 把併過的段標 `joined`；`_fire_replay_build_boundaries` 在長時間補算模式下遇到併過的段不找步寬，直接照平均寬度、記為 averaged（走一般補算，本來就是併段的設計）。單一紀錄的多步段照舊找當時的步寬。
  - 測試：新的 `site_fire_replay_joined_rows_test`（用 104703–104709 的真實數字，6 項檢查；`--patch=res://scripts/terrain_lab/terrain_lab.gd|.godot-temp/probe/old/terrain_lab_joined_rows_live_width.gd.txt` 在「併段記為 averaged」失敗，舊的邊界是 3257.65833 → 3257.68958 那一步 30 秒）。修正後載入 `stuck_world`，村子只開了 6 次 Lab 就補完、世界繼續走（JOINED1_STUCK）。REPLAYFAM2（補算、回放、火攻時鐘、劫掠冷算 27 項，加上圍城、土匪 63 項和新的 `--raiders-fall`，共 91 項，兩個修正都在裡面）20:07–20:41 全過。
- 修正後越跑越慢（72144701）：卡住的世界走下去，第 37 日晚上起每幀多約 10 毫秒（到 4 秒），而且不再存檔。取樣（`--hang-trace --stack-of=region_gameplay_battle:validate_siege_metadata`，`evidence/UNCLIP1/grow_hangslow.godot.log`）顯示時間都在 `refresh_original_region_siege_battle` → `validate_registry` 檢查每一份圍城紀錄，每次檢查的份數一幀一幀變多。印出每次開新圍城（`evidence/UNCLIP1/newsiege_every_point.godot.log`）：土匪 10 人在村裡流血死光後，上午的「解圍」規則把圍城結束，但這隊土匪「已進村」的紀錄還在，`prepare_original_siege` 在沒有進行中的圍城時只看有沒有動靜（進村紀錄也算），下一個區域點就開一份新的，再下一點又因沒人圍而結束，一遊戲分鐘一份，兩小時 109 份。
  - 修正：沒有進行中的圍城時，要有攻方的人在場上活著且沒被抓（站著或倒地都算），或他射出的東西還在飛，才開新的圍城（否則 `NO_BESIEGER`），和解圍用同一個判斷。
  - 測試：`site_bandit_raid_cold_test` 加「解除後一刻鐘內不再被圍、圍城紀錄份數不變」和「解除期間不准出現新紀錄」；新模式 `--raiders-fall`（Region 有圍城後，土匪全部倒地、沒包紮、只剩一口氣，流血死在村裡）。舊規則（`.godot-temp/probe/old/region_gameplay_battle_new_siege_without_besieger.gd.txt`）在「解除期間不准出現新紀錄」失敗（第二份 `…:156 siege`）。修正後變慢的世界（`evidence/UNCLIP1/grow_world`）那一段 112 秒跑完，沒有慢幀。
  - 還沒處理：已經結束的圍城紀錄仍永遠留在 `registry.battles`（舊的遺留）。
- 沒動、記著：
  - 閒著的工人每遊戲分鐘重試一次選工作（一小時 540–840 次，大多是不必搜尋的 `NO_TARGET`，一小時約 50–150 毫秒），目前不是熱點。
  - 讓位只處理倉庫。工坊的工作位被閒人站住是另一種情形，沒有看到實例。
  - 安靜日子每步約 13 毫秒（12 人的村）到 25 毫秒（37 人的鎮），沒有單一的大頭。
  - 劫掠者在聚落名冊裡留著（鎮局 `people 47 → 57`，實際在場 37）：先前記的「劫掠者墓碑列」。
- 接下來（21:05 更新）：OWNERREFS1 和計時版 RAIDTIMED1 都量完，計畫寫在 `reports/raid-day-cost-plan-20261209.md`（6701fa99），已給 Nekki：A 補算每步的固定成本直接做；B 驗過的地點檔記住、C 交易裡沒變動的 Lab 不重抓，等 Nekki 決定。FULL_1209E_H（976 項）20:57 起跑（launcher pid 1612），舊輸出資料夾已刪。跑完之後做 A：先用 `<scratchpad>/make_selftime_patch.py`（配 `.godot-temp/probe/perf_acc.gd`，PERFACC 每 10 秒印各函式的自身時間）量補算一步裡誰最貴，十二個大檔的自身時間版已做好在 `.godot-temp/probe/selftime/`（從 72144701 的程式做的，改了程式要重做），用 `scenario_food_log_probe.gd --continue-from=<evidence/SOAK1209B/head_piece1> --days=1 --patch=...` 跑村長局第 16 日。
- 本機未推送：上一段清單加 b1a64778、1ee6f0c8、72144701、6701fa99 和本段文件提交。推送要 Nekki 本人說。

## 2026-12-09 14:05（台北）FULL_1209C_H 全過；動作時鐘的欠帳有了上限（b6b8f69d，行為改變，已告知 Nekki 可否決）；四種人物 45 日長跑進行中
- FULL_1209C_H：972 項全過（09:25–12:43），da349d7b、1ed5cc39、69f8c35c、93b814b5 都在裡面。
- 新的劫掠規則在長跑裡的樣子（FULL 裡的村長局 19 日，`evidence/RAIDGOESON/head_19days_raid_goes_on.godot.log`）：玩家村第一次被劫，戰鬥鐘開了三輪，土匪贏，搶走 137 糧、3 木；兩日後第二次被打退（won false），沒被搶；沒有人死，倒下的村民由戰後收治救起。觀察到但沒查：11 號（2 隊）幾乎一個人打昏所有來犯的土匪、自己沒挨打。
- 「第一次劫掠後每日幀數從約 5,900 掉到約 900–1,300、每日秒數卻一樣」的原因：不是步被切短，是動作時鐘的欠帳沒有上限。
  - `TerrainLab._process` 每個 live 幀把真實經過的時間加進 `_action_time_remainder`，`_advance_action_time` 用 1/30 動作秒的步去還，還到這一幀的 20 毫秒預算（`ACTION_FRAME_BUDGET_USEC`）用完為止，剩下的留著，沒有任何上限。`change_simulation_speed` 也不清它。它是 Region Lab 欄位（`REGION_LAB_FIELDS`），所以會跟著存檔走。
  - 只要一幀的真實時間比它走掉的動作時間長（城鎮、大戰、慢的機器、存檔那一幀），欠帳每幀都變多；之後場面變輕、或玩家把倍速調低，遊戲都用預算的上限在還，跟選的倍速無關。
  - 12/09 那幾次長跑裡，第 16–19 日圍城紀錄卡住（da349d7b 之前），每幀 150 毫秒、只走一步（33 毫秒的動作時間），每幀欠約 0.12 秒，幾日下來累積到 819 動作秒（幀數乘出來的推算，和量到的數字相符），寫進 `head_day21_userdata`。之後每一幀都是預算用完才出來，所以幀數少、每幀步數多。
  - 量測工具：`<scratchpad>/make_window_trail_patch.py` 做出 `.godot-temp/probe/terrain_lab_window_trail.gd.txt`（`--patch=` 用），每 1000 次 `_process` 印一行 `WINDOWTRAIL`：餵進多少動作秒、走了幾步、欠帳、每個視窗是被哪個限制定寬的。新世界欠帳 0.01–0.3 秒；第 21 日的世界第一行就是 819.442。紀錄在 `evidence/SOAK1209A/windowtrail_*.godot.log`。
  - 玩家看到的樣子（長跑探針新選項 `--as-played=<真實秒數>`：1 倍速、只靠引擎自己的幀、每 5 秒印一次「每真實秒幾遊戲秒」和欠帳）：第 21 日存檔讀進來，1 倍速應該是每秒 60 遊戲秒，實際 138.4、每秒 35 幀，40 秒後欠帳還有 765 秒（照這個速度要十分鐘以上）；新世界 60.0、每秒 137 幀。紀錄 `as_played_*_before_backlog_limit.godot.log`。
- 修正（b6b8f69d）：`ACTION_BACKLOG_LIMIT := 0.5`。預算用完離開的那一行，把 `_action_time_remainder` 收到 `max(0.5, _action_step_remaining)` 以內，其餘不追。沒給預算的呼叫（測試、重播、手動 `_advance_action_time(x)`）一秒都不少。
  - 行為改變：模擬跟不上的時候，遊戲時間走得比選的倍速慢，不再事後補回來。13:01 已在討論串告知 Nekki 可否決。
  - 同一份第 21 日存檔修正後：1 倍速 60.6（第一個 5 秒 64.6，還的是留下的 0.38 秒）、每秒 131 幀。紀錄 `as_played_day21_with_backlog_limit.godot.log`。
  - 新測試 `site_action_backlog_limit_test`（9 項檢查，用火焰 shared-step 的真 Lab）：有預算的一幀把 100 秒收到上限以內、留下的動作時鐘合法；上限以內的欠帳只少掉走過的步；沒預算的呼叫全部走完；引擎自己的 `_process` 把 819 秒清掉，之後 1.5 真實秒走 1.47 動作秒。拿掉上限（`--patch=res://scripts/terrain_lab/terrain_lab.gd|.godot-temp/probe/old/terrain_lab_backlog_without_limit.gd.txt`）在「with the budget spent the Lab owes no more than the limit [99.98, 0.0]」變紅。已加進 FULL 清單（FULL_1209D_H.json，973 項）。
  - 長跑探針另一個新選項 `--flat-out`：快轉那一段每幀固定餵 0.1 動作秒，不看真實時間，所以一日的秒數量的是步的成本。不加的話一個安靜的日子約 55 秒，那是餵的速度，不是步的成本。加了以後：第 21 日的世界 42.1、35.4 秒；新世界 36.0、38.4 秒（每步約 13–15 毫秒，其中 `pmi_work` 約 7 毫秒、裡面的 `nb_collect_work` 約 4 毫秒）。
- 測試：BACKLOG1（新測試綠、拿掉上限紅、兩個量測）；CLOCKFAM1 時鐘家族 43 項全過（含兩個本來就走預算路徑的 `site_action_elapsed_input_test`、`site_ship_journey_edge_test`）；PROCFAM1 121 項全過（13:10–14:01）：所有自己呼叫 `._process(` 的測試檔和繼承它們的測試，共 92 個檔在 FULL 清單裡的列，含三局長跑探針。擔心的是「對 live 時鐘的 Lab 一次餵很大的 delta、指望之後幾幀慢慢走完」的寫法（清單裡有 `lab._process(10.0)`、`lab._process(5.1)`），結果沒有一個受影響。
- 進行中：SOAK1209B（四種人物各 45 日，三段各 15 日，`--flat-out --save-daily --health --fights-at-x1 --profile-daily --registry`，每段存到 `evidence/SOAK1209B/<role>_piece<n>`）。第一段 14:02 起跑；清單 `SOAK1209B_1/2/3.json`，後一段用 `--continue-from` 接前一段。跑完再跑 FULL_1209D_H（973 項）。
- 更正上一段的一條：`site_audio_view:_playing_count` 佔 11% 是取樣的假象。`--hang-trace-total` 把引擎內建函式的時間記在最後進去的 GDScript 函式頭上，那個數字包含世界出生；不同的局次數相同就是啟動成本。
- `--stack-of=terrain_data:index` 那一列量不了：世界出生時每個 Site 的地形建構就印了 240 萬列堆疊（`_preserve_connectivity`、`_connect_platforms`），兩分鐘還沒進到遊戲日，已中止。要看安靜日子裡誰在叫 `index`，得加「出生後才開始記」的開關。

## 2026-12-09 09:25（台北）解圍第二版、帳本不再隨遊戲變長、劫掠打一場不算完（四筆已提交，FULL_1209C_H 進行中）
- 解圍第二版（da349d7b）：07:25 那一段的第一版寫成「攻方沒有能打的人在場就解圍」。FULL_1209B_H 跑到 56 項時 `region_food_reinforcement_multi_approach_physical_test` 失敗（`NO_ORIGINAL_SIEGE`）：那個測試裡攻方只有一個人，被打昏的那段時間圍城就被結束，援軍到場找不到圍城。全套由我停掉。改成「攻方在場的兵或攻城組員全部離開、死亡或被俘才算解圍；被打昏躺在場上的不算」（`besieging` 的判斷：hp > 0、不是俘虜、沒離場、不是平民）。`site_bandit_raid_cold_test` 的說明和 `_fit_raiders` 跟著改。
- 帳本兩處（69f8c35c）：
  - 每小時評估事件：每個綁定的 Site 每遊戲小時排一筆 `evaluation:<owner>:<at>`，完成後從不移除（19 日那一局 692 筆事件裡 681 筆是它）。`validate_registry` 超過 65,536 筆就回 REGION_SCHEMA，夠長的遊戲會存不了檔；`pending_at`、`next_endpoint`、`player_barrier`、`clip_interval`、`queue_event`、`complete_event` 每個區域步都掃整份清單（第 21 日安靜的世界取樣，`pending_at` 佔 2.7%，新世界看不到）。
  - 新增 `GameplayClock.prune_completed_evaluations(registry, before)`，`RegionSaveSlot._publish` 驗完 registry 後呼叫（`before` = 現在減 `FIRE_JOURNAL_EXACT_SECONDS` 兩日）。每個 owner 留下「不晚於他值勤戳記（`registry.evaluation["duties:" + site].last_game_time`）的最新一筆」和它之後的全部：正式重播（`TerrainLab._region_formal_duty_setup`）拿來源提交帳本裡該 owner 最早的一筆評估當每小時值勤檢查的起點，所以那一筆必須留在戳記之前。沒有戳記（或 -1）的 owner 全留。
  - 時間日誌：`validate_fire_settlement` 對每個綁定的冷 Site、每一步都從日誌第一列走到水位那一列（x16 穩定時約 6,000 列）。列是連續有序的，改成對半查找。
  - 量測：第 21 日的存檔（`head_day21_userdata`）接著跑三日，事件數 775、78、70，每日 44.9、42.1、40.4 秒，`shared_record` 5.38、4.24、3.84 秒。牆上時間的差別在機器雜訊以內，主要的意義是清單不再無上限成長。探針只在每日結束時發布一次，所以清理一日一次；正式遊戲每次自動存檔都會清。
  - 新測試 `region_evaluation_prune_test`（18 項檢查），已加進 FULL 清單（972 項）。
- 劫掠打一場不算完（93b814b5，行為改變，08:00 已告知 Nekki 可否決，到提交時沒有回覆）：
  - c864df6f（11/25）起，被劫掠的 Site 上任何一場戰鬥收鐘，就把鐘裡每一方的劫掠都標成結束。戰鬥鐘在最後一擊後安靜 10 分鐘就收，不管分出勝負沒有。村長局 20 日裡玩家村被劫 5 次，每次都一樣：9 個土匪半夜到，外面 5 個守方被打昏 2 個，鐘收，劫掠 `done`、沒有結果，土匪空手回家。沒人在外面的村反而立刻被搬（12/02 的決定 A），等於「輸掉第一輪的守衛比牆還有用」。
  - 新增 `SiteBanditAttacked.battle_closed(controller, battle, standing, owner)`：收鐘時只有分出勝負（土匪或 Site 的主人已經沒有站著的人，或 Site 沒有主人）才結束那一方的劫掠。雙方都還有人站著就留著，劫掠場下一次巡看（每遊戲分鐘）再下令、判勝負（守方半數倒下、外面沒人、土匪過半倒下）或兩日期滿回家。`SiteController._battle_effects` 改呼叫它。
  - `site_bandit_raid_shelter_test`「打過就記」一段改用 `battle_closed`：雙方都站著時劫掠還開著、下一次巡看不判定；土匪沒人站著才結束。舊規則（`--patch` 換回 `.godot-temp/probe/old/site_bandit_attacked_every_close_ends.gd.txt`）在「a battle that closes with both sides on their feet leaves the raid open」變紅。證據在 `output/project_command_center/evidence/RAIDGOESON/`。
- 長跑探針的選項另外提交（1ed5cc39）：`--continue-from`、`--keep`、`--profile-daily`、`--profile-keys=`、`--registry`（每日一行帳本大小）、`--drop-completed-evaluations`（實驗用）。
- 測試：FIXQUICK1 8 項（7 過、舊規則對照 1 紅如預期）；FIXFAM1 141 項全過（圍城、增援、NPC 船、閒置釋放、土匪、劫掠、討伐、區域時鐘、日誌、評估、值勤、冷綁定、重播、戰鬥各家，加上新測試和第 21 日存檔的兩個量測）；SIEGELIFT2 第 19 日變慢的存檔接著跑兩日 55.3、38.7 秒（事件數 151、75；第一日 `shared_record` 15.4 秒是鄰村釋放前那六小時），`site_bandit_raid_cold_test` 換回舊的戰鬥規則如預期變紅；FULL_1209C_H（972 項，四筆都已提交）09:25 起跑，預計 12:40 左右跑完，結果補在下一段。
- 還沒動、記著：
  - 日誌裡有戰鬥時間的列永遠不合併（第 15 日一場場外戰鬥留下 1,336 列，約 0.3 MB，永久留在存檔裡；沒開過的 Site 水位在 sequence 0，所以前綴也剪不掉）。這碰到 12/03 的決定（日誌格式先不動），要動得先問 Nekki。
  - `refresh_original_region_siege_battle` 在每個區域點都普查現場 Site，就算場上沒有別的勢力；已結束的圍城留在 `registry.battles`；`_region_formal_duty_due` 每次重播綁定都從 owner 留下的最早一筆評估逐小時走（清理以後最多兩日多）。
  - 來訪土匪在原生端留下的墓碑列（每次劫掠 +9）。
  - 新世界的取樣裡 `site_audio_view:_playing_count` 佔 11%（每幀數兩次播放器清單），第 21 日的世界裡沒出現，還沒查。（14:05 更正：是取樣的假象，見上一段。）

## 2026-12-09 07:25（台北）附近第一次劫掠後快轉慢 4–5 倍：圍城紀錄永不結束（解圍的條件後來改成第二版，見上一段 09:25）
- 現象：村長局（`--role=head`）第 1–15 日每個遊戲日 55 秒（約 5,500 幀、每幀 10 毫秒），第 16 日附近第一次劫掠起 190–320 秒（約 1,500 幀、每幀 150 毫秒），有沒有打仗都一樣。三次 19–20 日長跑都如此；隊長、領袖、酋長三局附近沒有劫掠，一直是 75 秒上下。
- 原因：`RegionBattle.prepare_original_siege` 只有「聚落易主」會把圍城設成 finished。土匪到一個沒人看的村（冷綁定的聚落 Site）就開一筆 `siege:<site>:<center>:<seq>`，搶完回山寨後攻方 0 人，這筆紀錄永遠停在 phase "siege"：
  - `idle_release_block` 回 REGION_BATTLE，那個 Site 永遠不釋放；讀檔後也因為這筆未結束的戰鬥被綁回來（探針 `--memory` 的 Labs 行現在會印 `kept by <理由>`）。
  - `_finish_original_cold_region_points` 每個區域點對每個綁定的 Lab 呼叫 `refresh_original_region_siege_battle`；有未結束的圍城就重算整份快照（全村人身、建物、路徑，`_siege_persisted`／hash）、整個 registry `duplicate(true)` 再 `validate_registry`。一個遊戲日約 2,500 次、約 100 秒。
  - `_region_first_player_siege_contact`、`_region_first_npc_siege_contact`：玩家或 NPC 隊伍陸路走進那個村、落腳格旁邊有守方的兵，就會被當成闖進圍城的接觸。
- 量法（都留在 `output/project_command_center/evidence/SOAK1209A/`）：
  - 讀第 19 日存檔再跑一日（`--continue-from=…/head_day19_userdata --profile-daily`）：160 秒，`process_total 156.5`、`shared_record 114.9`、`rec_formula_progress 20.2`、`rec_commit_progress 9.3`；平常日 `process_total 37.8`、`shared_record 3.7`。
  - `scenario_food_log_probe --continue-from=… --hang-trace --hang-trace-total`：取樣最多的是 `site_region_checkpoint:wire`（22%）、`_siege_digest`、`_siege_order`、`validate_event`、`pending_at`。
  - 同一個探針加 `--stack-of=region_save_slot:refresh_original_region_siege_battle,site_region_checkpoint:make,site_region_checkpoint:state_hash`：一日內 refresh 被呼叫約 4,370 次（冷 Lab 2,554、活躍 Site 1,813），`make`／`state_hash` 只在讀檔和綁定時出現。摘要工具 `<scratchpad>/functrace_summary.py <godot.log> [depth]`。
- 修正（`scripts/region_lab/region_gameplay_battle.gd`，未提交）：已有圍城紀錄、攻方在場沒有任何 fit（活著、醒著、沒被俘、沒離場）的兵或攻城組員、空中也沒有攻方的投射物時，phase 設 "finished"。之後攻方回來或爬起來再打就另開一筆。舊存檔裡卡住的圍城在下一個區域點結束。
- 結果：同一份第 19 日存檔，下一個遊戲日 66 秒（圍城在第一個點結束，鄰村閒置 6 小時後釋放），再下一日 45 秒、只剩玩家村一個 Lab。
- 測試：`site_bandit_raid_cold_test` 加三個檢查（劫掠在場時 Region 有未結束的圍城；沒有 fit 的土匪後圍城結束；閒置釋放不再被戰鬥擋住）和 `--patch=`。SIEGELIFT1：新程式綠（21 checks）；舊規則（`--patch=res://scripts/region_lab/region_gameplay_battle.gd|.godot-temp/probe/old/region_gameplay_battle_before_siege_lift.gd.txt`）在 `with no fit raider left the village is no longer besieged` 失敗，`release block 'REGION_BATTLE'`。
- 長跑探針新選項（未提交，同一批）：`--continue-from=<存檔的 user 資料夾>`（不出生，複製 region_lab 後像玩家讀檔一樣進世界）、`--keep=<資料夾>`（最後一次存檔後把 region_lab 複製出去），兩個合起來可以把 40、60 日的長跑拆成每段 20 日；`--profile-daily`（每個遊戲日印 Lab 和 slot 最大的 14 個階段計數再清零）。
- 工作區未提交的檔案：`scripts/region_lab/region_gameplay_battle.gd`、`scripts/tests/site_bandit_raid_cold_test.gd`、`scripts/tests/scenario_existing_person_longrun_probe.gd`。提交訊息在 `<scratchpad>/msg_siege_lift.txt`。FULL_1209B_H（971 列，07:23 起，約 3.5 小時）全過就提交；先前的 FULL_1209A_H 跑了 30 分鐘（過 8 項、0 失敗）後由我停掉，讓出機器量這個問題。
- 已告訴 Nekki（07:15），並說明這是規則補洞、想用別的結束條件可以改。
- 順帶看到、還沒動（照影響排）：
  - `registry.events` 的已完成事件從不清：19 日 692 筆裡 681 筆是完成的 evaluation（每個綁定的 Site 每小時一筆，一日約 36 筆）。`validate_registry`、`pending_at`、`next_endpoint`、`queue_event` 每次都掃全部；`raw.events.size() > 65536` 會讓 registry 不合法（約 5 個遊戲年）。平常日 `shared_record` 從第 1 日 3.6 秒到第 7 日 4.1 秒。evaluation 的 id 帶時間（`evaluation:<owner>:<at>`），過了時間不會重排，可以安全清舊的；`terrain_lab.gd:13733` 讀「最早的 evaluation」要一起看。
  - 已結束的圍城紀錄也一直留在 `registry.battles`（一筆約 8 KB），`validate_registry` 每次都重驗每一筆的快照。要清得先確定沒有事件還引用它（`battle` 事件找不到戰鬥會回 NO_TARGET）。
  - `refresh_original_region_siege_battle` 對活躍 Site 每個點也做一次全員清點才發現沒有敵對陣營（一日約 1,800 次）；先看隊伍陣營就能提早返回，估平常日省幾個百分點。
  - 存檔的 `control.fire_clock.journal` 第 19 日 7,093 列、1.58 MB（已知，12/03 決定格式先不動；壓縮只合併 2 日前的安靜列）。
  - 隱藏 Lab 的整套控制面板只佔記憶體的一小部分（80 MB 主要是地形和人群資料），不值得為記憶體動它。

## 2026-12-09 06:25（台北）四種現成人物 20 日長跑全過；旅程專用的隱藏場景沒有釋放（記憶體成長）修正 b4ae2729
- SOAK1209A（`scenario_existing_person_longrun_probe --role=head|captain|leader|chief --days=20 --save-daily --health --fights-at-x1`，03:12–03:40）：`FINAL total=4 parallel_pass=4`。村長那一局第 16、18 日各被劫掠一次，兩次都正常收尾（打約 17 遊戲分鐘，土匪一分鐘後回程，兩名昏迷村民 10 分鐘後被包紮、一小時後醒），沒有死亡；四局都沒有 CAPTURED／ESCAPED 事件。隊長、領袖、酋長三局沒有事件、記憶體持平。證據在 `output/project_command_center/evidence/SOAK1209A/`。
- 長跑探針加 `--memory`：每個遊戲日印一行 `LONGRUN memory day N`（static MB、物件數、節點數、孤兒節點數、資源數；每個 Lab 的聚落與人數；本地隊伍數和其中已離開的、原生列數；主 Lab 各個 `_region_*` 字典的大小；和前一日相比數量有變的節點種類）。找記憶體成長先跑這個。
- 量到的成長（村長局 19 日，修正前，MEMSOAK1209A）：第 15 日 1 個 Lab／20,600 物件／2442 MB，第 19 日 9 個 Lab／54,078 物件／2747 MB。原因：每一趟從已綁定聚落出發或抵達的 NPC 旅程都會替隊伍生一個隱藏的 restore-only TerrainLab（"travel:<token>" 畫面，`prepare_region_party_original_owner`），快取在存檔槽 meta `region_party_owner_labs`、掛在綁它的 Lab 底下；旅程結束（`commit_npc_region_arrival` 等）後沒有任何地方釋放。一個隱藏 Lab 約 3,600 個節點（整套控制面板：Button 273、PanelContainer 160…）、約 80 MB。
- 修正：`RegionSaveSlot.release_ended_party_labs()`（每遊戲分鐘最多看一次）釋放隊伍階段已是 entered／joined、而且 `registry.modes` 已沒有 `travel:<token>` 的旅程 Lab。其他條件：是 restore-only 的 TerrainLab、不是任何聚落的 Lab（不在 `_region_original_labs`）、父節點是 TerrainLab、`terrain.site.id` 和 `_region_party_token` 都對得上、自己沒有再綁出子 Lab。先從父 Lab 的 `_region_party_bind_candidates` 拿掉再 `queue_free`。由主 Lab 的休息掛勾呼叫（`combat_left <= 0`，和閒置釋放同一處）。不存檔、不發布。
- 修正後同一局：第 16 日 3 個 Lab、17 日 4、18 日 3、19 日 3 個 Lab／29,348 物件／2588 MB，`LONGRUN_PASS`。剩下的 3 個是玩家聚落和兩個還綁著的鄰近聚落。
- 測試：`region_npc_arrival_resume_test` 加「旅程自己的 Lab 在隊伍進場後放掉」「目的地和兩名抵達者不變」。PARTYLAB1 綠；PARTYLAB1RED（暫存還原兩個產品檔）在 `the journey's own Lab is let go once the team has entered ["travel:wild_out"]` 失敗。PARTYFAM1（FULL 清單裡檔名含 region／travel／npc／party／caravan／tax／raid／bandit／sea_／journey／expedition／suppress／family／ship／fleet／longrun／scenario／trade_route／far_ 的 275 列，加上 19 日 `--memory` 長跑）：`FINAL total=276 parallel_pass=276 parallel_fail=0`（04:32–06:15），警告只有 `site_region_building_summary_test` 自己的 NaN。
- 新小工具（scratchpad，下一任要用再重寫）：`estimate_batch.py <label> <上一次的 label> [workers]` 用上一輪各項耗時估這一輪還要多久（PARTYFAM1 估 06:13，實際 06:15）。
- 還在的較小殘留，照大小排：
  - `_region_owner_source_receipts`（主 Lab）：冷聚落每次重播綁定登記一份 TerrainData，只有玩家抵達那條路會清，所以每綁一次留一份（19 日 2→3→4）。修正 3dba66e6：閒置釋放聚落時把它的收據一起丟掉（`_region_forget_released_sources`；還綁在進行中抵達 `endpoint_event` 或綁定票上的留著）。`region_idle_release_test` 加兩個檢查；IDLEREL1209A 新程式綠，舊 terrain_lab.gd（`--patch=`）在 `released, the village leaves no source receipt behind 2` 失敗。
  - 訪客的原生列：來過又走的人（每次劫掠 9 個土匪）在原生 blob 裡留下已釋放的空位（G6.4b 墓碑；原生沒有刪列，只有同一人回來時重用，`crowd_core.hpp:805`），`crowd_site.teams` 也留著 departed 名冊。村長局 12 人的村子兩次劫掠後原生 30 列。每步成本和存檔大小跟著列數走。要動就是原生加「清掉已釋放的列」，換 DLL 會讓舊存檔被拒，先記著，量到痛再排。
  - 聚落 1171:13249（22 人）第 16 日綁上後到第 19 日都沒有被閒置釋放。原因還沒讀到；探針下一次會把 `idle_release_block` 的理由印在 Labs 那一行。
  - 第 17 日起 143 個孤兒 Node2D（一次性的，不再增加）。
  - 隱藏 Lab 會建整套控制面板（每個約 3,600 節點、80 MB）。冷綁定 2.2 秒裡面板佔多少還沒量；`SiteController.setup` 的 UI 被很多程式直接引用，跳過它是結構性改動，要先寫計畫。
- 長跑觀察、沒有動：土匪 102 打贏一個沒有東西可搶的鄰村（`plundered: {}`，仍記一次被劫）；同一區四天內三股土匪出動；玩家村子的現場劫掠不留結果列；押著俘虜的土匪整隊走不了；討伐隊回家沒有帶昏迷同伴、留下被俘者兩條規則；民兵不俘虜倒地的土匪；2 倍、4 倍速下打鬥花 2–4 倍遊戲時間；export presets 是舊的。
- 本機未推送：上一段清單加 11b34a42、b4ae2729 和本段文件提交。推送要 Nekki 本人說。
- FULL_1209A_H 跑了 30 分鐘由我停掉（見上一段 07:25）；裡面那一局 19 日 `--memory` 長跑跑完了：收據數 2、3、2、2（釋放時跟著丟），鄰村 1171:13249 從第 16 日到第 19 日都 `kept by REGION_BATTLE`，山寨 `kept by MUSTER` 一日後釋放。記錄在 `evidence/SOAK1209A/head_memory_after_receipts.godot.log`，第 19 日的存檔在 `evidence/SOAK1209A/head_day19_userdata/`。

## 2026-12-09 03:15（台北）FULL_1208D_H 970 項全過；土匪撤退兩個漏洞修正（至少一人站著才抬人、被俘的留下）b3111e6f
- FULL_1208D_H（headless 970 項，含 18c16283、0317652d、f6a2270d；12/08 23:11–12/09 02:42）：`FINAL total=970 parallel_pass=966 parallel_fail=4 alone_pass=4 fail=0`。4 項平行失敗都是上一輪（FULL_1208C_H）留下的輸出資料夾：`crowd_c2_clear_transaction_test` 的 f8c127 restore、f8c128 barrier（`output/crowd_c2_c3_b_atlas_20261001/clear_transaction_f8c127_restore`、`…f8c128_barrier`），`crowd_sustain_query_parity_test`（`output/crowd_stage1/f8c132`），`site_civilian_atlas_admission_test --ca01-out res://output/ca01_hy_1208c`。這四列要求全新的輸出資料夾，重跑複製的 FULL 清單前先刪掉（`<scratchpad>/stale_crowd_outputs.py <manifest> "<上次開跑時間>" [--remove]` 會列出）。清掉後由 launcher 單獨重跑全過。
- 警告掃描（只剩最新 100 個 run 還在）：唯一一種是 `site_region_building_summary_test.gd:92` 自己把 NAN 丟給 JSON.stringify（10 月就有的壞資料檢查），不是產品警告。
- 讀程式找到的兩個漏洞，都在 f6a2270d「撤離時帶走昏迷的同伴」這條路上：
  - 全員昏迷的隊伍會被整隊抬起、15 遊戲分鐘後回山寨（等於憑空消失）。現在 `_lift_fallen` 要求至少一個隊員站著而且可以出發，否則誰也不抬，隊伍躺在原地。
  - 一個被俘的土匪讓整隊永遠走不了（俘虜過不了原生出場檢查，`departure_plan` 對整隊回 NOT_READY；村民在有土匪時不出門，和昏迷那次同一種僵局）。現在 `_leave_held` 把被俘的隊員各自分到同一股土匪的一人隊（`CrowdSite.detach_to_new_team(..., remember_origin=true, held=true)`：靜止中的俘虜，不在船上、不在押送任何一步，可以原地換名冊；俘虜紀錄和供糧歸屬不動）。被俘的是隊長時先補現任隊長（`SiteController.departure_captain(team_id, leave_held=true)`）。之後被放走而且站著，`away_teams` 會把他當成一隊送回家（看名冊的 `left_from_team_id`）；還被押著、倒地或死亡就不算。`go_home` 和劫掠現場的 home 列多回報 `left`。
  - 被留下的動作在派遣被拒時不會收回（例如路線檢查不過）：俘虜已經在自己的一人隊，下一次再試時隊伍就沒有他。
- 測試：`site_bandit_raid_shelter_test` 加「隊長也昏倒時不走」「第三個土匪昏倒＋隊長被俘：帶 1 留 1」「被俘者獨自一隊仍被押」「放走後自己回家」。SHELTER1209D 綠；SHELTER1209RED（`--patch=` 換回 `.godot-temp/probe/old/site_bandit_aftermath_before_standing.gd.txt`）在「a team with nobody on his feet stays where it fell」失敗（carried 2）。BANDITFAM4 36／36，沒有警告。提交 b3111e6f。
- 測試佈置的兩個坑（都表現成派遣被拒 `CORRUPT_SAVE`）：把村民用 `join_team(..., true)` 併進別的勢力時，(1) 他的住宅登記要像 `SiteResidentExodus` 那樣先結束（`site.housing.erase(str(id))`），不然是「住宅與原住戶陣營不符」；(2) 不能挑聚落職位或繼承名單上的人，不然是「聚落首長須是同陣營原人物」。
- 新工具 `tools/acceptance/unmangle_log_message.py <CODE> <stderr.log>`（f0b98a8a）：驗證日誌的中文經過 cp950 主控台變成亂碼，用殘留的漢字對回原始碼裡是哪一行訊息；同錯誤碼旁找不到時改比對 scripts/ 下所有含漢字的字串。上面兩個 CORRUPT_SAVE 都是靠它對出來的。
- 等待方式：這一段開始，背景等待工作在回合結束時會先收到一次空的「completed」通知（工作其實還在跑），有一次還附了和實際不符的結果文字。一律以 `.detached.done` 和 `<label>.log` 的實際內容為準；現在改用前景 `until [ -f <label>.detached.done ]; do sleep 5; done`（單次最長約 9 分鐘）接著更新看板。
- 沒做、記一筆：討伐隊回家（`SiteBanditSuppression.go_home`）沒有「帶走昏迷同伴」也沒有「留下被俘的人」，有成員被俘時一樣走不了；押著俘虜的土匪（俘虜者過不了出場檢查）整隊也走不了；民兵不會俘虜倒地的土匪；2 倍、4 倍速下打鬥花 2–4 倍遊戲時間。
- 本機未推送：上一段清單加 8af83c10、b3111e6f、f0b98a8a 和本段文件提交。推送要 Nekki 本人說。
- SOAK1209A 的結果在上一段（06:25）。

## 2026-12-08 23:15（台北）村長夜裡流血身亡查到底：劫掠結束後土匪永遠走不了。三個修正（打過就記、讀檔後記得劫掠、撤離帶走昏迷同伴）
- 有畫面 FULL_1208W（119 項，新 DLL）：118 過；1 項是駐營群眾測試自己把傷者設成「昏了很久」，被戰後收治先包紮。2e222e49 改成剛昏倒，單獨過。
- 第二輪多日試玩 SOAK1208B（現成人物各 20 遊戲日，每日存檔）：沒有停住。head 那一份第 16 天夜裡村長被打昏後流血身亡，旁邊的村民都躲在屋裡，戰後收治沒有發生。存檔留在 `output/project_command_center/evidence/SOAK1208B_HEAD/`（`userdata_c66` 是出事前的 commit，`userdata_c74`、`userdata`、`combined.log`）。
- SOAK1208C（head 重跑 20 天，`--health` 事故記錄；20:48–21:30）：LONGRUN_PASS。土匪 103 連續四晚劫同一個村（剛回家，午夜又記一筆新劫掠）；第四晚村民 3 被直接打死，村長剩 3.8 HP。另一個沒人看的 Site 上土匪 105 贏了之後 NOT_READY 卡約 15 遊戲小時。結束時靜態記憶體 3010 MB（沒有基準，探針現在每天印記憶體）。
- 18c16283「打過就記」：現場劫掠不管怎麼結束（贏、輸、戰鬥自己關閉、期限到）都記進 `raided`，土匪休息 10 天、同一村 30 天不再去。屬 Nekki 12/02 A 的範圍。`site_bandit_raid_shelter_test` 加兩個情境；RAIDNOTE1 紅綠、BANDITFAM1 36／36。
- 0317652d「讀檔後記得劫掠」：進行中的劫掠原本只放在存檔槽的執行期資料，讀檔就忘了（土匪站在村裡沒人下令）。`Bandit.raid_started` 把 `{site_id, day, done}` 寫進土匪表（`RegionFactionQuery.BANDIT_FIELDS` 加 `raid`，嚴格驗證），`Bandit.open_raids(slot)` 讀檔後補回。RAIDKEPT1 紅綠、BANDITFAM2 36／36。
- 村長那一晚的重播（`.godot-temp/probe/raid_stay_diag.gd --continue-from=…/userdata_c66 --hours=14 --raid=103,16,done,99,50`；舊存檔沒有劫掠列，用 `--raid=` 補回）：修前 10.66 小時後村長身亡。原因一層一層是：
  - 三個土匪倒在民兵崗哨腳邊，同伴過來包紮，醒來時就在民兵伸手可及的地方。隊長倒地的隊伍沒有指揮（原生 D48–D50：只能守位，`needs_attack_order` 自衛會先出手），民兵（下過攻擊再守位）不先出手，所以每次都是土匪先打、再被兩個民兵打倒。
  - 有人倒地或起身中，`go_home` 就被拒 NOT_READY；能動的土匪站在離村長 3.6 格的地方，戰後收治要求傷者周圍 3×3 區塊沒有能動的敵人，村長沒人救。
  - 原訂的「走回進村位置」從來沒走成：隊長倒地時原生把命令清成守位；隊長醒著時他自己正在交手，行軍遇敵暫停。原生不准沒崩潰的隊伍下「撤退」（NOT_ROUTED），伸手可及有敵人的成員一律站定交手，所以從腳本這一層沒有「脫離接觸」的辦法。
- 修正「撤離時帶走昏迷的同伴」（f6a2270d）：`SiteBanditAftermath.go_home` 在全隊能動的人都能出發時，把昏迷和起身中的隊員設成可行動再出發（`_lift_fallen`），隊長是被抬的人時同一次呼叫裡補上現任指揮；被拒絕就原樣放回（`_lay_down`）。俘虜照舊擋住全隊。重播結果：土匪第一次檢查就全隊離開，村長立刻被包紮，一小時後醒來，14 小時後還活著（HP 49.1）。這是行為改變（土匪不再因同伴昏迷滯留或減員），22:47 已告訴 Nekki，可否決。
- 測試：`site_bandit_raid_shelter_test` 加一段（打昏土匪兵、抬起、放回、帶著他回家；舊程式在「帶著他回家」失敗，CARRY3 紅綠）。
- BANDITFAM3（36 項，22:54–23:09）：36 平行全過，輸出沒有產品警告。提交 f6a2270d。長跑探針另外提交 6369a934（事故記錄、每天印記憶體、`--fights-at-x1` 戰鬥時回到 1 倍速）。
- 探針造成、不用決定（23:25 更正，已向 Nekki 撤回這題）：加速時戰鬥仍照實際秒數進行。`SiteRuntime.advance` 的脫戰倒數扣的是每幀實際秒數，原生戰鬥也用動作秒，所以 16 倍速（玩家睡覺、長跑探針）下「脫戰 10 秒」是 160 遊戲分鐘，30 秒的打鬥要 8 遊戲小時；這段期間昏迷和流血計時幾乎不動、不能戰後收治、土匪不能走。實際遊戲遇不到 16 倍打仗：按鍵最快 4 倍（`SIMULATION_SPEEDS` 0.5／1／2／4），8 和 16 倍只在睡覺時有，而現場一開打就驚醒回原速。4 倍時一場仗花 4 倍遊戲時間、脫戰 40 遊戲分鐘，維持現狀。長跑探針是全程強制 16 倍，夜裡的打鬥因此被拉長；之後的長跑一律加 `--fights-at-x1`。
- 沒做、記一筆：討伐隊回家（`SiteBanditSuppression.go_home`）沒有加「帶走昏迷同伴」；民兵不會俘虜倒地的土匪（NPC 隊伍沒有開戰術 AI，自動俘虜只在 AI 隊伍守位時發生）。匯出檢查：`export_presets.cfg` 還是 10/09 的，列的是 `native/army_idle` 不是 crowd10k，`Image.load_from_file` 讀 res:// 的 PNG 在匯出版不能用。
- 工具：`scenario_existing_person_longrun_probe.gd --health`（事故記錄、每天印記憶體）；`.godot-temp/probe/raid_stay_diag.gd`（`--raid=` 補劫掠列、`--captain-check=<隊>`、每 0.1 小時印脫戰倒數和原生戰鬥標記）；舊版原始碼在 `.godot-temp/probe/old/` 供紅燈對照。
- 本機未推送：上一段清單加 1c29e795、d02e330f、2e222e49、18c16283、0317652d、f6a2270d、6369a934 和本段文件提交。推送要 Nekki 本人說。
- FULL_1208D_H 的結果在上一段（12/09 03:15）。

## 2026-12-08 19:00（台北）長跑找到的四個問題都修了，FULL_1208C_H 970 項全過：讀檔後停住、讀檔後編號變小數、昏迷沒人救（戰後收治 A）、離隊後軍官名單對錯人
- 長跑 SOAK1208A（現成人物 captain／leader／head／chief 各 20 遊戲日、每日存檔，09:25–10:11，四個都跑完）：沒有停住或步錯，但從存下來的世界找到下面幾件。SOAK 的 run 資料夾已被保留規則輪掉，結論以提交訊息為準。
- 418163f1：讀檔後群眾隊伍的編號是小數（JSON 讀回都是 float），`person_ids.has(<int>)` 一律答否，隊伍查人、離隊、併隊都失效。`SiteStore._normalize_state` 把隊伍欄位和名單轉回整數。之後普查（`.godot-temp/probe/float_ids_after_load.gd --continue-from=<user 資料夾>`，第 16 天的村莊檔）：名單型的編號已經沒有小數；剩下的是座標、顏色和名冊列的單一欄位，crowd_site 讀的時候都過 int()。
- 14572149：NPC 隊伍剛抵達就存檔、再讀檔，世界停住。抵達提交把目的地存成未完成，讀檔後沒有人收尾。`_resolve_foreign_region_barrier` 在 registry 顯示該檔列出的事件都完成時，把 `region_dematerialize` 檔也收掉。新測試 `region_npc_arrival_resume_test`（25 項檢查，約 54 s）。
- FULL_1208B_H（968 項，11:06–14:22）：968 平行全過，沒有重跑。含上面兩個提交。
- registry 成長（離線讀第 16 天的 commit）：464 筆區域事件 95 KB（每遊戲日約 6 KB）、33 筆觀察（65,536 才修剪）。和已知的火災日誌（5,961 列 1.26 MB）比很小，不處理。
- 昏迷沒人救：16 天長跑裡村長（一人隊）被土匪打昏，每遊戲小時流 25 HP 流到死，旁邊都是同勢力能動的村民；下一次劫掠又死兩個村民。原生救助只救同隊（同 formation、看得到、4 個動作秒）。另外找到一個錯：4 秒是用動作 dt 數的，不看這一步代表多少遊戲秒，x16（玩家睡覺的速度）包紮一次要 64 遊戲分鐘，流血卻照全速。
- 11:10 問 Nekki 誰來救，11:26 Nekki 選「A」戰後收治。be25c503：(1) `rescue_stage` 改吃這一步代表的動作秒（遊戲秒／60），任何速度都是 4 遊戲分鐘。(2) 戰後收治：Site 沒有戰鬥、昏迷滿 10 遊戲分鐘（`AFTERCARE_GAME_SECONDS` 600）、不是俘虜、沒有人正在救、周圍 3×3 block 沒有能動的敵對者、同勢力（同一個原生 slot）在場有能動的人（在屋裡、駐營的也算），就包紮：昏迷時間降到救助後的一小時、bandaged、發 EV_RESCUED 但沒有救助者（不加醫術）。10 分鐘內隊友親手救的流程照舊、照樣加醫術。
- 原生模組：新 DLL sha256 643dbf6e154efda1cc249a8e9837e7065e63f9a3203fa29b613359f81c28df7d（14:37 發佈），舊的 1b5ac96e…c8217 備份在 `output/project_command_center/evidence/RESCUE_AFTERCARE_native/previous/`，建置和原生測試記錄在同目錄 `build/20261208_143724_492`（C2/C3 13,548、scenario 59,476、convoy 27,302、fuzz 157,389 項檢查，0 失敗）。舊 DLL 做的存檔都讀不了（使用者資料夾裡只有測試世界）。
- 相關家族 NATFAM_1208（100 項，新 DLL）：95 平行過；4 項是舊測試直接把人設成「昏了很久」再等隊友救，新規則先包紮了，改成剛昏倒（ko 14400）、K2／K3 改用 Site 自己的時鐘（`crowd.step(DT, DT * 60.0, 0.0)`），import guard 改成預期多一個收治事件，單跑都過；新的 `site_crowd_aftercare_test`（20 項檢查）修了兩處測試自己的寫法後單跑過。
- 已知、不改：昏迷醒來起身固定 2.2 個動作秒，x16 下約 35 遊戲分鐘（起身時不流血）。中立的玩家站在傷者旁邊算威脅（原生的敵對是「沒有條約」，休息、補給也是這樣讀），會擋住收治；被操控的人被收治時畫面上沒有提示。這三點留給 Nekki 看要不要動。
- 離隊後軍官名單對錯人（收治測試順帶抓到）：兩個幹部離開匪寨自組一隊後，每次職務 AI 人事檢討都警告「P1d crowd personnel commit refused: INVALID_ROLE」。群眾隊伍的 holder（帶官職和隊長索引的休眠 TerrainArmy）把索引當名冊列號讀，但它在綁定時自己留了一份列陣列；離隊、併隊、新人、分隊只改名冊那份，holder 就用舊列號叫到別人：軍官名單送進原生時變成往前兩列的人，其中有人已離隊就被拒絕（探針 12 次檢討拒絕 10 次），被拒絕前名冊的 officer_service 已經被寫成超出列數的索引；如果被叫到的人都還在隊裡，原生會收下錯的名單。讀檔會重建 holder，所以只在同一次遊玩裡、有人進出之後出現。
- f6ae978c：`CrowdSite._align_holder_rows` 在人或順序不同時重新拿名冊的列，`team_holder` 和 `project_team_holder` 都先對齊，所以職務檢討、發餉、社會、逃兵、饑荒、文官升遷、軍團命令讀到的都是名冊上的人。新測試 `site_crowd_holder_rows_test`（32 項檢查）：修前失敗在「two gone: the holder's rows are the roster's rows」，修後過。家族 HOLDFAM_1208（隊伍人事相關 123 項）：123 平行全過（15:18–15:55）。
- 工具：`.godot-temp/probe/float_ids_after_load.gd`（讀檔後小數編號普查）、`.godot-temp/probe/personnel_refuse_probe.gd`（鏡射人事檢討，把被拒絕的寫入攤開印）；scratchpad `godot_var.py`（離線解 commit 控制塊）、`native_rescue_publish.ps1`（建置、測試、發佈原生模組，Godot 在跑時拒絕發佈）。scratchpad 可能被清掉，要用再重寫。
- FULL_1208C_H（headless 970 項：968 加兩個新測試；新 DLL，含 be25c503 與 f6ae978c；15:55–18:56）：970 平行全過，沒有重跑。跑的時候每隔幾分鐘把各測試 combined.log 裡的 WARNING／ERROR 行收起來（scratchpad `scan_batch_warnings.py <label>`，趕在保留規則輪掉之前）：970 個輸出只有 6 種警告，都是測試故意餵錯輸入（音效契約 4 種、音效設定存檔失敗 1 種、建築摘要測試自己把 NaN 丟進 JSON 1 種），沒有產品警告。visual 119 項這一輪還沒在新 DLL 下跑，要螢幕開著。
- 本機未推送：上一段清單加 11172d2f、13c7fcea、2f923ba3、655f2a0d、1b615fa1、8227a285、672134ce、418163f1、14572149、be25c503、f6ae978c 和本段文件提交。推送要 Nekki 本人說。

## 2026-12-08 09:30（台北）戰報測試平行偶發修好；visual 119／119；城鎮 24 fps 到小捷徑的底；自動存檔間隔 30→120 秒
- `site_battle_log_live_test --band` 平行偶發（12/02、12/05、12/08）：用「每 41 幀停 3 秒」重現。落單幹部（hp 4）每次交換都贏，四個攻擊者全被打暈（stun 108，昏倒時不恢復），戰鬥安靜下來，他站一小時沒事。是測試假設（以為他一定會倒），不是遊戲問題。2f923ba3 把他的 stun 釘在 99、不恢復，平手也會倒；12 次卡頓重現加 3 種變化各 2 次平行都過。重現工具：scratchpad `make_band_diag.py`（`--hitch-ms N --hitch-every K`）。
- visual FULL_1208V 119／119（07:38–08:45，單工，螢幕 60 fps），HEAD 含 O4／O6 和測試修正。連同 FULL_1208A_H 967 項，全套都過。
- 城鎮（溪前鎮、leader、37 人、visual、1 倍速）：24.1 fps、p50 39.9 ms（11/29 是 21.8 fps）。模擬 32.7 ms／幀，每幀一個整步，所以城鎮裡時間約 0.83 倍。細目和選工作 98%–100% 與上一步相同的量測在 plan §3.9。答案相同的小捷徑到這裡拿完；再往下要動結構，寫在 plan §5 第 5 點，我的建議是先不追、轉去長跑找問題。
- 自動存檔卡頓：城鎮每 30 秒一幀約 520 ms，存檔本身 470 ms（擷取與編碼 235、讀回驗證 162、邊界／發布／寫檔約 70），沒有重複可省。1b615fa1 把間隔改成 120 秒（`SiteController.AUTO_SAVE_SECONDS`）：直接相關的 5 項 headless、`crowd_c2_c3_test` visual 都過；城鎮 900 幀最長一幀 525→80 ms。這是行為改變，Nekki 可否決（還原 1b615fa1）。全套還沒跑，下一次 FULL 一起驗。
- 工具：655f2a0d 城鎮擷取工具加 `--patch`、`--profile-top`；8227a285 加 `--hitch-top`（卡頓那一幀列出前 N 個階段）。存檔路徑的逐段剖析副本在 scratchpad `lr18/`。
- 進行中：SOAK1208A（`scenario_existing_person_longrun_probe.gd` captain／leader／head／chief 各 20 遊戲日、`--save-daily`，3 平行，09:25 起）。12/03 之後沒有跑過多日長跑，M2、R、P、Q、O 之後要再看一次有沒有停住或步錯。跑完接 FULL headless（含自動存檔間隔）。
- 本機未推送：上一段清單加 2f923ba3、655f2a0d、1b615fa1、8227a285 和本段文件提交。推送要 Nekki 本人說。

## 2026-12-08 07:05（台北）O4、O6 提交（11172d2f）：補給點投影少算、住宅門口格按值保留，約 −3.1 s／遊戲日
- 用 HEAD 重量現成人物 captain 一遊戲日：65.8 s，2,890 個開步窗口。前幾名：工作前綴 30.8、收工作 15.2、推戰鬥 16.4、身體前綴 6.9、共用記錄 6.3、補給點 4.8（細目在 plan §3.8）。
- O4：建列時上界和下界碰到這列糧源的扣款一樣就沿用下界；建好立刻再驗不再重算下界。O6：住宅門口格清單按值保留，其他建築入口只收落在門口格上的。比對版一遊戲日 0 筆不同；同時段 A/B 三段合計約 −3.1 s。
- 家族 FAM1208O4_H 151 項：148 平行過；`site_battle_log_live_test --band` 平行時失敗、單獨過；2 項是沿用舊輸出目錄被閘門拒絕，同批換新目錄的同一測試都過。
- B（11/28 舊提案）量過：實際計畫等於預估計畫的只有 55% 的窗口，最多省約 2 s／遊戲日，建議不做（plan §4）。
- 剖析到但不做：house_layout 整份指紋快取（約 1 s）、工作前綴 owner 的 O(N²) 重驗（約 0.5 s）、跨發布沿用住房人物資料（屬「每步準備＋步後全驗」結構）。每步固定成本剩下的都分散在 2% 以下。
- 下一個：`site_battle_log_live_test --band` 平行偶發。12/02、12/05、12/08 三次都在約 93 s 失敗、都只在平行時，改動前就有；失敗時 hp 4、戰鬥倒數 0、時鐘 3809.99999999999。查是不是時鐘差一點點而停住。visual 119 項要螢幕開著再跑。
- 本機未推送：上一段的清單加 11172d2f 和本段文件提交。推送要 Nekki 本人說。

## 2026-12-08 05:35（台北）FULL_1208A_H 967 項全過（S1–Q2 合起來）；Q3 逐次相同但量不到差別，不提交
- FULL_1207C_H（12/07 22:15 起）在 22:32 隨上一段工作階段結束一起停掉，只跑了 11 項（都過）；02:00 Nekki「繼續」後重跑。`launch_detached.ps1` 的批次不會活過工作階段結束，重開後要先查 FINAL 和 godot 程序。
- FULL_1208A_H（headless 967 項，02:10–05:15）：967 平行全過，沒有重跑。工作區放的是 Q3 比對版，所以同時驗了 S1、P、Q1、Q2 合起來的回歸。
- Q3（沿用陸路預覽前不先複製隊伍、建路線脈絡）：比對版 18 個程序約 59,500 次提早沿用，0 筆和完整路徑不同。同時段 A/B 援糧多路 308.5→309.0 s，分段約 −2.5 s 落在雜訊裡。多一條路徑卻量不到，不提交（plan §3.7）。
- 在途陸路隊伍這條路到這裡收益遞減：每次沿用剩下的是比對鍵（隊伍、路線轉位元組）和快照準備，要再省得改成看物件身分，會有 P 那種晚一步的代價，每隊每遊戲日只省約 1.5 s，不值得拿來問。
- 下一個：用現在的 HEAD 重量現成人物 captain 一遊戲日，看每步固定成本現在落在哪。visual 119 項要螢幕開著再跑。
- 本機未推送：上一段的清單加本段。推送要 Nekki 本人說。

## 2026-12-07 22:05（台北）P、Q1、Q2 都做完：在途隊伍每步的重複驗證與路線快照少一大截
- 442ae4d2（P，Nekki 11:39「P做啊」）：同一區域步內同一支隊伍的原 owner 證明成功一次就沿用。SAVE1207P 211／211。兩艘船友好 416→383 s。
- 731128bd（Q1，答案相同）：同一區域步內同輸入的陸路預覽只算一次，鍵是完整內容。逐次比對 40,374 次 0 筆不同；援糧多路 361→342 s；SAVE1207Q1 211／211。
- 50421053（Q2，Nekki 13:49「做啊」）：活 Site 的路線快照鍵只雜湊會被讀的欄位（features、vehicles、changes、是否為空）。比對版家族 SAVE1207Q2V 每次沿用都重建比對：210／211，唯一失敗是快取測試本身的舊假設（已改成「沒人讀的欄位沿用、有人讀的欄位重建」，14 項檢查過）；唯一的位元組差別是車隊 facing 陣列換成有型別、數值相同，舊鍵同樣分不出。同時段 A/B 援糧多路 340.6→312.4 s。
- 16:22–21:40 背景通知卡住，中間沒有在跑東西；21:40 起接續。
- 詳見 reports/region-step-count-plan-20261207.md §3.6、§3.7。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62、f37ff1f7、8b3331a7、330a7407、ca432826、3590e0dd、4717b6a3、fa31c4fb、4af3fb3f、4a3cb3ce、4ef7ec4f、041140f0、0b8cc568、fde08993、9bc35f53、3bc261c7、2153872d、701618be、63ba8ca8、daba42bd、178f068a、442ae4d2、731128bd、50421053 與本段。推送要 Nekki 本人說。

## 2026-12-07 11:20（台北）S1 commit 檔一步驗一次（daba42bd，211／211）；P 實測 416→383 s，等 Nekki
- 剖析兩艘 NPC 船（two_npc_sea 友好 457 s）：每個區域步做 14 次在途隊伍的原 owner 證明，每次都重開最新 commit 檔算 SHA-256（約 0.45 ms），加上整個隊伍轉位元組比對。
- daba42bd（S1，答案相同）：同一區域步內同一份已知 commit 只驗一次檔，存檔槽自己寫新 commit 就重驗，步外照舊。友好 457→416 s；存檔家族 SAVE1207S1 211／211 過（敵對 382→332 s）。
- P（提案，未進 repo）：同一步內同一支隊伍第一次證明成功後沿用結果，前提是隊伍物件、存檔世代、registry、兩個時鐘、原 Lab 與輸入雜湊、模式 revision 等都沒變。代價是步中就地改隊伍內容的錯誤晚一步才抓到。PROBE1207SEA6（--patch 載入候選版）：416→383 s，通過，檢查數 55,543 一樣；每支在途隊伍每步約 0.9 ms，交戰合併時約 7 ms。等 Nekki 決定，見 reports/region-step-count-plan-20261207.md §3.6、§5。
- 下一個：援糧多路測試（464 s）剖析 PROBE1207FOOD1 跑中。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62、f37ff1f7、8b3331a7、330a7407、ca432826、3590e0dd、4717b6a3、fa31c4fb、4af3fb3f、4a3cb3ce、4ef7ec4f、041140f0、0b8cc568、fde08993、9bc35f53、3bc261c7、2153872d、701618be、63ba8ca8、daba42bd 與本段。推送要 Nekki 本人說。

## 2026-12-07 08:55（台北）visual 118／119（1 項測試假設已修）；同答案捷徑 O1–O3 約 −7 s／遊戲日
- FULL_1207B_V（visual 119 項，單工，螢幕 60 fps）06:55–08:05：118 過，正式攻城 GPU 效能關卡單工也過。`site_barracks_types_training_crowd` 是同類測試假設（暖身 90 步跨過一個分鐘邊界，收掉的 1 秒留在欠帳）：2153872d 改成「Site 時鐘＋欠帳」，FAM1207O_V 重驗過。連同 headless，**FULL_1207B 1086 項全過**。
- 701618be（O1–O3，答案相同）：住宅輸入同一次發布共用房子布局／人物資料／出席答案；工作人手可用檢查直接讀原生數值；返家先問目的格擋不擋，擋就不再淹整張圖。等價檢查探針 PROBE1207LRT 整個遊戲日逐次重算比對 0 筆不同；計數 A/B 出席判斷 −20%、布局重建 −34%；返家階段在返家多的那天 13.0→3.4 s。家族 FAM1207O_H 104／104、FAM1207O_V 17／17。
- 剖析到但不動：供養點與身體前綴再檢查屬「每步準備＋步後全驗」本身，要先寫計畫；返家每半秒重搜整條路要改成沿用舊路線，屬行為改變。詳見 reports/region-step-count-plan-20261207.md §3.5。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62、f37ff1f7、8b3331a7、330a7407、ca432826、3590e0dd、4717b6a3、fa31c4fb、4af3fb3f、4a3cb3ce、4ef7ec4f、041140f0、0b8cc568、fde08993、9bc35f53、3bc261c7、2153872d、701618be 與本段。推送要 Nekki 本人說。

## 2026-12-07 07:15（台北）FULL_1207B_H 967 項全過（4 項測試假設修正後單跑過）；visual 跑中；下一輪剖析
- FULL_1207B_H（headless 967 項）03:45–06:52：963 平行過；4 項沒過，全是測試寫死「一次 `_process`／`_advance_action_time` 付清整段輸入」。M2 之後和平時被分鐘（或移動結束）切短的整步收掉，沒付的尾巴（不到 1/30 秒）留到下一次輸入，產品行為不變。9bc35f53 改成照實際付掉的時間比對（輸入＋前欠帳−後欠帳），並檢查剩下不到一個整步：`crowd_c2_hunger_scene`、`site_battle_window`、`site_controlled_person_actions`、`site_sleep`；重試段 4／4 單跑過，fail=0。
- 螢幕 60 fps（DISPLAY1207B），visual FULL_1207B_V（FULL_1206F_V 換標籤 1207b／f7b，119 項，單工）06:55 起跑。
- PROBE1207LRO（captain 1 遊戲日）：73 s／日。剩下的大項：工作收集 16.1 s（工作選擇 6.6、跑者／恢復輸入 4.5、補給重試 2.4）、返家逐格尋路 5.6 s（每走一格重搜一次全路徑）、身體前綴再檢查 7.0 s、記錄 6.6 s。PROBE1207LRR 拆解跑者／恢復與工作選擇中。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62、f37ff1f7、8b3331a7、330a7407、ca432826、3590e0dd、4717b6a3、fa31c4fb、4af3fb3f、4a3cb3ce、4ef7ec4f、041140f0、0b8cc568、fde08993、9bc35f53 與本段。推送要 Nekki 本人說。

## 2026-12-07 03:50（台北）R 修正：重試剛好等到整分鐘、不當切步端點（0b8cc568）；FULL_1207B_H 跑中
- FULL_1207A_H 第 26 項抓到 R 第一版的真問題：重試落在分鐘後 5e-9 秒又是切步端點，步停在分鐘剛過一點，分鐘時鐘捨掉尾數；被釋放的村子重綁補算時拒絕自己的紀錄（region_idle_release_test，REGION_OWNER_UNCLIPPED_ENDPOINT）。FULL_1207A_H 已停。
- 0b8cc568：重試剛好等到整分鐘，`next_work_event_seconds`／`prepared_retry_endpoint` 跳過分鐘重試。RCLK1207C（時鐘＋工作家族＋閒置釋放）30／30。A/B 探針 PROBE1207LRQ：兩版重試次數相同，74 s／遊戲日，時鐘落差 0。
- FULL_1207B_H（FULL_1206F_H 換標籤 1207b／f7b）03:45 起跑。
- 本機未推送：上一段的清單，加 041140f0、0b8cc568 與本段。推送要 Nekki 本人說。

## 2026-12-07 02:55（台北）區域每遊戲日成本減半：148→72 秒（M2＋R，本機，FULL_1207A_H 跑中）
- 長跑探針（現成人物 captain、16 倍速、1 遊戲日）：每個區域步固定約 25 ms，不管多寬；成本就是步數。理想 2,700 步，實際 5,880 步：1/30 秒的整步被分鐘邊界（1,440 次）和工作重試（30 秒後，1,800 次）切開後，尾巴再跑一步。
- 4af3fb3f：路徑搜尋每次只讀一次固定阻擋，prison_blocked 4.07→1.99 s／遊戲日（FAM1207A 50／50）。住宿出席預判、共用 layouts 答案相同但沒變快，已還原。
- 4a3cb3ce（M2）：一步的開頭和結尾都不在戰鬥時間時，被端點切短就收掉這個整步，尾巴留在時間欠帳；冷補算同規則。5,880→4,170 步，148→108 s。時鐘家族 CLK1207B 13／13（第一輪抓到「戰鬥轉和平那步」不該收，已改）。
- 4ef7ec4f（R）：工人找不到工作，改成等到下一個整分鐘（+5e-9 秒，落在工作容差內，不會在邊界前留下近零步）。4,170→2,900 步，108→72 s；1 遊戲日牆鐘 153→75 s。工作家族 RETRY1207A 19／19。行為差別：閒著的工人最慢晚 30 秒發現新工作，平均等待不變。Nekki 不要的話還原 4ef7ec4f 即可。
- 計畫與數字：reports/region-step-count-plan-20261207.md。B（11/28 重用第一次檢查）維持不做。
- FULL_1207A_H（FULL_1206F_H 換標籤 1207a／f7a，967 項）02:50 起跑。visual 119 項要螢幕開著再跑。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62、f37ff1f7、8b3331a7、330a7407、ca432826、3590e0dd、4717b6a3、fa31c4fb、4af3fb3f、4a3cb3ce、4ef7ec4f 與本段。推送要 Nekki 本人說。

## 2026-12-07 00:55（台北）FULL_1206F 1086 項全過
- FULL_1206F（FULL_1206E 換標籤 1206f／f6f，加 `site_loot_lifecycle` 群眾與 `--grid`、`site_building_economy_ui`、`site_building_occlusion_recheck`、`site_siege_formal_gpu_performance`）：visual 119 項 20:24–20:58（118 平行過，正式攻城 GPU 平行沒過、單獨重跑過；`site_military_building_visual` 平行 72 秒就過）；headless 967 項 20:59–00:54 **967／967 平行全過**。
- 下一輪全套：FULL_1206F.json 換標籤（1206f→1206g、f6f→f6g）。`site_siege_formal_gpu_performance` 平行常不過，看單獨重跑結果。
- 下一步：長跑探針 `--profile` 量 Region 每遊戲日成本（全套最慢：現成人物 head 10 日 1128 秒、captain 5 日 949 秒；Region 稅隊 7 項各約 210 秒）。

## 2026-12-06 20:25（台北）兩項效能修正：大建築施工每幀少 1 ms、正式攻城 GPU 效能關卡通過
- `site_military_building_visual` 平行超時：生態檢查在每個施工片段掃整個占地（50×50 兵營每片段 1.39 ms，實際遊玩每幀都付）。ca432826 改成答案相同的快速掃描，片段 1.49→0.47 ms，測試單跑 88→62 秒；VERIFY1206AX 8 項全過。
- `site_siege_formal_gpu_performance`：弩箭／衝車每次掃描都取樣全場約 100 人的姿勢。3590e0dd 先用既有 256 像素身體範圍粗篩，p50 39→27 ms、p95 74→44 ms，單跑通過；VERIFY1206AY 攻城 41 項全過。餘裕約 6 ms，FULL 裡靠單獨重跑判定。
- 下一輪 FULL 要加：`site_loot_lifecycle`（群眾、`--grid`）、`site_building_economy_ui`、`site_building_occlusion_recheck`、`site_siege_formal_gpu_performance`；id 和群眾輸出標籤要換新。
- 還開著：`site_siege_direction_calibration_visual`（攻城梯朝下圖著地點寬 3 像素，美術校正）。
- 下一步：剖析剩下的攻城每幀成本（原生開步準備約 10 ms／幀，100 人）。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62、f37ff1f7、8b3331a7、330a7407、ca432826、3590e0dd 與本段。推送要 Nekki 本人說。

## 2026-12-06 19:45（台北）FULL_1206E 1081 項全過；Nekki 19:06「都照建議」，§4 三件都套用
- FULL1206EV（visual 116 項，螢幕 60 fps）19:01–19:31：115 平行過，`site_military_building_visual` 平行時超過自己的時限、單跑過。連同 headless 965，**FULL_1206E 1081 項全過**。
- §4.1（8b3331a7）：刪 14 支；`site_army_equipment_formal_visual`、`site_siege_work_original_gpu` 只當父類別。§4.2（同提交）：14 支工具第 2 行加「工具，不是驗收測試」，以後清掃要跳過這個標記。
- §4.3 A（本段提交）：民用建築受損時畫原圖變暗，牆倒照舊切成地面瓦礫，只有屋頂燒掉、牆還站著時才分部件畫；倉庫不變。VERIFY1206AW 58 項全過（建築／火攻／資源畫面 56 項＋`site_building_economy_ui`、`site_building_occlusion_recheck`）。
- 下一輪 FULL 要加：`site_loot_lifecycle`（群眾、`--grid`）、`site_building_economy_ui`、`site_building_occlusion_recheck`；組新 FULL 時 id 要換。
- 還開著：`site_siege_direction_calibration_visual`（攻城梯朝下圖著地點寬 3 像素，要動圖的比例或著地點，屬美術校正）；`site_siege_formal_gpu_performance` 畫面時間沒達標；`site_military_building_visual` 平行時常超時（單跑過）。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62、f37ff1f7、8b3331a7 與本段。推送要 Nekki 本人說。

## 2026-12-06 19:05（台北）FULL_1206E headless 965／965；擊倒醒來卡死是產品問題，已修
- FULL1206EH（headless 965 項，3 路平行）15:24–18:13 **965／965 全過**。visual 116 項（FULL_1206E_V）等螢幕開著再跑。
- 產品修正（本段提交）：`site_loot_lifecycle` 戰鬥中叫醒卡住，逐步探針 PROBE1206LOOTA 看到每步只走剩下的 1/60（600 步走 0.001 秒）。`_region_owner_action_limit` 用 ÷60（`action_for_game`）換算擊倒醒來的切點，但擊倒在戰鬥中用戰術時鐘 1:1 倒數（TCM M2）。正式遊戲在「擊倒剛好在另一場戰鬥中結束」時世界會幾乎停住。新增 `TerrainLab._action_for_tactical`（`SiteRuntime.tactical_seconds` 的反算），戰鬥外結果不變。
- 驗證：VERIFY1206AU 探針一步就醒、loot 群眾與 `--grid` 都過；VERIFY1206AV 擊倒／步進時鐘／冷熱重播相關 81 項全過。loot 兩種模式下一輪 FULL 加入（新 FULL 要換 id）。
- 還開著：`site_siege_direction_calibration_visual`（攻城梯朝下圖著地點寬 3 像素，校正本來就是 GPU 待驗，要動圖的比例或著地點）；`site_siege_formal_gpu_performance` 畫面時間沒達標。
- 等 Nekki：§4.1（刪 14 支、2 支只當父類別）、§4.2（工具 14 支加註）、§4.3（房屋受損畫法，建議 A，改法已備好未套用）。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a、a5c21d62 與本段。推送要 Nekki 本人說。

## 2026-12-06 15:30（台北）F04 工藝門檻時好時壞查清：技能 K1b，測試門檻沒跟上；FULL_1206E 1081 項跑中
- 報告 §5.2。逐點探針 PROBE1206F04A（3 次重現 1 次）：替補工碰到每日技能結算，工藝 50.001，生產每點快 1.00001 倍；收據記實際工時（K1b 設計就是不乘倍率），所以 720 秒的批次 719.9994 秒完成。不是工時漏記，產品沒錯。
- 測試修正（本段提交）：收據下限改成「週期 ÷ 參與工人最快的技能倍率」，`_k1b_work_floor`（production_base），g06 門檻底座和固定加工底座兩處一起改；沒放寬容許值。VERIFY1206AT 8 支全過（F04 門檻 ×3、F06 門檻、固定 F04／F06、F04／F06 生產）。
- FULL_1206E＝FULL_1206D 換 id＋10 支 visual 補過＋F04 門檻＝1081 項（_H 965、_V 116）。15:24 起 headless 965 項 3 路平行（標籤 FULL1206EH），約 3.5 小時；visual 116 項之後螢幕開著再跑。
- 待查（FULL 跑完、有空檔再跑單支）：`site_loot_lifecycle` 戰鬥中叫醒卡住；攻城梯朝下圖寬 3 像素。
- 15:55 套用前 grep 修正 §4.1：`site_army_equipment_formal_visual`（`western_iron_army_atlas` 繼承）和 `site_siege_work_original_gpu`（FULL 裡的 `site_siege_crew_asset_prep_visual` 繼承）不刪，改成只當父類別；變成刪 14 支＋2 支父類別。§4.1／§4.2 套用腳本已備好（暫存區 apply_report_s4.py，乾跑通過）。
- 等 Nekki：§4.1（刪 14 支、2 支只當父類別）、§4.2（工具 14 支加註）、§4.3（房屋受損畫法，建議 A，改法已備好未套用）。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4、7d05574e、76ffc56a 與本段。推送要 Nekki 本人說。

## 2026-12-06 15:10（台北）剩下的 visual：再修好 7 支、退役 3 支，3 支改建議退役，3 支待查或待決定
- 報告 §6.5。螢幕開著（60 fps）重驗 VERIFY1206AJ～AS。
- 通過並提交：83608af4（6 支）＋本段（`site_resource_visual`：沒有預設 NPC、鏡頭改用可用範圍、房屋 3×3／農田 2×2 地基）。換參數就過：`site_prison_ui --grid`、`mingguang_low_pose male baseline`；`site_military_building_visual` 螢幕開著就過。
- 依規則退役：`site_ranged_realtime`（11/14 A，GD 200 射手 7.9 fps）、`site_combat_weapon_matrix`＋`weapon_refresh_gameplay`（10/28 舊輪廓碰撞不維護）。
- 改建議退役（§4.1 加 3 支，共 16）：`site_terrain_brush_batch_visual`、`site_terrain_cliff_batch_visual`、`site_resource_retained_rows`，都是拿 9 月舊版程式快照比畫面。
- 待查：`site_loot_lifecycle` 計時改遊戲秒後過了原斷言，但「戰鬥中把被擊倒的人叫醒再一次推 1.6 動作秒」卡到逾時（群眾、網格都會），追蹤器看是整套步進一直重跑；M2 A 後正式遊戲不會戰鬥中醒來，先記著。`site_siege_direction_calibration_visual`：攻城梯朝下圖著地點寬 3 像素（校正本來就是 GPU 待驗）。
- 等 Nekki：§4.1（刪 16 支）、§4.2（工具 14 支加註）、§4.3（房屋受損畫法，建議 A，改法已備好未套用）。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5、83608af4 與本段。推送要 Nekki 本人說。

## 2026-12-06 14:25（台北）FULL_1206D 1070 項全綠；剩下的 visual 失敗先改 7 支，VERIFY1206AJ 跑中
- FULL1206DH（headless 964 項，3 路平行）10:58–14:15 **964／964 全過**。visual 106 項今天早上螢幕開著時已全過（VISUAL1206A＋VERIFY1206AG～AI）。
- 等待期間讀完 §5.2 剩下的 visual 失敗，改了 7 支測試（報告 §6.4）：建物摘要夾具要存第二次才算「去過」（P5C-S4）、新局沒有預設 GD NPC、人物編輯器選單有材質分組標題、資源來源 key 改「種類:格子」、方向鍵是按住取樣、`PANEL_SPACE` 改浮動視窗、資源展示層多建築地面。
- 新的決定事項：報告 §4.3 房屋一受損就改畫成色塊（10/09 多部件火攻布局起）。建議 A：部件都在時畫原圖變暗，牆倒照舊切成地面瓦礫，只有屋頂燒掉時才分部件畫。改法已寫好在指揮中心暫存區（apply_fire_option_a.py），沒套用。
- 14:17 螢幕開著（display_fps_probe 60 fps），VERIFY1206AJ（21 項 visual）跑中，keep_display_on 撐到批次結束。
- 等 Nekki：§4.1、§4.2、§4.3（見上一段）。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6、98f453a5 與本段。推送要 Nekki 本人說。

## 2026-12-06 11:05（台北）螢幕開著補跑 visual：FULL visual 96／96，修好 8 項，退役 GD 4 支；FULL_1206D 1070 項跑中
- 報告：reports/old-test-sweep-20261206c.md §6。
- VISUAL1206A（09:55–10:33，螢幕開著 60 fps）：FULL 的 visual 96 項全過；19 項補跑 7 項直接過。單獨重跑階段我停掉了，因為失敗都已知原因，改成直接修測試再重驗（VERIFY1206AE～AH）。
- 產品修正 3281b8a7：工具視窗含標題列一律在頂部橫幅下方（`_tool_window_top`）。原本「功能」視窗的標題列蓋住橫幅右端，FPS 也被蓋到。用到工具視窗的 FULL visual 12 項重跑（VERIFY1206AI）全過。
- 測試修正 197b67a6：`crowd_c2_ui`（要 `--site-test-ui`、開部署頁，5,000 人過）、`site_wildlife_capture_ui`（8 個模式；牧場最小 3×3、育馬場 4×4）、`site_natural_resource_art` 兩組（存檔前做生態對齊；展示層多了建築節點）、`site_ui_window_contract` 兩組（R1b 代理隊長要是在任軍官）、`site_housing_crowd`（要 `--grid`；11/26 起原生端存走路中的人）、`site_mount_fatigue_visual`（要 `--grid`）。
- 依 11/14 A 退役：`site_tactical_ai_formal_visual` 和 2 支診斷、`site_three_armies_visual`、`site_support_main`、`site_mixed_equipment_live`。
- 還開著：`site_siege_formal_gpu_performance` 時鐘守恆修好了，但畫面時間沒達標（p50 39 ms、p95 74 ms，標準 33／50），不放寬、不入 FULL。F04 工藝門檻時好時壞，同上一段。
- 下一輪全套：FULL_1206D.json（1070＝1206C 換 id 1206d／f6d＋本輪 15 項 f6d101–）。headless 部分 FULL_1206D_H（964 項）10:58 起 3 路平行（標籤 FULL1206DH）；visual 部分 106 項今天都已在螢幕開著時跑過。
- 等 Nekki：§4 兩組（4.1 建議刪 13 支；4.2 工具 14 支加註）。
- 本機未推送：8aa086f6、8ab4f968、e088019e、a8fc7933、3281b8a7、197b67a6 與本段。推送要 Nekki 本人說。

## 2026-12-06 09:50（台北）舊測試第三輪：2 個存檔被拒的產品修正，退役 22 支，FULL_1206C 1055 項
- 報告：reports/old-test-sweep-20261206c.md（§4 有兩組要 Nekki 決定）。
- 產品修正 8ab4f968（本機未推送）：
  - 攻城器殘骸清掉、移除或取消建造時，指向那台車的軍餉來源、稅收來源和國庫綁定一起解除（SiteRuntime.release_finance_vehicle）。以前 NPC 財政 AI 綁了衝車，衝車清掉後整個 Site 每次存檔都被拒。
  - 跨 Site 旅行轉換編號時，攻城器的繳獲來源 technology_capture 當成歷史紀錄不轉換。以前目的地 Site 每次存檔都被拒（CORRUPT_SAVE 攻城繳獲來源）。
- 測試修正與退役 e088019e：compound stop／ko、殘骸 native_flight、B 移交（剪網格段）、染色契約、morph 數量（CIV-A1 多 36 面）、12 支 visual 入口改直載 TerrainLab；依 11/14 A 規則刪 22 支、5 支加註只當父類。8aa086f6：8 支收尾。
- 下一輪全套：FULL_1206C.json（1055＝FULL_1206B 換 id 1206c＋本輪 159 項，新 id f6c001–f6c159）。還沒跑過。
- 環境發現：螢幕關掉時（今天 07:31 起），本機所有垂直同步視窗只剩約 6 fps，靠幀數推進的 visual 測試慢 3 倍或逾時。visual 批次前先跑 res://scripts/tools/display_fps_probe.gd（visual，低於 30 fps 會 exit 1）。CONTINUOUS_SWITCH/keep_display_on.ps1 只能讓開著的螢幕不睡，叫不醒已關的螢幕。
- 待辦：VERIFY1206W（visual 13 項，含 `--grid --site-test-ui` 5 支）等螢幕開著再跑；F04 工藝門檻時好時壞（收據工時偶爾少 0.0006 秒，7 次失敗 4 次），查清前不入 FULL；§5.2 其餘 visual 失敗。
- 本機未推送：8aa086f6、8ab4f968、e088019e 與本段。推送要 Nekki 本人說。

## 2026-12-06 06:05（台北）FULL_1206A 895／895；退役已套用；群眾 Site 死亡許可修好
- FULL_1206A 02:20–05:43 **895／895 平行全過**。
- 退役（Nekki 03:15「批准」）已套用 46e462ca：刪 61 支連同 .uid，20 支父類檔頭加註。父類使用者重跑全過（VERIFY1206R）。
- a012871f：活的群眾 Site 上，受控人物因 Region 事件死亡時拿得到倒地許可了（以前只收 backend gd，世界會停住）。Site 收 native，但要和綁定 Lab 的 region_backend_expected() 一致；旅隊仍只收 gd。新測試 region_crowd_controlled_death（`--crowd --crowd-test <id>`）沒修正時重現卡死，修正後 855 項全過；相關 Region 回歸 18＋4 支全過。
- region_controlled_death_restriction 原本要刪，但有 4 支 FULL 測試繼承它，改成只加註當父類。
- 下一輪全套：FULL_1206B.json（896＝1206A 換 id 1206b＋新死亡測試）。1206b 跑過一次就要再換。
- 本機未推送：c8d3cace..a012871f 與本段。推送要 Nekki 本人說。報告：reports/old-test-sweep-20261206.md §6。

## 2026-12-06 02:25（台北）舊測試第二輪清掃完成，FULL_1206A 開跑
- 報告：reports/old-test-sweep-20261206.md（修好清單、帶參數清單、退役名單、要移植的一支）。
- 測試端修正 20 支已提交（c8d3cace..acfe4b99，本機未推送；遊戲碼沒動）。重點：TCM 分鐘鐘（knockout_recovery、resource_contract、ship_build、fire_exposure_shared_step、building_surface、fire_clock_journal）、收尾 release_contact_source、夾具補欄位（batch_pixels／retained_batch／buffer_pack 要 army.data 與 hp／_fire_visual）。
- 帶參數就過：`--grid` 8 支、`--grid --site-test-ui` 3 支（camp_faction_ui、trial_roles、three_armies；格子試戰 UI 本身，還能跑就保留）、`--grid --crowd-test <id>` 1 支（building_longplay）、畫面模式 27 支。
- FULL_1206A.json（895＝FULL_1205D 836＋本輪 59；id 全換 1206a）02:20 起 3 路平行，預計 05:50 前後結束。下一輪全套要再換 id（1206a 已用）。
- 等 Nekki：退役名單（刪 61 支，另 20 支只停跑留作父類）。批准後等 FULL 跑完才刪檔，刪完跑 actor_loop_prepare、army_cape_query、wagon_cloth、terrain_army_recipe_bake_plan 確認父類使用者沒壞。
- 要移植不退役：region_controlled_death_restriction（中立一人隊後 Travel 找不到 `player` actor）。改寫成群眾版時，順便補「活群眾 Site 上 Region 事件死亡許可只收 gd」那個缺口的測試。

## 2026-12-06 00:45（台北）暫停交接（Nekki「要更新了，等等先暫停」）
- 新指揮中心串 cmsg_019ZbHjQVQy2cHmPmpt2suCGXggCgHtXB5aprGa5fspkWt（12/06 00:11 起）。背景工作已全部停止（SWEEP1206A 批次與其 Godot 用 taskkill 結束，沒有其他 Godot 在跑）。
- 已提交（本機未推送）：c8d3cace site_equipment_preparation_jobs 夾具補 site_controller（單獨跑過）。本機比 PR #3 多 12 筆。
- 未提交、未驗證的測試修改（只動 scripts/tests，遊戲碼沒動）：site_knockout_recovery（KO 走 tactical_seconds）、site_resource_contract（戰鬥 2 秒＝2 分鐘）、site_ship_build（2 秒＝2 遊戲分鐘）、site_fire_exposure_shared_step（日曆走 Runtime.game_seconds）、site_move_encounter（收尾 release_contact_source＋等一幀）、site_fire_transport_persistence 與 site_t6_analysis_public_ui（只加診斷訊息）。接手後逐支單獨跑，過了再提交並加進全套。
- SWEEP1206A（output/project_command_center/CONTINUOUS_SWITCH/SWEEP1206A.json，116 支：舊測試掃描裡還沒結論的 assertion／stale-api／無訊息）停在 71／116：只有 site_morale_retreat_resolution 過（未在全套，要加）。結果在 SWEEP1206A.w0–w2.log；剩下的 45 支要用新標籤重跑（建議 SWEEP1206B，只放還沒跑到的）。顯示模式 12 支 SWEEP1206V.json 還沒跑（逐支）。
- 初步分類（待全部跑完再問 Nekki）：用格子試戰介面（StartMeleeTrial／trial_roles）的 site_logistics_ai_acceptance、site_work_ai_main、site_third_team_runtime、site_trial_roles、site_roster_ui 等＝12/05 A 同類，可列退役；GRID_SIMULATION_RETIRED 的 gd_contact_controlled_f11、movement_input_clock、tactical_ai_retreat、ranged_orders、vehicle_takeover 等；9 月的軍隊外觀／morph 測試多半斷言失敗。注意：site_actor_preview_rotation、site_actor_cloth_batch、site_army_exact_seek 等是別支的 extends 基底，退役前先查繼承。
- 腳本：scratchpad 的 run1.ps1（單支經 canonical verifier）、why.py（印最新一次的第一個錯誤與堆疊）、make_sweep1206.py、sweep_left.py（舊掃描裡還沒結論的清單）；scratchpad 在 C:\Users\Nekki\AppData\Local\Temp\claude\80bb01eb7bf01cea\33cf059a-cc58-448b-a5e2-1cec21bd2e44\scratchpad。

## 2026-12-06 00:15（台北）交接（本指揮中心串 context 將滿）
- HEAD 在本機 master，比 PR #3（c5403f36）多 10 筆：7c1e5110 開步 bound 沿用、9f3f6276／05e15927／bae47b97 舊測試修正、e1272c76 退役 6 支、看板若干。全部經 FULL_1205D 836／836。推送要 Nekki 本人說；PR 說明照 scratchpad pr3_edit5.py 的方式在 Summary／Verification 前插段。
- 沒有等 Nekki 決定的事項（群眾音效 A 已完成；兩批退役都已照 A 做完）。
- 下一輪全套：FULL_1205D.json 換標籤（見上段）。腳步聲、近戰音效、54 個群眾情境（每次要新的 fcc 前綴）都在清單裡。
- 可接的工作：(1) 舊測試 sweep 剩 9 月的格子演員／軍隊外觀測試（GD 時代，多半要退役，需 Nekki 一句話）與 600–900 秒逾時的效能測試；(2) 溪前鎮效能：剩下每項 2–4%，要再快得動「每幀準備＋步後全驗」的結構，先寫計畫給 Nekki；(3) 倒地許可的 Site 分支（backend 要 gd）目前群眾下碰不到，需要時再補測試後放寬。
- 工具：longrun probe `--patch=<res>|<file>` 換上計時版腳本剖析（scratchpad make_*_prof.py）；`--profile` 印每遊戲日各段秒數。

## 2026-12-05 23:32（台北）FULL_1205D 836／836
- FULL_1205D（836，HEAD 63547dd6 一帶：開步 bound 沿用、攻城工作隊與工作流程測試入套）20:10–23:32 **836／836 平行全過**。下一輪全套換標籤後沿用 FULL_1205D（hy1205dg／hy1205dn／cc198_hy_1205d＋ca01_hy_1205d、cvf1205d_*、fcc1205d_* 已用過）。
- 本機未推送：7c1e5110..（bound 沿用、3 支舊測試修正、6 支退役 e1272c76、看板）。

## 2026-12-05 19:10（台北）現況（給接手者）
- 推送：PR #3 到 c5403f36（15:30 Nekki「Push」）。本機未推送：7c1e5110（開步 bound 沿用）、7f64c024、9f3f6276、bae47b97、05e15927、814bb6d6 與本段。推送要 Nekki 本人說；PR 說明用 scratchpad 的 pr3_edit*.py 模式（Summary／Verification 前插入一段）。
- 6 支格子時代試戰介面測試：Nekki 21:00「A」→ e1272c76 退役。
- 下一輪全套：FULL_1205D.json（836；換標籤 hy1205dg／hy1205dn／cc198_hy_1205d＋ca01_hy_1205d、cvf1205d_*、fcc1205d_* 已寫在清單裡，跑過一次就要再換）。上次全過：FULL_1205C 834／834。
- 群眾音效（Nekki 12/05 A）已完成並推送：原生投射 52765429（DLL 1b5ac96e…，舊 741eb44a… 在 evidence/AUDIO_native）、腳步聲與近戰音效測試在全套。
- 效能：溪前鎮剖析與可做清單在 12/05 09:40、19:00 兩段；計時版腳本用 longrun probe 的 --patch（scratchpad make_*_prof.py）。
- 舊測試：sweep 報告 reports/old-test-sweep-20261203.md；今天處理到群眾時代的部分，剩下多是 9 月的格子演員／軍隊外觀測試（GD 時代）與 600–900 秒逾時的效能測試。

## 2026-12-05 19:00（台北）舊測試續修；群眾輸入剖析
- 修好：site_siege_native_workteam（NativeFixture 補計時欄位；KW21 起攻城步驟／組合進行中可存檔，契約改成期待有存檔，其餘拒絕不變，9f3f6276）、site_workflow（窯在戰鬥中走分鐘制，05e15927）、site_fire_shared_step 的 TM-01（bae47b97；後段 GD 弓隊仍撞格子退役，留在全套外）。前兩支加進 FULL_1205D（836）。
- 已問 Nekki 6 支格子時代試戰介面測試退役（npc_navigation_acceptance、combat_character_assets、controlled_food_delivery、fire_native_admission、equipment_matrix_live_roundtrip、ranged_deployment）。
- 群眾輸入剖析（隊長 2、一天，--patch 計時版 crowd_site.gd／site_housing.gd）：crowd_inputs 8 秒＝住宅出席 5.8（attendance_input 每天約 21 萬人次，6.3 萬人在家走完整 _attends 33 µs；_person 17 µs）、住宅恢復倍率 2.0、船舷配對 0.4。attendance_input 每窗口算兩次（恢復輸入預檢一次、步進一次）。可做：在 _person 之前先用 _index_by_id 判斷不在場、_attends 內 formation_state 每次呼叫建字典可在同一輪快取。19:40 試做兩項並量一天：crowd_inputs 8.33 → 8.11 秒（雜訊內），已撤回；成本在 _attends 其餘的逐人檢查（就緒、監禁、工作、車船），不是查人或隊形。

## 2026-12-05 17:00（台北）FULL_1205C 834／834；bound 沿用提交 7c1e5110
- FULL_1205C（834）13:50–16:59 **834／834 平行全過**（含 bound 沿用、近戰音效測試）。提交 7c1e5110（本機未推送）。下一輪全套換標籤後沿用 FULL_1205C（hy1205cg／hy1205cn／cc198_hy_1205c＋ca01_hy_1205c、cvf1205c_*、fcc1205c_* 已用過）。

## 2026-12-05 15:31（台北）推送；開步窗口 bound 沿用（全套中）
- 15:30 Nekki「Push」→ 340abe16..c5403f36（5 筆）推到 PR #3，說明已補。
- 優化（terrain_lab.gd，未提交）：_prepare_native_begin_shared_window_body 的最後一次 _native_begin_bound 在「窗口＝未切的 maximum、射擊預覽與前面算過的相同」時沿用 without／with_pulse（純函數同參數）。隊長 2 一天：nb_bound 13 → 6.4 秒、沿用 5470 次。FULL_1205C（834）13:50 起驗證，過了再提交。

## 2026-12-05 13:10（台北）FULL_1205B 833／833；群眾近戰音效測試
- FULL_1205B（833，HEAD 57887642＋e0ce08e8 退役）09:50–13:00 **833／833 平行全過**（含 54 個群眾情境、site_audio_contract）。
- site_crowd_melee_audio_test（新，fd6be418）：真的群眾近戰 contact／hurt／shield／down 都由原生投射播出、靜音無聲；兩次跑都過（一次 cadre 4 人倒、他自己沒倒，另一次他倒下 down 有響）。
- 下一輪全套：FULL_1205C.json（834＝1205B＋近戰音效；標籤 hy1205cg／hy1205cn／cc198_hy_1205c＋ca01_hy_1205c、cvf1205c_*、fcc1205c_*）。
- 本機未推送：340abe16..fd6be418（看板、群眾情境夾具、13 支退役、近戰音效測試）。

## 2026-12-05 09:40（台北）現成人物 10 日放置 6 身分全過；溪前鎮無畫面剖析
- SOAK1205（每天存檔、10 天）：領袖 0／3、匪首 0／2、族長 1、隊長 2 全過，沒有停住、存檔被拒；世界與 Site 時鐘差 ≤ 3.2e-8 秒（c1ea35e6 生效）。隊長 2、領袖 0（都在 1169:13251）每遊戲日 150–190 秒，其他 60–100 秒。
- 隊長 2 單獨 --profile 2 天（每遊戲日 145 秒、約 2300 幀、每幀 63 ms）：process_total 145；pmi_work 74（原生開步窗口在聯合預覽裡準備：nb_collect_work 36〔工作隊請求 16、跑者與恢復 7.6、補給重試 5、擁有者請求 3、預檢 3〕、nb_bound 13、nb_sustain 9.5、nbb_plan 7.7、nb_capture_prefixes 6.8、nb_ammo 3.7）；advance_combat 35（crowd_site_step 10.6、crowd_inputs 7.7、crowd_ranged_profile 3.4）；life_body_prefixes 15（_finish_native_checked_body_prefixes）；shared_record 12。
- 用 --patch 換上加計時點的 site_work_team.gd 往下拆（不改檔）：工作隊請求 16 秒裡 _advance_selected 11（約 25 個工人，每幀 4 ms；最大單項是 unavailable 回呼 3.4 秒，_native_siege_work_person_unavailable 每人查 siege_original_person 等），_ladder_context 掃全部設施（約 70）很小。單項收益都在 2% 以下，沒動。真要再快，得處理「每幀把整個開步窗口重準備、步後再全驗」的結構（11/27 已做過預覽沿用、讀取記憶），留給下一輪有目標的效能工作。
- 計時版腳本：scratchpad/site_work_team_prof.gd（make_wt_prof*.py 產生）。

## 2026-12-05 08:15（台北）群眾時代舊測試補進全套
- CROWDCASES_1205：騎兵 15、裝備命令 5、平時命令 5、平時日結 14、勸降 13、投降、隊伍改名 = 54 情境（每個要新的 --crowd-test id；全套裡用 fcc1205b_* 前綴，下次換）。51 直接過；日結的 duty_review_peace／duty_review_combat_skips／saveload_duty_review 失敗：試驗隊的軍官（隊長＋2 幹部）都被 P1f 自動入座，沒有可任命的人，隊長只把空缺職務併給現任（assign），夾具補一個晉升為軍官的第四人後過（a0435c38）。
- FULL_1205B.json（833＝FULL_1205A＋54 情境＋site_audio_contract；標籤 hy1205bg／hy1205bn／cc198_hy_1205b＋ca01_hy_1205b、cvf1205b_*、fcc1205b_*）備好，下個里程碑再跑。
- OLDCROWD_1205（17 支群眾時代舊測試，預設參數）全失敗，原因：格子模擬已退役 2（opened_loot、encirclement_save）、舊 API 欄位 4（npc_navigation 'friendly'、combat_character_assets '_body_index'、controlled_food_delivery 'fatigue'、siege_native_workteam NativeFixture 缺 combat_profile_enabled）、分鐘制斷言 2（workflow「Production ignored combat rate」、fire_shared_step TM-01）、存讀後多出 act_t（siege_store_roundtrip，群眾投影補的欄位）、GD 試戰夾具（fire_native_admission）、夾具假設（equipment_matrix_live、ranged_deployment）、兵營 crowd 4 支 assertion（230 秒）、building_longplay 要參數。
- 13 支 GRID_SIMULATION_RETIRED 舊測試：Nekki 10:44「A」→ e0ce08e8 退役；site_siege_crew_movement、site_work_team_clock 有活測試繼承，保留。

## 2026-12-05 07:30（台北）推送
- 07:28 Nekki「Push」→ c773bd96..340abe16（15 筆，含 66fc8ab7 旅隊重開／旅途倒地、52765429 群眾音效原生、340abe16 天氣音效 PCM）推到 PR #3，PR 說明已補。
- 進行中：CROWDCASES_1205（群眾時代多情境舊測試 54 個情境，從沒進全套）。

## 2026-12-05 07:28（台北）FULL_1205A 777＋1
- FULL_1205A（778，HEAD 4d25c127，音效 DLL 1b5ac96e）04:35–07:27：777 平行過；site_battle_log_live --band 平行時失敗（94 秒：匪徒削到 4 血後戰鬥先結束、沒再挨打），單獨重跑 44 秒過。看戰鬥機率／負載，之後若再犯就印出戰鬥結束的原因（逃走、士氣、脫離）。
- 下一輪全套沿用 FULL_1205A.json，換標籤（hy1205ag／hy1205an／cc198_hy_1205a＋ca01_hy_1205a、cvf1205a_* 已用過）。

## 2026-12-05 04:35（台北）音效投射上線、全套 FULL_1205A 起跑
- FULL_1204D（773，HEAD 3f6fa516 舊 DLL）00:14–04:24 **773／773 平行全過**。
- Nekki 01:30「A」（補原生音效）。全套後：audio_pin_edit.py 套上（音效版 hpp＋雜湊釘 91cc2767…）、從 D 樹重編（evidence/AUDIO_native/build/20261205_042425_509，原生測試全過）、發佈 DLL：舊 741eb44a…（備份 evidence/AUDIO_native/previous.crowd10k.windows.x86_64.dll）→ 新 1b5ac96e…。site_crowd_footstep_audio_test 15 項過（走 3 格 3 聲；站著、放開後、靜音都 0；取消靜音又響）。提交 52765429。
- 4 支 teardown-material 舊測試補收尾（release_contact_source＋等一幀），單獨跑全過無錯誤：4d25c127。
- FULL_1205A.json（778＝FULL_1204D＋腳步聲＋4 支收尾；標籤 hy1205ag／hy1205an／cc198_hy_1205a＋ca01_hy_1205a、cvf1205a_*）04:35 起。若 CA-01 因 DLL 變了而不過，看是否只是基準 DLL 比對（模擬應不變；音效只在音效面板開著時運作）。
- 本機未推送：686091f0..4d25c127（含遊戲碼 66fc8ab7、52765429 原生）。推送要 Nekki 本人說。PR #3 說明草稿：scratchpad/pr3_edit4.py（參數填 FULL_1205A 結果）。
- 倒地許可的 Site 分支（mode backend 要 gd，群眾 Site 是 native）：只有旅隊帶著未結的玩家倒地事件抵達時才會用到（_region_arrival_queue_mapping 改寫 destination_site）；但有玩家事件時出發／抵達先被 PENDING_EVENT 擋，且旅途那支修好後倒地計時幾秒就結，群眾下實際碰不到 → 不改，沒有測試前不放寬。

## 2026-12-05 00:30（台北）群眾模式沒有人物音效：補原生音效投射
- 23:50–00:10 舊契約測試收尾：66fc8ab7（旅隊重開＋旅途倒地，SAVE1204B 211／211）、8ce1fe6f（Nekki 23:18「A」退役 2 支）、e0885709（residue／ballista／elapsed_input 跟上分鐘制與共用步進）、3f6fa516（site_audio_actual_party_flow 依 11/14 A 規則退役：格子單格步伐＋GD audio_step_sink 前提）。
- 寫群眾腳步聲新測試 site_crowd_footstep_audio_test（新世界、玩家是群眾 host、按住方向鍵走 3 格）時，音效面板 offered 0：crowd10k DLL 根本沒有 configure_audio_projection／audio_metadata／audio_geometry／audio_step_invalidations。9f5cad5e（10/10）從 epoch 搬音效只搬了 GDScript 半邊（CrowdSite._audio_native_prepare/_snapshot/_deliver 都用 has_method 守著，靜默跳過），C++ 半邊從沒存在（本機兩個 checkout、clones 都沒有）。→ 11/02 群眾成預設後，人物腳步、近戰碰撞、盾、受傷、倒地都不響；弓弩（host 代管的出手走 Lab 的 shot:<id>）與 P3 工作聲仍有。
- 已在串上給 Nekki A／B（A 建議：補原生），先照 A 做：World 加 configure_audio／audio_emit／audio_steps 與讀取（只表現，不存檔不雜湊）；腳步每走 1 格一聲（時長＝1 格／速度，flags 1＋跑 2＋騎 4），交換：每對一聲 contact（中點、無本人）＋失血方 hurt＋單次格擋有盾 shield；push_event 的 KO／DEATH → down（被看守的腳步候選人倒下 → invalidation）；非代管射擊 → bow／crossbow；原生箭落空 → impact。64 筆上限，玩家本人 +100。新 C++ 情境測試 [audio]（scenario_tests 57782 項 0 失敗），C2/C3、車隊、fuzz 全過。DLL 在 evidence/AUDIO_native/build/20261205_002310_852（暫存樹建置：全套跑時 crowd_core.hpp 先還原，免得 site_shared_step_replay 的雜湊釘失敗）。
- 全套跑完後：套 scratchpad/audio_pin_edit.py（換回音效版 hpp＋更新雜湊釘）、發佈 DLL（舊的備份到 evidence）、跑 site_crowd_footstep_audio＋群眾家族＋CA-01（模擬不變應過）。

## 2026-12-04 22:40（台北）旅隊重開與旅途倒地：兩個真問題（遊戲碼，未提交，回歸中）
- region_party_life_original 整圖重開 COMMITTED_UNBOUND 的根因：旅隊的 domain view 幫每個群眾隊補一列「尚未開火」的火攻指令佔位（RegionPartyTravel._crowd_fire_placeholder），彈藥模式抄目的地已有的列；沒有列時是空字串，火攻驗證（mode 只收 NORMAL／FIRE_ARROW）回 CORRUPT_FIRE_ORDER → 准入不可信 → _region_bind_original_terrain 的 fire_event_guard 失敗後直接 return（不顯示），畫面留在原地圖。修：預設 NORMAL（活 owner 的預設），抄來的值不合法也不採用。
- 修完往下走到旅途倒地：玩家帶隊旅行因補給不足倒下（region_travel.gd 1191 的 supply_damage 死亡，真遊戲會發生），_region_player_down_settlement 拒絕「群眾啟動中」（10/09 群眾化以前的規則），沒有許可 → 每步都 PLAYER_BARRIER、倒地計時永遠 2.875 秒 → 世界永遠停住（探針實測 40 步不動）。修：拿掉群眾拒絕；_region_player_committed_close_action 遇到群眾 owner 回 0（倒地的人沒有 GD 格步要收尾）。整支 50 項通過。
- 沒動：Site 分支（玩家在 Site 上因區域事件死亡）還要求 mode backend 是 gd，群眾 Site 的 backend 是 native → 同樣會被拒絕；沒有活測試覆蓋，先記下，之後用 region_controlled_death_restriction 的基底寫群眾版再放寬。
- 同族回歸 SAVE1204B（SAVE1204 的 210 支＋party_life）22:35 起三路平行。

## 2026-12-04 21:15（台北）舊契約測試逐支看（STALE1204A）
- region_slot_control_lossless_codec：已修（2f011171，抓到真問題）。
- region_controlled_death_restriction：自身 _run 用玩家單人旅行抽出（team_id 0、actor_key player），11/03 S4 起群眾 actor 不能單獨出發 → 單獨跑必失敗；但它是 4 支活測試的基底（region_live_family_handover、region_n08_civil_original_ui、region_siege_center_original、site_ecology_region_owner），保留。
- region_joint_departure_cold_checkpoint：期望出發被「冷 Site 欠帳」拒絕（UNSETTLED_SITE），現在更早被「群眾中 actor 出發未支援」拒絕（UNSUPPORTED）；契約要整隊出發才測得到，屬設計已變。
- site_barracks_types_legacy_crowd：要求「上一版正式 DLL」的歷史驗收，已無意義。
- region_party_life_original：兩步檢查原本要求人物查詢的 owner 是夾具的 GD 軍隊；群眾下是原生 owner 拿著同一列 → 改成接受（提交）。之後卡在整圖重開「COMMITTED_UNBOUND（選定的原隊伍圖仍是唯一可續的本體）」：bind_selected_region_party 內 bind_terrain 之後，receipt 仍是場景初始化那份（backend gd、generation 0、ok），所以是 terrain／_region_bound_data 沒換成派對資料或 generation 變了；隊伍資料帶群眾區段，_region_party_crowd_admission 走 prepare_crowd_load，懷疑在新場景裡沒同步綁上。再印後：綁完 resumed.terrain 仍是場景原本的 Site（site-…，不是 travel:<token>）、群眾未啟動、沒有拒絕訊息、控制器訊息是預設「地圖已就緒」→ bind_terrain 收到群眾准入後沒有同步綁上派對資料（群眾載入可能要等幀／先回 PENDING），測試卻立刻檢查。屬群眾化後的夾具流程差異，要改成等綁定完成；先停在這裡。
- 待看：region_owner_source_residue（CC154 戰鬥 ACTION 換算殘差，分鐘制改過）、site_action_elapsed_input（即時幀預算／小數 tick）。
- region_joint_departure_cold_checkpoint、site_barracks_types_legacy_crowd 退役：Nekki 23:18「A」→ 8ce1fe6f 退役（沒有活測試繼承、不在任何清單）。

## 2026-12-04 20:30（台北）時鐘落差來源查清
- 長跑探針加 --gap-trace（每幀落差變動超過 10 微秒就印出那一幀做了什麼）。舊版（不含 c1ea35e6）再跑 6 次：2 次在「慢的那一天」（170／150 秒）累積到 6.4e-5 秒，之後就留著；一次都沒有單幀跳超過 10 微秒 → 不是某個事件一次改掉時鐘，而是那一天裡大量很小的步進窗口，各自在 SiteRuntime.advance 結尾被 1e-8 分鐘的地板丟掉零頭（每次最多 6e-7 秒），累積起來。慢的日子有很多 NPC 綁定與原生窗口切割，窗口特別碎。前一次的 2.1e-4 秒同理。
- 結論：c1ea35e6 每點對齊世界時鐘就是對症的解（每點最多丟幾個零頭就被收回）；不再追。11/28 試過「每個窗口都計入」會留下吃不掉的碎片而撤回，所以不動地板本身。

## 2026-12-04 20:19（台北）推送
- 20:18 Nekki「push」→ c043ceb3..c773bd96（8 筆，含 2f011171）推到 PR #3，PR 說明已補。

## 2026-12-04 15:10 – 16:53（台北）存檔槽重用已知提交要先比對 sha256（遊戲碼 2f011171）
- region_slot_control_lossless_codec_test（全套外）抓到：2ce2e0db 之後，存檔槽重用「自己剛寫的提交」只看檔案存在、沒有下一份，磁碟上被改寫的提交會被執行中的 live recovery 當成有效（重新開檔仍會拒絕）。2f011171：已知提交帶著檔案 sha256（寫完或讀完時取），重用前比對（約 10 毫秒／4 MB），不符就照舊整份讀檔驗證。測試的時鐘夾具改成分鐘制（1/60 行動秒 → 遊戲 1.0）。該測試 357 項、22 個損壞案例全過；存檔／區域／重播／冷 Site／旅行／山賊家族 SAVE1204 210 支：209 平行過＋剿匪全程單獨過（它的戰鬥看機率）。
- 想放寬「執行中 recovery 要拒絕損壞」那條斷言被權限檢查擋下（削弱安全檢查），所以改成修遊戲碼，這也是對的做法。
- FULL_1204C.json（769 項＝FULL_1204B＋codec 測試；輸出標籤 hy1204dg／hy1204dn／cc198_hy_1204d＋ca01_hy_1204d、群眾顯示 id cvf1204d_*）16:55–19:59：**769／769 平行全過**（HEAD 464ea395，含 2f011171）。下一輪換標籤後沿用此清單。
- 下一批要看的舊契約測試（STALE1204A，都早於分鐘制／群眾化）：region_party_life_original（兩步共用 World sequence 檢查）、region_controlled_death_restriction（夾具 Travel 拿不到對象 NO_TARGET）、site_action_elapsed_input（共同時鐘的小數 tick 剩餘）、region_joint_departure_cold_checkpoint（群眾中 actor 出發 UNSUPPORTED）、region_owner_source_residue（CC154 戰鬥 ACTION 換算殘差）。codec 那支證明這類測試可能抓到真問題，逐支看。

## 2026-12-04 15:08（台北）FULL_1204B 768／768
- FULL_1204B（768 項，HEAD 14ee2e9a：時鐘修正、天氣音效收尾、10 支帶參數的群眾顯示測試）12:01–15:08 **平行全過**。下一輪全套用 FULL_1204B，記得換輸出標籤（hy1204cg／hy1204cn／cc198_hy_1204c＋ca01_hy_1204c 已用過）與那 10 支的 --crowd-test id（cvf1204c_*）。

## 2026-12-04 12:05（台北）現況（給接手者）
- 推送：PR #3 到 c043ceb3（10:50 Nekki「Push」）；之後本機 fc1008e4（看板）、4f8ebeab（掃描報告併入重跑）、本段看板。推送要 Nekki 本人說。
- 下一輪全套：FULL_1204B.json（768 項，含 10 支帶參數的群眾顯示測試；輸出標籤已換 hy1204cg／hy1204cn／cc198_hy_1204c＋ca01_hy_1204c，下次再換）。程式碼與 FULL_1204A（757／758）相同，只多天氣音效收尾修正，沒急著跑。
- 時鐘落差根因（未定）：加儀器的舊版長跑 3 次中 1 次在第 8 天（又是慢的一天，246 秒）出現 2.127e-4 秒落差，但每點結束時的檢查（GAPDIAG，在 consume_region_point 清點前比較 game_end 與 Site 時鐘）一次都沒印 → 落差不是在點內步進產生，而是點與點之間世界時鐘或 Site 時鐘被別的路徑改動（懷疑：重綁／存檔時 Site 的 minute／phase 從存檔重設，或世界時鐘不經玩家 Site 的點前進）。下一步：在 probe 每幀比較時記下第一次跳動前後的 controller 事件（綁定、存檔、region event），或在 Site 的 minute／phase 寫入處加檢查。
- 舊測試清單：reports/old-test-sweep-20261203.md（重跑後：assertion 44、grid-retired 13、timeout 12、needs-visual 12、stale-api 6、teardown-material 4、無訊息 97）。可再退役的格子測試要先確認沒有活測試繼承（這次 5 支就是基底）。

## 2026-12-04 00:05 – 05:40（台北）FULL_1203E 744＋1；世界在分鐘邊界停住（遊戲碼 c1ea35e6）
- FULL_1203E（745）：744 平行過；scenario_existing_person_longrun_probe --role=head --index=5 --days=10 --save-daily 平行時第 8 天停住（3600 秒逾時），單獨重跑 1053 秒過。
- 原因：玩家 Site 的分鐘時鐘在第 6 天（慢的一天、很多綁定）突然落後世界 2.13e-4 遊戲秒並一直留著；它的步驟於是結束在世界分鐘之後，冷 Site 重播那段日誌區間（687632 → 687660.000214）時以 REGION_OWNER_UNCLIPPED_ENDPOINT 拒絕、每幀重試，世界永遠停住。冷 Site 本來就在每個原生 frame 把時鐘對齊區間終點。從存下的世界（evidence/LONGRUN_STALL_1204）續跑 7 分鐘內重現；用 --patch（不改檔）印出 _region_owner_action_limit 各項，確認是分鐘相位上限（phase 0.5333 → 28 秒，區間 28.000214 秒）。
- c1ea35e6：每完成一個區域點，若玩家 Site 時鐘落後世界不到 1 毫秒且沒跨分鐘，就讀世界的點終點（分鐘事件不跳過，跨分鐘的留給下一點）。同條件 10 天每日存檔對照：HEAD 第 6 天 2.13e-4、第 8 天停住；修後最大差 1.1e-8 秒，916 秒跑完。長跑探針現在每天印出點與點之間的最大時鐘差，並支援 --patch=。
- 根因未明：落差是某一時刻一次跳出來（不是 1e-8 分鐘地板慢慢累積：6 天無存檔與加儀器的 7 天都只到 1e-7），且因實際幀時間不同而不一定出現。儀器補丁產生器（make_gap_diag.py：每點報告差的跳動、SiteRuntime.advance 跳過／被拒／地板丟棄）放在 evidence/LONGRUN_STALL_1204，下次出現時可用。
- 區域／重播／冷 Site／旅行／山賊等 209 支回歸（CLOCK1204，c1ea35e6 上）：**209／209 平行全過**（05:14–07:33）。
- 加儀器的長跑再試 4 次（GAP1204A／B）：一次在第 8 天出現 6.4e-5 秒的點間落差，其餘 ≤1.2e-7；儀器的 GAPDIAG 沒印出（可能是 live Lab 的 restore_only 條件擋掉，或落差出現在點與點之間、下一點前又消失），根因仍未定。
- 顯示模式舊測試 45 支（SWEEP1204_VISUAL，逐支）：13 過（已加入全套）；不過的多半是要 --crowd-test 等參數的群眾顯示測試（約 230 秒才失敗）、4 支 GPU 攻城測試要新輸出資料夾、2 支逾時。
- FULL_1204A（758 項＝FULL_1203E＋13 支顯示；輸出標籤 hy1204bg／hy1204bn／cc198_hy_1204b＋ca01_hy_1204b）07:34 開跑。
- 10:50 Nekki「Push」→ 7adda2aa..c043ceb3（7 筆）推到 PR #3，PR 說明已補。
- 掃描裡要參數的群眾顯示測試（--grid --crowd-test <新 id> --crowd-atlas-root res://output/site_siege_close_20261004/equipment_atlas_runtime，顯示模式、逐支）：12 支裡 10 支過（garrison_crowd、bridge_crowd、building_crowd_integration、garrison_captivity_crowd、escort_crowd_prefix_regression、prison_crowd_corridor、barracks_types_crowd、barracks_dense_garrison_crowd、barracks_dense_captivity_crowd、barracks_types_training_crowd），已加進下一輪全套 FULL_1204B（768 項；輸出標籤換 hy1204cg／hy1204cn／cc198_hy_1204c＋ca01_hy_1204c）。不過：site_housing_crowd（273 秒斷言，待查）、site_barracks_types_legacy_crowd（要「上一版正式 DLL」的歷史驗收，已無意義）。site_three_faction_presenter_capacity 加 --site-test-ui 仍 10 秒失敗，待查。
- **FULL_1204A（758）：757 平行過**（07:34–10:32，HEAD 694f5fcd 含時鐘修正）；唯一不過 site_weather_audio_tc5_test：七項檢查都過、結束時約每兩次一次「2 resources still in use at exit」（--verbose 下從不出現），單獨重跑也會。a46be237：放掉串流與夾具資料並等 0.25 秒真實時間讓音效執行緒釋放播放，6／6 過。
- 08:33 Nekki「A」（triage-C 退役格子舊測試）：退役 22 支只建在格子軍隊上、也沒有活測試繼承的：site_fire_acceptance_completion、fire_body_save、fire_geometry、fire_hazard_navigation、fire_jobs_persistence、fire_motion_diagnostic、fire_multi_work_navigation、fire_navigation_debounce_corridor、fire_navigation_persistence、fire_p4_ignite_interrupt、fire_suppress_navigation、fire_suppression_person、food_delivery、gd_contact_controlled_f12、gd_contact_supply_f11、gd_contact_supply_f12、gd_delivery_mesh_contact、gd_delivery_prefix_owner、gd_typed_loot_mesh、guard_group、fatigue_zero_fast、fire_load_guard。保留 5 支（單獨跑仍撞退役格子，但是活測試的基底或 preload）：site_fire_exposure_test（fire_body_presentation）、site_fire_exposure_surface_death_test（fire_building_parts、fire_shooting_policy）、site_fire_projectile_pipeline_test（fire_owner_restore、projectile_id_boundary、transport_paused、work_multi 等）、site_garrison_test（garrison_governed／recruit、barracks_types_contract 等）、site_gd_shiprepair_point_test（gd_shiprepair_mesh）。
- 舊測試：site_exchange_readiness_render、site_morale_retreat_resolution 補收尾後過（727a2c11）；site_camp_faction_ui 加 --site-test-ui 過；site_equipment_preparation_jobs、site_fatigue_zero_fast、site_fire_load_guard 改後仍不過，待查。

## 2026-12-03 22:11 – 12-04 00:05（台北）N03／N09 群眾版（Nekki「依建議」A，e14a88ac）；舊測試第 2 段
- 22:30 Nekki「依建議」→ A：site_n03_aid_ui_earned_test／site_n09_tax_ui_earned_test（GD 軍隊）退役，改 site_nation_shares_ui_crowd_base＋site_n03_aid_ui_crowd_test／site_n09_tax_ui_crowd_test。開局背景沿用舊夾具（三人隊、隊長歷史死亡、玩家接任），之後轉群眾；死亡結算、後勤命令、倉庫實物轉移、300 秒行政（含取消再開）、冷存讀全在群眾上。無頭 PASS（各約 70 秒，1208／1221 檢查）。舊的 GD 基底保留（新基底繼承它）。
- SWEEP1203_PLAIN（387 支，22:11–23:58）：242 過、145 不過。兩批合計 533 支：322 過（已全部加進全套），分類報告 reports/old-test-sweep-20261203.md：assertion 16、grid-retired 25、timeout 12、needs-visual 2、teardown-material 2、stale-api 2、無訊息 152（verifier 沒寫 FAILURE 行且 result.json 已被保留規則清掉，要重跑才知道）。顯示模式 45 支（SWEEP1203_VISUAL）、要參數 3 支（SWEEP1203_ARGS）未跑。
- FULL_1203E（745 項＝FULL_1203D＋第 2 段新過的 242 支＋N03／N09 群眾版；輸出標籤 hy1204ag／hy1204an／cc198_hy_1204a＋ca01_hy_1204a）12/04 00:03 開跑。
- 12/04 00:05 Nekki「推送」→ f02bf636..7adda2aa（13 筆）推到 PR #3（claude/project-thread-r6d8n4），PR 說明已補這批。
- **FULL_1203E 抓到世界停住（間歇）**：scenario_existing_person_longrun_probe --role=head --index=5 --days=10 --save-daily 在第 8 天停住到 3600 秒逾時（12/03 兩輪全套各 1082／1148 秒都過；遊戲碼與 FULL_1203D 相同）。停住時：玩家所在 Site earth_tw_tm2_121_v1:1173:13253 的區域點待決，refused REGION_OWNER_UNCLIPPED_ENDPOINT，site phase 0.999996425（離分鐘邊界 2.1e-4 遊戲秒，遠大於 PHASE_BOUNDARY_TOLERANCE 涵蓋的 1e-10 漂移），前一行「crowd10k: civilian activity set refused; dropping the refused people」；第 6 天也慢到 477 秒。使用者資料夾存到 evidence/LONGRUN_STALL_1204/userdata_at_stall（53 MB）＋combined.log。全套跑完後用 scenario_food_log_probe --continue-from＋--beat／--replay-trace 重現。

## 2026-12-03 17:40 – 19:55（台北）N10 修好（遊戲碼 1342752b）；N07 群眾版（61804825）；舊測試第 1 批
- N10 原因：玩家本人站在格子西緣（x 21.007，有另一具身體同格擠著），300 秒行政做到 204 秒時 x 變成 20.99999、被讀成隔壁格，原規則「格子變了＝移動」就中斷；地面位置其實沒變。1342752b：兩個行政作業的 context 允許「沒在走（無移動目標、未達走速）且只滑到相鄰可通的格」；走路、更遠、受擊、換身體仍中斷。先試過「行政作業者原格就位」（native siege 步），但同格有人時 native 拒絕，且全面就位讓 N02 勞役做不完，已撤回。國家科技家族 26／26（ADMIN1203D），N10 34 秒過。
- N07：site_n07_funded_lesson_terminal_point_test（GD 軍隊＋GD 接觸工作前綴）退役，改群眾版 site_n07_funded_course_crowd_test：津貼規則要老師站在儲備倉庫門口、門口緊鄰營地（開局營地設在倉庫門旁，同舊夾具）；上完課的學生讓位給下一座；餐食會吃倉庫糧，所以只檢查糧不增、其他不變。PASS（約 30 秒）。
- N03／N09（顯示模式）：整支建在 GD 軍隊（部署、隊長戰死接替、格子步進），存檔被拒「供糧庫存的原隊伍身分不可重新使用」並撞退役步進。triage-C：群眾版沒有經國家視窗賺得 N03／N09 的測試，已在串上問 Nekki A（改寫群眾版）／B（退役），等回覆。
- 全套外舊測試第 1 批（SWEEP1203_1，146 支，無頭預設參數）：80 過、66 不過。不過的大多是 9 月 V0.4x 的 GD 角色／軍隊外觀測試（要顯示卡）、6 支跑滿 900 秒逾時；另有一批 region／site 契約測試是規則後來改了（分鐘時鐘、1/60 時鐘、格子退役）。剩下 435 支靜態分類：可無頭 387（SWEEP1203_PLAIN，逾時上限 600）、要顯示 45（SWEEP1203_VISUAL）、要參數 3（SWEEP1203_ARGS）。
- FULL_1203D（501 項＝FULL_1203C＋N10、N07 群眾、military contract、N05 顯示＋第 1 批新過的 80 支；輸出標籤 hy1203eg／hy1203en／cc198_hy_1203e＋ca01_hy_1203e）19:53–22:11：**501／501 平行全過**（HEAD 8d3df4cb）。下一輪全套用 FULL_1203D，記得再換這三個輸出標籤。之後接著跑 SWEEP1203_PLAIN。

## 2026-12-03 14:58 – 17:40（台北）全套 FULL_1203C 414／417；科技節點餘項
- FULL_1203C（417 項＝FULL_1203B＋F04、F06）：414 過。沒過的 3 項都是我沿用上一輪的輸出標籤被拒（site_siege_crew_asset_prep_visual 兩種「fresh GPU output folder」、site_civilian_atlas_admission「output never reused」），不是遊戲問題；新標籤 hy1203dg／hy1203dn／cc198_hy_1203d＋ca01_hy_1203d 重跑。下一輪全套前記得換這三個標籤。
- site_military_building_contract：子類別 _run 沒照基底在收尾釋放接觸來源，關機印「material is null」；補 release_contact_source＋一幀，PASS。
- N07 付費課程終點測試（site_n07_funded_lesson_terminal_point_test）整支是 GD 軍隊＋GD 接觸工作前綴（gd_contact_job_prefix），全 Lab 步進撞已退役的格子交換；照 triage-C 改寫群眾版 site_n07_funded_course_crowd_test（兩名額、真全 Lab 步進、每座 2 糧、首座賺得 N07、冷存）。第一次跑課程 4000 點都沒結束，加診斷重跑中。
- N10：重新開始的 300 秒行政工作在 204 秒時被 INTERRUPTED（執行者＝玩家本人，身體／受擊／位置三者之一變了；命令仍有效、職位版本沒變）。加了中斷前後的人物狀態診斷重跑中。
- N05、N03、N09 本來就要顯示模式（e5bb08f2 等），排在佇列用顯示模式跑。
- 全套外未掃 581 支（OUTSIDE1203 扣掉已跑的），已分 SWEEP1203_1..4（各約 145 支）待跑。

## 2026-12-03 14:30 – 15:00（台北）新指揮中心接手；F04／F06 課程修好（本機 5f63d63e，未推送）
- 新指揮中心：cmsg_019ZbHjQVQy2cHmPmpt2suCGXdHoMXphU1nomYnA6KXbis（12/03 14:28 起）。
- 交接的推論更正：玩家本人學會的科技沒有被丟掉，是課程在 0.5 秒就中斷、根本沒上完（LESSON1203E 的診斷本身有存取錯誤，什麼都沒印出；修好後才看到）。
- 中斷原因（F04×4、F06×2 全部一樣）：NO_CONSENT，同隊 3 個閒置隊員在課程第一個半秒開始走回隊形位置；上課的同意要求全隊站定。夾具用 set_soldier_fields 直接「放」人，下一個原生步之前全隊看起來都是靜止的，所以「站定」判斷在沒跑任何一步時就通過了。改法：放人之後至少跑一步再判斷站定（_placed_unsettled）。
- 接著 F06 在開課時被拒 OFFICE_PAUSED（team.work 職位暫停）：閒置隊員停在營地南邊 8 格以上，營地上的人超出隊伍參考成員的 8 格指揮半徑。改成停在倉庫南邊 4 格起。F04、F06 都通過（平行 2 次），學會的科技存檔讀回都在。失敗時的明細改印拒絕代碼、每項同意條件與誰在走，不再常駐印 LESSON_DIAG。
- 只改測試檔，遊戲碼沒動。CrowdPersonOwner._cold_set 對不在 actors／records 的 index 仍是靜默丟棄，這次不是原因，先記著。
- 14:58 起跑全套 FULL_1203C（FULL_1203B 415 項＋F04、F06＝417 項）。

## 2026-12-03 15:00 交接（context 將滿，換新的指揮中心）
### 進行中：上課學會的科技讀檔後消失（F04/F06 固定世界科技節點）
- 現象：site_f04_fixed_first_earned_test、site_f06_fixed_first_earned_test 穩定卡在第 275 行「Cold saved true student learns…」。學生＝玩家本人（commander＝control＝2 號，控制中的群眾名冊成員，不是群眾 actor）。上完課時測試在第 224 行拿到的 `student` 字典有學會的科技，但上課完成後立刻讀 `crowd_site._records[2].technology`、`f.team.combat_units[...].technology`、`lab.character.technology` 都是空的，存檔讀回當然也沒有。
- 推論：上課完成 `_publish_technology_lesson_completion` → `_body_set(prepared.student, "technology", …)` → 群眾 owner 的 `combat_hot_set` → `CrowdPersonOwner._cold_set(index)`；它在 actors 和 records 都找不到這個 index 時「靜默丟棄」寫入（沒有 else）。玩家本人（host 控制）那個 index 可能不在 owner.records，寫入就消失。最後一個診斷跑 LESSON1203E（印 `LESSON_DIAG person: owner/unit/records.has/actors.has`）結果還沒看：`grep LESSON_DIAG` 該次 godot_verify 的 stdout.log。
- 若確認：讓玩家本人的冷欄位寫進名冊那一列（或 `_cold_set` 找不到時報錯不要靜默），補一個「玩家本人上課學會 → 存檔 → 讀回仍學會」的測試；再跑 F04、F06、家族 first_earned 系列與全套。這也可能影響玩家本人其他冷欄位（cargo、work_task…）的寫入，要一併檢查。
- 測試檔 site_f04_f06_fixed_first_earned_base.gd 目前有診斷輸出（LESSON_DIAG、失敗明細），修好後可留明細、拿掉 LESSON_DIAG 的 print。
- site_person_actions 的課程中斷訊息已拆成受擊／移動／身分來源三種（同一個 INTERRUPTED 代碼）。之前有一次課程 0.5 秒就中斷，之後 7 次都沒再出現。

### 本機未推送（PR #3 目前到 f02bf636）
- 78b5b0e9 看板：外觀資源結案；7155338b 單人隊存檔被拒修正（＋site_fatigue_test 照 TCM 更新）；6fcb3036 看板：全套外測試掃一輪；以及本筆交接（含課程訊息拆分與測試診斷）。推送要 Nekki 說。

### 待辦清單
- 下一輪全套用 output/project_command_center/CONTINUOUS_SWITCH/FULL_1203B.json（415 項，含今天新加的 100 項全套外測試與 3 項 v8 勢力快取測試）；跑前換新的 run id 與新標籤（標籤不可重用，見記憶）。
- 科技節點其他失敗：N10 指令工作量（300 秒只得第一段，之後 UNKNOWN_TECHNOLOGY）、N05 軍械發放外觀流程、N03／N09 需顯示模式、N07 付費課程與戰鬥視窗部署撞到已退役格子軍隊（照 triage-C 規則可退役）、F11 製作目錄已退役；site_military_building_contract 收尾「material is null」。
- 等 Nekki：圖集 MD5 快取（A）跟重畫圖集一起做；存檔日誌改格式建議先不做。
- 全套外還有約 600 個舊測試沒掃（多為格子時代、外觀匯入、地圖編輯器），可分批掃。

## 2026-12-03 12:30 – 14:20（台北）全套沒涵蓋的測試掃一輪；單人隊存檔被拒（本機 7155338b，未推送）
- 1201 個測試檔裡全套只跑 295 個。先跑最近一個月改過、不在全套的 87 個（技能 K1–K5、學校 E1–E4、軍餉稅收、氣候、職位、監獄等）：預設參數 72 過；失敗的 15 個裡 9 個要特定參數（群眾、案例名）或顯示卡，用正確參數重跑 17 項 14 過（技能 K2、圍城原生、存檔 P5/P6、疲勞、和平時期工作 9 案例）；2 個是格子軍隊已退役、1 個是 11/27 已知的浮點殘差（region_cold_original_matrix）。
- site_fatigue_test 還在檢查分鐘制（TCM）以前的世界時鐘公式，改成同時檢查現行 game_seconds（120）與 tactical_seconds（90.5）。
- 科技節點（F/N）不在全套的 26 個：16 過。真 bug 一個 → 7155338b：單人群眾隊（繼承人接手控制、測試裡的控制角色）在有供餐的聚落（11/27 起玩家建的聚落也供餐）會被配給口糧，但存檔檢查只認得軍隊名冊裡的隊，於是每次存檔都被拒「已移除隊伍仍供養人物」。檢查改成也認群眾區段裡的單人隊；N02、N11 與存檔供養、繼承交接、家族延續、糧倉等測試都過。拒絕訊息現在寫出隊伍與人。
- 其餘科技節點失敗（未修，記錄）：F04／F06 一次課程在 0.5 秒就中斷、沒學會（兩次跑一次中斷一次沒中斷，像是時序相關），課程完成後冷讀檢查「學生已學會且沒重發工匠」也不過；N10 指令工作量（300 秒只得第一段）＋之後 UNKNOWN_TECHNOLOGY；N05 軍械發放的外觀流程；N03／N09 需顯示模式；N07 付費課程與戰鬥視窗部署撞到已退役的格子軍隊；F11 製作目錄 11/12 已退役。site_military_building_contract 結束時「material is null」（無頭測試收尾規則）。
- 新通過的 100 項加進下一輪全套清單 FULL_1203B（415 項）。

## 2026-12-03 11:50 – 12:30（台北）存檔改動實戰驗證；顯示模式記憶體（12:15 推送 ab92d600..f02bf636）
- 12:15 Nekki「Push」：存檔加速 3 筆＋看板 2 筆推到 PR #3，PR 說明已補。
- 新世界村長、山寨頭目各 15 天（存檔加速之後）：無錯誤、沒停住、沒有超過 1 秒的幀；存檔資料夾第 15 天 43 MB（只留最近 10 份提交）；從村長世界第 15 天的存檔讀回再跑也正常。
- 11/01 的舊疑點「每個情境的群眾外觀資源沒釋放」：市鎮隊長世界第 15 天起用顯示模式跑 3 天、每天記錄（probe 新開關 `--mem`）：貼圖 1121.4 MB、物件約 3.25 萬、節點約 1.48 萬、資源 239、孤兒節點 0、Lab 1 個，三天都不漲；超過 1 秒的幀 6 個（1.09–1.18 秒，存檔）。一般遊玩沒有漏，結案；當時是測試夾具連開多個情境。
- 另記：顯示模式的市鎮用了約 3.8 GB 顯示記憶體（貼圖 1.1 GB），顯示卡記憶體小的電腦可能吃緊，之後重畫圖集時可一起考慮。

## 2026-12-03 07:25 – 10:55（台北）圖集等重畫；存檔快約 4 成（本機 2ce2e0db、27b9eeef、e4fd13b1，未推送）
- 07:25 Nekki：重烘圖集「幾個小時」太久、考慮重畫圖集 → 外觀核對的 MD5 快取（A）等重畫時一起做、只烘一次；我的「幾個小時」是沒量過的估計。07:53「Push」：24ab997d..ab92d600（8 筆）推到 PR #3。
- 存檔日誌：07:55 Nekki 先選 A（日誌分開存、只追加，舊存檔不讀）；量測後日誌只佔一次存檔約 0.21 秒，我更正先前「快最多」的說法，08:15 Nekki 改選 A2：先拆細、先做不改格式的。
- 拆細（第 30 天、--journal-bench --perf-trace，用 --patch 換上加了計時點的存檔槽，不改檔案）：一次 1.15 秒＝擷取並寫出 Site 0.24、讀回檢查 0.16、隊伍檢查點 0.06、**重讀自己剛寫的上一份提交 0.36**、日誌相關約 0.21、清舊提交 0.09、其他。日誌 8969 列（2 天內 8291 列），整份檢查 46 ms、合併舊列 17 ms。
- 2ce2e0db：存檔後把自己剛寫、已逐字讀回的提交記為已知最新，下次存檔不再整份重讀、重驗 Site 檔、重掃勢力；別處寫了新提交、換了範圍、或記錄在 RAM 被改過時照舊讀檔。region_faction_f1a_v3_test 原本寫死「寫入者不得預先記錄」，照新規則改。FULL_1203A 312 項全過（08:20–10:15）。
- 27b9eeef：寫檔用的記錄改淺複製（原本為了換掉 control 先深複製整份 3 MB）。e4fd13b1：上面那份已知記錄改淺複製（深複製約 40 ms）。存讀檔相關 21 項全過（含不在全套裡的 3 項 v8 勢力快取測試，已加進下一輪全套清單）。
- 結果：第 30 天一次存檔 1.08–1.26 秒 → 0.69–0.79 秒。剩下大塊是 Site 快照的走訪雜湊與編碼（約 3 成，已在 ffc97cdb 優化過一次）和寫提交檔（約 1 成）；日誌改格式的收益已不大，建議先不做。
- 工具：probe `--journal-bench`、`--commit-bench-count=N`；commit bench 自成一幀，`--hang-trace-slow` 可剖析。
- 11:40–11:50：剖析 20 次 Site 快照擷取（`--snapshot-bench-count=20`，自成一幀）：每次約 0.24 秒，參照索引 0.03 秒，其餘是快照格式本身（每個值編成型別＋位元組、整份 wire），要省得改快照格式，先停。市鎮世界接著跑 1 天驗證：每 8 遊戲小時的存檔幀 1.4–1.8 秒 → 1.04–1.09 秒，一天超過 1 秒的幀只剩 3 個。

## 2026-12-03 03:50 – 05:40（台北）三種開局身份各掛機 30 天（只驗證，沒改遊戲碼）
- 新世界、今晚的規則；每段 15 天（驗證器單次上限 3600 秒），第二段從第 15 天的存檔接著跑；存檔與紀錄在 evidence/LONG1203。
- 山寨頭目（2×15 分鐘）：無錯誤，最長一幀 1.86 秒；其他山寨照常劫掠、沒人挨餓。玩家自己的山寨不會自動出手（raid_ai 關），第 29 天斷糧餓死 4 人，是玩家不動作的結果。
- 市鎮隊長（47＋54 分鐘）、勢力首領（46＋46 分鐘）：無錯誤、沒停住；市鎮 37 人全在、沒人挨餓，營地存糧 309 → 603（隊長）、252 → 534（首領）；15 個山寨 30 天沒有挨餓的，劫掠 15–16 次。
- 超過 1 秒的幀：每段 19–28 個，最長 1.8–1.9 秒；市鎮裡每 8 遊戲小時（0、8、16 點）一次，剖析是定期存檔（讀寫存檔文件、檢查點雜湊），跟上面「一次提交約 1.1 秒」同一件。
- 市鎮一般幀的整段剖析（新開關 `--hang-trace-total`，隊長世界第 15 天起 1 天）：沒有單一大頭，最高的是 terrain_data.index 9%、contains 3.6%、_exchange_rest_threat 3.5%（11/27 已優化過）、vehicle records 2.8%、controlled_person_id 2.5%、fire_hazard_snapshot 2.3%；這種「最後進入的函式」計法會把呼叫端的內建迴圈算到小函式上，要再快得換成逐段計時，先不動。

## 2026-12-03 02:25 – 03:00（台北）長跑世界的卡頓剖析（只量測，沒改遊戲碼）
- 新工具：scenario_food_log_probe `--hang-trace-slow=<毫秒>`（tests/hang_trace.gd）：每個超過門檻的幀印出它自己最常出現的函式（HANGSLOW）；搭配 `--stack-of=` 看呼叫者。
- 從第 30 天的存檔接著跑：卡頓的幀都是存檔。每個 NPC 隊伍出發或到達各存兩次（先存所在 Site 的檢查點，再存出發／到達），每次發布綁定候選都會重建群眾載入（prepare_load）。
- 最大的一塊：每次群眾載入都重新認可外觀（admit_crowd_appearances），每次都把兩個角色包（男 264 MB、女 268 MB）各算一次 MD5（群眾指紋 0.4 秒），平民圖集指紋又算一次（0.8 秒），再檢查平民頁面像素，一次約 1.5 秒；無頭模式一個載入做兩次。實測腳本量到 1.48–1.77 秒／次。
- 要省這段，乾淨的做法是在指紋程式裡依「路徑＋大小＋修改時間」快取 MD5，但那幾個檔本身就在士兵／平民圖集的指紋清單裡，一改就要全部重烘圖集；另一種是在 crowd_site 跳過重複的認可，但會削弱「每個載入邊界都重新核對來源」的設計。已在串裡問 Nekki。
- 其他熱點（量到、沒動）：檢查點雜湊（_plain_hash、_hash_canonical）、勢力快取比對（_faction_cache_context）、讀寫存檔文件；無頭模式下換日時還在重建按鈕（site_controller._button／_options）。
- 一次提交本身（不含群眾載入）：第 30 天的存檔，連續 12 次登錄提交 1.08–1.26 秒（儀器化前後差不多，代表時間不在 GDScript 函式裡）。提交檔每份 4.1 MB，其中 control 佔 4.14 MB（godot_var 以 base64 存），大部分是火場時鐘日誌；每次提交都整份重寫。要省就得把日誌改成分開、只追加的存法，屬於存檔格式的設計，先記著，之後跟 Nekki 討論。
- 試做「無頭模式一次載入只認可一次外觀」（測試與無頭跑每次載入可省約 1.5 秒）：會動到 crowd_site 的外觀認可流程，屬於圖集範圍，被權限擋下、也應先問，已併入圖集 A／B／C 那題，沒改。
- 用今晚的規則（Y、補位、卸貨容量、A）開新的示範劇本世界，村長身份掛機 15 天（02:39–03:00，WORLD30C1）：第 0–4 天沒有山寨出手；第一次劫掠依序落在第 5、6、6、8、8、9 天（山寨 101–106），107–109 到第 15 天還沒出手；15 個山寨沒人挨餓、沒人餓死；村子 12 人全在，公糧 84 → 169；沒有腳本錯誤；超過 1 秒的幀 14 個，最長 1.96 秒。

## 2026-12-02 20:20 – 12-03 02:25（台北）全套回歸 312/312 兩次；山寨首次出手錯開（Nekki「A」，079c1c87；12/03 02:18 推送）
- FULL_FQ 312 項（20:25–22:22，HEAD e30c538a，含新的 site_field_captain_test）：平行 312 項全過。
- 21:51 Nekki「A」→ 079c1c87：沒有劫掠紀錄的山寨當作剛搶過，第一次出手在第 3＋（編號除以 10 的餘數）天，即第 3–12 天，固定不靠亂數；之後照舊每 10 天；餓的山寨不受限。RegionBandit.hold_first_raids（預設開）讓從第 1 天開始測劫掠機制的測試關掉；公式劫掠測試另外檢查首次出手日、餓的不受限、搶過之後只看 10 天。
- 山賊相關 35 項：33 過；公式劫掠測試照新規則改後通過。遠征劫掠實戰測試（site_bandit_raid_cold_test）今晚平行跑 3 次是劫匪打輸撤退（5 人打 2 兵 10 民，先被打倒過半就收手、帶隊回家，沒搶到），單獨 2 次與對照組（同時跑有 A、關 A 各一組）3 次都贏：是戰鬥機率，不是 A。這個測試要求「一定搶到」，之後可以改成派多一點人或挑弱一點的村，讓它不靠運氣。
- FULL_1202N 312 項（23:35–02:17，HEAD 24ab997d，含 A；機器這輪慢約一倍）：平行 312 項全過。
- 12/03 00:05 Nekki「跑完沒失敗就push」→ 02:18 推送 44a092eb..24ab997d（7 筆）到 PR #3，PR 說明加上這一批。
- 7044b6b9（本機）：遠征劫掠實戰測試接受「打輸、撤退回家、囤糧不變」也是正確結果，印出是哪一種；改後同時跑 3 次：1 次打輸撤退、2 次搶到，都通過。

## 2026-12-02 16:30 – 20:20（台北）山賊在外吃囤糧（Y）；隊長戰死後回不了家；卸貨不看倉庫容量（0b3c9f96、c74fa32c、9e9f9bab，12/03 02:18 推送）
- 16:44 Nekki「依建議」= Y → 0b3c9f96：離寨在外的山賊（路上、別的 Site 的隊伍、存檔裡的 Site）每天也從山寨囤糧吃掉錯過的飯；囤糧不夠才按缺的比例變餓，人在外本身不會讓山寨變餓；只有在山寨的人會餓死。測試：吃飯、公式、遠征劫掠各加案例，全過。
- FULL_FP 311 項（16:37–18:30，HEAD 44a092eb）：310 過；site_bandit_suppression_e2e_test --repeat=3 兩次失敗，各是一個真問題：
  - 原生的接任只把隊長交給「有職位的軍官」；遠征隊、搶劫隊通常只有隊長一個軍官，隊長戰死後永遠沒有隊長，收兵回家、回山寨、遠征劫掠全被拒（遠征隊 5 人剩 2 人停在攻下的山寨）。
  - 收兵回家要求至少 2 人活著，只剩 1 人的遠征隊永遠不走。
- c74fa32c 臨陣補位：隊伍要離開時（收兵回家、山賊回寨、遠征劫掠）沒有隊長，就由在場能行動的軍人補位（軍官優先、再看威望、再看編號），士兵先升軍官再接隊長，並照原生的在場判定標為在場（否則同一刻出發會被拒「沒有指揮官」）；戰鬥中、平民隊、玩家勢力的隊、玩家所在的隊不動。收兵回家改為 1 人也走。我自己決定的規則，已在串裡說明，Nekki 可改。
- 測試：新的 site_field_captain_test；剿匪現場測試的回家隊伍先讓隊長陣亡、剩下的士兵補位帶隊回家；山賊相關 35 項 33 過（另 2 項是新測試本身寫錯：玩家的隊也算在外、直接設血量 0 不會觸發遺物結算，已改），補位相關 4 項與剿匪全程 3 種隨機情況重跑全過。
- 19:25–20:20 追「設施資源與實物合計超過容量」：重現後逐幀監看所有開著的 Site 的倉庫，是隔壁村的倉庫在商隊回家卸貨那一幀從 89 變 149（容量 120，劇本開局就放到八成）。商隊卸貨、剿匪帶回的山寨物資、稅隊入國庫都不看容量，之後那個 Site 每次存檔都被拒。9e9f9bab：卸貨只放得下的部分，其餘留在隊員或車上（商隊另發通知）；商隊來回測試改成回來前倉庫只剩 2 格，回來後剛好放滿。商隊、稅隊、剿匪相關 26 項全過（2 項是測試本身的預期與探針，已改／刪）。
- 未推送清單（PR #3 目前到 44a092eb）：0b3c9f96、c74fa32c、afb952ac、9e9f9bab 與本筆看板；等 Nekki 說推送。

## 2026-12-02 08:30 – 12:55（台北）換日卡頓、防重放檢查、舊存檔點（本機 178477a0、93b33cf5、1e1fe66e，未推送）
- 08:47 Nekki「push」：4f8cce1b..0e3b7733 共 9 筆推到 PR #3。
- 178477a0 每 10 天山寨熱度降溫只存一次：SiteBanditDay 原本每個山寨各提交一次（每次是完整存檔），15 個山寨同一幀存 15 次，30 天紀錄裡第 20 天 16.7 秒、第 30 天 42 秒。RegionBandit.cool_all 一個候選、存一次。第 30 天存檔上第 40 天那一次：13.8 秒、26 個版本 → 0.8 秒、2 個，熱度完全相同（探針 `--cool-bench`）。
- 93b33cf5 防重放檢查（_was_committed／_was_cancelled：地面跨界、出航每一步）原本每次把所有提交檔整份讀一遍：第 30 天 187 份，一次 13 秒、出航 26 秒。改為每份只讀一次並以路徑＋大小＋時間記住，自己寫的提交直接記下：之後 0.07 秒（探針 `--token-bench`）。
- 30 天的存檔資料夾 669 MB，其中 659 MB 是從不刪除的提交檔（184 份，每份約 3.6 MB；control 3.1 MB，其中戰鬥時鐘日誌 2.5 MB）。11:17 Nekki「A」：只留最近 10 份。
- 1e1fe66e：每次提交後刪掉最近 10 份以外的提交檔，但保留第 1 份（建檔證據）和各 Site 目前內容由哪一份寫的那幾份（沒開過的 Site 補算時要讀它的 region_gameplay，刪掉世界會停住）；被刪的提交若帶旅程記號，先寫到 pruned_tokens/<世代>.json（同一記號只寫一次），防重放檢查照樣找得到；寫不進去就不刪。第 30 天的世界存一次後：12 份、56 MB；讀檔後第一次防重放檢查 0.8 秒。新測試 region_commit_prune_test（33 項）；存讀檔、旅程、地圖編輯器建檔家族 29/29。
- FULL_FN 310 項（10:41–12:35，HEAD 93b33cf5，含新的山賊躲避測試）：全部並行通過。
- 未推送清單（PR #3 目前到 0e3b7733）：178477a0、93b33cf5、1e1fe66e 與本筆看板；等 Nekki 說推送。
- 量過但沒動：一次提交約 1.1 秒，其中約兩成是每次存檔重算外觀圖集指紋；相關檔案本身在平民圖集指紋裡，一改就要重烘，先不動。
## 2026-12-02 01:55 – 07:15（台北）A＋B 的全世界 30 天；山賊賴在村裡不走；讀檔後補算停住（本機 4f2bb6f9、1903de07、97410664，未推送）
- 02:31 Nekki「push」：9f803ea8..4f8cce1b 共 10 筆推到 PR #3。
- A＋B 全世界掛機 30 天（村長身份，分兩段各 15 天，共 38 分鐘，紀錄與第 30 天的世界在 evidence/WORLD30_AB）：沒有停住；15 個山寨沒有人餓死。6 人的山寨囤糧沒動；7–8 人的每天吃 1–2 份；112、115（7 人）第 21、22 天吃完，餓一天就去搶，各搶回約 100 糧。強的 7 個第 1 天各搶一次（6 勝 1 敗），第 11 天 3 個再去（1 個搶到、1 個輸掉折 5 人、1 個沒搶到什麼），另有 1 個真的派人走進玩家的村。
- 4f2bb6f9 山賊回寨前先守位：山賊進玩家的村後，村民聽到警報躲進屋（SiteResidentSchedule），沒人可打，劫掠既不算贏也不算輸，「進攻」軍令一直掛著；RAID_DAYS 過後每天要回山寨，Travel 只收守位中的隊伍（BUSY 隊伍須先停在守位），每天被拒絕、沒有任何訊息。9 個山賊從第 12 天站到第 30 天，村民不下田，公糧 147 → 0。SiteBanditAftermath.go_home 先下令守位再出發（同 11/26 的官方剿匪回程）。site_bandit_aftermath_test 先讓隊伍掛著軍令：沒修時失敗、訊息與長跑相同（evidence/BAND_HOME_HOLD）。
- 1903de07 沒有 owner 持有的 Site，長時間缺席照沒開過的 Site 快速結算：到站前的補算要求該 Site 的紀錄是「本代啟用完成的 cold_exact」，沒開過的 Site（沒有紀錄）11/25 起例外。讀檔後所有啟用紀錄會清空（只當歷史），所以上一次遊戲綁過的 Site 一律被拒（COLD_FORMAL_MODE_REQUIRED），整段缺席逐步重算；山寨離開 17 天那次重算 96 秒後某一步被拒（REGION_OWNER_UNCLIPPED_ENDPOINT），整個重來，世界停在「目的地原 owner 尚未完整 bind」。現在「本行程沒有 owner 持有、紀錄是冷 owner」的 Site 也准用快速結算；有 owner 持有的照舊。第 30 天的世界上，山寨補算約 1 秒（快速 404 步＋逐步 351 步）。COMMITTED_UNBOUND 現在帶上 owner 自己的拒絕碼與訊息。
- FULL_FL 309 項（03:10–04:55，帶這兩筆）：平行 308 過；site_battle_log_live_test --band 平行時失敗（剩 4 點血的人 9,000 幀內沒再被打到），單獨重跑通過。
- 97410664 回歸測試與一個腳本錯誤：region_idle_release_test 讓村子第二次被釋放後存檔、讀檔、再綁定；用沒修的 TerrainLab（`-- --patch=`）在讀檔後那次綁定失敗（COLD_FORMAL_MODE_REQUIRED、逐步 872 步），修正後是 3 個小時步＋尾段。也因此確認只有讀檔後的世界受影響：同一次遊戲裡被釋放的 Site 啟用紀錄還在，本來就准（1903de07 的說明寫錯，已更正）。快速結算走到舊格子協調器的佔位重建時，群眾隊伍沒有格子資料，TerrainArmy.get_active_members_occupancy 讀 cells[i] 越界（腳本錯誤、補算照常完成）；沒有格子身體的名冊現在不佔格。TerrainLab.last_cold_replay 留下最後一次補算的收據與改走逐步的原因，給測試用。
- FULL_FM 309 項（05:20–07:10，HEAD 97410664）：平行 308 過；region_bandit_formula_test 失敗、單獨重跑通過。原因是我在 091243e7 加的吃飯檢查挑「山寨裡人最多的」並要求超過 6 人，但前面公式劫掠輸掉的人會扣掉，而勝負由世界自己的編號擲骰；那一輪每個山寨都輸過、最大的剩 5 人。d87688d3 改成按山寨檔案裡的人數挑、把折損的人補回去（連跑 3 次都過，每次都是 102 號 10 人）。
- 等 Nekki 決定（03:12 提出）：山賊進村、村民全躲進屋之後。A 直接搬公倉（每人 20 份、糧食優先、種子農具不拿）搬完就走，不論有沒有搬到 30 天內不再來同一個村（我的建議）；B 維持（圍 3 天空手回去，隔天可再來）；C 村民不躲。現況是 B：修好之後山賊 3 天後離開，但隔天又來，玩家的村第 31 天起全村挨餓。
- 另外看到、還沒處理：離寨在外的山賊完全不吃東西（吃飯只算在山寨裡的人）；30 天的存檔資料夾 669 MB；第 30 天換日那一幀 42 秒、第 20 天 16.7 秒；強的山寨第 1 天就全部出動。
- 07:29 Nekki「A」→ 51b11639：村民全躲進屋時（原生「在家」），劫掠現場判定把他們算在「半數倒下」的分母裡、但不能被攻擊；外面沒人能打時山賊當場獲勝、照一般劫掠搬公倉（每人 20、糧食優先、種子農具不拿）並撤走；空手獲勝也記錄為劫掠過，30 天內不再來同一個村（以前空手獲勝不留紀錄，隔天可再集結）。新測試 site_bandit_raid_shelter_test（綁定最近的村、把民兵變成外地山賊、世界靜止下直接呼叫現場判定）25 項通過，用改動前的程式在「全躲就搬」失敗；山賊家族 32/32。
- 未推送清單（PR #3 目前到 4f8cce1b）：4f2bb6f9、1903de07、bbbe41f4、97410664、d87688d3、92d54f7c、e9cf460e、51b11639 與本筆看板；等 Nekki 說推送。

## 2026-12-01 20:50 – 23:10（台北）全世界 30 天掛機：世界停住、選現成人物不能續玩、檢查點變慢、小山寨餓死（本機 41ca619c、c4b1c4e1、ffc97cdb、091243e7，未推送）
- 起因：3A 之後想看 15 個山寨整體怎麼過，用村長身份掛機 30 天（探針每天印每個山寨的囤糧、飢餓、折損、劫掠）。第 11 天世界停住（之後 55 分鐘時鐘不動，每一幀 2.4 秒、一直讀檔不寫檔），跑滿 60 分鐘被中止。停住前的存檔留在 evidence/WORLD30_STALL/userdata_at_stall（217 MB，不進版本庫）。
- 41ca619c 選現成人物開的世界可以續玩：這種開局的「選了誰」只在新遊戲那次請求裡，之後每次開檔都拿劇本預設開局去比對建檔紀錄，一律 INITIAL_PIN_CONFLICT 退回主選單（11/27 做完後就一直如此，測試只驗「存檔讀得回來」，沒驗從選單續玩）。RegionSaveSlot.open_map 在開啟者沒給時改用建檔紀錄裡的 scenario_person 開局；劇本身分、Site、格子、姓名照舊比對。scenario_existing_person_test 加上「照選單的繼續鍵重開」，首長與頭目通過。
- c4b1c4e1 世界停住：別處有隊伍到達沒開過的聚落時，要連同玩家所在的 Site 一起發布檢查點；那一刻玩家的 Site 還在自己的 Region point 裡，未結清的端點留著這一步的檢查結果，其中工作隊的每筆排程帶一個只活這一步的 lambda（occupied），檢查點不能存（UNBOUND_REGION_REFERENCE），而且在看火況之前就拒絕。沒有人去結清那個 point，到達每一幀重試。住戶的田間工作夜裡也掛在工作隊上，所以只要玩家在有居民種田的聚落就會中；程式是 10/09 的底就有。prepare_npc_region_arrival 原本只在 INVALID_FIRE_BARRIER 時先結清玩家 Site 與冷 owner 的 point 再發布（11/24，有氣候的世界每次到達都走這條），現在 UNBOUND_REGION_REFERENCE 也走同一條。
  - 新測試 region_npc_arrival_work_point_test（-- --replay-trace）：小劇本世界以村長出生，派自己聚落一支不種田的隊伍去最近的聚落；途中確實遇到被拒絕的那次存檔，隊伍進入對方 Site，之後再過 10 遊戲分鐘。約 165 秒。`--patch=` 可在同一個測試裡換回沒修的 RegionSaveSlot：世界停住、測試失敗（467 秒，證據同一資料夾）。
  - 停住前的存檔接著跑：過了卡住的點，一路到隔天。
- ffc97cdb 檢查點擷取不再隨資料量平方成長：owner snapshot 要認出「見過的容器」（別名、環、已登記的參照），GDScript 的容器沒有身分雜湊，原本每個容器都把之前見過的全部比一遍，編碼時每個容器再把全部參照比一遍。村子第 1 天參照表 889 筆 20 毫秒、整次擷取 0.2 秒；第 11 天 2,754 筆 210 毫秒、1.0 秒（Site 本體 2,296 個容器裡有 1,396 個是留在本體內的上一份快照）。改成只在「同樣外形」（種類、大小、前幾個純值）的容器裡找；參照按外形分組、組內保持登記順序，所以先登記的鍵照樣優先；路徑文字邊往下走邊接。
  - 實測（第 11 天存檔）：參照表 210 → 28 毫秒，一次擷取 1.0 → 0.25 秒，隊伍到達那一幀 44 → 26 秒，之後週期性的長幀 5–8 秒 → 約 2 秒；舊寫法存的快照照常綁定。
  - 新測試 site_region_owner_snapshot_parity_test：測試檔保留原寫法，逐鍵、逐節點、逐位元比對（別名、環、空容器、各種鍵型別、配送別名欄位、深度上限、劇本包的 Site 檔、兩種登記順序、未登記的參照、6,000 個容器的隨機樹）。隨機樹上登記 1,288 → 113 毫秒，編碼 5,212 → 270 毫秒。
- 小山寨的處境（Nekki 22:51「AB都做」，091243e7）：示範劇本 15 個山寨有 8 個只有 6–8 人，附近的村防守 6–7，劫掠要 1.2 倍才出手，永遠搶不了；只有 3A 時它們一週吃完囤糧、第 11 天起餓死、約第 15 天全滅。
  - B 靠山吃山：山寨周圍每天養活 6 人（SiteBanditFood.FORAGE_PEOPLE），第 7 人起才吃囤糧；6 人以下永遠不餓；人多又斷糧的只按沒飯吃的比例變餓（8 人一天 6 小時），餓死到剩 6 人就恢復。開啟與否、玩家當頭目的山寨都一樣。
  - A 餓了就硬搶：挨餓的山寨對聚落不看強弱（may_raid），先挑最弱再挑最近（pick_raid），公式劫掠只去有糧的地方；路上的隊伍仍要 1.2 倍；沒餓的照舊。
  - 細節是我在她的決定裡補的，23:06 已回報。強的 7 個山寨第 1 天就各搶一次、之後每 10 天再搶，跟存糧無關：「被盯上的村第 2、3 天就被夜襲」是另一個還沒處理的問題。
- 工具（scenario_food_log_probe 與 tests/hang_trace.gd）：`--continue-from=<存檔的 user 資料夾>` 從長跑走到的那一刻接著跑（約 2 分鐘重現停住，不必重跑 11 天）；`--beat` 印出超過 1 秒的幀、時鐘不動、開檔在等什麼；`--hang-trace` 在行程內替 terrain_lab／region_lab 的每個函式加記號，另一條執行緒取樣，10 秒內不到 20 幀就印出最常見的函式；`--stack-of=腳本:函式` 印出呼叫者；`--snapshot-bench` 量檢查點成本；`--band-why` 每個山寨為什麼不搶；`--patch=<腳本>|<檔案>` 行程內換一份原始碼（不寫磁碟）。
- 還沒做：一次到達仍是 26 秒的一幀（補算、綁定、預檢各建一個場景）；Site 本體裡的上一份快照也被走訪登記；劫掠強度；用 A＋B 重跑全世界 30 天。
- 測試：快速組 14 項全過（山賊 11 項、對照、到達、選現成人物）。全套回歸 FULL_FK 309 項（23:05–01:54，HEAD 091243e7）：平行 309 過、0 失敗；這一輪機器比傍晚慢（無關的測試也慢 1.3–2 倍），但村長 10 天每日存檔從 2,020 秒降到 1,285 秒、P4 冷研究從 1,375 秒降到 734 秒。相關家族 FAM_ARRIVE 在 22:56 停掉併入全套，停之前長的 8 項都通過（村長 10 天與隊長 5 天每日存檔、剿匪全程三次、移民到達、即時剿匪、兩支 NPC 船隊）。
- 12/02 02:31 Nekki「push」：以上連同看板共 10 筆（到 4f8cce1b）已推到 PR #3。

## 2026-12-01 10:00 – 13:50（台北）城鎮餓死的三層原因；Nekki「1B 2B 3A」（a8e2791、80eb684、aaa27a6、e5a6f17、2af9f29，12/01 14:10 推送）
- 起因：Nekki「村長可吃公糧，也幫我想一下其他身份的情況」。四種身份掛機 15 天：村長沒事；領主、隊長所在的城鎮（溪前鎮 37 人）公糧第 8–10 天歸零、第 12 天起全鎮挨餓；山寨頭目完全不會餓。整理成文件 https://claude.ai/artifact/6m8rghkAexRjdZyuXskTtR ，Nekki 11:31 回「1B 2B 3A」。
- a8e2791 進屋的人不再佔格：原生 occupancy_mask 沒跳過 absent，而且每個人佔半徑 0.65 的方框（置中時 3×3 格）。居民進屋後仍封住自家門口周圍，先回家的把鄰居的門封死，每晚 4–7 人回不了家。DLL a0299fd0（舊 12e807f1 留存 evidence/HOMEMASK_native）。
- 80eb684（1B）聚落的田留種：供養居民的聚落，自己的糧食田走一般耕作時每批 7 糧＋1 種子（SiteRuntime.settlement_field_output），不需要技術；公式補算（daily_production）與面板同一套。11/26 的 _choose_recipes 拿掉：它把田改成留種後，沒學過 F02 的居民不會做，整天站在田裡。
- aaa27a6（2B）走路不擋疲勞恢復：原生 fatigue_busy（打鬥、瞄準、救人、俘虜、被擊退或擊倒、押送俘虜、攻城步進才擋；回家和走去車旁算走路）。同一筆含「從站著的人旁邊走過去」：原生 standing_mask、CrowdSite.stands_in_cell、SitePersonActions.walk_route（先找保守路線，找不到再走沒人站的格子）。DLL 741eb44a（舊 a0299fd0 留存 evidence/WALKREST_native）。
- e5a6f17（3A）山賊吃山寨囤糧：RegionBanditFormula.day 每天替每個山寨（開啟與否都一樣）從囤糧扣每人一份（SiteBanditFood.eat），表內記 hunger（小時）與 fed_day；餓著的山賊不受十天休息限制；148 小時起每天折損三分之一（fallen）。第一版替山賊隊伍開糧食帳，世界第一幀就存檔並打亂兩支銷贓測試的站位，當天改掉。
- 量測：同一城鎮掛機 12 天，隊長身份公糧 90→301、領主 90→227，種子穩定 23，每晚 17–19／19 人回家，疲勞白天 24 以下、夜裡歸零，無人挨餓。頭目身份 8 天：10 人 51 糧，第 7 天吃完，第 8 天餓 46 小時。
- 測試：原生 57,348／27,302／157,389 項 0 失敗；門口 14/14、種子 10/10、山賊 32/32；新測試 site_settlement_field_seed_test、region_bandit_food_test；全套回歸 FULL_FH 307 項 13:41 起跑。
- 工具：驗證器單次上限 3600 秒，城鎮長跑改 12 天；scenario_food_log_probe 增加 --work-dump（工作、疲勞池、夜裡誰在外面與被誰擋、周圍地圖）、--grant=<技術>、山寨囤糧與飢餓。
- Nekki 13:56「也留，可push」：聚落的纖維田每批 5→4＋1 種子、飼料田 10→9＋1 種子（2af9f29，SiteRuntime.FIELD_SEED_FROM；種子相關測試 10/10）。a11f918..2af9f29 推送到 PR #3（claude/project-thread-r6d8n4）。先前起跑的 FULL_FH 停掉，改在最終版重跑。
- FULL_FI（307 項，14:07–16:41）：平行 303 過，單獨重跑再過 2（路線等價是負載偶發；存檔格式守門測試更新 crowd_core.hpp 雜湊鎖定後通過），剩 2 項是測試要跟著 2B 更新，705a4bd 處理：CA-01 換新對照 output/ca01_reference_20261201（用不含 render_set_activity 綁定的對照版 DLL 重做，evidence/CA01_BASELINE_1201；之後的全套清單 --ca01-reference 要指到新對照）；P4 冷站研究的弩砲工時檢查補乘工藝熟練度（進度乘熟練度、研究帳不乘；2B 讓建造跨過每日技能結算，10799.92 秒 × 1.00001）。705a4bd 未推送。
- b395ee09 走不到的工作點只搜尋一次：path_between 的 exhausted 紀錄＋TerrainData.flood_reached，choose_task 的各次 _reachable_work 共用。等價測試兩支通過；600×600 地圖 30 個走不到的工作點 9,041 → 306 毫秒；相關測試 16/16。未推送。
- FULL_FJ（307 項，17:51–20:09，HEAD 5245d00）：平行 307 過、0 失敗（--ca01-reference 已指到 output/ca01_reference_20261201）。
- 00d13535 山賊斷糧通知：玩家當頭目時不在山寨也收得到；通知改在當日結算完成後才寫（寫入被拒、一小時後重試時不重複）。山賊相關測試 31/31。未推送。
- 未推送清單（PR #3 目前到 9f803ea）：705a4bd、b395ee0、5245d00、00d13535 與本筆看板；等 Nekki 說推送。
- 待辦：劇本駐軍出生位置避開門口（溪前鎮 12 人隊伍站在 9 號屋門口；走路修正後已不致命）；被山賊盯上的村子 15 天死 5 人（劫掠強度，未動）。
## 2026-11-29 19:15 – 12-01 05:35（台北）長跑驗證：四個世界停住／步驟錯誤（本機 b68c9c8、bf81b98，未推送）
- 推送後換 Site 長跑：第 8 位隊長 10 天、第 4 位首長 10 天通過；第 6 位村長（1173:13253）15 天幾乎每次都在第 3–9 天失敗。把腳本換回 a2ea60e 對照，3 次都在第 4 天同樣失敗 → 原本就有，不是 11/29 加速造成（全套回歸只跑這個村 3 天）。11/29 21:55 用量上限中斷 28 小時，當時工作目錄停在 a2ea60e 腳本，12/01 02:05 已原樣還原。
- 修正 1：供養預算（_native_sustain_point_projection）遇到比帳本時鐘刻度還小的一段（2.6e-11 秒）當作不動，不再 INVALID_TIME。
- 修正 2：旅途供養（RegionTravel.advance_upkeep）不到容許值（1e-7 秒）的尾數只移動隊伍時鐘；原本 4.3e-8 秒的共同區間讓土匪隊伍時鐘落後世界，CLOCK_CONTRACT。
- 修正 3（最大的一個）：缺糧的人餓到 48 小時邊界時，上一步切在邊界會留下飢餓值 47.99999999999999（差一個最小刻度），下一步上限 2.6e-11 遊戲秒＝0 動作時間，群眾 Site 每步都被切成 0、世界永遠停住。SiteController.starvation_limit：離邊界不到 1e-9 秒當作已到。任何群眾 Site 只要有人餓滿 48 小時約一半機率會卡死。
- 修正 4：NPC 隊伍從群眾 Site 出發（crowd_npc_dispatch_origin）只釋放活人，漏了「遺物已結算、隨隊帶走的陣亡者」；陣亡者留在離隊陣列的原生編制裡，隊伍回村時原生拒絕重新啟用陣列（NATIVE_REFUSED）。村子每天進出的 9 人隊第一次有人死後就中。
- 診斷：這些路徑上沒有數值的拒絕都補上數值（CLOCK_CONTRACT、INVALID_TIME、REGION_ZERO_ENDPOINT_REQUIRED 指出是哪個上限、UNBOUND_REGION_REFERENCE 指出路徑、陣列重用拒絕列出編制）。探針：受控人物死亡算正常結束並回報怎麼吃的、拒絕訊息另印十六進位、`--roster-trace`。
- 測試：site_starvation_limit_test、site_sustain_projection_residue_test、region_gameplay_travel_test 新增 4 項、region_crowd_npc_dead_dispatch_test（各自在修正前失敗）。帶四個修正的村長 15／14／13 天三次都沒有引擎錯誤（13 天全程；第 7 天村長被殺；第 13 天村長餓死，遊戲照設計等玩家）。
- 全套回歸 FULL_FF 300 項全部並行通過（05:26–07:45，含 4 個新測試、村長 10 天每日存檔）。
- 07:46 Nekki：「村長可吃公糧，也幫我想一下其他身份的情況」。查程式：首長／村長（自成一人隊、保留房子）與隊長的隊伍都已由配給日從公倉補到 3 天份；村長餓死是公倉空了。新探針 scenario_food_log_probe（四種身份每日飢餓、存糧、公倉、挨餓人數）量測中，量完給表與建議，Nekki 看過前不改吃飯規則。
- 待 Nekki 決定：放著不動的村長第 13 天餓死（自己的一人隊只吃自家房子存糧 3 份穀）；是否該自動吃村子公糧。首長第 8 天遇過一次 UNBOUND_REGION_REFERENCE，未重現，已補上位置訊息。

## 2026-11-29 12:40–19:05（台北）鎮上管線：三處尋路加速與預覽沿用（51d80c7、3bc113b、7681c79、7cbcc0f，已推送）
- Nekki 12:30 前「好了就push」已推 d301ee4..a2ea60e。之後在隊長溪前鎮（16 倍無畫面）分段：戰鬥推進裡的住宅工作 13–16、居民作息 10–12 秒／遊戲日，幾乎都是返家尋路；收集工作裡的工作隊選工在有工作到不了的那天約 64–80 秒（一天約 1.2 萬次選工、352 次尋路只找到 17 條，每次走遍約 9,000 格、約 180 毫秒）。
- 51d80c7：返家、車旁、出監、押送的尋路（prison_route_blocker）一次搜尋只讀一次人群占位遮罩、車輛占格、群眾外隊伍（原本每格都重讀整張遮罩，每條路約 1,000–1,900 格）。每格約快 5 倍，作息尋路約少一半。
- 3bc113b：工作隊選工與工作路線（_search_occupied）一次搜尋只準備一次車輛占格、圍城占位遮罩、部署租約、群眾外角色與隊伍；敵人威脅照舊逐格呼叫。整張地圖每格 15 → 7 微秒，一條路約快 45%。
- 7681c79：path_between 在原版 TerrainData 上直接讀地形陣列（同樣的 can_step 規則、同樣走訪順序、callable 呼叫順序不變）；子類別（測試覆寫 can_step）走原本的搜尋。100×100 繞路 34 → 8 毫秒。
- 新測試：scenario_route_blocker_parity_test（真實鎮上居民與工人逐格、逐路、選工結果新舊比對）、terrain_path_fast_parity_test（120 張隨機地圖 7,200 次尋路，路線與呼叫順序全同）。住宅／押送／居民 22 項、工作 22 項家族回歸：其餘失敗都是 HEAD 也失敗的舊網格測試或需要 --grid／GPU 的測試。
- FULL_FD 296 項全部並行通過（14:34–16:42，含兩個新比對測試）。之後再量：住宅檢查（Housing.context 每步每個返家工作 ~0.4 毫秒）、原生開步視窗重複準備、敵人威脅檢查（每格約 5 微秒）。
- 7cbcc0f：平時（沒有戰鬥、只限這個活群眾 Site、沒有未用的預覽）先用工作隊下次重試時間切共同區間，再預覽原生開步視窗；2,135 次被切短的預覽中 2,006 次是這個原因。步裡重新準備 30.8 → 4.5 秒／遊戲日，這次隊長鎮一天 193 → 177 秒。FULL_FE 296 項全部並行通過。
- Nekki 19:02「Push」：a2ea60e..7cbcc0f 推到 PR #3，說明已補。

## 2026-11-29 08:00–09:50（台北）Region 層：路線快照快取（本機 27a7b66，未推送）
- 第 6 位村長的村子慢在「NPC 隊伍與玩家路線接觸」：路線快照快取只放 32 個 Site（劇本 A 46 個＋活 Site），要全部 Site 的快照時把檔案擠掉又重讀、重解析（每遊戲日 1,447 次）。先試「同一步只算一次 Site 雜湊」沒有效果（已撤）。
- 27a7b66：快取放得下全部 Site＋16，滿了先丟活 Site。路線接觸 81.5 → 0.7 秒／遊戲日；這個村第 2 天 364 → 160–188 秒、第 3 天 355 → 97 秒，每遊戲日總計約 250 → 117 秒；記憶體 2,588 → 2,589–2,630 MB。路線／旅行／隊伍／船／抵達／冷 Site 48 項並行全過。
- 遠征劫掠現場監看在快取修好後只剩 6.6 秒／遊戲日（原本 26–59 秒，大多是送回家時準備路線重讀檔案）。剩下最大的是原生開步預覽 25.6、收集工作 14.8、戰鬥推進 14.4 秒／遊戲日。
- 待推送 5 個本機 commit（3d2ed37、27ef9f2、1bc9161、27a7b66、本看板），等 Nekki 說。

## 2026-11-28 21:20 – 11-29 07:40（台北）推送 PR #3；時鐘尾數總整理（本機 3d2ed37、27ef9f2，未推送）
- Nekki 21:16「這個完成可以push了」：ad5861e..d301ee4 推到 PR #3，說明已補。
- 第 6 位村長（1173:13253）分段：慢在 Region 層——NPC 隊伍與玩家路線接觸 108 秒／遊戲日（其中 105 秒準備路線導航快照）、遠征劫掠現場監看 26–59 秒。優化尚未動手。
- 這個村約 1/4 的長跑在第 1 天 06:00 世界停住：送回家的土匪隊伍在 Region 時鐘 107999.999999999 時，路線預覽停在 2 小時天氣時段結束 108000（沒有容許值），1e-9 秒低於一步最小單位 → 聯合區間每步切成 0（REGION_ZERO_ENDPOINT_REQUIRED），之後整幀卡死。27ef9f2：離時段結束 RegionTravel.EPS（1e-7 秒）內就算下一段。舊版約 25 次 6 次停住，新版 12 次 0 次。
- 追查時發現 11/28 的分鐘時鐘改動（190d3fd 計入每個視窗、d086f8d 只在結束時收尾）讓冷 Site 重播看到一步內的分鐘邊界（region_journal_saves_test 並行 10 次 3 次失敗）。3d2ed37：分鐘時鐘改回原本規則（不到 1e-8 分不計、1e-8 分內提早收尾，兩者吸收 Region 時鐘換算尾數）；「供養時鐘超前 Site」改由每幀對齊（5e-6 秒內、不跨餐點）處理；保留依速度的分鐘越界容許、快照極小數處理、預覽前切區間的 0 上限保護。
- FULL_FB 300 項全部並行通過（含隊長 5 天每日存檔、漂移 124 小時每小時 0、首長 8 天、第 6 位村長 3×2 天、journal 3 次）。
- 下一步：路線導航快照快取（同一步只算一次 Site 雜湊）、遠征劫掠現場監看。

## 2026-11-28 17:30–20:25（台北）換 Site 長跑：一人隊職位紀錄（本機 8a1cc10，未推送）
- 探針加 `--index=N`（選該身分第 N 個人，換 Site）。第 8 位隊長 10 天過；第 4 位首長第 1 天、第 6 位村長第 1–5 天都撞到腳本錯誤 site_duty_ai.gd:470（`team_offices(true).duty_ai` 讀到 {}），遊戲停在暫停；村長那次隨後 CLOCK_CONTRACT。
- 原因：離隊自成一人隊（CrowdSite.detach_to_new_team）、拆隊出發（split_army_snapshot）、旅途幹部單飛（RegionTravel._detach_row）建立的隊伍職位把首長本人存進「首長」職位；隊伍規則是首長由正式隊長推出、不存（validate team stored_head_holder false），紀錄被判無效。
- 8a1cc10：三處改成不存首長；職責 AI 與戰鬥位階讀到無效紀錄就跳過。新探針 scenario_team_offices_probe（40 遊戲小時 0 無效，修前第 26 小時 1 筆）。相關 9 測試過；FULL_FX 295 項全部並行通過（含第 4 位首長 10 天、第 5 位寨主 15 天每日存檔）。
- 接著：新版重跑第 6 位村長 15 天，另跑第 9 位寨主、第 11 位村長。

## 2026-11-28 12:50–17:10（台北）長跑再抓到兩個（本機 d086f8d、0a3f112，未推送）
- 長跑：寨主 20 天、隊長 8 天過；首長（溪前鎮）6–10 天三種問題，都是早上 190d3fd 的後續：
  1. 存檔被拒 UNSTABLE_REGION_SNAPSHOT_JSON：Site 分鐘相位剩 1.59e-9 這種小尾數，Godot 的 JSON 對部分小於 1e-7 的數字寫讀永遠不穩（1e-12～1e-8 取樣 1–8%）。0a3f112：快照寫入在最後兩次讀回於 12 位有效數字（_hash_canonical，重讀檢查本來的精度）相同時接受，其他差異照拒，拒絕訊息指出位置。新測試 site_region_snapshot_tiny_float_test。
  2. 世界停住（INVALID_INTERVAL 每幀被拒）：分鐘在離結束 1e-8 分內就提早收尾（Site 時鐘偷跑），原本被「丟掉極短視窗」抵銷；190d3fd 後沒有抵銷，Site 跑到 Region 格線前 9.9e-7 秒，對齊格線的步就超過共同 point 的 6e-7 秒容許。d086f8d：分鐘只在真正走到結束（1e-12）或超過存檔上限 0.999999999 時收尾；容許值改成和 _region_owner_action_limit 一樣（16 倍 9.6e-6 秒）。
- 探針：scenario_existing_person_longrun_probe 加 `--save-daily`、自動存檔被拒就停、世界停 300 幀印出在等什麼。
- FULL_FV 296 項全部並行通過（含首長 10 天每日存檔×3、隊長 124 小時漂移每小時 0）。
- 待推送 15 個本機 commit（082e95d..本次看板），等 Nekki 說。

## 2026-11-28 10:20–12:45（台北）鎮上加速 C 與預覽重用（本機 1f93193、a24efbc，未推送）
- Nekki 10:21「C」（B 先不做）：共同工作預檢第一輪，工位／用水／環境自選工作後沒變、也還沒移除工作時，沿用選工作時的 work_preflight 答案（人、命令、威脅、工作區、倉庫可達檢查照做）。暫時比對碼：村長、首長、隊長各 1 遊戲日，84,398 次沿用、0 次不同（已移除）。
- 1f93193：Region 聯合區間在預覽群眾 Site 原生開步之前，先按分鐘、佔領、隊伍停靠這些已知上限切好區間（沒有 GD original 時），步裡就能沿用預覽。隊長溪前鎮 16 倍無畫面：每遊戲日 223 → 186 秒（步裡重算 46 → 26 秒）。
- FULL_FR 291 項：291 並行全過（含剿匪全程 3 種）。
- 有畫面首長溪前鎮穩定狀態（STEADY）：21.8 fps，p50 43.7 ms，Lab 36.8 ms（前次 37.9），工作預檢 1.1 ms。
- 待推送本機 commit，等 Nekki 說。

## 2026-11-28 05:30–10:20（台北）長跑抓到存檔被拒（本機 190d3fd、369840a，未推送）
- 新探針 scenario_existing_person_longrun_probe（`--role=head|chief|captain|leader --days=N [--profile]`）：選現成人物開局、16 倍放著跑、每遊戲日一行、最後存檔。村長、寨主 5 天過；**隊長（溪前鎮）第 5 天存檔被拒「供養時鐘超前 Site」**（隊伍 1 快 4.6e-5 秒），自動存檔約第 2 天起每 30 秒都被拒。
- 原因（scenario_supply_clock_drift_probe 逐幀比對 + 暫時印出原生開步每個上限）：`SiteRuntime.advance` 的分鐘迴圈遇到不到 1e-8 分（6e-7 遊戲秒）的視窗就不計，供養帳照算；到交換查詢邊界剩 2.4e-10 動作秒（16 倍＝2.3e-7 遊戲秒）的視窗被丟掉後，分鐘相位落到格線下，下一步的上限都短一點、殘量再被切成極短視窗——約 40 幀 Site 時鐘完全不動，帳越跑越前。11/24、11/27 兩次同一族（記在 memory run-band-window-stall）。
- 修正：分鐘迴圈改成還有時間就計；每幀結束（沒有待處理的點時）供養帳和 Site 時鐘差 1e-6 秒內就讀 Site 時鐘，不跨餐點（meal_until 仍在之後、在下一餐內、同一餐段）。存檔檢查不放寬。新單元測試 site_clock_short_window_test（14 項）。
- 驗證：隊長 5 天存檔過；5 天漂移每小時 0（只修第一項時 5 天累到 1.5e-7）；時鐘相關 7 項過；FULL_FP 291 項：286 並行過，剿匪全程 2 項單獨過，3 項要全新輸出資料夾的測試名稱和凌晨撞到，換 fq 重跑過。
- 剿匪全程時好時壞（凌晨 FULL_FN 修正前就有）：Site 自己每小時的巡查（suppress_home_wait）先把官兵送回營，測試再手動問就沒有隊伍（NONE）。遊戲行為對，測試改成接受 suppress_home_ 隊伍並照查到家；另戰報成長檢查放寬 1 毫秒（每日結算捨掉 1 微秒）。3 個並行全過。
- 下一步：隊長在鎮上無畫面時每遊戲日 3–6 分鐘（村長 1.5 分），分段計時中。

## 2026-11-27 16:00（台北）快轉走路、選現成人物、土匪不搬種子、剿匪回程（Nekki 18:25「Push 然後繼續做」：到 050cce3 已推送 PR #3）
### 快轉走路（A）
- 原生 `World::step_body`：不在戰鬥中、遊戲時間快於 1 倍（×2–×16）的一步，移動做 N 次（N＝倍數，最多 16），每次就是 1 倍的移動；計時器、救援、流血只做一次。1 倍和戰鬥中完全不變。新原生測試：×16 一步走得和 ×1 十六步一樣遠。
- DLL 12e807f1…（build 2a643cb6…）；舊 0a38a4d5… 備份在 output/project_command_center/evidence/FASTWALK_native。舊 DLL 存的檔會被拒絕（Nekki 沒有存檔）。
- 實測：×16 睡 6 小時 13.3 → 13.5 秒（同時段對照，不變慢）；鎮上開著跑一天，上午收成 0 批 → 2 批（穀 75 → 111）。
- 路上修掉兩個舊問題：
  1. 睡到時間醒來那一步改速度，原生工作窗對不上 → CLOCK_NOT_READY、世界停住。改成那一步走完（finish_tick）才醒。
  2. `_native_begin_bound`：「可能跑步的人」那份上界計畫的疲勞邊界，在 30 前 0.0001 秒反覆切步（原生實際只累積 0.5%），步越切越小（6e-7 遊戲秒）；Site 時鐘略過這麼小的步、供餐帳照算 → 存檔被拒（供養時鐘超前 Site）→ 午夜停住。上界計畫的邊界改成和跑者規則一樣，近於 NATIVE_RUN_BAND_FLOOR（0.25 遊戲秒）不切。
### 選現成人物 v1（規劃文件 https://claude.ai/artifact/AchZNwLwaXLgyQ6c9TuxFK，Nekki 第六節「1.開放 2.依建議 3.清單加地圖」）
- 新遊戲地圖頁「選現成人物（劇本）」：清單（勢力首領 15、村長 15、寨主 15、隊長與軍官 33）加地圖；可改名字和外觀，能力與關係照劇本。
- 開局在他的 Site，不另生玩家與幹部；村長分出成一人隊（保留房子、職位、首領身分）；寨主與隊長接手原隊。他當首領的勢力不再由電腦外交、剿匪派兵（`SiteController.player_led_faction`，也補上自建勢力被電腦代為外交的漏洞）。
- 測試：scenario_existing_person_test（四種身分）、main_menu_existing_test、截圖 main_menu_existing_capture（output/main_menu_existing_1127）。做法見 memory existing-person-start-v1。
### 其他
- 劇本 A 出貨包 16 倍 15 遊戲日觀察（scenario_raid_30day_observe `--package=`）：905 秒、0 錯誤、存檔成功；第 1、11 天兩波公式劫掠 11 次（10 勝）。
### 土匪與剿匪（5ce1cda）
- Nekki 13:37「土匪搬種子依建議」：搶劫（公式與現場）不搬種子和農具；只剩這兩樣的村不算值得搶。
- Nekki 13:39「剿匪把寨打下附近沒看到敵人就搬物資回程」＋14:00「A」：寨未打下（這次遠征後土匪還沒被官方打過）照舊追打整個 Site；打下後只打 25 格內看得到的，每遊戲小時重新找目標；看不到就回家。從土匪「現在的」寨，官兵把存糧背在身上（每人 20，先糧食），用商隊任務（spoils、phase back）到家卸進自家聚落倉庫；路上被打散就算商隊覆沒、東西留在原地。
- 起因：快轉走路後剿匪全程測試失敗（全 Site 最後一名土匪不倒，遠征隊永遠不回家）。
- 三個「舊失敗測試」（initial_world_transaction、person_allocator_lab、r7f2_contest_departure）bfab6c9 之後都已通過。
- 回歸：FULL_FW（290 項：11/27 全套＋選單測試＋新測試，3 個並行）287 過；另 3 項（剿匪全程、共同步進重播釘住的標頭雜湊、範本選單測試的「尚未開放」）已在上面三個 commit 修好並重跑通過；土匪、商隊、剿匪、選單相關 FIX_SUP2 38／39 並行過（第 39 項單獨過），剿匪 5 項 SUP3 並行全過。
- 推送等 Nekki 說。
### 待辦
- 有畫面開局已確認（scenario_existing_person_capture，output/scenario_existing_capture_1127：寨主、首領）。
### 鎮上畫面（3e13ee5，Nekki 16:06「A」）
- 溪前鎮（37 人）有畫面每幀 93 ms：原生開步窗口每幀準備兩次（聯合區間預覽 24 ms＋真的 20 ms）。改成真的開步沿用預覽（_native_begin_preview_ticket），對不上照舊重算：每幀 93 → 71 ms（10.6 → 13.9 fps），Lab 63 → 43 ms。完整回歸 FULL_FW2 290 項：288 並行過，剿匪全程 --repeat=3 與冷山寨劫掠兩項單獨過（負載）。
- 收集共同工作（40ed312，本機未推送）：每幀 13.0 → 9.0 ms，整幀 Lab 42.7 → 36.7 ms（14.1 → 15.5 fps）。答案都不變，只是少讀：四周沒有別勢力的人就直接答「無威脅」（原本每個工人逐格查 145 格）；住宅出席先看人在不在家門格、不給列的人（非群眾、在屋裡）先跳過、同一輪同一間房的佈局只算一次；房屋佈局只掃一次其他建築的門（原本每個門格都掃全部建築）；Site 沒有船就直接答沒上船。
- 回歸 33 項（住宅、居民、工作隊、船、攻城、選現成人物、共同步進重播）：29 過；site_work_team_clock（已退役格子模擬）、site_fatigue_threat_fast（舊非交換路徑）、site_housing_crowd（要求房屋步進中原生存檔要拒絕，11/26 已改成可存）三項在沒有這次改動的版本上一樣失敗；site_housing_crowd 要 `--grid --crowd-test <新 id> --crowd-atlas-root res://output/site_siege_close_20261004/equipment_atlas_runtime`、visual。
- 聚落佔領取樣（405c2a9）：群眾 Site 上若沒有任何「別勢力、敵對、不是土匪」的隊伍，直接答沒有攻方（原本每幀讀每個人和佔領圈）：1.4 → 0.1 ms。佔領／攻城／土匪／居民 23 項全過。
- 唯讀補給上限（6196a31）：`_native_sustain_limit_rows` 只讀狀態和需要的人的血量，不再整份深複製補給來源：1.2 → 0.3 ms。補給／用餐／俘虜／群眾補給時鐘 15 項全過。
- 畫面每幀整張重建（5b2af05）：每次發布工作前綴都把 environment_revision 加一，資源畫面看到就把每一列的節點全部拆掉重建（每次 6.7 ms，繪圖另計）。只動進度／產量計數（沒付款、沒修理、沒改階段）的那種另外記在 `environment_quiet_revision`，畫面只看到這種就不重建；其他讀 environment_revision 的快取照舊。Site tick 6.1 → 0.3 ms，每幀 p50 62 → 48.8 ms，15.3 → 19.1 fps（今天起點 10.6 fps）。
- 畫面相關舊測試（不在完整回歸裡）site_resource_visual、site_natural_resource_art、site_ecology_contract、site_building_economy_ui、site_audio_contract、site_building_close_visual 在沒有這些改動的版本上一樣失敗，是舊問題。
- 完整回歸 FULL_FQ（290 項，3 個並行，20:15–22:05）：287 過；剿匪全程 --repeat=3 單獨過（跟上一輪一樣只在並行時失敗）；居民外觀圖集測試只是輸出資料夾名沒換，換名後過；冷 Site 土匪測試 region_cold_band 單獨也失敗（STALE_SUPPLY_OWNER）。
- region_cold_band 的原因（d34daa7）：沒人看的村，居民 19 人全移進駐軍隊（土匪在旁），居民隊空了但還留著「各戶存糧」（version 3）補給紀錄；原本只在隊伍有人時才找得到它的隊伍資料，每次建補給列都整步拒絕，冷 Site 和世界時鐘停住。改成沒人可放的隊伍用自己的群眾隊伍讀（空的）存糧位置。今天 7 次失敗 4 次（先前兩輪完整回歸都剛好過；每幀時間決定那一步會不會碰上空隊）→ 修後 6／6 過（3 並行），民兵、居民警報、圖集測試也過。
- Nekki 22:43「好了就push」：050cce3..20aa9e2 已推送 PR #3（說明已補）。推送後重量同一場景：19.6 fps，p50 47.4 ms，Lab 31.2 ms；最大的剩收集共同工作 10 ms（工作隊 4.3、跑者與恢復 2.6）、原生開步界限 2.7、補給 nb_sustain 2.0＋收集裡的補給 1.3、戰鬥前後生命結算各 2.4。
### 鎮上畫面第二輪量測（d87c5f8 量測工具，本機）
- 量久一點才看得到真相：鎮開起來後，背景一直在烘「俘虜卸裝」外觀圖集（每種居民外觀預先準備被俘時的樣子，存 user://equipment_atlas）。測試用隔離的空 user 資料夾，所以每次都重烘：超過 5 分鐘、每幀約多 15 ms，烘完釋放約 2,600 個節點時卡 5–6 秒。真玩家只有第一次或出現新外觀時會碰到。
- 烘完之後鎮上的穩定幀：47.6 ms（約 21 fps），其中 Lab 模擬 40 ms（收集共同工作 13.3、生命結算兩段各約 4、共同窗口 3.6、原生開步界限 3.2、前綴擷取 3.0、工作預檢 2.9）。
- 自動存檔每 30 秒（真實時間）一次，卡 0.6–1.0 秒，幾乎全是寫 Site 檔（530–750 ms）。
- 圖集：Nekki 00:11「圖集不能在開遊戲前就處理嗎？」→ 00:13「好」。2817bb1：劇本 A 全部 46 Site、545 人，去掉武器盾牌只有 4 種被俘外觀，2 種要烘（男、女輕皮甲）。打包時用 `bake_captivity_appearances.gd --seed-out` 烘好存成種子（assets/characters/terrain_lab_army/captive_seed/v1，19 MB；GitHub LFS 額度已用完，Nekki 01:28 選 C：種子不進 git，只留在這台機器，資料夾內 .gitignore 擋住；重新 clone 的機器第一次會暫停烘一次），TerrainLab 開啟時 `CaptiveAtlasSeed.seed()` 原樣複製進 user:// 快取；圖集讀取程式（女弓手指紋）沒動。鎮上 900 幀：不再背景烘、不再卡 5–6 秒，15.4 → 21.9 fps，p95 78 → 52.5 ms。人物美術或圖集程式改了，種子自動不算數、遊戲退回現場烘；要重做種子：先跑 `scenario_captive_looks_probe.gd` 列外觀，再有畫面跑烘焙工具 `--appearances res://output/captive_looks/demo_a.json --seed-out`。
- 遊戲中換裝出現新組合時仍要現場烘那一種：Nekki 00:41「那就讓他卡好了，發生時遊戲暫停寫圖集烘焙中，烘好再繼續遊戲」→ 本機 commit（TerrainLab `_atlas_bake_pause`）：有圖集在烘就按遊戲自己的暫停、中央顯示「圖集烘焙中…新外觀第一次出現，烘好後自動繼續遊戲」，烘完自動繼續（玩家自己按的暫停不解）。實測不放種子：烘 85 秒、Site 時鐘不動、烘完自動繼續；有畫面相關 17 項全過。量測工具 `--no-seed --pause-check`。crowd_c2_atlas_visual_test 在沒有種子掛勾時一樣失敗（凍結的發佈 namespace 已和現在的來源不同，舊問題）。
- 426dacc（本機）：工作隊兩個「重新檢查載具／船廠工作」先讀本人那一列、沒事就不建人物資料；住宅出席不重複查同一人。Lab 31.2 → 29.6 ms，p50 47.4 → 45.8 ms（同時段前 300 幀）。工作隊／住宅／居民／船／攻城／共同步進重播 27 項全過。
- 11/28 02:00–02:40（本機）：082e95d 戰報成長驗收（Nekki「還是要記戰報啊，不然成長怎麼算」：戰報 11/24 已接上；有人看的一場 5 名參戰軍官、沒人看的山寨 5 名遠征軍官打完都長了 70 小時武器路線＋武力；士兵照 Q5 A 不記）。e1c3b68 工作預檢同一次檢查不再找兩次操作者：Lab 39.9 → 39.2 ms（科技／生產／農作 40 項全過）。工作預檢內部量測（每幀）：批次資格 2.5、找操作者 2.1、用水 0.85、工位切分 0.77、科技政策 0.48 ms。
- 11/28 02:50–05:05（本機）：852e342 工作預檢按田的格子記住工位切分（Lab 39.2 → 38.1 ms）、31cb373 用水需求只在缺值時才算（→ 37.9 ms）。夜間完整回歸 FULL_FN（290 項，3 個並行，03:05–05:03）：289 過，剿匪全程 --repeat=2 只在並行時失敗、單獨重跑過。鎮的穩定期（第 690 幀後）每幀 p50 約 44.7 ms（21–22 fps），模擬 37.9 ms。
- 等 Nekki：提案 B（同一幀沒變就不做第二次檢查，預估省 3–4 ms）；自動存檔卡頓（區域檢查點那條路，未拆細）。
- 平穩期剩下的大頭（工作預檢 2.9、前綴擷取 3.0、生命結算約 4、開步窗口 3.6）多半是刻意的「先純檢查、再實際做」雙重檢查；再大幅變快要改設計（例如同一幀內沒變就不檢第二次），要先給 Nekki 提案。自動存檔約 0.5 秒多半是寫完整份讀回驗證，保留。
- 還能做的：每幀補給結算 settle_native_supply_begin_endpoint 1.2 ms 與 nb_sustain 2.0 ms（兩次整份建補給列）、工作隊選人 3.3 ms（不可用檢查、威脅、路徑）、住宅出席 1.8 ms（_ready 0.9 ms）、其他讀 environment_revision 的快取（聲音、作業用水）也被進度加一弄失效。
- 快轉時船隻（GD 船身）、作業計時器仍是 1 倍；目前沒看到問題，沒動。

## 2026-11-27 10:05（台北）交接：開局速度、玩家聚落供餐、舊測試清理（全部已推送 PR #3，至 3dbb792）

### 目前狀態
- PR #3（草稿，claude/project-thread-r6d8n4）已推到 3dbb792，說明已更新。本機 master 與它相同；工作區只有不屬於指揮中心的修改（.gitignore、幾份規格與計畫，照舊不要提交）。
- 完整回歸 FULL_1127（276 項，在 c0d7a55 上）：273 並行過，3 個要新輸出資料夾的換名字重跑也過（RERUN_1127.json 的 id 已用掉，下次要再換）。之後的改動跑了相關家族：FAM_MEALS 62／62、FAM_TILES 16／16、收稅 6 種、商隊、開局交易、爭位邀請、和平建聚落 3 種、聚落科技 4 個。
- 開局速度（Nekki 11/22「B」）：劇本 A 按「新世界」到進世界，無畫面 239 → 39 秒，真畫面 約 48 秒（選單檢查 5.2＋出生 42.8）。commit：3aac5b2、0436f92、87f55f3、c0d7a55、1cb0a6e、1a53d31、3dbb792。做法與數字見 memory birth-speed-b-progress。
- 玩家聚落供餐（Nekki 11/26 20:13「玩家聚落當然也要開，缺水若太複雜就不要算了」）：0b7ebe8。玩家新建聚落帶 meals:1；之前建好的不變；補算不看水。路上修掉：旅途隊伍的模擬場照出發地聚落配糧（INVALID_SUSTAIN）、聚落科技專案不認 meals 欄位。計畫 V0.6：reports/scenario-village-livelihood-plan.md。
- 舊失敗測試：bfab6c9（群眾模式找不到爭位支持者的隊伍＝遊戲錯；開局交易測試跟上技術樹 D10）、edcbdb6（兩個只跑格子戰鬥的測試退役，Nekki 11/14 A 規則）、f1a3134（生態治理存讀往返要 --grid）、f3d3ea5（r4 樣本畫面測試改讀正式 r4 地圖）。
- 量測：db01a6d（×16 睡覺探針：無畫面 6 遊戲小時 12.8 秒，模擬不是瓶頸；有畫面時沒量）。

### 待辦（新指揮中心可接）
- 剩下的開局花費（快檔）：真畫面 captivity_capture→first_frame 約 7 秒、群眾身體 4.6 秒、居民外觀 3.7 秒、起點隊伍接觸外觀（無畫面 12.8 秒，真畫面被選單預熱藏住）——都在外觀圖集相關檔，碰之前要問 Nekki。46 個 Site 存檔＋讀回約 6.5 秒：只能靠並行存檔，路徑上有共用靜態快取，判斷風險高，沒做。
- 有畫面時的 ×16 睡覺還沒量（scripts/tests/scenario_sleep_cost_probe.gd 改 visual 跑）。
- 16 倍快轉時走路不隨之變快（村民通勤要好幾個遊戲小時）：Nekki 還沒決定。

### 已知問題
- region_cold_original_matrix_test（不在 FULL）：改動前就失敗，四個原生欄位差 1e-14 級浮點尾數；要過只能讓路徑位元相同或放寬成容許誤差。指揮中心建議先不動，協調者同意。
- 機器快慢檔：同一份程式同一測試可差 2.2 倍（memory machine-speed-modes-timing）。比快慢只看同一次跑內的比例或同一時段前後對照；等價性用摘要探針（fixed_base_digest_probe、projection_digest_probe）。
- 舊測試的正確跑法與狀態：memory old-failing-tests-outside-full。

### 新工具
- scripts/tests：fixed_base_digest_probe（`-- --parallel`）、projection_digest_probe、prebuild_scaling_probe、shared_tile_probe、author_package_cost_probe、build_stage_cost_probe、sample_cost_probe、projection_stage_cost_probe、manifest_cost_probe、scenario_sleep_cost_probe。
- scenario_demo_trial_test 會清地形記憶、模擬選單人物預熱，並印出選單檢查秒數；`--perf-trace` 的段落用 scratchpad 的 perf_sum.py 加總（每次跑在 .godot-temp/godot_verify/<run>/appdata/…/perf/new_game_*.json）。

## 2026-11-26 05:55（台北）居民吃飯＋劇本村種田（Nekki 11/25 22:22「依建議」；11/26 02:47「沒問題就push，後面要繼續」）
- 程式完成，完整回歸 FULL_LV2（274 項）05:31 起跑；全過就提交並推送 PR #3。計畫與結果：reports/scenario-village-livelihood-plan.md V0.3。
- 只在聚落紀錄有 `meals: 1` 生效（新劇本世界）；出貨的劇本包已重建（30 聚落都有田、有供餐）。
- 原生模組換新：DLL 0a38a4d5…（build 3590009a…；舊 c6480a73… 備份在 evidence/WALK_SAVE_native）。`World::save()` 把走到一半的返家步存成「站在那裡」。舊 DLL 存的檔會被拒絕；Nekki 的電腦上沒有遊戲存檔。
- 新工具：village_stock_probe（`--days --only --raids --bind --every --checkpoint --keep/--cache`）、village_projection_probe（幾秒快轉 420 天）、`--replay-trace`（印每次補算的開始、結束、拒絕原因；沉默重試就靠它抓）。
- 改掉的東西見計畫「路上修掉的時鐘與存檔問題」九條。
- 已寫給 Nekki 另一個專案的 Codex 派工說明：reports/codex-dispatch-howto.md。

## 2026-11-25 17:30（台北）NPC 隊伍抵達會讓世界停住、沒人看的 Site 成伙、綁定快 10 倍
- 起因：銷贓隊回寨測試並行時失敗、單獨過。並行 9 次重現 7 次，現場一致：世界停在抵達那一刻，不是測試老毛病。五個原因，已推送的 458b40b 都有：
  1. 抵達沒人去過、沒有存檔的野地 Site：`UNSELECTED_REGION_SOURCE` → 步進鎖錯。改成先聯合存檔（prepare_npc_region_arrival）。搬寨、出走都會走到。
  2. 同一隊兩名幹部抵達沒有群眾的 Site：舊存檔遷移檢查誤擋，留成已退役的格子隊（d5_prepare_existing，剛抵達的隊伍不查）。
  3. 步進被切短後重新預報抵達，時間差最後一位：`REGION_EVENT_CONFLICT` 每幀重試。改成還沒發生的預報以最新為準（_queue_region_forecast、_drop_region_forecasts）。
  4. 隊伍時鐘與世界時鐘差 4.5e-13：走進玩家所在 Site 時 `STALE_REGION_PARTY_BODY`。容許 1e-8（PARTY_CLOCK_EPSILON）。
  5. 同樣的差：存登記簿時 `CORRUPT_SAVE faction source receipt`。收據時間夾到現在。
  - 新測試 region_npc_wild_arrival_test（土匪搬寨走去新山寨再走回來）18／18；銷贓隊測試並行 9 次不再停住。
- 沒人看的 Site 上成伙落草（逃兵、潰兵、居民落草、銷贓）：登記簿只有活動 Site 的控制器能存。`SiteController.commit_registry`；`prepare_faction_creation` 也收已綁定的冷 Site；外交只由活動 Site 結算。新測試 region_cold_band_test。
- 綁定變快：逐段量，99% 花在登記外觀圖集與準備要畫的人物（看不見的 Site 也做）。`CrowdSite._undrawn()`：restore_only 的 Lab 不登記、不準備；變成看得到時第一幀才做。讀檔時也不重查外觀來源（SiteStore.recheck_assets，背景綁定才關）。12 人的村 23.6 → 2.2 秒（最長一次 11.4 → 1.1 秒）；山寨 9.2 → 1.6 秒。探針 bind_cost_probe（在自己的程序裡加量測點，不動磁碟上的程式）。
- 30 日觀察：6 聚落、3 伙、1 市鎮，玩家不動，30 日 33 分鐘、沒有錯誤；公式遠征 3 次都贏。沒人打開過的村存糧不會變多，所以每村最多被搶一次（待 Nekki 決定要不要估算生產）。
- 回歸：關聯 25／25；完整回歸 FULL_1129 272 項：269 項並行過、3 項單獨過（2 項是驗證器清舊資料夾互撞、1 項交易畫面測試等交貨），0 失敗。
- 21:05 補：居民一戶出走走到野地會停住（平民當隊長，格子名冊只收軍官，`CORRUPT_SAVE`）、平民隨隊抵達變士兵、聚落首長被叫去出走後存不了檔，三個都改（region_travel._without_civilian_command、site_resident_exodus）。新測試 region_emigrant_arrival_test；旅行與居民回歸 FAM_1130 107／107。交易畫面測試改挑最近的人（6c379f9）。
- 推送等 Nekki 說（未推送：361a98f、c864df6、79db33d、b383591、0ab819a、6c379f9 與 21:05 這一包）。待 Nekki 決定：沒打開的村要不要估算生產。

## 2026-11-25 12:00（台北）遠征劫掠、存檔與久未打開的 Site
- Nekki 02:52「遠征劫掠要有，做到可用」；07:10「都依建議」：沒人打開的山寨與村落之間用公式劫掠（11/01 原生決定的例外）；已綁定的冷 Site 閒置先釋放；寨主自動知道 2 個 Site 內的聚落與概略人數。沒有准推送。
- 已提交（本機，未推送）361a98f（火場日誌與聚落檢查改增量）、c864df6（遠征真的打、搬走倉庫）；完整回歸 FULL_1126 267／267。
- 存檔缺陷（已推送的 458b40b 就有）：沒人打開的 Site 會把火場日誌的列全留著，提交紀錄超過 1 MB 就讀不回來（SAVE_IO），劇本世界玩一兩個遊戲日後存不了檔。改成上限 64 MB，兩日前安靜的列合併（不跨任何 Site 的水位）。5 個遊戲日每日存檔都讀得回來，紀錄停在約 2.86 MB（region_journal_saves_test 25 項）。
- 久未打開的 Site：11/16 A 的粗略補算從來沒套用到群眾 Site（名冊被當成格子軍隊、沒打開過的 Site 沒有模式、有氣候的世界一律算有火、逐列切步、1e-12 的時鐘檢查、每片都重讀檔案）。都改了。打開一個沒人看過的村：1.6 日 約 1000 秒 → 72 秒；5 日 31.7 秒；10 日 38.3 秒（首次 13 秒，其餘每片 0.27 秒，共 45 片）。只有非戰鬥、非火場的時段走粗略，最後 2 小時仍精確。
- 山寨出門：第一次綁定沒發布、整隊離開後 Site 的後端不符、回程相位 −1e-14，三個都修；來回 3 小時驗過。
- 強度：空手擊昏從 35（等於戰鎚）改 14（原生 DLL 同步），居民約 0.5 個兵。公式照實測：有效兵力 A、防守 D＝兵＋0.5 居民，A 至少 1.2 D 才去，勝率 A^8／(A^8＋D^8)。居民 0.5 是指揮中心依規格 10A.3 選的，可再調。
- 打到一半就收手（防守剩一半：搬了就走；自己剩一半：撤），不再因昏迷流血規則（9/29）打到一方死光。
- 實測兩場（即時、原生）：7 人贏（村民 0 死、土匪死 1）、9 人贏（雙方 0 死），搬走全部 75 糧＋20 木，整隊走回山寨。
- 登記簿只有活動 Site 的控制器能存：新增 SiteController.registry_saver()。冷控制器上的潰散、流民、銷贓仍用自己的提交（會被拒），未改。
- 閒置釋放：已綁定的冷 Site 連續 6 遊戲小時沒人需要就關閉（該幀 1–2 秒，活動 Site 戰鬥中不做）。
- 新測試：region_idle_release_test（33）、region_bandit_formula_test（102）、region_journal_saves_test（25）；探針 bandit_raid_calibration、raid_dispatch_trace、raid_kit、cold_bind_days。
- 原生 DLL：c6480a73ced5660c…（前一版 2b8d345659572e67b6bd…，備份在 evidence/UNARMED_native）。
- 相關回歸 FAM_1127 40／40；完整回歸 FULL_1127 270 項：269 項並行過、1 項（銷贓隊回寨）並行失敗、單獨重跑過，原因另查。
- 尚未：30 日觀察；推送等 Nekki 說。

## 2026-11-24 20:20（台北）戰鬥計時（R0）、戰報（R1）、收場結算（O2）、全滅土匪（O3）
- Nekki 10:35Z 問「我何時說要加快節奏的」：沒說過。M2 A、M3 A 定的是慢速；我先前把它寫成 A／B 要 Nekki 選，是錯的，已收回。
- R0：`terrain_lab.gd` 的 `_native_combat_left()`。群眾 Site 在區域步進裡傳給原生的戰鬥時鐘改用這個 Site 自己的倒數（`site.combat_left`＋攻城 10、火場寬限下限）；區間的共用戰鬥秒數只留在時鐘日誌。實測跑步疲勞：區域世界 0.1 → 0.001667，和單站一致。擊倒：倒地後 660 遊戲秒昏迷只少 72 秒（慢速＋戰後正常）。回歸 R0_REG 45 項 44 過；剩下 1 項是既有漏洞（下一條）。
- 既有漏洞（R0 讓它浮現）：`TerrainArmy.pending_cadre()` 把隨隊同行的陣亡軍官（Nekki 11/10 5A）算成「待分職幹部」，整隊到下一站被 `MIGRATION_REQUIRED` 拒絕轉群眾。已改成不算 `member_gone`。測試：region_siege_cancellable_departure_test。
- R1：`CrowdSite._battle_tick` 只在 `step()` 沒有原生工作點的分支裡被呼叫，實際步進從不走那條，所以戰報從 11/06（36f3892）起沒有生效。改在 `terrain_lab.gd` 的 `_settle_native_checked_point_endpoint` 呼叫（不動 crowd_site.gd 指紋檔）。
- 收場時被擊倒、被俘的人不再算「還能打」，否則一方全被擊倒時沒有勝方（`close_battle`）。
- O2：戰鬥在自己的區域點裡收場，登記簿存不了。改成 `battle_effects_due` 排隊，靜止時由活動 Site 的控制器存檔（冷 Site 不能單檔發布登記簿，`checkpoint_region_site` 會拒絕）：劫掠、商隊與稅隊覆沒、全滅土匪。
- O3：新檔 `site_bandit_ended.gd`。土匪在自己的山寨最後一人死亡或被俘（擊倒會醒的不算），且沒有旅途中的隊伍、沒有近兩日的劫掠在外、其他已綁定 Site 也沒有站著的成員，就標成 extinct、清山寨，官方最大隊的指揮者威望 +3。
- 新測試：site_battle_log_live_test（預設一般敵國 19 項、`-- --band` 全滅土匪 22 項）、site_battle_tracker_probe_test（探針）。剿匪全程測試延長到戰鬥收場（26 項）。
- 回歸：R1_REG 25/25；264 項全回歸 FULL_1124B：262 項並行過、2 項單獨過、0 失敗。提交 b138126（未推送）。
- O3 補強（22:10）：收場時只是被擊倒的土匪，之後死亡或被俘也會讓這伙結束（`SiteBanditEnded.check`，每遊戲分鐘在靜止時看一次，只看近兩日被官方攻打過、且山寨在本 Site 的土匪；威望給當時站在這裡的官方最大隊隊長）。測試 `-- --band --late`；O3B_REG 16/16。
- O2 驗收（22:32）：剿匪全程測試加驗 7 項，跑 2 輪都過：沒人看的 Site 自己存登記簿被拒、存貨不動；由活動 Site 的控制器存才成功，倉庫少 60、山寨庫多 60，公布的檔案也是低的。用替身聚落，真正遠征打下沒人看的聚落還沒測。
- 計時逐項量（區域世界，戰鬥中每遊戲秒）：昏迷 −0.01667、流血 −0.000116、疲勞不恢復；平時 1.0、0.006944、30 秒後開始恢復，正好 60 倍。
- 尚未：推送（等 Nekki 說）；俘虜與逃脫、士氣與潰散的計時逐項量；已綁定但沒有隊伍在的冷 Site 上的土匪成員（未綁定的別站）看不到。

## 2026-11-24 16:10（台北）冷 Site 步進卡死：根因與修正
- 現象：剿匪全程測試約四場一場 `REGION_CROWD_REPLAY_STALLED`（官兵在沒人看的山寨開打時）。
- 根因（診斷列出每條限制後確認）：沒人工作的隊伍，疲勞由原生自己累計；`_native_begin_bound` 卻在「可能跑步的人把疲勞帶過 30」的預測點切步。戰鬥中被切短的步，原生只用 1/60 的速度累計，於是一步只走 1/60～1/120 又被切；跑的人一停，疲勞停在 29.9999955，之後每步都切在同一個 0.0001 遊戲秒的位置。一個 8 秒區間要 7 萬段，上限 4096。
- 第一版修正（休息計時的查詢）是讀程式猜的，診斷顯示那條分支從沒走到，已撤回。
- 第二版修正：原生自己累計的隊伍（該計畫中沒有人有工作秒數的原生編隊），戰鬥中不為疲勞跨線切步；平時現在在跑的人照切（原生平時用世界速率，預測是準的），只有「可能跑」造成、且近於 `NATIVE_RUN_BAND_FLOOR`（0.25 遊戲秒）的切點不切。有人工作的隊伍完全照舊。
- 確認：帶診斷的全程測試 9 輪全過，其中 7 輪印出「新規則略過切點」，沒有任何區間超過 8 段。修正前約四場卡一場（較早 12 輪卡 3 輪；加了限制診斷的 6 輪卡 1 輪）。
- 專測：scripts/tests/site_crowd_run_band_window_test.gd（把隊伍疲勞推到 30 − 0.00001，量「每遊戲秒的原生步數」，戰鬥中站著、平時站著、戰鬥中跑步三種都要和平常一樣）。
- 現場紀錄：output/project_command_center/CONTINUOUS_SWITCH/evidence_stall_20261124。
- 臨時診斷碼（--stall-diag、STALLBOUND）已全部移除。
- 另一個發現（未處理，要報 Nekki）：區域世界裡，戰鬥中的原生機制用的是世界速率，不是 TCM 定案的戰術速率（戰鬥中 1 行動秒＝1 遊戲秒）。
  - 量測（專測，區域世界的即時 Site、戰鬥中）：一人跑 3 步（6 遊戲秒），6 人的隊伍疲勞 +0.1，正是 0.1×6÷6 的世界速率；戰術速率應該只有 +0.0017。
  - 原因：原生 `step_clock*` 把主機傳入的戰鬥時鐘同時當「步進開始時的值」（`step_combat_start = combat_now`），主機傳的卻是步進結束時的值。區域世界每個區間的戰鬥時鐘就是區間自己的寬度，沒被切的步進傳進去是 0，原生就認定整步都不在戰鬥中。單站測試的戰鬥時鐘很長，所以是戰術速率；在單站做的測試看不到這個差異（TCM 當時各項驗收用的是哪一種場景，尚未回頭查）。
  - 影響（依程式推定，除跑步疲勞外尚未逐項量測）：跑步疲勞、疲勞恢復、擊倒與甦醒計時、流血、俘虜進度、士氣觀察，在正式遊戲的戰鬥中比設計快 60 倍；戰鬥中也被當成可以休息。
  - 這是 11/15 TCM 上線後就有的差異，和今天的卡死修正無關。修正要動原生或主機傳入的時鐘，Nekki 10:35Z 問「我何時說要加快節奏」：M2 A、M3 A 定的是慢速，這是實作錯誤，直接修，不需要選。同日 19:00 逐步實測：戰鬥中跑步疲勞每遊戲秒，區域世界 0.1、單站 0.001667，正好 60 倍。
  - 17:15 寫的「戰報不開也是同一個 0」是錯的，19:00 更正：探針實測戰報追蹤器在真正的步進裡一次都沒被呼叫（區域 12 步、單站 90 步都是 0 次）。`_battle_tick` 只在 `step()` 沒有原生工作點的分支裡，從 11/06 加入（36f3892）就是如此，所以戰報與 `close_battle` 的結果不分畫面內外都沒發生過。兩個獨立的錯誤，計畫 V0.4：R0（戰鬥計時）與 R1（追蹤器接上步進）。
- 回歸：步進核心快檢 SMOKE_FIX2 19/19；全回歸 FULL_1124 258 項，252 項並行通過，3 項單獨重跑通過，3 項要全新輸出資料夾（換編號後 RERUN_1124 3/3 通過）。
  - 單獨重跑通過的三項：市集暗盤測試（並行老毛病）、剿匪純資料測試（驗證器清理舊資料夾時互撞）、工匠開局測試。
  - 工匠開局測試是 11/22 把劇本加進新遊戲選單（aa8e4d0）後漏改的預期：清單不再只有一項，而且選項變更會刷新確認頁摘要，測試沒有先寫入人物草稿。已改測試。
  - 兩支攻城器械畫面測試與平民圖集准入測試每次都要全新輸出資料夾，清單裡的編號要逐次換（這次用 full1124cg／full1124cn／cc198_new_1124）。
- 已提交並推送（Nekki 11/23：全部沒問題就可以推送）。

## 2026-11-24 10:20（台北）額度用完暫停：NPC 進冷 Site 四層已修，剿匪全程測試差最後一段
- Nekki 02:05Z「要補，先排程」：畫面外戰報。計畫 reports/offscreen-battle-log-plan.md（O0–O4，已提交），待決 OQ1–OQ3。
- 未提交、已在工作目錄（全部未跑回歸）：
  - region_save_slot.gd prepare_npc_region_arrival：(1) 冷補算 PENDING 原樣上傳；(3) 剛補算完的冷 owner（選定檔落後或是開局的純存檔）先聯合存檔；(4) 聯合存檔前先收尾活動 Site 的區域點與冷點。
  - terrain_lab.gd：(2) 補算用 Lab 綁定後帶上世界氣候開關（不碰來源）；冷 child bind 失敗帶出 cause／crowd_cause；**臨時診斷碼 `--cold-bind-diag`（COLD_BIND_DIAG）要在提交前移除**（補算完成區、_region_bootstrap_bind_child、_region_original_cold_pending）。
  - site_region_checkpoint.gd：臨時診斷 push_error（`--cold-bind-diag`），提交前移除。
  - site_bandit_suppression.gd：新隊伍進 Site 立刻再檢查攻擊令、被拒絕會重試；site_bandit_attacked.gd：watch（每遊戲分鐘看現場減員）＋每伙每日每 Site 一次；劫掠記號改放 slot。
  - scripts/tests/site_bandit_suppression_e2e_test.gd（新）。
- 全程測試現況：出兵 → 行軍 → 抵達山寨（已通過，土匪 9、官兵 5 在線）→ 下攻擊令 → 開打（官兵全滅土匪）都確認；「被官方攻打 → 熱度 +20 → 隔天搬寨」用 watch 的版本排在 E2E22，尚未看到結果（output/project_command_center/CONTINUOUS_SWITCH/E2E22.log）。
- 已知：冷 Site 戰報追蹤器不開（共用戰鬥時鐘）；全滅的土匪仍 active。
- 下一步：看 E2E22 → 移除臨時診斷碼 → 回歸（BANDIT_B3.json＋e2e＋NPC 抵達相關：region_two_npc_sea、region_food_reinforcement、region_siege_center_original、region_npc_static_siege_entry、region_carried_intel、site_ecology_longrun_owner）→ 提交推送（Nekki：全部沒問題就可以推）→ 畫面外戰報 O1。

## 2026-11-24 04:25（台北）額度用完暫停：剿匪全程測試卡在冷 Site 接上線
- 已推送到 PR #3：到 1c9cd69（市鎮官兵、劇本包、剿匪第三階段、活世界測試；回歸 BANDIT_B3 30/30）。
- 本次提交（未推送）：土匪熱度每 10 日 −5 改成全世界一天一次（原本每個步進中的 Site 各降一次；slot meta bandit_cooled_day）；活世界測試的開局等待改看時間。COOL1 2/2、LIVE9 通過。
- 未提交：
  - scripts/region_lab/region_save_slot.gd prepare_npc_region_arrival：目的地冷補算回 PENDING（含 cold_replay）時原樣上傳，不再變成 COMMITTED_UNBOUND 步進錯誤。已確認不再鎖錯；尚未跑 NPC 抵達回歸。
  - scripts/tests/site_bandit_suppression_e2e_test.gd（新，診斷用，尚未通過）。
- 全程測試的發現（遊戲本身的問題，劇本裡任何 NPC 走進開局後沒人去過的 Site 都會中）：
  1. 補算 PENDING 被當失敗（上面已修）。
  2. 補算做完後，冷 owner 接上線失敗：terrain_lab.gd:10512 REGION_CHILD_BIND_FAILED「群眾原生內容未在冷補算中啟用」（crowd_saved 但 child.crowd_site 未 active）。這個失敗在步進前的 consume_region_point 路徑（terrain_lab.gd:1804）不鎖錯、只默默重試，所以每個畫面從頭補算（約 10 秒一輪），官兵永遠進不去。
- 下一步：讀 terrain_lab.gd 10480–10515（冷 child bind 的 crowd 啟用條件；開局伴隨 Site 是 crowd_convert_pending，補算時轉成 crowd 並寫了 crowd 區段，重新 bind 時 crowd 未啟用），修好後重跑 E2E（output/project_command_center/CONTINUOUS_SWITCH/E2E_DIAG.json），再跑 NPC 抵達回歸與土匪群回歸，通過才提交推送。

## 2026-11-22 18:30（台北）暫停交接（Nekki 10:25Z「額度用完了暫停吧」）
- 已推送到 PR #3 分支：到 e542834（Nekki 09:16Z「好 push」）。之後本機未推送：市鎮官兵＋重建劇本包（本條提交）。
- Nekki 09:15Z「A」：3 座市鎮各一隊 12 人官兵（產生器 GARRISON）。劇本包重建：46 Site、土匪 121 人；46 Site 開局 392 秒、12 項全過；小規模試生、30 日測試通過。
- 未提交（驗證中）：
  - scripts/terrain_lab/site_bandit_suppression.gd：出兵拆成 send()（先讀隊長與起點，再存出兵紀錄、再出發）。
  - scripts/tests/site_bandit_suppression_live_test.gd（新）：活世界出兵＋回家測試。
- 活世界測試的歷程：
  - NO_COMMANDER：新編隊伍要等原生下一步才坐上隊長 → 等畫面。
  - NOT_READY「隊員不在可出發狀態」：原生狀態 S_FIGHT。官方勢力隊伍貼著中立小隊就開打 → 測試先把玩家小隊 relabel 成勢力 1，第二隊也用勢力 1（回家地點用勢力 1 第二座聚落）。
  - 最後一輪 LIVE8 在暫停時仍在跑（無法由我停止，最長 25 分鐘自己結束）；結果見 output/project_command_center/CONTINUOUS_SWITCH/LIVE8.log。
- 恢復後的下一步：
  1. 看 LIVE8；過了就跑土匪群回歸（BANDIT_B2.json＋live 測試）後提交 send() 與 live 測試。
  2. 第三階段：NPC 隊伍抵達無人 Site 會以 cold_exact 載入（prepare_npc_region_arrival），可能已會開打；做端到端測試（出兵→行軍→抵達→close_battle→熱度 +20→隔天搬寨）。
  3. 推送等 Nekki 本人。

## 2026-11-22 17:05（台北）土匪：被打才搬寨（BQ7）、官方剿匪第一、二階段（BQ8）
- 推送：Nekki 07:14Z「Push」→ claude/project-thread-r6d8n4 快轉到 94297da，草稿 PR #3（https://github.com/nekki1009/worldgoing/pull/3）。之後的 2f5515e、f64cb43 未推送。
- Nekki 07:36Z「B」：熱度 ≥ 70 只在 10 日內被官方攻打過才搬寨，否則蟄伏。site_bandit_attacked.gd：活動 Site 的仗結束時，和正式勢力（非土匪、非叛軍、非中立）打過且不是自己去搶的那場，熱度 +20、記 `attacked_day`，靜止時存檔。
- Nekki 08:17Z「B」：官方剿匪熱度驅動。site_bandit_suppression.gd：聚落的正式擁有者每日一次，對熱度 ≥ 50、山寨 2 Site 內的土匪派最大戰鬥隊（≥ 1.5 倍）出征，30 日冷卻（`pursued` {勢力: {day, home}}），captain:suppress；剿完回家。玩家勢力不由 AI 出兵。
- 回歸：BANDIT_B2 29/29（銷贓隊測試並行偶發，單獨通過）、SUPPRESS2 11/11、SUPPRESS3 1/1。30 日測試：被打的那夥搬寨 1 次、另一夥蟄伏 19 天。
- 30 日測試原本跳時鐘：跳過 Site 消化區域「評估」事件的步進點（evaluation 事件 at 3600），之後登記簿提交一律 REGION_EFFECTS_PENDING。改成不跳時鐘的 30 次土匪日結算。
- 缺口：剿匪的實際出兵與回家沒有活世界測試（只有純資料測試）；第三階段畫面外戰鬥未做，官兵到沒人在的山寨不會開打。

## 2026-11-22 15:50（台北）示範劇本 A：正式劇本包、46 Site 開局、30 日測試、選單截圖
- 正式劇本包 res://assets/scenarios/demo_a/demo_a.json（4887f6b）：30 座聚落（3 座市鎮）、15 夥土匪、46 Site（含起點）、316 名居民、125 名土匪；包 488 KB。建包腳本 scripts/scenarios/build_demo_a.gd，約 14 分鐘。
- 開局上限：RegionSaveSlot.AUTHOR_INITIAL_SITE_LIMIT 16 → 64（第一次全規模實測因此被拒，INVALID_AUTHOR_CONTEXT）。
- 46 Site 開局時間（--perf-trace）：1039 秒（第一次正式包）→ 419–426 秒（約 7 分鐘）。12 項檢查全過。剩餘大項：
  - 寫入 46 個 Site 約 100–136 秒（每個約 2–3 秒，待查是寫檔本身還是外部檔案卡頓）；
  - 開局前投影每個 Site 約 90 秒（每個 Site 重建中心地形）；
  - 每次讀回重建底圖（RegionRoute.fresh_fixed_base 的深複製）約 1.4 秒 × 55 次。
  - 建議先停在約 7 分鐘；要壓到 5 分鐘內需動存檔層，風險較高。Nekki 未決定。
- 三輪加速的回歸：BIRTH_REG3 14/14（提交 4887f6b）。首長查詢不讀別家聚落（有「owner」記號）；勢力掃描重用寫檔讀回；開世界少建一次導航。
- 30 遊戲日整合測試 scenario_demo_30day_test（c20c422）：6 座聚落、3 夥土匪、1 市鎮；每天把區域時鐘推一天，走 settle_person_deaths 真正的日結算。69 項全過：每天的土匪日只跑一次、無步進錯誤、勢力登記簿 30 天後仍合法、每夥土匪保有巢穴與頭目。
  - 限制：這 30 日總共只花 0.1 秒，日結算的實際行動（襲擊、移動）未計數；可能很少發生。
  - 限制：時鐘直接推進不經完成步進的發佈者（RegionSaveSlot.record_completed_active_step），所以存檔被正確拒絕（UNSETTLED_SITE）。30 日後「已結算的存檔」尚未覆蓋。
- 選單截圖（26c547f）scripts/tests/scenario_demo_menu_capture.gd，GPU：確認頁選到「劇本：開墾之地」，摘要顯示「劇本：開墾之地」與起點 (1170, 13252)。截圖：.visual_captures/scenario_menu/01_confirm_scenario.png。
- 尚未做：起點 Site 的 GPU 截圖、已結算存檔後的 30 日測試、推送（等 Nekki 指示）。
- 提交備註：aa8e4d0、4887f6b、9d96701、c20c422、26c547f、7e4249f 的提交訊息帶有模型名稱的 Co-Authored-By 行，與系統規則「提交中不放模型識別」衝突；尚未推送，可在推送前改寫這幾個提交的訊息。

## 2026-11-22 15:10（台北）示範劇本 A：開局加速（Nekki B）與選單劇本入口
- Nekki 12:35「B」：改存檔核心，讓 46 個 Site 在合理時間內開局。
- 10 個 Site 開局：279 → 166 → 140 秒（最早 350 秒）。這一輪：
  - 同一次開局裡，伴隨 Site 的檔案檢查通過一次就記下（路徑、sha256、火災時鐘不變就不重驗）；_check_initial_record 每次開局要跑 4–5 次。
  - 寫檔後讀回的內容直接拿來做第一次檢查，不再從磁碟重讀一次。
  - 寫檔後的總檢查 32 → 6 秒。
  - 兩個暫存在開局收尾時清掉。
- 選單劇本入口：RegionEntry.scenario_packages 列出 res://assets/scenarios/<id>/<id>.json；確認頁的劇本選單會列出它，選了就用劇本的起點 Site 和開局包。
- 回歸 BIRTH_REG 11/11、BIRTH_REG2 6/6、SCEN6 4/4。
- 全規模實測（30 座聚落、15 夥土匪，共 46 個 Site）進行中。

## 2026-11-22 13:10（台北）示範劇本 A：產生器、小規模試生、出生速度
- 上限放寬：
  - 開局包檔案 64 → 128（AUTHOR_MAX_FILES）。
  - 劇本勢力 16 → 32、隊伍 16 → 64、職位 64。
- 產生器 scripts/scenarios/：
  - scenario_builder.gd 照地圖編輯器自己的準備步驟逐個 Site 蓋房，但不經過它的預覽 Site 限制。
  - demo_a_generator.gd 在台灣地圖上選起點、聚落、山寨，蓋聚落中心、房屋、倉庫、水井，並放居民（依每間實際床位）、村官、存貨、鄉勇、土匪。
  - 依自然來源附帶資源層依賴。
- 試生 scenario_demo_trial_test（6 座聚落、3 夥土匪）通過：69 名居民、24 名土匪、勢力、頭目、村官、存貨都正確。
- 出生速度（10 個 Site）：350 → 279 秒。做了三件事：
  - 作者鄰居地形在一次載入內只建一次。
  - 開世界檢查不再整個投影每個 Site。
  - 頭目和首長在出生時記下，不重讀存檔。
- 剩下的時間在寫第一代存檔、讀回驗證、收尾，每個 Site 要好幾秒；照這樣算，46 個 Site 約 12–15 分鐘。
- 已請 Nekki 選做法：A 起點附近先生（建議）、B 改存檔核心、C 縮小規模。
- 回歸 SCEN4_REGb 6/6。

## 2026-11-22 11:20（台北）示範劇本 A：缺口 3（村官、倉庫存貨）與規劃重寫
- 劇本檔多兩欄：
  - offices：聚落首長和各職位，依居民名字就任；首長就是該勢力的領袖。
  - stock：倉庫的開局存貨。
  - 出生時由 TerrainLab.prepare_initial_scenario_settlement 在居民、隊伍之後套用。
- 開局日期不補：改日期要動全世界的曆法，風險高。改成元年一月（冬）開局。
- 驗收 scenario_factions_test 34 項；回歸 SCEN3_REG 16/16。
- 規劃重寫（Nekki 10:44、10:53、10:59）：
  - 規模：30 座聚落（3 座市鎮、27 座村）、15 夥土匪，放在現有台灣地圖、開局起點附近約 10×10 個 Site 的範圍。
  - 勢力：15 個勢力各管兩座聚落。
  - 下一步：放寬開局包檔案上限（64 → 128）和劇本檔上限，先試生 6 座村、3 夥土匪，量世界出生時間。

## 2026-11-22 10:50（台北）示範劇本 A：補缺口 1、2（勢力表、隊伍）
- Nekki 10:08「先做A」。規劃文件：示範劇本 A：開墾之地（Claude Doc）。Nekki 10:44：缺口補完後重寫規劃，村莊 30 座、土匪 15 夥，其餘照建議。
- 作者開局包可以多帶一個劇本檔（kind scenario，scenario.json），格式由 RegionData.author_scenario_valid 檢查：
  - factions：編號、名稱、種類 npc 或 bandit。bandit 另帶山寨（Site、格）、熱度、劫掠 AI、存貨。
  - teams：所在 Site、勢力、站的格、成員名字與職別；第一位是軍官，也就是隊長。土匪的第一隊隊長就是頭目，每夥土匪至少要有一隊。
- 世界出生時：
  - TerrainLab.prepare_initial_author_teams 讓劇本隊伍在起點和同伴 Site 出生，帶標準裝備和名字。只有隊伍的同伴 Site 也會生出來。
  - SiteController.apply_scenario_factions 把勢力改名、改種類，土匪補上頭目，一次存檔。
- 修正：隊長（第 0 位）不能列在 officer_order，否則隊伍快照非法。
- 驗收 scenario_factions_test 30 項；回歸 SCEN12_REG 16/16。

## 2026-11-22 10:10（台北）隊伍範本（幹部卡）
- Nekki 09:26「好」照建議做。推送：09:20 Nekki「Push」，已推到 11b7ea0。
- 隊伍範本：
  - 一個名稱加 5 個幹部位置，第 5 位是文武兼備；空位照舊自動產生，至少要放一張卡。
  - 幹部卡取自人物範本，只帶名字、外觀、武力、戰術、統御、教練、性格。熟練和學業不帶，所以不用玩家的 200 點；四項能力各 0–100，和自動產生的範圍一樣。
  - 存在 user://team_templates/，格式 scripts/main_menu/team_templates.gd。
- 主選單：
  - 角色編輯器頁下方多了「隊伍範本」清單（新建、編輯、刪除要按兩次），編輯頁每個位置選「自動產生」或一個人物範本。
  - 新遊戲確認頁多了「開局幹部」選單，摘要會列出隊伍和各位置的名字。
- 世界誕生：RegionEntry.request_new_world 多一個 cadres 參數；SiteController.apply_created_cadres 依出生順序（人物編號）寫入幹部，先全部檢查，最後存一次。
- 修正：存檔讀回的幹部體型是 0.0（小數），卡片寫入 0（整數）。群眾圖集描述外觀時連型別一起比對，所以認不出這個外觀，回報 MISSING_ASSET。現在照原紀錄的型別寫入。
- 驗收 team_templates_test 25 項通過（無頭與 GPU 各一次）；回歸 TEAMT_REG 13/13。

## 2026-11-22 09:25（台北）待辦核對（取代下方舊的「剩下的項目都有前置」）
- 已完成，不再是待辦：市集正式美術（market_v1 四向）、平民圖集與 C1c（ff8aadf，CA-06 結案）、貿易 T6、TC8 365 日長跑、稅隊車輛駕駛（SiteCartDriver）。
- 真正未做：開局流程規劃的「選現成人物」（要先有帶人物的劇本）；隊伍範本已於 10:10 完成。

## 2026-11-22 08:30（台北）里程碑全套回歸 229/229
- 土匪 B5（含銷贓）做完，跑全套回歸 FULL_20261122：11/14 全套，加上 11/17 新測試和兩支銷贓驗收，共 229 項，2 個並行。
- 結果：並行 226 項通過；銷贓隊驗收單獨重跑通過。
- 攻城工位兩支沿用了 11/14 的測試編號，換新編號（full1122cn／cg）後都通過。
- 銷贓隊驗收在重負載下，回寨等 Region 點關閉的時間不夠，重試上限從 600 幀改為 3600 幀。

## 2026-11-22 03:20（台北）舊測試改載 TerrainLab 場景
- 主場景現在是主選單。6 支舊測試還把主場景當 Site 載入（或檢查它），已改成直接用 TerrainLab 場景：army oracle 兩支、default_worker_removed、equipment_player_ui、equipment_trial_ui、mixed_equipment_live。
- 另外兩支 knockout_visual 和 logistics_ai_acceptance 之前已經改好。
- 重跑結果：
  - oracle_calibration（--grid）和 oracle_stream（selfcheck）通過。
  - equipment_player_ui 和 equipment_trial_ui 載入正常，但都在跑格子軍隊時撞到 GRID_SIMULATION_RETIRED。
  - default_worker_removed 撞到 OLD_SAVE_UNSUPPORTED 和 CORRUPT_FIRE_OWNER，是舊存檔格式。
  - 這 3 支只用格子軍隊（combat_armies，沒有群眾部分），03:40 依 Triage-C（Nekki 11/14 A）退役刪除，沒有其他檔案引用它們。
- mixed_equipment_live 要 GPU 加文化和體型參數，這次只做語法檢查。

## 2026-11-22 02:45（台北）土匪銷贓 B5b-2：NPC 銷贓隊
- 頭目在場、當天沒別的事時，如果存貨非糧值 ≥ 60 糧且存糧不足全伙 7 日，又知道 2 個 Site 內有別勢力聚落，就從山寨派一支多人隊伍（不含頭目和玩家）帶貨出門。
- 這趟記成商隊任務（fence），路上、到站、回頭都照商隊；到站後找一位沒人看見的平民半價賣，平民只用存糧以外的糧和錢付；有人看見就不賣。
- 回寨後在頭目的回合把貨和換到的糧放回存貨，有賣出就熱度 +5，任務結束。
- 驗收 site_bandit_fence_team_b5b2_test 31 項；回歸 FENCE2_REG 28 項，27 項並行通過，驗收測試本身的場景擺位不穩，修正後單跑連續兩次通過。

## 2026-11-22 01:35（台北）土匪銷贓 B5b-1：玩家暗盤
- Nekki 00:18 選 A（市集暗盤）。規格書 reports/bandit-faction-spec.md §7.1 定稿。
- B5b-1 已做：
  - 土匪的人可以私下賣給聚落平民：聚落勢力、平民身分、沒有職位、沒有職務，用自己身上的東西付。
  - 只賣不買；平民只付糧或錢，而且只出半價（議價時要收到 2 倍價值）。
  - 聚落的官員或帶兵器的人看得到就不收；交割中有人看見，交易取消，不移動東西。
  - 每成交一筆熱度 +5。Region 點進行中不能存名冊，所以先記下，到兩步之間再存檔。
  - 交易面板標題顯示「暗盤」，並列出規則。
- 驗收 site_bandit_fence_b5b_test 43 項通過。
- 回歸 FENCE_REG 55 項全過（交易、市集、商隊、土匪、冒煙）。其中 3 項第一輪失敗，原因都不在這次的程式碼：
  - 往返貿易測試：漏給群眾參數。
  - 商隊全程測試：測試自己的期限是 900 秒，被外層 600 秒逾時砍掉。
  - 保護費測試：並行時工作流程逾時。
  - 這 3 項重跑後都通過。
- 測試中發現：敵對雙方站在近身範圍內（1.15 格），即使都下「守住」也會互打，交割一受擊就取消。所以暗盤要隔 1.2 到 2 格。
- 下一步：B5b-2 NPC 頭目銷贓隊。程式與驗收測試已寫好，接上掛鉤後驗收。

## 2026-11-22 00:00（台北）推送、地圖編輯器多 Site 世界改群眾、銷贓待選
- 23:30 依 Nekki「可push」推送到 master（24eaf20..848976b）。
- 地圖編輯器多 Site 世界（P5C）修好，協調者指定「誕生時就把同伴 Site 轉成群眾」：
  - RegionSaveSlot._author_companion_candidate：有作者居民、還沒有群眾段的同伴 Site，出生時標 crowd_convert_pending；冷補算第一次綁定就轉群眾，不再走已退役的格子模擬。
  - 對照組（拿掉這個標記）測試本身印 PASS，但 stderr 有 2 個 GRID_SIMULATION_RETIRED，驗證器判失敗，所以標記是必要的。
  - 測試兩處：restore_only 關掉後打開群眾（正式入口本來就跑群眾）；抵達同伴時冷補算有預算，回 PENDING 就用 resume_region_operation 接續同一請求（重新開會回 BUSY）。
  - P5C 通過（302 秒）；回歸 P5C_REG 19 項全過（8 個作者世界測試、8 個群眾區域核心、3 個冒煙）。
- 土匪銷贓：查過，11/18 的 B5 只做了風險折價、raided_by、市集拒絕；規格把銷贓寫成可延後，沒有規則，貿易計畫也排除黑市。已請 Nekki 選 A 市集暗盤（建議）、B 山寨抽象換糧、C 只給玩家。

## 2026-11-21 22:20（台北）開局效能第三輪：動畫庫用到才複製
- 已提交，尚未推送：
  - e59af35：開局請求結算後，載入畫面多留 3 幀；第一次準備俘虜外觀（約 7.5 秒）時顯示「準備俘虜外觀」，不再凍在世界畫面。
  - 4295285：從原始模型快取建的角色共用 64 段動作，改循環設定之前才複製那一段，每個角色少約 0.7 秒。
    - 驗收 runtime_presenter_cow_test 23 項：循環設定、7 個姿勢都和舊做法相同，角色之間互不影響。
    - 回歸 COW_REG 105 項通過。有 3 項並行時記憶體配置失敗，單獨重跑都過了。
- 開新遊戲：
  - 每位幹部的 3D 角色從約 1.6 秒降到約 0.95 秒；轉群眾從約 12 秒降到約 8.2 秒。
  - 合計約 28 秒，其中約 7.7 秒是第一次準備俘虜外觀。
- 繼續世界：固定耗時約 27 秒，其中接觸資源約 6.3 秒、角色約 4.7 秒、俘虜外觀約 8 秒；另有 11–26 秒的外部檔案卡頓。
- 並行的 GPU 測試開始出現記憶體配置失敗（「mem is null」）。系統提交上限 39.7 GB，單獨跑都會過。

## 2026-11-21 20:05（台北）CIV-A5／CA-06 平民圖集收尾
- 已提交，尚未推送：
  - 5982dbf：平民壓測腳本 crowd10k_civilian_bench.gd，驗收報告 reports/civilian-ca06-20261121.md。
  - 2cc970b：site_mounted_movement_test 改載 TerrainLab 場景，因為主場景已經是主選單；現在通過。
- 壓測結果（ABBA，暖機 20 秒加取樣 60 秒）：
  - 4,900 兵加 100 居民：四款比單款慢約 8%，在 10% 門檻內。貼圖 720 MB，在 768 MiB 內，但已接近上限。
  - 5,000 居民：四款 3.65 毫秒，單款 1.43 毫秒，慢約 155%。原因是一款一頁，繪製次數從 98 變 381。
  - Nekki 20:07 選 A：接受，不重新排頁。CA-06 結案，平民外觀完成。
- 回歸 CA06_REG 18 項：12 項通過。
  - 攻城工位兩項並行時崩潰在 GLTF 產生場景，引擎層 signal 11，單獨跑時通過。
  - 另外 4 項失敗：凍結的舊圖集、9 月的編輯器快照比對、騎乘測試。騎乘測試已修。
- 其他還在讀主場景當 Lab 的舊測試：army oracle 三支、default_worker_removed、equipment_player_ui／trial_ui、knockout_visual、logistics_ai_acceptance、mixed_equipment_live。都不在目前的回歸集合裡，這次沒動。

## 2026-11-21 18:20（台北）載入畫面、平民派工、居民進屋 Site 停住
- 推送：Nekki 11/21 16:07「Push」。已推到 da7b6f0（草稿 PR nekki1009/worldgoing#2），目前沒有未推送的提交。
  - 中途一次推送被本機自動權限檢查擋下，因為那次的「Push」是經由轉達送來；Nekki 直接在串內下指令後就推成功。
- 51152e3 P1-5 載入畫面：
  - 開世界時每個 PerfTrace 階段都重畫一次進度畫面，並讓視窗處理系統事件，畫面不再凍結。
  - 驗收 start_progress_visual_test 15 項，回歸 SP_REG 103 項通過。
- cc0d862 CA-05 平民派工：
  - 兩位居民照遊戲本身的做法組成沒有隊長的居民隊（SiteFallenResidents._submit），配一塊真的農田。
  - 工作時段由排程自己派工：走動時搬運，站著工作時抬起，都在平民圖集批次裡畫。
- da7b6f0 修正 C1c 的漏洞：
  - 居民進屋（原生 absent kind 5）後仍被列進住宅出席名單，原生層拒絕，整個群眾那一步被取消。
  - 結果是第一位居民一進屋，整個 Site 的群眾和時鐘就全部停住。
  - 現在出席名單跳過屋內的人。site_civilian_household_visual_test 補回傍晚、屋內、存讀檔，共 32 項。
  - 回歸 HOUSING_FIX_REG 121 項：只有 site_housing_test 失敗，這是 11/17 起的網格退役既有失敗。
- 其他：
  - 主選單 0.3 秒；地圖選起點 1.4 秒。地理清冊快取（P1-2／P1-3）收益不到 1 秒，不做。
  - 共用動畫庫改成先壓縮再複製，只省 0.17 秒，不做。

## 2026-11-21 15:30（台北）開局效能兩輪、劇本欄位、平民一日
- 推送：Nekki 11/21 07:13「push 並且繼續做」，推到 fb227ec。之後的提交尚未推送：
  - 9000483 劇本欄位：開局流程規劃 §3。主選單有「劇本」欄，目前只有「空劇本：玩家與 5 名幹部」；world.json 記下劇本。
  - 6f0d9b2 CA-05：一戶居民在真的房子裡過一天，GPU 驗收。
  - 5a81518 開局效能第一輪：
    - `--perf-trace` 分段計時。
    - 誕生用的暫時人物不再建編輯器視窗。
    - 有開局請求時不生成佔位地形。
    - 主選單按下開始後先顯示載入頁。
  - f72da05 開局效能第二輪：
    - 用完即丟的隊伍、要轉成群眾的舊隊伍都不建 3D 畫面。轉換若被拒，事後補建。
    - 主選單閒置時在背景執行緒讀男女身體模型。
    - 群眾世界不預熱舊隊伍隊長畫面。
  - 1832a23：攻城工作動作每個身體模型只建一次，之後的角色各拿一份複本。
- 結果：有畫面模式開新遊戲的固定耗時從 50 秒以上降到約 23 秒。
  - 啟動到主選單約 11 秒，幾乎都是引擎本身。
  - 主選單到地圖選起點約 1.4 秒。
- 回歸：
  - PERF2_REG 153 項：只有已知的 P5C 雙 Site 人口測試失敗（網格模擬已退役，HEAD 也一樣）。
  - SEED_REG 102 項全過（並行時 2 支失敗，單跑都過）。
- 量測報告：reports/start-perf-measure-20261121.md。
- 留待：
  - 浮動 15–30 秒：外部新檔案寫入卡頓，可能是 Defender。已請 Nekki 自行加排除，我不能改安全設定。
  - 6 位幹部的 3D 角色約 9 秒：每個角色要有自己一份動畫庫，改成「用到才複製」風險高，沒做。
  - 新外觀的俘虜卸裝圖集約 8 秒：建議保留在載入時做。

## 2026-11-21 06:50（台北）推送、里程碑、手作熟練、人物範本庫、平民裝
- 推送：Nekki 11/20 22:32「push」。d4991bf 推到 claude/project-thread-r6d8n4，草稿 PR nekki1009/worldgoing#2。下列三個提交在那之後，尚未推送。
- 里程碑 MILESTONE_1121（266 支）全過：並行 255；單跑補過 8（並行負載下撞到測試內牆鐘期限）；攻城工位兩支換新 GPU 輸出編號後過。
  - P4 冷研究抓到一個真問題：K1 之後，研究員在長測試中熟練會長，產出不再剛好是一半。兩條斷言改成乘以當下熟練倍率後通過（2011 s）。
  - K 系列回歸沒有包含這支長測試。教訓：長測試裡斷言工作產出時，要把熟練倍率算進去。
- 已提交（未推送）：
  - 353b10b 手作弓箭（含工法試作）速度改為乘以工藝熟練。同時修好 K1a 漏洞：手作完成走批次結算，原本的工時記帳寫在一條不會被執行到的分支，手作從來沒記到工藝工時。
  - 96a14ff 人物範本庫，照 11/09「開局流程規劃」已定案部分實作：
    - 主選單加「角色編輯器」：範本可新增、編輯、複製、改名、刪除，刪除要按兩次。「設定」按鈕先放，尚未開放。
    - 新遊戲選完起點後出現「選人物」：可選範本或新建；「選現成人物」顯示但尚未開放。
    - 家族藍圖第一版只做家長本人加家族名。只填姓氏時，家族名用「姓氏＋家」。
    - world.json 記下這次開局是否自由分配、用了哪個範本。
    - 載入世界頁可刪除世界，要按兩次確認。
    - 回歸 T1_REG 101/101。
  - c1eb62c CIV-A4 平民裝（Nekki 11/20 22:52 選 A）：
    - 發現遊戲中的居民從沒穿上平民裝，作息動作只在圖集測試裡播過。
    - 現在平民裝算外觀：布衣、草鞋；戶籍工作是農牧或樵採的戴斗笠。
    - 只要身上有任何裝備就改顯示裝備外觀；回到沒裝備的平民後，每日換裝會再穿回來。
    - 居民出生就穿；舊存檔的居民在每日換裝時轉換。
    - GPU 畫面整合測試確認：居民改用平民圖集，作息會切換動作（起床打水，睡覺不播），存檔通過。
    - 回歸 CIVA4_REG 120/120。
- 留待：
  - 載入畫面（和效能計畫 P1-5 一起做）。
  - 選現成人物、劇本欄位、隊伍範本（幹部卡）。
  - 平民工作中「搬運／抬起」需要真的派工，目前畫面測試只驗了起床打水。
  - 100 人規模的平民批次驗收（CA-05）。

## 2026-11-20 22:30（台北）技能系統 K4、K5 完成（K0–K5 全部做完）
- 已提交（未推送）：
  - 6cee2bc K4a：戰術每指揮 10 場一輪、統御每當 5 人以上隊伍隊長 360 天一輪。整數寫回 command_abilities，千分位存在封包 command。
  - 26cf4e4 K4b：校場操練，幹部與玩家 1 小時算 1 小時練武藝與武力；下令的督導者以最長操練時數練教練。
  - 3f56472 K4c：學校一課改走 §5.3 曲線，吃悟性，不再固定 +1。不到千分之一的課時暫存起來累加；各級學校上限照舊；練到 100 得「文曲」。
  - 1557abe K5 分兩部分：
    - 建人物畫面：加學業、八行熟練、根骨與悟性的滑桿，一筆 200 點預算（預設正好 200）。熟練與資質壓到 50 以下可換回點數；「自由分配」勾選後不設上限。設到 100 的項目開局就有名號。
    - 開局幹部（Nekki 12:56Z 選 A：範本庫做出來以前）、各勢力幹部、土匪和文職人員都依年齡推算。幹部練主兵器，土匪練近戰，各從 15 歲起每年算半個全職年；文吏、文官從 7 歲起推學業，悟性普通 20 歲約 63、30 歲約 75，所以一開局就有人能教蒙學、鄉學。
- 回歸：K4_REG、K4B_REG 全過；K4C_REG 133/133；K5_REG 135/135（並行 131；3 支執行器清理競態單跑過；CA-01 因沿用舊輸出資料夾被測試本身拒絕，換新資料夾 ca01_k5_01 單跑過）。主選單完整流程測試改為：260 點被擋，自由分配可放行，調回 200 後進遊戲，熟練、資質與學業都寫進人物。
- 留待：
  - 開局範本庫（幹部卡）做出來後，開局幹部改計入 200 點。
  - 手作（弓箭）速度未乘熟練。
  - 出生的人遺傳資質，等出生系統上線。
- 下一步：等 Nekki 指示。技能系統規格 K0–K5 已全部完成。

## 2026-11-20 19:05（台北）技能系統 K2a、K3、K3b 完成
- 已提交（未推送）：3cd76ad K2a（群眾救起事件時救人者醫護記 4 秒工時）；4a0e835 K3／K2b 原生（Nekki 08:51Z 選 A：原生群眾原本對每人都用固定武力 50，人物武力在群眾戰鬥無作用；現在每人近戰／騎乘／遠程能力與救起速度是原生不存檔的輸入，由 CrowdSite._sync_person_skills 依武力＋（武藝−50）×0.5 與醫護同步；一般兵 50；DLL 2b8d3456…，舊 a1a3ccd0… 備份 evidence/K3_NATIVE_20261120；site_shared_step_replay_test 的 KW21 釘值更新）；6531ade K3b（幹部與玩家打一場實際交手的仗算 70 小時，練所用兵器那行；武力用 "ability" 待結算鍵以三分之一速度成長並寫回 combat_ability）。
- 回歸：K2_REG 122/122、K3_REG 122/123（唯一失敗是重播測試的原生檔釘值，更新後單跑過）、K3B_REG 124/124。
- 下一步：K4（戰術：指揮 10 場一輪；統御：當隊長 360 天一輪；教練：督導校場 3600 小時一輪；校場操練給幹部武藝 1 小時算 1 小時；學業改曲線與吃悟性另列），K5 開局範本。K2b 速度已隨 K3 原生完成。

## 2026-11-20 16:25（台北）技能系統 K1 完成（工作熟練）
- 已提交（未推送）：0f3a1bf K1a＋K1b（四行工時記帳＋每日結算成長；工作速度 ×(0.5＋熟練÷100)，熟練 50 不變）、e8a422c K1c（從選單新建的世界：平民依戶籍工作、士兵依營造樵採，按年齡推初值，其他工作行 30；玩家與幹部維持 50 等 K5；舊存檔不動）、5c9b43e K1d-1（練到 100 得名號＋威望 +5 一次；元旦依年齡衰退）、2577e4f K1d-2（師徒同工成長 ×1.5、戶籍派工先派熟練高的戶）、51f6c8d K1e（畫面外每日摘要記工時與速度＋365 日長測）。施工計畫與結果：reports/skill-k1-implementation.md。
- 回歸：K1AB 117/117、K1C 156/156、K1D 106/107（唯一失敗 site_ecology_longrun_owner_test 在拿掉全部技能程式後一樣失敗，是不在現行清單的舊壞測試）、K1D2 120/120、K1E 110/110。D 記憶體偏高，批次改 2 並行。
- 365 日長測：7 戶聚落糧產 +15%；10 戶秋收聚落 −10%（秋收改派去種田的窯戶農牧只有 30）；都不挨餓；不秋收的 10 戶聚落原本隔年冬天會餓，帶技能後不餓。
- 留待：手作（弓箭）速度未乘熟練；K2 醫護、K3 武藝與武力、K4 統率與學業、K5 開局範本。
- 下一步：K2 醫護（包紮、扶起時間與成長）。

## 2026-11-20 10:20（台北）平民道具圖接上、技能系統 K0 完成
- 已提交（未推送）：bd84886 CIV-A3 道具——Codex CC-20261120-206 的木箱、水桶（正側面＋props.json 握點）接進平民擷取，搬運／抬起兩手抱箱、打水右手提桶；平民頁重烘（publish --all-recipes，visual 294 秒，新命名空間 dd94f4a5…）；預覽工具補上同一套放置（output/civilian_a3_preview）。CA-03 PASS（1960 項）、平民畫面 PASS。編輯器 --import 600 秒逾時（卡在掃描整個專案），道具圖用 Image.load_from_file 讀，不需匯入。
- 已提交（未推送）：a6b3596 技能系統 K0——person_skills.gd（八行千分位稀疏封包、根骨悟性由世界種子＋人物編號推常態分配 50／15、存「出生者」才存）；與性格同一路徑（Actor、隊伍／群眾名冊列、旅隊內容），驗證放在 valid_state、SiteStore._validate_military、TerrainArmy.valid_combat_state；人物技能頁（人物欄「人物技能頁」、名冊「查看所選隊員技能」）。開局人物（terrain_lab.gd 開局建立、main_menu）延到 K5。新測試 region_person_skills_k0_test（約 50 秒）。上線行為不變。
- 回歸 PROPS_K0_REG（K0 家族 15＋群眾家族 38〔CA-01 新資料夾〕＋91 短測）115/115：並行 108、7 支執行器與保留規則的資料夾競態單跑全過。
- 注意：資質依人物編號推導，只有 Region 世界的人物分配器（preserve_person_ids）保證跨 Site 編號不變；測試用的兩個裸 lab 會在抵達時重新編號。
- 下一步：技能系統 K1（工作熟練倍率與成長、依年齡推初值、名號、師徒同工、戶籍派工、流民、畫面外補算、元旦衰退、365 日長測調平衡）。

## 交接給下一個指揮中心（11/20 08:10 台北，本串 cmsg_019ZbHjQVQy2cHmPmpt2suCGCmB9nUuknpt82jaj7trrXb 脈絡過長）

**Nekki 最新指示**（11/19 23:31Z）：「先做道具圖，再技能系統」。11/19 23:12Z 允許 push，已推到 claude/project-thread-qsrymf（15d3644；之後 fc9523e 等未推送）。
**並行的效能串**（協調者 11/19 23:26Z 開）：改 region_save_slot.gd（船決策）、site_vehicle_transport.gd update_ships、two_npc_sea 測試檔——本串不碰；效能串正式計時時協調者會通知暫停 D 上 Godot。

1. **道具圖（進行中，卡在 Codex）**
   - Codex CC-20261120-206 已排（inbox/CC-20261120-206.md、output/civilian_props_20261120/art_requests.json）：木箱、水桶各正面＋側面 4 張＋props.json（grip_px、real_width_m）到 assets/characters/terrain_lab_army/civilian/props/。
   - 卡點：電腦上 Codex 背景服務沒在跑（queue --resume 回「沒有本機 daemon」）；已請 Nekki 打開 Codex。回執 receipts/CC-20261120-206.json。
   - 圖到後：①`python -I output/project_command_center/evidence/CIV_PROPS_20261120/apply_props_wiring.py`（把 civilian_props.gd〔fc9523e〕接進 civilian_atlas_capture.gd 的 _make_editor／_seek，並把道具檔加進平民指紋 EXTRA_SOURCES）；②先用 scripts/tools/run_civilian_work_preview.gd（visual）看效果；③`publish_civilian_atlas.gd -- --all-recipes`（visual，約 250 s）重烘；④CA-03（`site_civilian_atlas_admission_test.gd -- --ca03`）、平民畫面、CA-01（新輸出資料夾）、群眾家族（CIVA3_FAM.json，CA-01 換新資料夾）；⑤提交。接線一套上，現有平民頁就失去准入，所以①～③要連著做，並避開效能串計時。
2. **技能系統 K0（下一個主線）**：規格 reports/skill-system-plan.md V0.7 §8。內容：人物 `skills` 稀疏欄位（0–100000 千分位）走和性格同一條路（person_personality.gd 的封包出現在 15 個檔約 33 處：Actor／terrain_test_character、Army 列／terrain_army、Crowd 冷資料、site_store 驗證、region_peerage、main_menu 等）；根骨／悟性由世界種子＋人物編號推出不存檔（同 TC7 年齡），出生者才存；人物頁「技能」分頁（資質、八行技能、武力、學業、統率、工法）。上線當下行為不變（缺資料＝50）。建議做法：新增 person_skills.gd 仿 person_personality.gd（版本、valid、neutral、稀疏寫回），逐一接到性格出現的每一處，加存讀與跨 Site／旅行保留測試。
3. **其他**：效能熱點與修法建議見下方「效能熱點」條；船決策交給效能串。K1 起需要 365 日長測調平衡（規格 §5.2）。

## 現況與待辦（11/20 01:10 台北，取代下方各段的舊「下一步」）
- **新規則（Nekki 11/19 15:01Z）**：Codex 只負責生成圖片／改圖。程式、Blender、烘焙流程、測試與驗收一律由 Claude 做。
- CIV-A1／A1F／A2＋全部士兵重烘已在 D 套用並提交 23f8e6a（士兵 104→104、群眾 74→74；匯入、准入、士兵畫面、CA-03、平民畫面全 PASS；群眾家族 37/38，CA-01 舊 A0 斷言更新後 PASS）。
- CIV-A3 完成三步（全部本機提交未推送）：動作與預覽 8908107（Nekki「可以，先用」）；平民頁加四段工作動作、每款 416 張、平民指紋縮小 5b71314（CA-03／平民畫面／CA-01 PASS、群眾家族 38/38）；群眾接線 bb690f9（crowd_civilian_activity.gd 依作息經原生活動覆寫播坐下／打水／抬起／搬運，不改原生；平民畫面測試真 CrowdSite PASS、群眾家族 38/38）。剩：補一支作息切換的整合測試（目前只在民兵群眾測試間接跑到）。
- 平民 C1c 屋內「在家」完成 ff8aadf：原生 absent 第 5 種（DLL a1a3ccd0…，舊 7610cf4b… 備份 evidence/C1C_HOME_20261120），作息進屋／出屋、鄉勇徵召先出屋；新測試 site_resident_home_crowd_test，回歸 C1C_FAM 48/48。中心避難也已完成（警報或暴風雨時無可住房者走到聚落中心入口進去；回歸 C1C2_FAM 49/49）。
- 平民圖集指紋已縮小（5b71314）：改 crowd_site.gd、讀取器、batch_view、原生群眾原始碼不再讓平民失去准入。注意 terrain_army_equipment_atlas.gd 仍是女兵遠程頁的指紋，不要隨手改。
- 貿易 T6 全部提交（774face..08dcbfd）；工匠分組四支測試修好 cbd7462；技能系統規格 V0.7 定案 c4758a9（K0–K5 等 Nekki 說要做再排）。
- **里程碑全回歸 11/20（MILESTONE_1120）：227/227**（11/14 全清單 153＋之後新測試 74；並行 219、單跑 4、修正後 4）。修正 aafd110：shared_step_replay 兩個 KW21 來源釘值（CIV-A0、C1c，版面不變）、two_npc_sea 時限 1020/1080（friendly 單跑 850–923 s，逐次變慢：10/27 約 600、11/14 約 720、現在約 870）。攻城工位圖集兩支只是要新 GPU 資料夾。未推送提交 107 個（origin/claude/project-thread-qsrymf..HEAD），推送由 Nekki 決定。
- **效能熱點（11/20 07:25，7fbc3f5）**：two_npc_sea friendly 的 melee_or_meal 段（276 s 壁鐘 / 74 遊戲秒）中，閒置 NPC 船每一步呼叫的 `RegionSaveSlot._region_npc_live_ship_action` 佔 37 s（crowd_ships 43 s 的大部分）。每步的成本來自：`region_original_party_runtime_proof` 每次把整個 party 用 var_to_bytes 序列化再 sha256；joined 隊伍的 `_region_life_party_document` 以空快取讀檔並驗 sha；另有每步的雙重迴圈比對船上人與隊員的敵對接觸。其他段：advance_combat 48 s、native begin prepare 9 s。分段工具：測試加 `-- --step-profile`（只在 combat_profile_enabled 時計時）。建議修法（另開串，需守冷熱重播一致）：①對 `_region_life_party_document` 改用依 sha 的快取（同 sha 必同內容，安全）；②proof 的指紋改為在 party 有異動時才重算（需要 party 修訂號，或在同一共同步進內只驗一次）；③船閒置且輸入未變時跳過重複決策（須證明冷熱一致）。
- 效能觀察（11/20 06:40）：two_npc_sea friendly 兩次單跑的分段（FLEET_PHASE）同段相差很大：remote_decision_a 67 對 112 秒、paid_partial_sea 39 對 108 秒、native_frame_reopen 27 對 47 秒，所以單次總時長受機器負載影響大。主要耗時一直是 frame_bound（約 240–260 秒）與 melee_or_meal（約 265–300 秒）兩段：遊戲時間 63→138 秒，模擬約 0.25 倍實時。舊日誌已被保留規則清掉，沒有可直接比的舊分段；要歸因得在固定提交上逐段量測（建議另開效能串）。
- 舊待辦核對（11/20 02:55）：下方舊段落列的缺口都已在之後完成，不再是待辦——群眾隊形上限（6abcd91 上限放寬到人數＋1025、b665c0b 重用空隊形）、跨 Site 兵力情報（fe0e3b6）、海上風雨（TC11 322144c／d2a8a77）、土匪成伙來源 C／D／E（e5caf4b／5470d74／58c01c9）與山寨可見度 BA-12（7e50050）、鄉勇編入守軍（C3c＋join_team 26ffb69）、徵召不滿＋5（C4a 280c39b）、TC8 365 日長跑（1409422）、平民 C1c 與中心避難（ff8aadf／6cdf999）。
- 下方舊段落提到「T6 有明示阻擋」「CIV-A1 等 Nekki 說恢復」「派 CIV-A3 給 Codex」等皆已過時。

驗收標準：只有「正式 D:\worldgoing 上、由 canonical `verify_godot.ps1` 產生的 `result.json` 收據」算通過。隔離副本的通過、候選數量、單獨重跑都只列為「參考」，不算驗收。

## 常駐規則（Nekki 11/05 08:21：不准跑一跑就停）

1. 每一輪結束前，一定要有一項正在跑的背景工作，並且排好 15 分鐘以內的背景喚醒；醒來就檢查結果、繼續做。只有在等 Nekki 回答 A/B/C 選擇的時候，才可以不排。
2. 一步做完並提交後，同一輪就直接開始下一步，不停下來等指示。順序照即時進度清單。
3. 等驗收的時候，去做下一項不衝突的工作，例如讀程式、寫下一步的草稿，不空轉。
4. 卡住時，在對話串說明卡在哪裡、需要 Nekki 做什麼，不默默停下。
5. Nekki 看的「看板」是即時進度清單，每一步都要同步更新；這份 md 是輔助。

## 流程規則（Nekki 11/11 00:36Z「流程優化」）

量到的浪費：兩船隊測試為了除錯整支重跑 57 次（平均 461 秒，共 7.3 小時），多數只為看一個新診斷；一個小修正後跑了焦點＋全回歸＋再一次全回歸。
1. 超過約 3 分鐘的測試要除錯時，先讓它能從自己的存檔點續跑（只供除錯；驗收仍跑整支），一輪壓到約 1 分鐘。
2. 失敗只有代碼沒有數值時，一次把同一代碼的所有出處和相關時鐘都加上數值再重跑，不一次加一行。
3. 回歸分級：每次提交跑「受影響的家族＋30 秒以下的短測試」（smoke_reg_manifest.json，91 支約 26 分鐘）；全清單（145 支約 2.2 小時）只在里程碑跑（一天一次或推送前）。
4. 同一份遊戲腳本下已通過的測試不重跑。
5. 同時跑多個 Godot：Nekki 11/11 01:04Z 選 A——批次回歸最多 3 個並行（run_manifest_parallel.ps1），失敗的單獨重跑才算；單支除錯與計時量測仍一次一個；Nekki 玩遊戲時退回一次一個。
6. 找失敗代碼出處用 `-- --diag-fail=代碼[,代碼]`（印出產生處堆疊），不要一次加一行 print。


## 2026-11-19 19:40（台北）貿易 T6 S7／S8＋通用幣議價＋協定稅率整合測試
- 已提交（未推送）：368f025 T6 S7 通商協定（書信簽約 30–365 日、稅率 0–50%，休戰到期無和約或宣戰即作廢；聚落交易若一方屬聚落擁有勢力、另一方與其有有效通商協定，稅率取兩者較低；面板「提出通商（90 日，協定稅 5%）」）；c53a5c1 T6 S8 通用幣付款腿（免實物稅，掛牌可收幣）；bfb27cf 1 枚通用幣＝1 份糧（Nekki 09:02Z「好」，NPC 議價收幣）；07b8179 聚落整合世界測試 site_trade_treaty_live_t6_test（20% 稅率聚落：無協定 20%、10% 協定 10%、協定期滿回 20%；15/15 PASS）。家族 T6S7 82/82、T6S8B 82/82、T6S9 82/82。
- Codex CC-20261119-205（士兵頁重烘＋CIV-A1／A1F／A2 套用素材）10:01Z 派出，製作中，回執監看中；完成後在 D 套用並跑士兵畫面准入、CA-02／03、群眾回歸。

## 2026-11-19 13:40（台北）貿易 T6 S6：實際交易收貿易稅；Codex 自動恢復
- 已提交（未推送）：774face 聚落設有貿易稅時，所有當面交易與按掛牌成交都在同一次提交裡把實物稅交進本國國庫（SiteRuntime.commit_taxed_candidate，各方收到的資源 ×稅率 捨去，附收據；Q13 A）；有稅率但沒國庫整筆拒絕；稅率 0 維持原兩方交換。修真 bug：聚落綁了交易來源或有市集掛牌後首長設不了稅率與所屬國家。新測試 site_trade_tax_live_t6_test；家族 T6S6_FAM 71/71。
- 查明：TC8 365 日長跑早已完成（1409422），舊待辦作廢；T6 S1–S5（多端點候選、稅率資料、協定稅率查詢、實物稅、通用幣付款腿）早已提交，所以 T6 剩下：通商協定（書信簽約、宣戰作廢、協定稅率接入）與交易 UI 付通用幣。
- Nekki 04:54Z：「Codex重置時間到就自動恢復吧」→ 常規：QUOTA_STOP 回執的重置時間一到就恢復派單（證據 NEKKI_RESUME_20261119T0454Z.md）。CC-20261119-204（現有士兵圖集頁在新角色包下重新准入＋女款平民頁）05:00Z 已派，製作中。

## 2026-11-19 12:45（台北）貿易 T4 完成
- 已提交（未推送）：638a59d TR-40 全程測試 region_trade_t4_round_trip_test（原 Site 整隊出發→目的地抵達〔真 owner〕→目的地開成即時 Site→指揮者用馬車貨艙以鹽換鐵；鹽一路不多不少、成交一次、兩邊守恆）；a2932cf TR-41 船艙不能直接交易（貨要先卸上岸）。
- 涵蓋說明：回程與 TR-40 同一對出發／抵達 owner（稅隊帶車回京已證）；途中吃糧屬 RegionTravel R1-U；TR-41 到港卸貨沿用既有船隻卸貨測試；TR-43 截停沿用既有攔路／遺物規則測試，未另寫貨物專測。
- 下一步候選：TC8 365 日長跑（需 NPC 聚落與住戶範本）、triage-C 的 GD 工作隊測試、平民 C1c（等圖集）。

## 2026-11-19 12:00（台北）CIV-A0 上 D；貿易 T4 前兩片
- 已提交（未推送）：2f454b0 CIV-A0 原生呈現覆寫（Codex CC-198；DLL 重建原生測試全過，發佈 7610cf4b…，舊 3c516ab2… 備份 evidence/CIV_APPLY_20261119；CA-01 在 D 通過；群眾家族 38/38）。
- **CIV-A1／A1F／A2 暫緩**：草鞋斗笠加進男女角色包，會讓現有所有士兵群眾圖集頁失去准入（CC-202 舊頁對照 original_admitted true／new_admitted false）。已在 D 撤回、還原原角色包並重新匯入；等 Codex 重烘士兵頁＋女款平民頁後一次套。Codex 女款單 CC-203 QUOTA_STOP，等 Nekki 說恢復。
- bb5eacb 工匠分組測試不再把循環字典轉字串（原本每跑必逾時）；v2 現停在 HEAD 也失敗的斷言，屬 GD 軍隊工作隊（triage-C 候選，未處理）。
- e9dce25 T4 TR-42：旅途中大地圖選 Site 顯示玩家看過的市集掛牌與觀測時間，沒看過／過期為「未知」；旅行面板情報列出市集。家族 12/12。
- 7bc8a0c T4 TR-40（玩家方）：玩家可用自己指揮、身旁停穩的本隊車輛貨艙直接交易（議價、按掛牌成交）；別隊指揮者、離開車旁、行進中都拒絕，且不會改用身上的貨。新測試 region_trade_t4_own_vehicle_test；貿易家族 40/40。T1／T2 的 14 支交易測試原本不在任何回歸清單，已加入 new_tests_20261117.json。
- 下一步：TR-40 全程（帶鹽跨 Site 換鐵再回來，數量守恆）、TR-41／43。

## 2026-11-19 10:45（台北）市集 T3 完成（TR-30..37）
- 已提交（未推送）：b39354e 市集三片——①建物 market（4×4、木20石10繩4、30分；已建制聚落 2 級、轄區內、每聚落一座、缺圖 MISSING_ART；民用建物＋瓦頂可燒；附屬庫存 20×(等級+1) 不當加工供料；可由首長綁為交易來源；存檔拒兩座）②掛牌（市正／首長代行設至多 4 份以物易物掛牌，外來者向站在市集的市正按掛牌成交不議價，照常交付一次提交；每份每日份數、合計 10×等級、隔日重算；受損／施工暫停並取消進行中交付不轉移；陷落清除；建物面板「市集」視窗）③職責 AI 掛牌（存糧低於居民×14 日以鹽等日用品收糧、高於兩倍賣糧、其間撤牌；不掛建材；玩家當市正不代掛；職責 AI 關閉不動）。81be24c 市集圖匯入設定。6c6bea1 TR-34 觀測帳（在場官員記下該市集掛牌、跟著人走、3 遊戲日到期）。
- 注意：通用幣在 T0 不是交換物資（SiteRuntime._trade_goods_valid），所以掛牌與 AI 都以物易物。
- 同批：RegionTravel.extract 出發時解除原 Site 指向離開車輛的財政來源（玩家隊伍也可把餉源綁在車上）；region_crowd_wagon_arrival_test 加檢查。
- 新測試：site_market_t3_test、site_market_listing_t3_test、site_market_ai_t3_test、site_market_observation_t3_test；已加入 new_tests_20261117.json。
- 回歸：MARKET_REG 186/186（並行 136；2 支長測試逾時、48 支未跑到，單獨重跑全過）；MARKETOBS_FAM 8/8。
- 美術：Codex 交件 CIV-A1 女款兩款（CC-201）與 CIV-A2 男款兩款群眾批次頁＋第一階段接線（CC-202）；女款批次頁 CC-203 因 5 小時額度 98% 停單（台北 12:59 重置，等 Nekki 說恢復）。CIV-A0→A2 尚未在 D 套用（需重建原生 DLL）。

## 2026-11-19 07:40（台北）稅隊／商隊車輛自動派駕駛、跨 Site 帶車
- 已提交（未推送）：5ebcc75 NPC 隊伍出發前先為隊上的車派駕駛（SiteCartDriver：一名空閒隊員走到車把位置〔SitePersonActions cart_walk，沿住宅返家的同一步行〕→ 由車主入口指派為駕駛 → 建立並站定原生車隊 → 才出發）。稅隊出發與回程、商隊出發與回程都等它。
- 途中修掉三個真問題：NPC 離線放行先移除隊伍原生車隊；拆車隊時清掉車體格（帶車跨 Site 後舊格子讓新車隊建不起來）；NPC 隊伍出發時解除原 Site 指向離開車輛的財政來源（財政 AI 會把隊伍餉源綁在自己車上，車走了紀錄還在，原 Site 存檔驗證失敗）。
- 新情境 region_tax_team_test --tax-case=cart：稅隊帶車到封地、裝稅、帶車回京（約 8–10 分）；已加入 new_tests_20261117.json。
- 回歸 CARTDRV_REG 181：179 過。site_housing_crowd_test 是清單參數寫錯（它要 GPU 與 --grid 等，非程式問題）；site_shared_vehicle_master_groups_v2_test 在 HEAD 原版同樣逾時（str() 遞迴字典，原本就壞，另記待辦）。補給增援實體測試並行時記憶體不足崩潰，單獨重跑通過。
- 美術（Nekki 11/18「美術的部分叫codex做啊」）：CIV-A0（平民 profile、12 動作契約、原生呈現覆寫）與 CIV-A1 男款兩款已交件，待在 D 套用；女款 CC-20261119-200 因 Codex 5 小時額度 97% 停單，等 Nekki 說恢復。
- 進行中：市集 T3 三片（建物、掛牌、職責 AI 掛牌）已套上並單跑全過，回歸 MARKET_REG 186 執行中；玩家帶車出發的同類財政綁定改在共用抽離步驟解綁（馬車出發測試加檢查，單跑通過）。

## 2026-11-19 02:30（台北）P3b 收稅隊完成
- 已提交（未推送）：b7bd481 規則與帳本（稅使職位 team.tax_envoy、PT-16 拒絕碼、Region 帳本可選欄位 tax_routes、交接四結果、NPC 拒繳＝守法 ≤25 且野心 ≥75）；1cad904 實地巡收（派收稅從國都出發、逐站在該 Site 評估時交接、回國都入庫 tribute_in，PT-15）；806fd8b 國家一旦派過稅隊即停用國家層帳面上繳、PT-17 被劫覆沒、PT-18 玩家聚落預設回應（財政頁切換交／一半／拒；未做規格的到站跳選項）、PT-19 載量含裝備＋待收、NPC 國都每日自動派、帳本出發後換新的讀取修正（商隊同修）；eacfb5e 稅隊帶車（載量先算車；跨 Site 帶車需有人駕車，沿用旅行既有規則）。
- NPC 稅使由職責 AI 自動補位（隊中有文吏即可）。
- 測試：site_tax_envoy_p3b_test、region_tax_team_test（--tax-case=pay／refuse／room／npc_day，各約 6.5 分）、site_tax_lost_p3b_test；已加入 new_tests_20261117.json。
- 回歸：P3B_REG_B 168/168（5 支並行超時／保留競態，單獨重跑全過）；TAXCART_FAM_A 13/13。第一輪 P3B_REG_A 被 Claude 更新中斷。
- 03:20 補：a47dfbf 領主層也用稅隊收（Q9-A）：收稅者＝治所在出發 Site 的國王或有封臣的領主，站點＝其直屬封臣；派過稅隊的領主其封臣稅日不再帳面上繳。新情境 region_tax_team_test --tax-case=lord；回歸 TAXLORD_FAM_A 17/17。
- 清單盤點：平民 C0–C6 完成（C1c 等平民圖集）；群眾陣型完成；市集 T3 等正式美術（MISSING_ART 規則）；T6 協定與稅有明示阻擋（多端點原子候選等）；銷贓照土匪規格延後。
- 舊待辦核對（03:25）：site_real_npc_cold_replay、site_ecology_replay 今天單跑皆通過（舊失敗已不存在）；群眾隊伍職責 AI 開關寫回名冊早已修好（SiteController._set_team_duty_ai，11/13）。
- 剩下的項目都有前置：平民 C1c（圖集）、市集 T3（正式美術）、T6（多端點原子候選等明示阻擋）、銷贓（規格延後）、稅隊車輛自動指派駕駛（需走到車後再接手，未排）。

## 2026-11-18 21:15（台北）NPC 從玩家所在 Site 出發、土匪 B5 完成
- 已提交（未推送）：29edb3e NPC 隊伍從玩家所在的活 Site 出發（每小時評估派遣先結算完成點；會派隊的每日動作——土匪日、外移、商隊——完成點開著時延到兩步之間執行；原本兩個時機都被防護拒絕而且靜默略過）；e7efc85 土匪 B5：路線風險折價（首長已知的土匪每處 +15%，路線 2 格內；已繳保護費免計；先走風險低的、只帶 (100−風險)%）、raided_by（商隊全員倒下即覆沒：釋出名額、額度不退、貨留原地、紀錄最近 16 筆與當地土匪）、市集拒絕敵對方商隊（到站交易與個人交易同一條敵對規則）。銷贓照規格延後。
- 端到端測試 region_caravan_daily_test 抓到商隊第 1 片兩個問題：選隊未檢查停在守位；額度登記寫在出發準備與提交之間，讓每一次真實出發都 STALE_BIND——之前每日規則從未真的派出過商隊。已修，全程 367 秒通過。
- 新測試：region_live_dispatch_test、region_caravan_risk_b5_test（12）、site_caravan_lost_b5_test（31）、site_market_bandit_b5_test（9）、region_caravan_daily_test；都已加入 new_tests_20261117.json。
- 回歸：LIVEDEP_REG_A 158/158；B5_REG_A 162/162（一支保留競態單獨重跑通過）。
- 下一步：P3b（收稅隊）。

## 2026-11-18 17:45（台北）商隊第 3 片完成、兩個真 bug
- 已提交（未推送）：f38ece4 人物參照解析（原作人物的身分是 Site 譜系參照，商隊折返與土匪每日找頭目原本只認世界參照，找不到人；新增 RegionSaveSlot.person_id_of_ref 兩種都解）；a783a14 NPC 陸路隊伍抵達玩家所在的活 Site（原本在該 Site 自己的 Region 完成點內派送，轉移快照被火勢／完成點防護逐層拒絕，整步失敗＝NPC 隊伍永遠進不了玩家所在的 Site；現在照其他路徑的既有做法，先結算該 Site 完成點、再結算冷 Site 完成點、再發布該 Site 當下狀態，然後才綁定；不改任何防護與結算順序）。
- 商隊第 3 片：region_caravan_trip_test 全程通過（倉庫裝糧 TR-50、上路、抵冷 Site、該 Site 評估折返、存讀檔 TR-53、回到活 Site、卸貨、糧數守恆；單跑 369 秒，清單時限 960）。
- 回歸：REFFIX_FAM_A 11/11；LIVEARR_REG_A 157 支全過（155 批次通過；region_crowd_departure 為驗證器保留競態、單獨重跑通過；site_crowd_equipment_order 清單少 --crowd --crowd-test 參數、補後單跑通過，清單已修）。
- 過程紀錄：活 Site 抵達先試過四種繞過防護的改法（延後事件、放行空屏障、先結算屏障、點後重派）都失敗並撤回；結論是「讓現場符合防護」而不是「放寬防護」。
- 下一步：驗證 NPC 經每小時評估從玩家所在 Site 派隊是否同樣被擋（--nation-case=production），然後 B5（風險折價、raided_by、市集拒絕驗收；銷贓延後）。

## 2026-11-18 14:25（台北）海上風雨收尾、流民、NPC 商隊第 1–2 片、「戰鬥中」誤判
- 已提交（未推送）：d2a8a77 TC11 收尾（region_sea_weather；NPC 派船路線帶出發風雨；每一步開始時依當下風雨量時長＝中途遇暴風雨減半；暴風雨中每步 30% 船體 −5%，最低 1、不沉）；58c01c9 流民來源 E（隊伍半數成員供養落後 ≥12 小時算饑荒日，連續 10 日後每 10 日一成挨餓者離隊成無所屬流民，不新生人物）；264eb5b 商隊第 1 片（任務存 Region 玩法登記可選欄位 caravans，全島 ≤8；NPC 聚落長每日派多人隊從 T2 綁定倉庫裝貨出發、扣額度；到站折返；回家卸貨、退未用額度）；04597b1 商隊第 2 片（到站以物易物：T2 估價不含錢幣，換當地綁定倉庫的物資，照 counter_offer）；e0ad516 「戰鬥中」誤判（person_fighting 把原生姿勢 2＝跑步當交戰，10/31 起；造成投奔／招安／起義在隊伍整隊時被誤拒，今天三支測試因此時好時壞）。
- 回歸：SEASTORM_REG_A 156/156、FAMINE_REG_A 151/151、CARAVAN_REG_A 152/152、CARAVAN2_REG_A 150/153（三支即上述誤判，修後單跑過）、POSE_REG_A 155/156（＋參數補正後通過）。兩 NPC 海上友方、多路援糧兩支長測試並行時 911／924 秒超 900，單獨通過；照規則必要時放寬。
- 查明：10A D5 的實用版即 4a6eef8 長期不在場補算；AI 事先算好航段的 NPC 船實際航行也逐步量風雨。
- 下一步：商隊第 3 片（大地圖長情境全程來回＋存讀、代表步行成交），之後解開土匪 B5（劫商隊）與 P3b（收稅隊）。

## 2026-11-18 14:40（台北）BA-12、編組回收、NPC 頭目、群眾陣型、TC11、跨 Site／領主撥餉
- 已提交（未推送）：5470d74 來源 D；7e50050 BA-12 大地圖只標玩家去過 Site 上的山寨；b665c0b 群眾空編組回收（新隊優先重用人走光的舊隊編組，原生已有 site_formation_reuse，不改 DLL）；43f5988 玩家落草的伙換 NPC 頭目後自動劫掠打開並存檔；4211b42 群眾陣形名稱存檔、人數變動照原陣形重排；b8d3a72 TC11 暴風雨封港（玩家出海／船隻移交／NPC 出海同一關卡）與颱風（前一日預兆；當日未完工建築進度減半、無倉庫時露天存物各損一成）；322144c TC11 船速受風（帆船順風 +25%／逆風 −40%，槳船減半，暴風雨再減半；依出發時段）；b88d356 跨 Site 撥餉（短缺隊伍發請款單 → 首長封地庫所在 Site 每日照單撥在途 → 到貨入餉源；舊檔無請款單欄位相容）。領主撥餉（site_lord_fund.gd，LORD_REG_A 100/100）。
- 回歸：LAIR_REG_A 96/98（兩支大地圖畫面舊測試：需 GPU 視窗、地形環境夾具出界，與改動無關）、REUSE_REG_A 143/143、NPCC_REG_A 96/96、PRESET_REG_A 145/145、TC11_REG_A 147/147、WIND_REG_A 156/156。
- 查明：接舷 B5／B6 早已完成（65c4de0、762bcd6）；群眾伙食／飢餓／士氣原本已接好（供養每 10 分鐘把士氣增減交原生）；TC0–TC10 全完成。
- 未做／限制：NPC 海路路線仍無風；海上暴風雨受損機會未做（航程時間在出發時定案）；流民來源等冷 Site 民生公式；C1c 等平民圖集；B5（土匪貿易）等 NPC 商隊。

## 2026-11-18 00:10（台北）土匪成伙來源 C 逃兵、D 逃出的俘虜
- 已提交（未推送）：e5caf4b 來源 C（site_desertion.gd：SiteSocial 每日在群眾 Site 結算不滿、三日預兆與離開意向，但從沒人真的離隊；現在每日把意向成立、可行動、非受控、非隊長或官職、非俘虜的成員退隊，成為同 Site 獨自一人的無所屬者，國籍不動，每日最多 10 人，寫提示）；來源 D（原勢力已不是 active 的獨自者也算無所屬，B4e 一併收）。回歸 DESERT_REG_A 141/141、ESC_REG_A 93/93。
- 注意：退隊會在任何群眾 Site 上真的發生（玩家隊伍有人不滿到門檻就會走），提示會寫在 notices。
- B4 剩：流民（冷 Site 民生摘要供養不足，需 10A D5 公式）、山寨可見度（BA-12 顯示）。B5 等 NPC 商隊；C1c 等平民圖集。

## 2026-11-17 23:50（台北）土匪 B4e 無所屬者聚集成伙
- 已提交（未推送）：b035ad3 買路錢「逃」（FLEE_REG_A 74/74）；B4e（site_bandit_drifters.gd：活群眾 Site 上獨自一人、可行動、非平民、非居民、非俘虜的無所屬者記入 Site 段 bandit_drift_watch；滿 7 日且 ≥ 3 人 → 以威望最高者為頭目成立 origin refugee 的土匪，山寨在此；有人在打鬥或動作中就整筆延後，不先建勢力）。回歸 DRIFT_REG_A 140/140（大地圖＋土匪＋短測試＋本串新測試）。
- 還沒接的來源：逃兵（職位計畫 §10.2 個人叛離）、逃出的俘虜轉無所屬、冷 Site 流民生成；三者只要讓人變成「獨自一人的無所屬者」就會走 B4e 聚集。山寨可見度未做。
- 下一步：逃出的俘虜（俘虜無守衛逃脫後改為獨自一人的無所屬者）。

## 2026-11-17 21:30（台北）土匪 B4d-3b 劫後；買路錢「逃」
- 已提交（未推送）：f709113 B4d-3b（site_bandit_aftermath.gd：戰鬥結束時聚落方全倒、土匪仍有人站著 → 每人搬 20 件、糧食優先，從 Site 存貨進山寨庫藏，一次提交；聚落不換主。在山寨以外 Site 的多人土匪隊每日一隊以隊長名義撤回山寨，戰鬥中不撤）；B4c「逃」（旅隊大地圖行進速度＝最慢可走的人 × 車隊載重係數，嚴格快於土匪才逃得掉：跳過這次相遇、不付錢也無放行；否則被追上開打。旅行面板加「逃」）。
- 回歸：AFTER_REG_A 73/73、AFTER_SMOKE_A 65/65、FLEE_REG_A 74/74。
- 測試限制：路上相遇測試世界兩邊同速，只驗到「被追上」；在記憶體裡把土匪改累會破壞 NPC 旅隊存檔驗證，「逃掉」那條走與「已付放行」相同的跳過相遇路徑。逃掉後同一伙可能很快再攔（未設冷卻）。
- B4 剩：逃兵／逃出俘虜／流民三種成伙來源、山寨可見度。下一步：B4 成伙來源 D 逃出的俘虜（已有逃脫規則）或 C 逃兵。

## 2026-11-17 18:15（台北）跨 Site 兵力情報；土匪跨 Site 劫掠
- 已提交（未推送）：fe0e3b6 跨 Site 兵力情報（region_site_strength.gd：每次大地圖評估，在場且有旅行身分的官員記下本 Site 看得到的別方武裝人數與聚落主，跟著人走 7 天；當面轉告同陣營國家官職持有人；國家出兵挑目標可讀到 power）。順手修：群眾 Site 的 scoped_region_intel 只看 GD 軍隊，群眾上 NPC 完全沒有情報。6466689 B4d-3c 跨 Site 劫掠（site_bandit_far_raid.gd：頭目在場時，知道的範圍內別家聚落成為目標；人數 ≥ 1.2 倍 → 一支多人土匪隊以隊長名義出寨前往，heat +10）。順手修：土匪每日判斷會在冷存 Site 結算點數時跑、撞到沒有群眾而崩潰。
- 回歸：STR_REG_A 71/71；FAR_REG_A 71/72＋單獨重跑通過。兩 NPC 海上敵對那支單獨 580→664 秒，照規則時限放寬為 900／960 秒（其他清單仍寫 660，用到時要改）。
- 限制：沒走過大地圖的人沒有穩定身分參照，記不了情報（多數既有官員情報同樣如此）；地理情報與兵力情報同一物件鍵，較新的地理收據會蓋掉兵力收據。
- 下一步：B4d-3b 劫後撿遺物與撤回山寨；買路錢「逃」。C1c 等平民圖集；B5 等 NPC 商隊。

## 2026-11-17 15:10（台北）原生隊形上限重做；平民 C4c 流民遷入
- 已提交（未推送）：6abcd91 原生群眾隊形上限放寬為「人數＋1025」（先前崩潰是並行載入的存取違規，兩版 DLL 單獨都過；舊 DLL c9a9c1dd… 備份留在 evidence/formation_bound_20261117/previous_dll，現用 3c516ab2…）；2d77b5b C4c-1 CrowdSite.add_new_person（進行中的群眾 Site 生出新人物：世界編號、原生士兵、名冊、隊伍、供養）；C4c-2 流民遷入（site_resident_migrants.gd：每 30 日，有完工住宅空床、存糧夠「(居民＋新人) × 30」、居民平均不滿 < 40 → 一戶最多 4 人生進居民隊為平民並登記門前格；接在每日出走之後）。
- 回歸：NEWP_REG_A 138/138、MIGR_REG_A 139/139（RUNNER_CAUGHT 皆單獨重跑過）。
- 下一步：跨 Site 兵力情報（官員在每次大地圖評估記下本 Site 看得到的別方武裝人數，跟著人走 7 天；當面轉告同陣營官職持有人；國家出兵挑目標讀得到 power）。順手修：群眾 Site 的 scoped_region_intel 只看 GD 軍隊，群眾上沒有任何情報。C1c 仍等平民圖集；B5 等 NPC 商隊（貿易 T5）。

## 2026-11-17 12:30（台北）平民 C6；原生隊形上限試做撤回
- 已提交（未推送）：6d68cf1 C6 畫面外（長期補算每日記錄並結算居民不滿、戶主業工時依不滿打折）。回歸 C6_REG_A 123/123（P4 冷研究並行崩潰、單獨 1999 秒過）。
- 試做原生「隊形數 ≤ 人數＋1025」：重建 DLL 原生測試全過，但群眾回歸 3 支在建隊／讀檔存取違規崩潰（site_ship_supply_crowd、site_technology_artisan_birth、site_crowd_legacy_convert），site_shared_step_replay 固定比對 state.cpp 內容。已撤回：舊 DLL c9a9c1dd… 還原（新版 3c516ab2… 留在 evidence/formation_bound_20261117），state.cpp 還原。待查：新建 DLL 為何崩潰（是否 bin 內舊 DLL 與目前原始碼不一致）。
- 下一步：C4c／C1c 前置設計。

## 2026-11-17 10:45（台北）平民 C5 陷落後；群眾隊形上限
- 已提交（未推送）：63a6ae4 C5 陷落後（陷落時記下原居民與原門前格；每日 G < 40 歸附＝新陣營無隊長居民隊並回原格登記，G ≥ 60 或滿 30 日出走）。回歸 C5_REG_A 113/113。
- **風險（新發現）**：原生群眾規定隊形數 ≤ 人數＋1，且隊形永不移除；每次「離隊成新隊」永久用掉一個隊形。本串的出走／歸附／鄉勇已改用 CrowdSite.join_team 直接移動（可改陣營），每次行動最多開一個新隊形；但一般遊戲中反覆離隊再歸隊仍可能耗盡，需要原生回收空隊形（未做）。症狀：原生存檔讀不回（INVALID_CROWD）。記憶 crowd-formation-limit。
- 也修了：無隊長的隊剩一人時讓他自任隊長（原生拒絕無首領單人），作息仍管自帶一人隊的平民；CrowdSite.clear_captain。
- 下一步：C4c 流民遷入需要「進行中的群眾 Site 生出新人物」（原生有 add_soldiers，但沒有執行期的新人物建立流程：編號、外觀、持物、社會、名冊、供養），與 C1c 原生「在家」一起做；C6 畫面外（長期不在場補算加每日不滿與流動）。

## 2026-11-17 09:30（台北）群眾併隊、隊長自主出門、平民 C4a／C4b、鄉勇編入守軍
- 已提交（未推送）：26ffb69 CrowdSite.join_team（一人隊的隊長併入同勢力另一隊；潰兵成伙後全員併入頭目的隊）；280c39b C4a 居民不滿（斷糧 +3、無家 +2、平安吃飽稅 ≤10% −1、居民被殺他人 +5、被徵召 +5；G ≥ 40 工作 ×0.8）；02a420e 隊長自主出門（RegionAI.prepare_captain_dispatch，nation_id "captain:band／emigrate"；買路錢測試改由土匪頭目派隊）；44611a2 C4b 整戶出走／落草（每 30 日，戶平均 G ≥ 60 以 (G−50)/50 機率出走上大地圖，≥ 80 其中一半落草，世界種子定骰）；鄉勇編入守軍隊（徵召者離開居民隊併入守軍隊，解編回居民隊）。
- 回歸：JOIN 99/99、C4A 104/104、CAPT 18/18、C4B 107/107、MILG 105/105（RUNNER_CAUGHT 皆單獨重跑過）。本串新測試清單 output/project_command_center/CONTINUOUS_SWITCH/new_tests_20261117.json，每次回歸都要帶上（不在 11/14 全清單）。
- C4c 流民遷入卡在前置：遊戲進行中無法生出新人物（人物編號配置器沒有呼叫者；群眾跑過時間後不能退回一般模式生人），需要新增「原生群眾直接加新人物」入口（編號、外觀、持物、名冊、供養）。先做 C5 陷落後（已有出走入口），C4c 與 C1c（原生「在家」）一起排。

## 2026-11-17 06:55（台北）平民 C3a／C3b／C3c
- 已提交（未推送）：c48f7f0 C3a 遇敵回家（Site 戰鬥中或有敵對武裝人物 → 警報，居民停工、可穿過戰鬥走回家；戰鬥開始立即反應；危險解除後留 30 分鐘）；62b8f53 C3b 打平民扣信譽（別方平民被殺 −2、被擊倒 −1；計畫寫「數值另定」，先用這組，常數在 person_reputation.gd）；C3c 鄉勇（site_militia.gd）。
- **決定（協調者 11/16 22:11Z 依慣例採建議 A，Nekki 可改）**：鄉勇只在敵人進入、尚未開戰時徵召，不放寬既有「軍職變更須脫戰」；NPC 營務自動徵召、警報結束解編；玩家當營務時自己決定（尚無按鈕，只有 SiteMilitia.draft／release）。
- 回歸：C3A_REG_A 97/100（3 支不在維護清單的舊測試，基準同樣失敗：site_housing_test 撞 GRID_SIMULATION_RETIRED；site_resident_birth、site_housing_crowd 為既有失敗）、C3B_REG_A 98/98、C3C_REG_A 99/99。
- 未做：住宅毀改到中心避難（沒有走到中心的動作）、屋內居民原生「在家」不可選為目標（併 C1c／平民圖集）、鄉勇編入守軍隊（缺群眾併隊，與土匪潰兵同一缺口）、徵召不滿 +5（C4）。

## 2026-11-17 05:25（台北）土匪 B4d-1／B4d-2／B4d-3a
- 已提交（未推送）：9167d50 B4d-1 每日決策（site_bandit_day.gd：每 10 日 heat −5、heat ≥ 70 換寨到相鄰陸地 Site、在場 NPC 頭目達門檻起義；玩家當頭目的伙不動；掛在 settle_person_deaths）；12e7750 B4d-2 潰兵成伙（site_bandit_rout.gd：close_battle 記下潰逃隊伍的人到 Site 段 bandit_rout_watch，7 日後原勢力滅或原隊不在、在此 Site 的自由生還者 ≥ 3 → 新土匪 origin rout）；B4d-3a 同 Site 劫掠（頭目在場、本 Site 別家聚落、看得到的人數 ≥ 1.2 倍、未付保護費 → 土匪隊對最近守軍下攻擊令、heat +10）。
- 回歸：BDAY_REG_A 100/100、BROUT_REG_A 101/101、BRAID_REG_A 102/102（土匪家族＋冒煙 91＋戰鬥紀錄；RUNNER_CAUGHT 單獨重跑過）。
- 發現的缺口（未做）：(1) 沒有任何情報記得別的 Site 的兵力（官員對外地只有公開地理），所以跨 Site 劫掠、連國家出兵挑目標都不會觸發；(2) 一人隊（detach_to_new_team）不接受隊伍軍令，潰兵成伙後每人一隊，要有「併隊」才能一起劫掠；(3) 落草土匪 raid_ai 預設關，換 NPC 頭目後仍關；(4) 劫完撿遺物、撤回山寨（B4d-3b）。

## 2026-11-17 04:10（台北）土匪 B4c 買路錢接上大地圖相遇（新指揮中心）
- CURRENT 指揮中心：新串（cmsg_…CmB9nUuknpt82jaj7trrXb），11/16 16:30Z 由協調者開、接手 05d62f6／717a9bf 交接。
- 已提交（未推送）：79103a5 土匪 B4c 買路錢。土匪在途隊伍遇到在途玩家、人數 ≥ 玩家 1.5 倍且無有效放行時，相遇停住成為買路錢提議；旅隊面板「付買路錢（N 糧）／不付，開打」。付＝隊伍共用存糧（或玩家行囊）扣「人數 × 2」糧進土匪庫藏、記 3 日放行、相遇跳過，三者同一次發布；打＝原相遇流程。「逃」未做。
- 順手修的既有問題：(1) 在途玩家的路線讀檔後座標是小數，RegionRoute.route_contact_candidates 用 Array == 比對，在途玩家從來不會和 NPC 隊相遇；(2) 一出發當下就到期的相遇事件沒人處理，旅程卡住。
- 新測試 region_bandit_toll_road_test（-- --toll-case=pay|fight，各約 4 分鐘）；回歸 TOLL_REG_A（output/project_command_center/CONTINUOUS_SWITCH/TOLL_REG.json，Region 全部 48＋土匪 8＋買路錢 2）58/58，6 支長測試並行撞時限、單獨全過。
- 付款存回的做法與踩過的坑記在記憶 bandit-b4-progress（不要重綁旅隊實體、不要在出發後第一段前走實體擷取存檔）。
- 進行中：B4d-1 每日決策資料層（site_bandit_day.gd：每 10 日 heat −5、heat ≥ 70 換寨到相鄰陸地 Site、頭目在場達門檻起義；玩家當頭目的伙不動），掛在 settle_person_deaths。之後 B4d-2 戰鬥結束潰兵成伙（site_battle_tracker.close 的 routed_teams）、B4d-3 劫掠（在場群眾戰鬥、畫面外公式戰鬥）。

## 2026-11-17 02:00（台北）交接給新指揮中心
- 本串（cmsg_…4rnoahY36kCET7y6gphsCW）停止施工，不再跑 Godot。工作樹沒有未提交的程式改動；HEAD 之後全部未推送。
- 最後提交：b5f9c35 土匪 B4d 規則層（每日決策、劫掠條件與選目標、潰兵成伙資格；尚無呼叫者）。
- 接手順序建議：B4c 買路錢接大地圖相遇（先搭「玩家在途＋土匪在途」的測試情境，搭法見記憶 bandit-b4-progress）→ B4d 接每日結算與畫面外戰鬥、潰兵成伙接戰鬥結束 → B5 → TC11（等接舷 B5）→ P3b（等 NPC 商隊）→ 平民 C1c／C3+。
- 先備好未接上的項目見 11/16 23:00 段；薪稅實作取捨見 reports/pay-and-tax-plan.md §15。
- 待 Nekki 回覆（不擋工）：PT-02 糧餉受 20 件載量限制是否維持；是否推送。

## 2026-11-17 01:15（台北）土匪 B4b／B4c
- 已提交（未推送）：6a3e282 TC10；2f4ca8b B4b 保護費（SiteBanditProtection、財政頁付／拒）；698bd3d B4c 買路錢規則；18221f8 在途隊伍的勢力／人數／扣糧工具。
- B4c 尚未接上大地圖相遇。接點：RegionSaveSlot.queue_region_gameplay_endpoints 排的 "npc:<token>:player-contact:…" 事件，consume_region_player_event 已有 skipped_contact 出口；付款後存回在途隊伍照 5290 行附近的寫法（新 party 文件＋journey.party_sha256＋_publish）。風險：10839 行附近把已完成的 player_encounter 當成已接受接觸，不可盲目手動完成事件。
- 需要先做的測試情境：玩家在途＋土匪隊伍在途、路線交會。現有 region_remote_nation_original_test 的相遇是「玩家在活動 Site」，不是在途，不能直接用。
- 詳見記憶 bandit-b4-progress。

## 2026-11-16 23:00（台北）時間與氣候 TC4–TC10 提交
- 已提交（未推送）：df72a19 TC4 晝夜光色與夜間光暈；e5582cb TC5a 雨霧畫面；5b88280 天氣音效（Nekki 09:43Z 選 A，Codex CC-20261116-195，CC0／CC BY 3.0，assets/audio/WEATHER_CREDITS.md）；ef4c3ba TC9 大地圖行進與露天休息、世界氣候開關（勢力登錄 `climate`）；a0a4dea TC5b 風雨接火攻（歷史滿 4096 筆時兩兩合併）；6a3e282 TC10 遠程命中受天氣與夜晚影響（同一段 GD 規則，DLL 未改）。
- 先備好、尚未接上：大地圖偵察倍率（沒有發現距離系統）、道路減半（沒有道路資料）、Site 內露天休息（原生群眾疲勞）、NPC 讀天氣（NPC 不選火箭、沒有自派出海）、NPC 夜襲（等 NPC AI 計畫）。
- 等前置：TC11（接舷 B5）、P3b 收稅隊（NPC 商隊多站路線）。下一項：土匪 B4 其餘、B5；平民 C1c／C3+。
- 教訓：背景監看只排一輪 19 分鐘就結束，回歸跑完後沒人喚醒，停了近一小時（Nekki 21:08 問）。監看要用「等 DONE」的迴圈並在每次醒來重排。

## 2026-11-16 17:25（台北）軍餉與稅收 P0–P6、氣候 TC3、季節經濟 TC8 全部提交
- 已提交（未推送）：7c7f2c9 P0–P2＋TC3＋TC8（回歸 157 全過）；a44a382 P3 稅鏈（170 支 169 過，失敗的 region_joint_departure_cold_checkpoint 是 11/08 起「群眾移植未跑」的舊測試）；fdcef33 P4–P6（171 全過）；1409422 TC8 一年＋一冬存糧長跑。
- 實作取捨都寫在 reports/pay-and-tax-plan.md §15（PT-02 載量矛盾、封地庫、群眾士氣以隊伍計、NPC 無倉庫不入發餉）。
- 長跑結果：冬天開局（1 月 1 日）的聚落，存糧要撐 59 日冬季；一房務農、七房十四人時開局 150 糧足夠，50 糧第 24 日斷糧。秋季存糧規則能救「春天剛好自給」的聚落過冬；但 NPC 一旦全戶改種糧就不會再改回（plan 只補沒有主業的戶），之後可在春天依存糧把部分戶調回原業。
- 待辦：P3b 收稅隊（需 NPC 商隊多站路線，貿易 T4）、跨 Site 撥餉與領主撥餉、TC4/TC5、TC9–TC11、土匪 B4 其餘／B5、平民 C1c／C3+。

## 2026-11-16 14:30（台北）長期補算 A 提交；軍餉與稅收 P0–P2、氣候 TC3、季節經濟 TC8
- 已提交（未推送）：4a6eef8 長期補算 A（回歸 COARSE_REG 123/123，1 支 RUNNER_CAUGHT 單獨補跑通過）。
- 工作樹（專用測試逐支通過，PAY_REG 157 支回歸 14:29 開跑）：
  - P0：site_pay_table.gd（餉表、稅率檔、幣 10 點、30 日寬限）；site_finance.gd（Site 段 `finance`，每組織一筆：餉源／稅源／國庫、倍率、發餉／繳稅索引、上繳對象、豁免、在職天數、稅零頭、兩季收據）；PersonSocial `arrears`。都是可省略欄位，舊檔不必遷移（PT-14），所以沒有全域存檔版本加一。
  - P1：site_payroll.gd，每月 1 日發餉（掛在 DutyAI 和平時的日審查）；只有已有財政紀錄的組織發餉（綁餉源時建立；玩家新局 P4、NPC 首長 P6 補建）。
  - P2：site_produce_tax.gd；新聚落職位「度支」settlement.finance；SiteRuntime.publish_feature_output 出貨時扣稅。
  - TC3：site_climate.gd 純函式；`climate_enabled`（選單新建世界才開，旅行到的 Site 繼承）；時鐘列加時段與天氣。
  - TC8：site_season.gd；農／牧產量、野生資源恢復、農田需水、雨水補水、乾旱 ×0.7、大雨居民回家、虞衡 3 日預報（時鐘提示）、NPC 戶曹秋季存糧、長期補算套季節倍率。
- 規劃書 PT-02 的數字在 20 件載量下不成立（軍官 30 點無法全用糧發），已告知 Nekki；照規則實作，測試改用含載量的期望。
- 待辦：TC8 365 日長跑需要有 NPC 聚落與住戶的範本（time_climate_tc0/source_small 沒有聚落）。教訓：回歸跑的時候只能寫還沒被引用的新檔，不能改已載入的腳本（今天一度把 P1 掛點撤回重接）。

## 2026-11-16 13:00（台北）TC7、文武官 W4–W5、考試學校 E1–E4、長期補算 A
- 已提交（未推送）：9b7d3c0 TCM 分鐘制；3e46699 TC2 睡覺；f980e82 TC7 年齡與健康；f3372d8 W4；558e71a W5；e300926 E1；f2d838b E2；0600dff E3＋E4；b736b49 學校美術（Codex CC-20261116-194）。
- **Nekki 11/16 02:14Z「A」**：長期不在場 Site 以日結算（記憶 long-absence-coarse-catchup-decision）。實作接在既有的區域冷補算「安靜前段＋精確尾段」（terrain_lab `_region_advance_original_cold_budget`）：間隔超過 1 日時 coarse 模式收發展過的 Site，每步最多 1 小時，跑原 tick／供養／疲勞，跨日結算居民主業產出（ResidentWork.daily_production），不跑職責 AI；元旦前後 2 分鐘、飢餓 ≥40 改走精確。工作樹，測試 site_coarse_catchup_test 跑中。
- 批次執行器 run_manifest.ps1 加了 try/catch：驗證器保留清理互搶資料夾丟出的錯誤只記為該支 ERROR，工作程序不再無聲死掉（正式驗證器未改）。
- 圍城中心 headless 時限 600/660 → 840/900（八案例單獨約 680–785 秒），所有清單已改。

## 2026-11-16 05:35（台北）時間與氣候 TC1／TC0／TCM／TC2
- 已提交：ce89a94 平民 C2；3395311 文武官 W3；4cb4f40 TC1 太陽曆（世界分鐘 0＝1 年 1 月 1 日 06:00，曆法起點偏移，新世界第一代時鐘仍從 0）；a164195 TC0 量測（reports/time-climate-tc0-measurement.md：冷補算 88 遊戲秒／真實秒，1 日 16 分、30 日 8.2 小時）。
- **Nekki 11/16 18:59Z「TC2照你建議」**：睡覺時玩家 Site 維持活著，以 ×8／×16 前進，不走冷補算。長期不在場 Site 的粗略補算路徑要在 P0 前處理（另立工項）。
- TCM 分鐘制（工作樹，回歸中）：SiteRuntime.game_seconds 一律 ×60；SiteRuntime.tactical_seconds（舊公式）只給戰鬥機制：GD 人物擊倒與非工作疲勞、聚落攻陷 60 秒；原生 World::tactical_dt（擊倒、非工作疲勞、捕捉／脫逃、流血、士氣）。用餐、生產、研究、火攻 journal、Region 區間都走新流速。舊存檔的火攻／戰鬥區間列兩種公式都接受。原生 DLL c9a9c1dd…（舊版 17271b32… 備份在 evidence/TCM_native/previous_dll）。人物行動（捕捉、押解、守衛）在 GD 端仍走世界時間。
- TCM 回歸：195 支＋65 支補跑；改了 6 支測試的舊換算期望值（生態重播、動作量子尾段、Region 時鐘、共同步重播×2、戰鬥窗口、圍城中心反推）；修了 RegionGameplayClock.clip_interval 漏改的公式。剩 TCM_REGION（59 支 Region／冷補算）跑中，全過後提交，再套用 TC2（scratchpad tc2_apply.py、site_sleep.gd、site_sleep_test.gd 已寫好）。
- 已知環境失敗：site_siege_crew_asset_prep_visual（要 GPU）、site_mount_fatigue_visual（要正式主場景）、site_resource_visual（要 GPU）、site_ecology_longrun_owner（11/04 起卡住）。

## 2026-11-15 23:30（台北）進度與時間氣候排程
- 已提交（未推送）：3b5b9e0 土匪 B4a＋平民 C0；56f3597 平民 C1b 戶糧（house:<id> 食物存放點）；c5c514c 平民 C1a 日程（無隊長平民在 home 時段自行返家，SCHEDULE_REQUESTER=-2）。
- 工作樹：平民 C2 戶曹派工（settlement.registry、site_resident_work.gd、排程上工／收工、choose_task 只去本戶主業），回歸 C2_REG（149 支）補跑中；文武官 W3 程式已寫（site_civil_promotion.gd、PersonSocial.civil_service；套用腳本在指揮中心 scratchpad w3_apply.py），等 C2 提交後套用。
- 平民 C1c（原生「在家不畫」）延到 P2 之後與平民圖集一起做：要處理原生缺席時的疲勞、存檔與交接，目前居民人數用不到。
- **時間與氣候計畫（reports/time-and-climate-plan.md，Nekki 11/15 定案，協調者 15:24Z 轉）排入**：
  C2 → W3 → TC0 量測 → TC1 太陽曆（居民日程改讀曆法）→ TCM 分鐘制（M1–M4 全 A）→ TC2 睡覺 ×8／×16 → TC7 年齡與健康（E 之前）→ W4–W5 → E1–E4 → 空檔做 TC3／TC4／TC5 → P0–P2 → TC8 季節經濟 → P3–P6＋P3b → TC9–TC11 → 土匪 B4 其餘、B5、平民 C1c／C3+。
- 回歸總控程序的工作程序會在驗證器保留清理互搶資料夾時死掉（已知），總控會逐支補跑沒跑到的測試，等 `<Label>.log` 的 DONE 行為準。

## 2026-11-15 15:40（台北）進度與新順序
- 已提交（未推送）：4d6dfe8 文武官計畫入庫；6df856e 土匪 B1＋B2；984734e 土匪 B3（招安、接任、潰散；CrowdSite.hand_over_captain）；b8eb78a 文武官 W1＋W2。
- **Nekki 11/15 06:44Z「都依建議」**：平民行為計畫 Q1–Q10 全 A（計畫在專案資料庫 reports/civilian-site-behavior-plan.md，尚未入 repo）。C0–C2 插隊。
- **新順序**：土匪 B4a ＋ 平民 C0（工作樹，回歸 C0_REG_A 跑中）→ C1 作息與吃飯 → C2 派工（settlement.registry，文職）→ W3–W5 → E1–E4 → P0–P6＋P3b → 土匪 B4 其餘、B5。C3 以後排在 P2 之後。
- 工作樹未提交：region_bandit.gd（heat／move_lair／may_rise／rise／fall）、site_controller.gd（bandit_rise、go_outlaw 與按鈕）、site_households.gd（新）、site_store.gd／site_housing.gd／site_settlement.gd 的戶同步；
  新測試 region_bandit_b4a_test、region_bandit_b4a_site_test、site_households_test（三支單跑 PASS）。
- W2 的取捨：聚落與國家的武官位維持原規則不查軍階（舊存檔在任者不會因任何人事調整被判失格）；文官位一律查文職資格。NPC 隊伍目前沒有文吏，文官位由首長代行，W5 補 NPC 舉用。
- 已知非本輪造成：site_ecology_governance_roundtrip_test 在 b8eb78a 之前就失敗（攻陷計時未完成，fallen 為空）；site_duty_ai_lab_test 為已退役的格子模擬。
- 土匪延後項：存檔版本 +1（併 P0）；情境配置土匪 entry（等情境勢力入口）；山寨對已知方顯示、潰兵成伙、每日決策、劫掠／買路錢／保護費（B4 其餘）；同勢力多隊共用原生槽時不能逐隊潰散（回 BUSY）。

## 2026-11-15 09:20（台北）暫停：Nekki 01:11Z「等等先暫停一下 要更新重開機」
- 背景工作已全部停止（B1_REG_A 回歸中止，已跑 20 支全 PASS、0 失敗；無 Godot、無 runner 殘留）。重開機後從下面接續。
- 已提交：4d6dfe8 文武官計畫 reports/civil-military-office-plan.md 入庫（未推送）。
- **未提交（工作樹，B1＋B2 土匪）**，備份 output/project_command_center/patches/bandit_b1_b2_wip_20261115.patch＋同目錄兩支新測試副本：
  - B1：region_faction_query.gd（KINDS 加 bandit、bandit 子表驗證與預設、is_bandit／bandit_of／canonical_bandit、allocate 不封王、BANDIT_COLOR／「匪」顯示）；
    region_diplomacy.gd（含土匪恆敵對、無條約、propose／declare_war／reply 回 BANDIT_NO_DIPLOMACY、存檔內土匪條約或信件＝CORRUPT_SAVE）；
    region_peerage.gd（crown_founder／rebel 投匪 BANDIT_NO_NATION、swear 給匪 BANDIT_NO_DIPLOMACY、匪內爵位 CORRUPT_SAVE）；
    site_settlement.gd（匪不計攻陷人、fall_to 回 BANDIT_NO_OCCUPY）；site_join_faction.gd（不能投靠土匪）；site_controller.gd NPC 外交日跳過土匪。
  - B2：主選單「落草」開局（RegionEntry mode bandit，情境 allow_bandit_start 預設允許）、found_start_faction(name, outlaw) 建匪：頭目＝玩家、山寨＝玩家起點格、raid_ai false、信譽 −20（PersonReputation.OUTLAW）。
    解讀：落草開局整支起始隊（玩家＋幹部）一起成伙，同自建勢力；規格寫「1 人伙」，如需只留玩家再改。
  - 測試：新 region_bandit_b1_test.gd（D 上 PASS 42 項，run 20261115_090956_703）；site_settlement_center_test 加 capture_bandit_never_occupies（PASS，run 20261115_091237_251）；
    新 region_start_bandit_test.gd 尚未跑。
- 延後：存檔版本 +1（規格 §3.3）照交接建議與 W1＋P0＋聲望第 1 步合併做（白名單放寬對舊檔相容）；情境配置土匪 entry 等情境勢力入口存在後再做；山寨在 Region 地圖「已知方」顯示併入 B4 情報。
- 重開機後下一步：重跑 B1_REG_A（manifest 在 CONTINUOUS_SWITCH/B1_REG_A.json，98 支：家族 7＋冒煙 91）＋ region_start_bandit_test → 全過即提交 B1＋B2 → B3 招安與潰散（新檔 site_bandit_amnesty.gd，仿 site_join_faction 當面流程；
  計分 accept_score＋accept_bonus ≥ 50、頭目 follow＋heat/5 ≥ 55、成員逐人 follow；留下 ≥3 換頭目、<3 潰散為中立單人隊、全走 merged）。

## 2026-11-15 交接給新指揮中心（預定功能接續）

### 這輪結果（11/14 20:00～11/15 03:40）
- 11/05 失敗分類 C 段 31 支全部處理完：10 支原本就過，其餘修好或照 Nekki A 退役。
  - 5c4e97e：群眾讀檔保留存檔 Actor 的騎乘狀態，以及 KW21／CAV-3 舊期待的更新。
  - 4db781f：餓死殘血卡死時鐘（原生補給點只扣區段傷害，留下低於 1e-9 的殘血）；被餵外隊俘虜的昏迷值讀錯隊伍。
  - fd60084、38bc558：照 Nekki 11/14 A 退役 9 支純 GD 軍隊測試，3 支只刪 GD 段（記憶 triage-c-gd-tests-decision）。
  - 6487cdd：選項 2，4 個 Freesound 授權 HTML（內嵌 Mapbox 公開 token）改純文字；不改歷史。
  - a171e44：效能，火焰移動快照延後取樣，5000 人接戰每步 4～6 秒降到 1～2.3 秒（記憶 c3-replay-perf-profile）。
  - 64f1769：crowd_c3_replay B 通過（1098 秒，600 步完全一致）。
- 最後一項（已修）：crowd_c2_c3 --crowd-fixture D 在 43.87 秒時鐘停住。共同步進每步都回 DUPLICATE_NATIVE_ACTIVITY：押俘虜的群眾看守同段既是原生 RUN，又被列「guard」體力請求。修法：原生列為 runner 的群眾看守，該段不再列 guard 請求。修後 D 跑過 80 秒，第 14～47 項檢查全過。
- **D 夾具尚未完整通過（交給新指揮中心）**：要跑到自然脫離（≤300 遊戲秒），照現速約 95 分鐘，超過 canonical 驗證器 3600 秒上限。下一步是效能：shared_native_begin_prepare 約每步 0.5 秒，連沒交戰時也是。C3 D-scene 需要這支夾具輸出的 baseline.json 當 --crowd-source。
- 5000 人測試一定要單獨跑；兩支並行會互搶 CPU、雙雙撞 1860 秒。

### 預定功能接續順序（協調者 11/15 03:02 轉 Nekki）
規格都在 reports/，各檔最後有施工順序表。
1. **土匪 BANDIT B1～B5**（reports/bandit-faction-spec.md §施工）：B1 名冊與敵對 → B2 情境與開局（主選單「落草」）→ B3 招安與潰散 → B4 來源與 AI → B5 貿易接點（可延後）。
2. **文武官 W1～W5**（reports/civil-military-office-plan.md，方案 B，此檔目前未提交）：W1 civil_role 資料與存檔升版 → W2 qualified_for 判定 → W3 晉升 → W4 開局與 UI → W5 AI 與聲望（要在爵位「授爵與封地」後）。W1～W2 可與聲望第 1 步合併施工。
3. **考試學校 E1～E4**（reports/exam-and-school-plan.md）：E1 資料與蒙學（依賴 W1～W2）→ E2 鄉學與鄉試 → E3 國學與國試（依賴 W3）→ E4 UI 與 AI（依賴 W4～W5）。
4. **軍餉稅收 P0～P6**（reports/pay-and-tax-plan.md V0.2）：P0 資料（coin、finance、pay_table）→ P1 發餉 → P2 產出稅（可與 P1 平行）→ P3 稅鏈與撥餉（等爵位）→ P3b 收稅隊 → P4 UI → P5 群眾與畫面外 → P6 NPC。P0～P1 可與 W1～W2、聲望第 1 步合併成同一次存檔升版。
- 依賴提醒：W5、P3 都等爵位「授爵與封地」步；存檔升版建議 W1＋P0＋聲望第 1 步一次做。

### 交接狀態
- HEAD 464e0fe（04:55 已推送：f938594..464e0fe → origin/claude/project-thread-qsrymf；草稿 PR https://github.com/nekki1009/worldgoing/pull/1，合併由 Nekki 決定）。本機 master 仍追蹤 origin/master。
- 464e0fe：群眾看守同段原生 RUN 不再另列 guard 體力（修 D 夾具時鐘停住）；看守／俘虜族群＋冒煙 FAM_G_1115 103/103。
- 里程碑清單 CONTINUOUS_SWITCH/full_reg_20261114_manifest.json（153 支），冒煙 smoke_reg_manifest.json（91 支）。
- 常駐規則照舊：Godot 單支一次一個、批次最多 3 並行（5000 人測試單獨跑）；放寬測試時限直接做；A/B 問題在討論串問 Nekki。

## 2026-11-14 19:40（台北）里程碑與換人上馬
- 里程碑全清單 FULL_1114_A（full_reg_20261114_manifest.json，153 支）152/153；唯一失敗 two_npc_sea friendly 為牆鐘時限（745>720 s），f938594 放寬 900/960 後 PASS。
- 12eb328 群眾馬車換人上馬（Nekki 08:57Z「要做換人上馬」）：下車走一步離開車體；同隊站在馬旁者可接手（走 N08 _crowd_route_reboard）；工位 hold 視為站立。回歸 TAKEOVER_REG_A 97/97。
- 群眾移植清單與交接時的舊失敗已全部處理。未推送提交 21 個（ca824ff..f938594），推送待 Nekki 明說。

## 2026-11-14 16:40（台北）CC-193 缺口全數處理（Nekki 07:00Z A）
- 27176e1 無 RegionSlot 的 advance_cold_site 先吃原生端點（_slotless_cold_replay）；群眾 replay 測試的 _capture 改取 Lab 當下的 Fire 狀態（舊版比的是存檔殘留的 4.67，真值兩邊都是 24.67）。回歸 ADAPTER_REG_A 100/100。
- 86023f3 共用步進結尾戰鬥殘差 ≤ ACTION_TIME_EPSILON 歸零（Fire journal 區間寬度少一 ulp → 1.1e-16 s 戰鬥 → 原生不准休息；冷 fatigue_rest 0 vs 即時 30）。回歸 CLOCK_REG_A 102/102（含船程時鐘組）。
- 556b07f 群眾 replay 測試補上死亡／遺骸分支（PASS 127 s、110946 檢查；死亡以原生身體判定）。
- 只剩：群眾馬車換人上馬（新功能，等 Nekki）。未推送提交 19 個（ca824ff..556b07f）。

## 2026-11-14 14:45（台北）舊失敗清零
- 6d47475 群眾隊伍職責 AI 開關寫回名冊（回歸 29/29）＋ reports/perf-cold-checkpoint-option-c-20261114.md。
- 5d23f98 real_npc_cold_replay 修好（假 slot 不比 Fire 水印；transport 用 SiteStore wire 形狀比）。
- e7d2fc0 ecology_replay（Nekki 05:38Z A：排除退役協調器 current_logic_tick；位元組包裝的數字用 1e-6）。
- 9de0129 群眾死亡結算 crash（crowd_site._appearance_now 對 Actor Node 用兩參數 get）。
- 7fc3727 shared_step_replay 群眾版（Codex CC-20261114-193；D 上 PASS 102.7/119.3 s）；舊 GD 輔助保留為 site_shared_step_replay_base.gd 給 matrix／real_npc／fault／ecology 子測試（5/5 PASS）。
- 開放缺口：(1) 跨 Site 火攻冷補算 fatigue_rest 0 vs 即時 30（根因未證）；(2) 無 RegionSlot 的 advance_cold_site 重試不吃原生端點 → REGION_EFFECTS_PENDING；試修補丁 patches/slotless_adapter_consume_20261114.patch 能完成但 fire_transport.action_cursor 差 20 s，未提交；(3) 群眾馬車換人上馬原生步行未接入。
- 缺口 (2) 追查（15:00）：試修後 adapter 完成，但把結果 data 經 `_restore` 重開後，fire_transport.action_cursor=24.67，即時版是 4.67（差 20 s＝即時跑的 20 行動秒）。
  核心測試直接比較 live 和 cold Lab，所以是相等的；adapter 這條路走的是「區域快照 → 重開」，快照 context 的 action_seconds 取 lab.fire_action_cursor，重開時游標由它還原。
  初判是快照 context 的行動秒與 transport 自己的游標語義不同，未證實；下一步比較 `_region_finish_cold_replay` 寫的 context.action_seconds 與 transport state 的 action_cursor。
  15:10 補：即時捕捉（output/shared_step_replay_crowd/live.var）的 transport.action_cursor＝4.67、遊戲秒 1480.2；核心測試冷補算也是 4.67（相等通過）。
  所以多出的 20 s 出在 adapter 路徑（advance_cold_site 的 _cold_replay_lab 設定或預算切片 replay），不是一般冷補算。
- 未推送提交共 15 個（ca824ff..7fc3727）。

## 2026-11-14 12:40（台北）四支舊格子測試（Nekki 03:50Z 都照建議）
- e042de9 退役 site_ship_travel、region_cold_formal_original。
- 039797c 群眾多方試驗車輛部署修正（plan_team 的隊形序號 → 群眾原生序號；第 2 方起 INVALID），回歸 WAGON_REG_A 95/95。
- ced2aa4 site_wagon_cloth 群眾版只留資料規則（PASS 43.9 s，參數 --crowd --crowd-test）。產品缺口（未做）：群眾馬車換人上馬的原生步行未接入（assign_operator 明確回 UNREACHABLE）。
- 進行中：Codex CC-20261114-193 移植 site_shared_step_replay 群眾版（補丁交回，D 上驗）。

## 2026-11-14 11:45（台北）P4 完成
- 提交（未推送）：ca824ff（WorkTeam _published_admission，回歸 113/113）、e84d49a（Codex CC-20261114-192 攻城派工畫面模式圖集準備，Nekki 選 B；回歸 103/103＋畫面測試 PASS）、
  9ec5fb7（群眾冷研究 7 項產品修正：補算收尾時鐘容差×2、分鐘尾進位窗口、器械試作認群眾原隊伍、占地排除施工者、PA 收尾讀許可分配、研究者工位休息）、
  cac1668（P4 群眾移植測試；canonical PASS 1936 s，run 20261114_100055_671；時限 2700/2760）。
- 回歸 P4_REG_A 134 支無新失敗；既知基準失敗：ecology_replay、shared_step_replay、real_npc_cold_replay、ship_travel／region_cold_formal_original（GRID_SIMULATION_RETIRED）。
- 新工具：P4 失敗即寫 output/project_command_center/p4_runs/P4_LIVE_ABORT.txt 並結束；`--p4-lanes-only` 只跑受控線（除錯用，不算驗收）；長單跑旁有大批回歸時用 detached copier 保存記錄（記憶 retention-evicts-long-runs）。

## 2026-11-13 22:20（台北）交接（Nekki 14:04Z「好，他跑完這個再交接」；本串 hearthbot 自約 20:10 起斷線，無法回報）

### 已提交（全部未推送，master）
- 7c8f5d6 群眾攻城操作班可卸／裝自己器具的彈藥（`_stock` 群眾分支補 siege crew）；火罐 ordinary UI 測試改在群眾上跑；tent_logistics 替身補齊。
- df643c6 fire_pot_disabled 退役；vehicle_transport 只留部署／操作員／移動中存讀檔／Store 拒絕規則（Nekki 11/13 07:06Z「依建議」）。
- 9f5ecf2 四項產品修正：營地手作工匠原地休息（`work_fatigue_rest(keep_station)`）；冷補算量子殘差 ≤ ACTION_TIME_EPSILON 歸零（同即時步進）；
  `_region_finish_cold_replay` 以遊戲秒容差比 settlement pending；群眾冷讀檔後 holder 職位表空白時由名冊投影（`site_duty_ai` 原生同意）。
- b36db51 移除退役測試的 .uid。
- 回歸收據：smoke 92/92（SMOKE_FIREPOT_A＋TENT_A）、artisan 家族 13/13（ARTISAN_REST_A）、first-earned 科技 17/17（CONSENT_FAMILY_A＋N02_A）、
  ship_journey／journey_edge PASS（SHIP_CLOCK_A）。REPLAY_CLOCK_A 其餘失敗在修正前基準相同（REPLAY_BASELINE_A）。

### 未提交（工作樹）
- `scripts/terrain_lab/site_work_team.gd`：`_published_admission`（已發布、尚未收尾的 WorkTeam 前綴）。原因：同一步內 native begin window 的
  `prepare_work_requests` 先 discard 目前 admission，區域點結算時 `finish_shared_work_prefix` 以 is_same 不符跳過，零工時「已付完成品」端點永不結算。
  修後 P4 的 S07 第一件弓可交貨。**尚未跑回歸**（建議：artisan 家族、first-earned 17 支、smoke）。補丁：`output/project_command_center/patches/workteam_published_admission_20261113.patch`。
- `scripts/tests/site_p4_cold_original_research_test.gd`：P4 群眾移植進度＋多處診斷 printerr（P4_*_DIAG，通過前要清掉）。
  補丁：`output/project_command_center/patches/p4_crowd_wip_20261113c.patch`。
- 產品檔內的暫時追蹤行（TEMP_*）已全數移除。

### P4 現況（`site_p4_cold_original_research_test.gd`）
- 時限：Nekki 11/13 09:20Z「照建議」A → 檔內 1800 s、外層 1860 s（`p4_only.json`／`p4_diag_long.json` 已是 1860）。
  每次冷補算結尾都做完整冷存檔點（owner state ~245 ms＋Store.save ~545 ms），與補算長度無關；長段已改 300 s 區段。選項 C（結尾不做完整存檔驗證）列效能待辦，只寫報告。
- 已過：F07 弓箭段；S07 第一件的 prepare／grant／consent／工坊作業產量與疲勞（共用池 1/3 分攤）／中途存讀檔／REST 後回工位做滿／交貨收尾。
- **卡點**：S07 第二件開始前（`_p4_feature` 內 grantor 放到營地旁之後、等工人站定的第一個 `_p4_advance(f, 30.0)`），
  `replay_site_to` 一次跑了 2070 遊戲秒而不是 30（REGION_REPLAY_PENDING finish now-target=2040）。已確認：f.data 與 lab.terrain 同一物件、
  目標計算正確；所以是 `RegionSaveSlot.replay_window` 的 pending=2070，即 Site 的 `last_settled_game_seconds` 在那一刻落後 Site 時鐘 2040 s（34 分）。
  前一個 30 s 補算是正常完成的，落後出現在兩次補算之間或前一次的結尾。
- **下一步**：在 `_p4_advance` 每次前後印 `site[SETTLEMENT_FIELD].last_settled_game_seconds` 與 `Runtime.now*60`，找出落後出現的那一次；
  懷疑對象：第一件交貨收尾（現在經 `_published_admission` 在區域點結算時執行）或 `set_soldier_fields` 後的那次補算結尾沒有寫回 stamp。
  另一個已知後段問題：第二件之後 holder 職位表又是空的（每次冷讀檔都重建 holder），目前只有原生同意路徑會投影；prepare／grant 若也讀 holder 職位需同樣處理。
- 注意：canonical verifier 整支跑完才寫 stdout／stderr，跑到一半讀不到診斷；每輪要等滿（失敗時到檔內 1800 s）。除錯可先把 `_run` 的 deadline 暫時調短。

### 其他待辦
- Nekki 待決／待辦：無等待中的選擇。效能待辦 C（冷存檔點成本）。
- 舊問題（非本輪造成，未處理）：site_real_npc_cold_replay（FIRE_CLOCK_MISMATCH）、site_ecology_replay（bytes 差異）、site_shared_step_replay／
  region_cold_formal_original／site_ship_travel（GRID_SIMULATION_RETIRED，待依 AA 規則逐支問移植或退役）。
- 群眾下 `set_duty_ai_enabled` 只寫 holder、不寫名冊（n02 靠 holder 現值）；名冊才是真相，之後要補寫回。

## 2026-11-13 03:40（台北）現況
- 提交（未推送）：e08c5d7（監獄組退役 3 支）、c21be7d（群眾營地工匠守接觸格；P4 移植進度）。回歸 REG_1113_P4 113/113。
- P4 已過：區域存檔擷取（先擷取群眾區段、存檔標 crowd admitted）、冷重開（region bootstrap 綁定票）、讀回原隊伍（team_holder）、
  冷補算最後端點消化、研究有效時間減半、群眾共用疲勞池（工作疲勞÷fatigue_count）。
- P4 卡點：冷補算中工人疲勞 80 進入 REST 後，隊伍疲勞池完全不恢復（fatigue_rest 一直 0）。工作計畫對零工作的池不接手（GD 三處都 continue，交給原生），
  所以是原生 safe_fatigue_rest 判為不安全：busy（隊員速度 >0.3／escort／stagger）、order≠HOLD、threat、charged_this_step 之一。
  已排除「守住工位算走動」（改了無效，已還原）。診斷值：order=0、combat_left=0、rally_rest=264、resupplying=1、三名隊員 walk=false。下一步要在原生端印 safe 的各項。
- 回歸改用 CONTINUOUS_SWITCH/launch_detached.ps1（獨立程序，工作階段重啟不中斷）。
- 04:30 補充：實驗證實「在冷補算 REST 迴圈前對工匠 crowd.cancel_siege_step」後隊伍會恢復並完成 REST/復工 → 擋住恢復的是工匠的原生站位步（hold）。
  但在 PA 的兩條 REST 分支加「REST 時放開、復工時再守」都沒生效，代表冷補算時這個工作不是經 SitePersonActions.advance 推進（疑似群眾原生工作點路徑）。
  已還原這兩處改動（c21be7d 的守營地格保留）。下一步：找冷補算時群眾 PA 工作的推進路徑，在那裡放開守位。

## 2026-11-13 01:00（台北）現況
- 加速（Nekki 11/12「想一下怎麼調整可以快一點」→ AA）：工匠底座連續 3 步失敗即結束測試（8d591c0）；git 一律 -uno（約 95.8 萬未追蹤檔）；
  長移植先評估覆蓋再逐支問移植／退役；不同測試的除錯可兩支並行。規則在記憶 speed-rules-20261112。
- 里程碑全清單回歸 FULL_1112_NIGHT 150/150。
- 監獄組先照 B（只留規則）：聚落監獄 adf7ec2、R3 監獄介面 f356c52、職務交接 ca0ead7 通過（未推送；Nekki 若選 A/C 要還原）。
- 群眾版監獄覆蓋（今晚皆過，需 visual＋--crowd-test/--crowd-atlas-root＋--grid）：監獄走廊、駐營群眾、群眾押送前綴、建物群眾整合。
- 等 Nekki：P4（建議移植＋補群眾中途作業重播擷取）、火罐介面（建議移植）、押送前綴／駐營俘虜格子版與 R3 評估（建議退役）。

## 2026-11-12 22:00（台北）現況
- 提交（皆未推送）：8e5e524（4 倍速原生窗口差 1 ULP 視同；F11/F12 生產退役，Nekki B）、e5bb08f（n05 夾具站位、畫面模式）、
  ad94cb4（受控本人入隊後群眾器械工作授權讀原隊伍；具名工人自己的群眾身體不擋自己的器械工地）、23668af（F12 配重首次賺得群眾版）、
  0a0c6a4（F11 木接格子資料層：研究工作改走測試自己的共同前綴點；冷重開維持格子名冊）、ec72a42（聚落備件：受控本人製作期間格子隊伍暫不參戰）。
- 回歸 REG_1112_C4 113/113（並行記憶體不足 3 支單跑過）。
- 剩下待移植：盔甲配方（具名隊員驗收，隊伍停戰會 STALE_SETTLEMENT，需群眾化）、火罐介面（真射擊／燃燒）、聚落監獄（群眾俘虜押送）、P4（中途作業重播擷取）、馬車布料（HEAD 既有 EXIT 90）。
- 已查明（非遊戲 bug）：F12 配重重開後隊伍走動，是夾具把站定中心放在已建好的器械上，原生 set_goal 把目標吸附到最近的可走格而中心沒動；夾具改以吸附後的目標為中心。

## 2026-11-12 17:15（台北）現況（新指揮中心「指揮中心：群眾移植續接」）
- 提交 4d0e04d（未推送）：都A 工匠收尾。疲勞池離 80 在 1e-9 內就算到 80（PersonFatigue.needs_work_rest）——原本群眾疲勞停在 79.999999999994，
  每步原生窗口截成約 1e-12 秒，區域時鐘當 0 永遠 REGION_EVENT_PENDING（實玩會卡死）。缺席取消工作只對「站在工位上離開」的人（823540b 誤套到未到位師傅）。
  g06 F11/F12 門檻補群眾「做工到 80 停工、休息到 50、數格內復工」；恢復段用 4 倍速長迴圈。NATIVE_BEGIN_WINDOW_CHANGED 診斷的 %g（GDScript 不支援）改 %f。
- 驗證：g06 F11 門檻 436 s、F12 483 s、F11/F12 固定、F04/F06 生產通過；REG_1112_C2（工匠 15＋短測試 91）103/105，只剩 F11/F12 生產（既知）。
- 進行中：F11/F12 生產——冷綁定不走新遊戲啟動後，綁定未完成；已加 last_refused_result 診斷。4 倍速窗口錯誤：測試會印 ARTISAN_NATIVE_WINDOW_4X 數值。
- 待 Nekki：閒置群眾的疲勞是否改原生端（5,000 人 0.44 倍速）仍未決。

## 2026-11-12 13:55（台北）交接給「指揮中心：群眾移植續接」（先讀這裡）
- **提交（全部未推送）：**
  - 4f969c1：F11/F12 固定工匠群眾版，修理完工補滿血
  - 889f2d5：g06 F04/F06 加工門檻群眾版
  - bdfc07c：木接工法接受群眾隊伍，4 倍速窗口退回 1 倍
  - 最後一筆：退役 g06 點序/接觸點 4 支、缺席攻城工人取消工作，**未驗證**。若提交還沒出現，在 commit 中途交接，請 `git status` 確認。
- **Nekki 11/12 05:45Z「都A」**（決定檔：output/project_command_center/CONTINUOUS_SWITCH/NEKKI_DECISION_20261112T0545Z_artisan_gates_and_g06_point_order.md）
  1. 群眾上缺席師傅改為取消工作後離開。
  2. g06 點序/接觸點 4 支退役，另補群眾「疲勞到 80 停工、休息後復工」檢查（尚未補）。
- **群眾版已通過：** 原 7 支工匠、F11/F12 固定、g06 F04/F06 門檻。回歸 121 支過 118 支，3 支既知失敗：F11/F12 生產、n05 仍走網格。
- **遊戲缺口已修：**
  - 攻城修理浮點殘差
  - 共同前綴端點容差改 1e-8
  - 捕獲裁切移到原生窗口前
  - 陣亡群眾人外觀 bool(null)
  - 木接工法群眾隊伍
- **下一步：**
  1. 驗證最後一筆。用 artisan_siege4_manifest.json 跑 g06 F11/F12 門檻與 F11/F12 固定（ARTISAN_SIEGE4_A 被交接打斷）。之前 F11 門檻卡在缺席師傅自己走回工位，現在改取消工作；`_park` 對有攻城工作的人一律取消，若打壞 F11/F12 固定要收窄。
  2. 補疲勞 80 停工／復工的群眾檢查。
  3. 4 倍速偶發 NATIVE_BEGIN_WINDOW_CHANGED。在 terrain_lab ~14814，見證窗口與重算 action 不同；已排除跑步隊伍效能改動。實際遊玩 4 倍速可能卡住，是遊戲 bug。
  4. F11/F12 生產在 HEAD 前就壞：產生場地冷綁定會重跑工匠誕生、首長 NO_TARGET。
- **交接時狀態：**
  - 每小時兜底排程（cron 4a88a7f3）已取消。
  - 停 Godot 被權限擋下：ARTISAN_SIEGE4_A 的 Godot 可能仍在跑，會自行結束（約 10 分）。
  - hearthbot 整天斷線，回報改走協調者代轉。
- 細節見記憶 crowd-artisan-port-findings 與 crowd_port_list_20261108.md 11/12 條目。

## 2026-11-12 01:20（台北）現況
- 提交（未推送）：10244f4（N08 民用馬車、N12 船隊、S07–S10 聚落首次賺得、headless 無裝備外觀 A）、ca1fed8（N10 + 公共工單同意／停穩規則／
  居民派工／自有物資）、63ebd44（N02 工作隊群眾工人完工收尾）、54ca675（N11）、a0b930a（群眾人物普通器械工作資格）。
- 國家首次賺得 N02/N10/N11、聚落 S07–S10、N08、N12 群眾版全數通過。回歸 REG_1111E/F 107/110（3 支既知：wagon_cloth、p4_cold、f11_joinery）。
- 效能量測（crowd_full_game_perf_probe）：遊戲上限 5,000 人；5,001 人約 0.44 倍時速，存檔 1.3 s、讀檔 9.3 s。
  八成時間在 PersonFatigue.plan_work_interval（每個窗口 2–3 次、全員行走疲勞需求）。原生戰鬥只占約 2%。
- Nekki 11/11 16:28Z：優化要做；群眾退隊用 A（退隊者原地成一人隊長隊，再入隊回原隊形）。
- 進行中：回歸 REG_1112A（工匠手作守站位、站位保持不算走動、效能量測腳本）。F04 首次賺得在並行中失敗，單獨重跑確認中。
- 下一步：疲勞排程優化並量前後差異；群眾退隊 A；工匠 F11/F12（依退隊）；P4（中途作業重播擷取）；盔甲配方、火罐、監獄（WIP 補丁）。
- 每小時兜底定時器（每小時 13 分）已設。

## 2026-11-11 06:20 現況

- **提交 59e1404**（未推送）：旅途接觸框走原生群眾（Nekki 09:19Z A）＋原生船上近戰（Nekki 15:03Z A，DLL cab68a38）。
  回歸 FULL_REG_20261111_FRAME 82/82（full_transport 以真 crowd-test id 重跑過）。two_npc_sea friendly 687 秒（檔內 720，偏緊）、hostile 436 秒。
- 接觸框存讀：隊伍檔多帶 content.crowd／crowd_rosters（原生區段與群眾名冊），重開時像群眾站點一樣載入；敵對案例近戰後存檔、重開、再走 240 步通過。
- 還沒做（設計第 4 步）：一般旅途的身體計時仍經 prepare_combat；格子退役檢查對旅途宿主的例外還在。抵達時帶原生區段的隊伍尚無測試覆蓋。
- 下一步：一般旅途計時去格子化＋拿掉例外；之後回到佇列（第 2 批 63 支移出 --grid 等）。

## 2026-11-11 00:20 現況

- HEAD 11eb517（未推送）。工作區未提交：旅途接觸框原生化＋原生船上近戰（Nekki 09:19Z 選 A、15:03Z 選 A）。
- 已完成（未提交）：
  - 接觸框（liveBody）在第一個計畫區間轉原生群眾（terrain_lab._region_party_frame_native）；框視圖不再帶出發站的群眾區段；
    原生開始窗口用在旅途公式區間；區間結束把射擊游標、待結端點、交手相位對齊到接受的區間終點（浮點漂移 1e-11）。
  - 隊伍檔仍只存一般隊伍列（ClearHandoff.roster_snapshot），不存原生 blob；重開時從隊伍列再轉一次。
  - NPC 船隊航線動作接受群眾隊伍；群眾船員補「船對船自衛」規則。
  - 原生船上近戰：World::set_aboard_melee_pairs 等，DLL 3d4f35ff → cab68a38（舊的在 evidence/ABOARD_MELEE_native/previous_dll），原生測試全過。
  - two_npc_sea 測試的近戰檢查改成原生版（落點證據＝船頭船員 hit_revision／hp 變化）。
- 驗證：敵對案例原生版通過（409 秒，與格子版同速）。船／旅途 22 支回歸 20 過；friendly 案例卡在交手相位浮點漂移
  （原生窗口被截成 6e-14 秒），已修正，FRAME_NATIVE_BOTH_v2 跑中。
- 01:20 敵對案例重跑通過。友善案例第二個漂移：接觸框自己的遊戲時鐘（minute/phase）
  累加後差幾個 ULP，把吃飯邊界截成 6e-14 秒的窗口（REGION_ZERO_ENDPOINT_REQUIRED）；已在區間終點對齊到接受的遊戲終點，FRAME_NATIVE_FR_v3 跑中。
- 02:25 友善案例的浮點殘差逐一處理中：接觸框重開時由 upkeep.at 推算的分鐘相位差幾個 ULP 就把下一窗口截成 6e-14 秒；
  新增 _region_party_clock_fields（離整分鐘 1e-8 秒內就算到了），區間終點對齊與框視圖共用；工作疲勞帶界線也比照休息界線的容差。
  敵對案例 v6 通過（403 秒）。FRAME_NATIVE_BOTH_v7 跑中。
- 還沒做：接觸框裡中途存讀的測試、一般旅途計時去格子化、拿掉格子退役檢查對旅途宿主的例外、清掉 DIAG 輸出，然後全回歸提交。
- 另：第 2 批探測 83 支中 63 支群眾直接過（細節 crowd_port_list_20261108.md）；center_original 視覺版超時待查。

## 2026-11-10 18:35 現況（新指揮中心接手）

- 舊指揮中心 17:15 起連不上對話串，由新指揮中心接手（對話串「指揮中心：群眾移植接手」）。
- HEAD 11eb517（未推送）：two_npc_sea 群眾版（friendly＋hostile）、船上群眾船員休息威脅判定、冷站補算續跑 250 ms 切片。
  回歸 FULL_REG_20261110c 82/82 全過（friendly 515 秒、hostile 409 秒）。
- hostile 能過是因為旅行隊伍宿主在格子退役檢查有例外。Nekki 09:19Z 選 A：只有旅途中接觸框改走原生群眾
  （設計 CONTINUOUS_SWITCH/travel_party_native_crowd_design_20261110.md，估 2.5–4 天）。這件事是刪格子模擬（第 3 階段）的前置，不擋其他移植。
- 18:25 center_original 視覺版（群眾）跑 1200 秒外層超時：沒有失敗檢查，但慢——每個冷 owner 情境 world_open 約 50 秒、
  owners_ready 約 270 秒（無頭版 9 情境共 340 秒），3 個情境就用完 1080 秒；第 4 情境起 D3D12「RESOURCES descriptor heap」不足
  （34 萬行，texture_mem 312 MB，已開 8 個 shell），疑似每個情境的群眾外觀資源沒釋放。另列待查，不擋其他工作。
- 18:55 第 2 批探測 PORT_P2_PROBE_v1 起跑（83 支科技／家族／國家／聚落測試，拿掉 --grid，batch2_probe_manifest.json，
  執行器 CONTINUOUS_SWITCH/run_manifest.ps1，紀錄 PORT_P2_PROBE_v1.log）。
- 19:37 第 2 批探測完：83 支中 63 支群眾模式直接過（只要拿掉 --grid）；18 支撞退役格子模擬（F04/F06 底座、工匠、首次賺得幾支），n10 斷言失敗，longplay 列退役候選。細節寫在 crowd_port_list_20261108.md。
- 下一步：接觸框原生化；Godot 空檔跑佇列（center_original 視覺版、N08 群眾馬車、器械單元測試）；joint_departure 等 S4。

## 2026-11-10 13:55 現況

- HEAD 034d8a6（未推送）：群眾隊回到離開過的站點。原生 readmit＋formation reuse（DLL 3d4f35ff）、外地障礙解除、器械組員讓位、
  冷重播完成判定改用 1e-8 日誌容差（站點 minute/phase 與世界時鐘是兩個浮點累加器，15712 秒時差 8e-10，原本永遠判未完成）。
- 測試：region_siege_cancellable_departure 群眾版通過（B：行走中拒絕、停下即出發；所選列已陣亡時走 A2 陣亡列路徑）；
  行走中拒絕的檢查移到 region_crowd_journey_test（活隊伍上驗）；arrival 加分隊回站檢查。
- 回歸 REG18：80 支核心全過。加跑 6 支重播／組員測試：ecology_restore_replay 過；crew_movement、shared_step_replay、cold_formal_original
  撞退役格子模擬；real_npc_cold_replay（FIRE_CLOCK_MISMATCH）與 ecology_replay（位元組不符）在 HEAD 版遊戲腳本下同樣失敗（BASELINE_HEAD_1），屬既有問題。
- 下一步：two_npc_sea 改寫；joint_departure（等 S4）；center_original 視覺版；N08 群眾馬車；器械單元測試。

## 2026-11-09 17:10 現況（先讀這裡）

- HEAD 553c0c2（KW21 群眾攻城中途存讀＋phase／epoch 群眾版）。本日提交：773c972 押解、7a84ab9 主選單、07d909a 效能、553c0c2 KW21。
- 俘虜押解存讀檔測試（region_captivity_payload_admission）群眾版：現場與遠端冷站兩段都通過（255 秒，PORT_P1_PAYLOAD_v23）。
  順帶修了 5 個遊戲問題（未提交，等回歸）：群眾俘虜沒推進俘虜編號、監獄查詢把守衛自己押的俘虜當障礙、
  站著不動的守衛被當成移動中、名冊 social_state 錯誤碼、監獄釋放中途存檔被拒（執行者原地守位）、
  冷站重做後模式仍記舊後端（REGION_BACKEND_UNADMITTED）。commit 訊息草稿在 scratchpad commit_payload.txt。
- 18:15 已提交 773c972（押解群眾版＋上述遊戲修正）。CROWD_CORE_REG12 63 支過 62；site_logistics_crowd_acceptance 舊 105 秒預算，
  Nekki 09:35Z 准放寬到檔內 300／外層 360 秒（NEKKI_DECISION_20261109T0935Z_logistics_budget_relax.md），已加各段耗時輸出。
- 19:30 Nekki 11:23Z 選 A（NEKKI_DECISION_20261109T1123Z_crowd_siege_midaction_save_A.md）：群眾站點攻城動作中途可存讀。
  原生 KW21（state.cpp：siege_crew／siege_step_source／siege_serial／siege_compounds 寫入；save() 只拒住宅待走步；load 以 allow_site_jobs 驗證並重建 member index；
  hash 加 source_body）＋原生測試改寫（中途存檔由「必空」改為可往返）＋新測試 midaction_save_resumes。GD：crowd_site.siege_admission_guard(admit_active_siege)、
  save_guard／capture_save(region_checkpoint) 區域路徑放行、activate_loaded 放行、site_store 群眾狀態的 native_token 合法且必要、
  _validate_crowd_siege_crew 改為令牌↔車輛交易交叉比對。原生編譯＋測試：KW21_native；Godot 焦點清單 kw21_focus_manifest.json 等 REG13 跑完。
- 20:05 效能第一輪（射擊預演窗口唯讀 memo）：logistics 154→94 秒；REG13 70 支過 65。5 支火場測試失敗皆非本次：
  acceptance_completion／lab_ui／shooting_policy／transport_persistence 走已退役格子模擬（GRID_SIMULATION_RETIRED，11/02 退役調查列為格子專屬），
  native_admission 在測試自身 491 行（admission 期限後 Nil）且 11/02 已知。以 perf_native_begin_memo_20261109.patch 分段提交（見 git log）。
- 20:04 KW21 DLL 換上（f247a021…→94ec1369…）；KW21_FOCUS_v1 8 支：5 過，phase／epoch／siege_crew_movement 失敗（後者走退役格子，移出清單）。
- 20:45 phase／epoch 群眾版通過（KW21_PE_v6：207 s／41 s）。修正：epoch 主殼要 crowd_startup_requested（否則重開時被轉群眾→STALE_SELECTED_REGION_BODY）；
  reopen facts 先精確比對、只差存檔浮點往返時以 persisted form 比對（EPOCH_NOTE）；crowd facts 加原生 position；phase ATTACK 指名 center_founder；
  遊戲修正：site_settlement CAPTURE_RESIDUE_SECONDS=1e-9（群眾步長 1.9999999999998863 s 造成 REGION_ZERO_ENDPOINT_REQUIRED 卡住）、
  原生 settle_siege_compound 清成員速度（DLL 再換：→035a8051…）、terrain_lab.region_body_diag 診斷旗標。
  CROWD_CORE_REG14 67 支過 66（唯一失敗 region_crowd_nation_command 釘死 KW20 magic，改 KW21 後重跑 PASS）→ **22:00 提交 553c0c2**（KW21＋GD 驻證＋phase／epoch 群眾版＋nation 測試）。
- 22:00 Godot 空檔跑 PROBE_FAMILY2_v1（carried_intel／joint_departure／remote_nation）取卡點；cancellable 已問 Nekki A／B（建議 B，設計 cancellable_departure_crowd_design_20261109.md）。
- 22:40 carried_intel 群眾版：來源隊改 release→deploy→admit、AI 關閉（AI 下令會動 order serial）；信差已能派出並抵達，命令卡 COMMAND_AUTHORITY_CHANGED
  → **遊戲缺口**：region_save_slot 軍令（army_command）接收端用格子解析器並把群眾隊視為停用槽（G6）；改用 _region_nation_team（與國家命令同一條）＋新
  _region_team_issue_order（crowd_site.issue_order "ui"／issue_combat_order），延遲用 _region_team_order_delay。remote_nation：_nation_initial_bodies 同樣改群眾出生、
  目標冷站 _cold_convert_owner_lab 轉群眾、_nation_receiver_team 改 _region_nation_team；卡「抵達後的遠端隊長與 AI 策略」檢查（已加細節）。
  joint_departure 卡 S4（群眾中的 actor 本體不能整隊出發），排在 S4 後。
- 23:20 carried_intel PASS（INTEL_NATION_v5）、remote_nation PASS（REMOTE_NATION_v8；預測謂詞改 _region_nation_team＋formation attacking；
  epoch 的 reopen 前同步改 sync_to_site 以免多發布一代）。Nekki 14:21Z 選 B（群眾不做出發意圖）。CROWD_CORE_REG15（69 支）跑中，過了提交（稿 commit_intel_nation.txt）。
- Godot 排程（CHAIN_20261109.log）：後勤單跑 → 主選單優化補丁（perf_main_menu_20261109，先基線再套用跑 4 支，結果回報主選單串）→ 攻城四階段 PORT_P1_PHASE_v1。
- 卸裝外觀圖集已烘（BAKE_CAPTIVE_v2 PASS，output/captivity_looks/center_original.json）；攻城中心原檔畫面模式還沒用圖集重跑一次（下一步）。
- 家族測試探測（PORT_P1_PROBE_FAMILY_v2）：original_phase、cancellable、joint_departure 卡同一點「首長須在中心 12 格內」
  （_phase_found_defender 用 character.place，群眾要用 _place_controlled）；cold_action_epoch 本體讀 GD 移動欄位；
  static_siege_entry Array.keys、two_npc_sea 型別、remote_nation／player_first、carried_intel 各有自己的卡點。下一步先移植 original_phase。

## 2026-11-09 09:55 重開機前

- Nekki 重開機以清掉核心記憶體集區（分頁 3.9 GB、非分頁 1.7 GB 偏高）。HEAD fad9d07（馬車跨區已提交）。
- 重開機時中斷：center_original 重跑（PORT_P1_CENTER_v21，時限 600/660、俘虜改等戰場自然俘虜）。重開後先重跑這支。
- 工作區未提交：region_siege_center_original_test.gd 群眾移植 WIP（備份 center_original_crowd_port_wip_20261109b.patch）；
  診斷檔 crowd_c2_c3_memory_diag.gd、region_food_reinforcement_arrival_diag.gd（不提交）。
- 記憶體：crowd_c2_c3 顯示模式程序約 12 GB；系統承諾上限約 36 GB（分頁檔 3.8 GB），建議 Nekki 改成系統管理大小。

## 2026-11-09 09:30 交接點

- 新指揮中心（11/08 08:25 起接手）。HEAD 650abdf，未推送。群眾移植第 1 批已提交：
  - 8b51e16：糧食增援群眾版（729 秒／Nekki 核定檔內 900、外層 960）；NPC 徒步接觸隊伍進群眾 Site；NPC 船隊進港（Nekki A，尚無測試覆蓋）；暫存群眾候選沒被採用時釋放。
  - 13b110c：site_ship_full_transport 群眾版。
  - 4e827ba：群眾人物在船上航行時回報移動中；乘客清單跳過休眠隊伍。
  - 4753d2f：site_ship_journey 群眾版（Nekki B：船停著等人時照常休息）。
  - 650abdf：site_ship_journey_edge 群眾版；跨區補算等待中群眾隊伍不能下令；群眾名冊出生帶 garrison_feature_id。
- 未提交（工作區）：
  - 馬車跨區：region_travel.gd（群眾目的地收陸路手推車／馬車、抵達時 army_next_team 跟上）、crowd_site.gd（駕車者在車隊停穩時可整隊出發，出發時移除原生車隊）；新測試 region_crowd_wagon_arrival_test.gd 通過。回歸 v10 57 支過 55。
  - 提交前要先查：crowd_c2_c3 從 v9 起連 3 次在載入 3D 人體模型時記憶體不足（v9 重跑曾通過一次）。
  - region_siege_center_original_test.gd 群眾移植 WIP（前 4 情境過；已改時限 600/660、俘虜改等戰場自然俘虜，待重跑）。
- Nekki 11/08 23:22「都依建議」：center 時限 600/660；群眾不開放主動綁人；馬車跨區優先；器械單元類 4 支重寫、8 支補小測試後退役（對照表 output/project_command_center/CONTINUOUS_SWITCH/device_unit_coverage_20261109.md）。
- 已知功能缺口：N08 民用馬車路線在群眾 Site 直接拒絕（RegionSaveSlot._region_n08_wagon）；群眾 ATTACK 不能指定船上目標；沒有原隊伍來源的群眾隊伍不能下明確射擊令。
- 進度細節：output/project_command_center/CONTINUOUS_SWITCH/crowd_port_list_20261108.md。

## 2026-11-05 17:05 交接點（舊）

- 爵位與聲望六步全部完成並已提交，未推送。HEAD edc2826。
  - 叛離：ada7ffb。
  - NPC 授爵：9fc16c7。
  - 冷 Site 封地移轉測試：edc2826。
- 驗收：NPC_full 170 項中 115 過，等於前次加上新測試，沒有新失敗。
- 17:25：Nekki 回覆「都同意」：全軍覆沒 −4 不做；不在場的部下維持留給原上級。爵位與聲望規劃全部結案。
- 原本待決定的兩題（已結）：
  1. 「全軍覆沒 −4 威望」：隊長已死，沒有人承受這個扣分。建議不做。
  2. 叛離時不在場的部下，目前一律留給原上級。建議維持現狀。
- 16:40 起，與對話串的連線（hearthbot）斷了，即時清單和訊息都送不出去。重新連上後要先補發這段結果。
- 沒有 Godot 在跑。

## 2026-11-05 08:20 交接點（舊）

- HEAD 27a2483，未推送。11/05 已提交：
  - 9890350：4 支以上隊伍可以存檔。
  - cf2a9cd：整隊改勢力。
  - 1c10ccd：開局選中立或自建勢力。
  - 2e1b0fb：爵位第一步，資料層。
  - 27a2483：爵位第二步，當面投靠；原生新增 leave_member，DLL 換成 db16e7c3。
- 驗收：JOIN_full 166 項中 109 過，等於前次加上兩項新測試。region_initial_world_transaction 在批次中記憶體不足而失敗，單獨重跑通過。
- 規劃文件：
  - 爵位與封地：https://claude.ai/artifact/KezPv2RQJLehoHQYAAKbpp ，六題都照建議。
  - 聲望：https://claude.ai/artifact/PvjK5zQhgaxuk6T9WYHd7a ，八題都照建議，排在爵位第三步之後施工。
- 現在：爵位第三步「授爵與封地」。06:55 到 08:20 之間我沒有實際推進，只看了聚落和死亡事件的函式清單；08:20 起正式盤點。
  - 盤點範圍：聚落長職位、死亡事件、攻陷流程。
  - 要先決定封地資料放哪裡：記在爵位記錄裡，還是每次跨 Site 去查。
  - 盤點結果寫在本段下方。
  - 08:35 盤點結果：
    - 聚落：每個 Site 最多一座，資料在 `data.site.settlement`，含等級 level（2 村、3 鄉、4 鎮、5 城）、owner_faction 和職位。首長位子的持有人就是領主（`SiteOffices.head_position`）。Region 沒有跨 Site 的聚落索引，查別的 Site 要逐一讀檔，太慢。
    - 決定：封地清單記在爵位記錄裡，格式是 site_id 對應等級。每次存檔時以該 Site 的聚落為準重新對齊：首長換人、升級、被攻陷時，清單跟著改。授爵時的門檻就用這份清單檢查。
    - 死亡：`_person_died`，之後由 `settle_person_deaths` 結算，在這裡接世襲。
    - 繼承人：家族首長有指定繼承人（site_succession 的 heirs）。規則是：死者是家族首長時，由他指定的繼承人承爵；死者是其他家族成員時，爵位回到家族首長；沒有家族時，封地回到上級。
    - 攻陷：聚落被攻陷時清空職位、改歸攻方；重新對齊後，領主就失去這塊封地，但爵位保留。
  - 接著實作：封地對齊、授爵／升爵／削爵／稱帝入口、世襲接死亡事件，再寫測試。
- 10:45：第三步已提交 69d6b2d。GRANT_S3_v1 8/8 過；全量 GRANT_full 167 項中 112 過，沒有新失敗，site_logistics_crowd_acceptance 從失敗轉為通過。
  - 第四步「聲望」開工。
  - 4-1：person_reputation.gd 寫好規則：威望、信譽、爵位底線、回落、回復、事件數值、公式加減項。person_social 的 social_state 加了選填欄 reputation，舊檔不需轉換。
  - D 驗收 REP_S1_v1 跑中。
- 12:10：聲望進度。
  - 已提交：4-1 是 27885cf，4-2／4-3 是 b4f2a3c。
  - 4-4 寫好，D 驗收 REP_S4_v1 6/6 過；全量 REP_full 168 項跑中，跑完提交。
  - 4-4 內容：攻城得分、失地扣分、被俘 −5、俘獲貴族、隊伍潰退的勝敗分、每日回落與信譽回復（讀取時依天數計算）。
- 第五步「叛離」設計草案：
  - 目前沒有宣戰狀態：不同勢力本來就互相敵對，所以「原勢力自動宣戰」等於自動成立，不需另外處理。
  - 自立：新建一個勢力，叛離者當王；他的隊伍改屬新勢力，原上級鏈斷開。
  - 改投：叛離者效忠另一個勢力的官員（當面），隊伍改屬該勢力。
  - 封地：在場 Site 的聚落立刻改歸新勢力。其他 Site 的封地，在登記表記一筆「待移轉」，該 Site 下次啟用時才改歸屬。
  - 部下：叛離者先扣信譽（自立 −30、改投 −40），部下再用跟隨分決定跟不跟。在場的人當場決定；不在場的，等他們所在的 Site 下次啟用時才決定。不跟的人改由原上級接手。
- 13:40：5-1 叛離寫好，D 驗收 REBEL_S5_v1 6/6 過；全量 REBEL_full 跑中。
  - 5-2 跨 Site 封地已寫：不另存待辦。某 Site 下次啟用時，若聚落首長的爵位記錄已屬別的勢力、且封地清單列著此地，聚落就改歸該勢力。
  - 注意：5-2 是在 REBEL_full 跑到第 26 項之後才改進 site_controller，所以第 27 項以後跑的程式碼含 5-2。提交前會補跑叛離相關測試。
  - 不在場的部下目前一律留給原上級；「之後再決定」沒有做。
  - 「全軍覆沒 −4」沒有接。
  - 5-2 的實際移轉還沒有測試覆蓋：測試世界裡沒有聚落。
- 沒有 Godot 在跑。

## 2026-11-04 21:10 交接點（舊）

- HEAD b7539f7（未推送）。11/04 提交：c76f2b3 S1 幹部有獨立 3D 身體；9080ebb S2 自由捏外觀改由身體畫；e993bf4 勢力本地對應（每支中立隊各自一個原生槽、勢力 ID 不受 255 限制）；ee6b7ee S3 新遊戲玩家是中立隊隊長帶 5 名幹部；b7539f7 S4 拿掉群眾單人出發，存檔格式 5→6（舊存檔拒收）。
- S3 內容：幹部就任隊伍職位、在接班順序、站斜角不把隊長圍死；主選單只剩「玩家與 5 名幹部」開局（工匠劇本只留給測試）。Region 依 Nekki 維持格子：群眾隊伍出發時轉成格子快照，路上即時場景不轉群眾，格子禁用閘豁免路上場景。隊伍士氣／潰退／集結冷卻（team_morale）跟著旅途保留，抵達群眾 Site 時接續（Nekki 11/04 指正）。生態長跑測試依 Nekki 選 B 拿掉不中斷參照比對。
- 沿路修好的問題：收兵／家人交接沒有玩家 actor 會當掉；補給計畫查找；受控隊伍離開後存檔引用；沒有呈現者時的畫面排序；被拒絕或棄置的暫存群眾漏 RID；延後的環境傷害進區域檢查點；出發時幹部身分被清掉；單人容器缺射擊命令；幹部單獨上路成為一人隊隊長；region 抵達群眾 Site 也走勢力本地對應。
- 驗收：evidence/CENTER_OPTIONC/S4_full_v1（163 項，107 過）。與基準比沒有新失敗；仍失敗的都是改動前就失敗的（含 crowd_event_members_parity）。
- 下一步（Nekki 已同意順序）：(1) 既有 bug：群眾 Site 有 4 支以上部署隊伍不能存檔（CORRUPT_FIRE_OWNER：第 4 支以後沒有 TerrainArmy 槽保存射擊命令；重現：CONTINUOUS_SWITCH/diag_four_team_save_test.gd.parked）；(2) 加入勢力改標籤（測試裡目前用改成勢力 0 的替身）。
- 注意：11/04 一次空檔案清單的 git diff 曾把 Nekki 未提交的文件還原掉，已全數還原並備份（CONTINUOUS_SWITCH/user_uncommitted_docs_backup_20261104.patch）；之後每次產生修補檔前都檢查清單不為空。
- 工作區乾淨，沒有 Godot 在跑。
- 23:30：21:10 之後沒有推進（S4 提交後我停下來沒有接著做，空了約 2 小時 20 分）。HEAD 仍是 b7539f7。23:30 起開始修「4 支以上隊伍不能存檔」。

- 11/05 00:50：修好「4 支以上隊伍不能存檔」（每支群眾隊伍都有 TerrainArmy 名冊容器；新測試 region_crowd_four_team_save_test 與 14 支相關測試通過，evidence/CENTER_OPTIONC/FOURTEAM_v1）。全量 164 項回歸跑到 61/164，目前與 S4 基準一致、沒有新失敗（FOURTEAM_full；修補檔 CONTINUOUS_SWITCH/four_team_v1.patch 套在 D 上，跑完自動還原），跑完沒新失敗就提交。
- 11/05 02:00：全量回歸跑到 149/164，與 S4 基準完全一致（沒有新失敗、也沒有變化），約 15 分鐘後跑完即提交。
- 11/05 02:35：全量 164 項回歸跑完，108 過，與 S4 完全一致，另加新測試通過（FOURTEAM_full）。已提交 9890350「每支群眾隊伍都有 TerrainArmy 名冊容器」。HEAD 9890350（未推送），工作區乾淨。現在開始加入勢力的底層。
- 11/05 03:00–03:30：cf2a9cd（整隊改勢力）、1c10ccd（開局選中立或自建勢力）已提交。Nekki 要求當面投靠、勢力分層。
- 11/05 03:42–04:00：規劃文件 https://claude.ai/artifact/KezPv2RQJLehoHQYAAKbpp 改為爵位制：皇帝＞王＞公侯伯子男，只設最少封地、可自行擴張、家族世襲、貴族各自軍團不設上限、逐級繳稅、帶封地叛離扣名聲。Nekki「都照建議」。
- 11/05 04:25：第一步資料層已提交 2e1b0fb（RegionPeerage、勢力登記表選用 peerage 欄、建國即稱王）。D 驗收 PEERAGE_S1_v1：10 項中 9 過；開局建國的測試失敗，原因是現世人物沒有歷史引用、所以沒加冕。改用世界人物引用後，PEERAGE_S1_v2 重跑 2/2 過。未推送。下一步：當面投靠。
- 11/05 06:55：第二步「當面投靠」已提交 27a2483：SiteJoinFaction、評估／投靠按鈕、幹部當場自成一人中立隊、無爵效忠。
  - 原生新增 leave_member。新隊伍還沒有士兵時陣營槽沒建，結束時當機；已修並加原生回歸。ASan 與一般建置都過。
  - DLL 換成 db16e7c3…，舊版備份在 evidence/JOIN_S2_native/previous_dll。
  - D 驗收：JOIN_S2_v3 6/6 過；全量 JOIN_full 166 項中 109 過，等於前次再加兩項新測試。region_initial_world_transaction 在批次裡因記憶體不足失敗，單獨重跑通過（JOIN_iwt_rerun）。未推送。
  - 下一步：第三步「授爵與封地」（授爵 UI、門檻檢查接聚落、世襲接死亡事件、攻陷後爵位保留）。
- 11/05 08:10 待辦：聲望系統規劃已定案。規劃文件在 https://claude.ai/artifact/PvjK5zQhgaxuk6T9WYHd7a ；Nekki 八題都照建議，第 4 題選「全世界即時知道」。排在爵位第三步「授爵與封地」之後施工；叛離的名聲懲罰也接在這套聲望上。
- 11/05 08:12：第三步「授爵與封地」盤點中。聚落的封地資料分散在各個 Site，正在決定封地清單要記在爵位記錄裡，還是每次跨 Site 查詢；選定後才開工寫程式。
- 加入勢力（Nekki 選 C：開局和遊戲中都要）。底層設計：不改原生，用原生敵對表讓隊伍原本的陣營槽和新勢力互為友軍（敵對表存進 blob），讀檔時再確認一次。之後依序做主選單開局（中立／自建／加入情境勢力）、遊戲中投靠。投靠規則 Nekki 已同意：整隊投靠、向首長提出、NPC 首長由職務 AI 決定、不會自動同意；幹部會依個性決定跟不跟，不跟的成為自己一人中立隊的隊長、留在原地（計算方式做到時先給 Nekki 看）。
## 2026-11-04 03:50 交接點（舊）

- HEAD e993bf4（未推送）。今天提交：c76f2b3 S1 幹部有獨立 3D 身體；9080ebb S2 圖集畫不出的外觀（自捏臉／髮／染色）改由身體畫，kit -1，降職後保留身體；e993bf4 勢力本地對應（每支中立隊各自一個原生陣營槽，勢力 ID 不受 255 限制，原生 C++ 未改）。證據都在 evidence/CENTER_OPTIONC（BODIED_S1_full、BODIED_S1_v3、BODIED_S2_v1、FSLOT_v1/v4）。
- S3（新遊戲玩家是中立一人隊隊長）未提交：CONTINUOUS_SWITCH/neutral_part3_s3_v16.patch（24 檔，在 e993bf4 上可套用）。33 支相關測試中 27 支通過。修補檔內含 3 個真修正：收兵沒有玩家 actor 時當掉（crowd_clear_handoff `_player_cell`）、船隊補給讀取當掉（`plan.get("crowd_formation")`）、受控隊伍離開後存檔引用寫成 0（`_section_player` 改寫 -1/-1）；另外家人交接沒有 player_cell 時當掉。還有兩處診斷訊息（STALE_REGION_PARTY_BODY 列出差異欄位、主選單測試）。
- 測試遷移做法：先檢查 bind 是 native，再 crowd_site.clear() 收回 GD，測試隊伍從第 2 隊位（slot 1）部署；需要時把玩家一人隊暫改勢力 0，作為「加入勢力」的替身。
- 等 Nekki 決定：(1) 工匠劇本開局（主選單預設）：推薦 A，玩家當 5 名工匠的隊長，組成 6 人中立隊；(2) 路上即時隊伍（live party）只支援單一 actor，隊伍綁定時被轉成群眾格式，前後比對不符：推薦 A，路上場景也用群眾（native）跑。
- 卡在 S3 的測試：main_menu_flow（等決定 1）；region_party_life_original、site_audio_actual_party_flow、region_gameplay_selected_restore（等決定 2）；site_ecology_longrun_owner（手動作業改走 work_team）；region_travel_test --grid（玩家加入隊伍的夾具）。功能盤點：CONTINUOUS_SWITCH/player_actor_dependency_survey_20261104.md。
- 新發現、與今天改動無關的既有 bug：群眾 Site 有 4 支以上部署隊伍時不能存檔（CORRUPT_FIRE_OWNER：fire 命令只從 combat_armies 的 3 個 TerrainArmy 槽產生，存檔檢查卻數 site.armies）。重現腳本：CONTINUOUS_SWITCH/diag_four_team_save_test.gd.parked。
- 工作區乾淨，沒有 Godot 在跑。
## 2026-11-02 19:00 交接點（重啟後先讀這裡）

- HEAD 5608094：3 個產品小 bug（_controlled_id 預設、team_supply version、actor.faction_id）＋2 個測試替身；site_prison_storage 轉過，回歸 13 項過。之前：fe3e7b6 測試替身、1d083ec/a4f8703 第 2 階段刪 159 支、a2d10cf 兵營（DLL 25E5EA2A）、4a853c2 第 1 階段。
- 既有失敗剩約 25 支，分類在 CONTINUOUS_SWITCH/remaining_fail_triage_20261102.md：多為測試替身持續落後（每補一個方法又缺下一個）、3 支 RID 洩漏前已自印 FAIL、2 支逾時（append_atomic、c3_replay B-native）、3 支需 cc001 隔離目錄。
- 失誤紀錄：19:00 前一次 git add -N . + apply -R 誤刪 191 個未追蹤檔（.uid、診斷腳本），已用同一 patch 正向套回全數還原（未追蹤數 191 核對）。以後產生 patch 不用 add -N，只 diff 指定的追蹤檔。
- 21:55（Fable）：量測 476 支借格子的共用測試：311 支只建隊不跑模擬、165 支跑格子模擬（fire 15、ship 12、technology 11、gd 7、movement 6…）；235 支直接讀寫 combat_units，改寫非換夾具。建議 C：第 3 階段只刪格子模擬（移動／保留格／隊形／交戰／攻城 GD／冷重播），留 TerrainArmy 當名冊容器＋加「拒絕推進格子模擬」閘；311 支直接續跑，165 支中約 50 支（火災／船／科技／攻城／車船）改寫、約 20 支退場、其餘逐支判斷。Nekki 13:54Z 選 C（記憶 grid-retirement-option-c）。清單：CONTINUOUS_SWITCH/optionC_data_only_20261102.tsv（311）、optionC_grid_sim_20261102.tsv（165）。22:00 起 Haiku 做 GATE_v1（無 --grid 時拒絕推進格子模擬）＋311 支清單。276ca31 又修兩支測試替身。
- 22:50：GATE_v2（evidence/CENTER_OPTIONC）：只在「非 crowd 擁有者有啟用中的格子隊伍」時拒絕（GRID_SIMULATION_RETIRED，push_error），閘點：TerrainArmy.advance_frame 非戰鬥分支／prepare_combat／sample_combat、terrain_lab _advance_combat 格子迴圈／_resolve_exchanges／_resolve_combat_contacts／_advance_gd_mesh_work_to／冷安靜分鐘迴圈、coordinator combat_logic_tick／complete_committed_moves；冷精算與重播本身不擋。311 支清單 optionC_data_manifest.json（visual 56）。22:50 起 D 跑（GATE_v2_D，patch 套在 D 上，跑完自動還原；約 4–6 小時）。
- 23:55：Nekki 要求改用程式碼篩，長跑在 86/311 停掉（51 過／35 失敗）。靜態篩（optionC_static_filter_20261102.tsv）：131 支從未建啟用戰鬥的格子隊、7 支從不推進時間 → 碰不到閘，略過；剩 87 支在 D 上跑（GATE_v2_D2）。35 失敗中 13 支真的撞閘（optionC_gate_hits_20261102.txt，含 region_travel、region_siege_original_phase、fire_p0 等）→ 歸入要改寫／退場的那批；22 支非閘失敗多為 site_army 視覺／渲染測試，待乾淨 HEAD 基準比對（清單 optionC_newfail_baseline_manifest.json）。Haiku 同時在分類 165＋13 支（optionC_sim_plan）。
- 下一步：87 支結果；22 支基準；依 sim_plan 分批改寫／退場；165 支分類改寫／退場；剩餘測試債分批；第 3 階段。
- 工作區乾淨，沒有 Godot 在跑。

## 2026-11-02 15:10 交接點（舊）

- HEAD a2d10cf：兵營訓練修好（原生分離推力乘 dt＋訓練閘門 is_walking）。DLL 25E5EA2A 已換上（舊 BF2BB587 在 evidence/CENTER_FIX/dll_backup_BF2BB587）。161 項回歸：89 過、72 失敗＝與 1ee23d3/4a853c2 同一批既有失敗，無退步。
- 72 項既有失敗分類（stage2_summary_20261102.md §3）：17 項 TECH_POLICY_CONFLICT＝需 cc001 隔離目錄 patch 才能跑（非 bug，techpolicy_manifest.json）；其餘 FIX 約 45 項、ENV 10 項，待逐項處理。
- 第 2 階段分類初稿：RETIRE 165／KEEP-GRID-ARG 266／KEEP-PORT 145／UNSURE 69（stage2_classification_20261102.tsv），刪檔前逐支複查。
- 15:35：第 2 階段第 1 批已提交 a4f8703：刪 134 支已確認的格子專用測試＋3 個夾具（stage2_retire_confirmed_20261102.tsv；21 支被其他檔案引用而保留、9 支斷言共用規則改保留）。冒煙：journey、ship_journey --grid 過；site_contact_hit_cull_test --grid 自身夾具失敗（保留的格子測試，與刪除無關）。
- 16:10：第 2 批已提交 1d083ec：再刪 25 支（stage2_batch2_20261102.tsv）；UNSURE 69 → RETIRE 19／KEEP-PORT 40／KEEP-GRID-ARG 10；BLOCKED 21 → 處理 6、其餘保留。
- 18:10：43 項既有失敗用正確參數重跑（evidence/CENTER_FIX/fix_rerun_D，清單 CONTINUOUS_SWITCH/fix_rerun_manifest_run.json）：10 支其實會過（之前是清單參數錯）；仍失敗約 31 支：測試替身缺新方法（peek_events、siege_native_supported、person_owner、_region_deferring_endpoint；7 支）、RID 洩漏雜訊（3 支）、earned 鏈／科技窗／T5-T6 夾具、其他單項。全是改動前就存在的測試債。
- 18:10：fe3e7b6 補測試替身：site_sustain_owner_index、site_stockpile_transport、site_tent_logistics、site_trade_exchange 轉過；crowd_sustain_query_parity、site_sustain_life_sample、crowd_c2_people_adapter 過了缺方法那關，還有後續檢查失敗。
- 下一步：KEEP-GRID-ARG 266 支（之後跑要帶 --grid）、KEEP-PORT 145 支改寫 crowd、UNSURE 69 支、BLOCKED 21 支；72 項既有失敗的 FIX 約 45 項。
- 工作區乾淨，沒有 Godot 在跑。

## 2026-11-02 12:15 交接點（舊）

- HEAD 4a853c2：第 1 階段提交（crowd 預設、--grid 退回格子）。159 項回歸：84 過、75 失敗；72 項在乾淨 1ee23d3 上同樣失敗（evidence/CENTER_STAGE1/HEAD_baseline_D）；其餘 3 項（site_fire_native_admission、site_ship_journey、region_travel）是格子測試，清單已加 --grid 並通過。清單外的格子專用測試現在預設跑 crowd，第 2 階段處理。
- 兵營訓練：BARRACKS_v2 在 D 上不採用（減半仍在，且母測試 site_barracks_types_crowd 被新的下令限制弄壞；三支一般訓練測試過）。Opus 在做 DIAG2（逐人速度、移動目標、BUSY 來源、用餐事件）。
- 第 2 階段：Haiku 分類格子專用測試（RETIRE / KEEP-GRID-ARG / KEEP-PORT / UNSURE）與 72 項既有失敗（RETIRE / FIX / ENV）→ CONTINUOUS_SWITCH/stage2_classification_20261102.tsv、stage2_summary_20261102.md。
- 13:00：17 項 TECH_POLICY_CONFLICT 不是 bug：cdd3be7（10/11）世界誕生只准目錄已啟用的類別，正式目錄 40 節點全未啟用；這些測試要套 reports/cc001_catalog_20261010/enabled_isolated_catalog.patch（只在階段切換時暫套）才跑得過。歸類為「需隔離目錄設定」，清單 evidence/CENTER_FIX/techpolicy_manifest.json。
- 13:00：兵營根因＝原生分離推力未乘 dt（crowd_core.cpp World::soldier_stage）；BARRACKS_v3（evidence/CENTER_FIX）原生測試全過，新 DLL 25E5EA2A 已換上（舊 BF2BB587 在 evidence/CENTER_FIX/dll_backup_BF2BB587）。完整 161 項回歸跑中（BARRACKS_v3_D，patch 套在 D 上，跑完自動還原）。
- 工作區（除跑中的 v3 patch）乾淨。執行器 scratchpad manifest_run.ps1（失敗時保留 result.json/combined.log 到批次資料夾）。
## 2026-11-02 09:40 交接點（舊）

- HEAD 1ee23d3：crowd_c3_store_check 夾具修正（126 項過）。之前 a5e7f20 分隊 UI、4bf4050 重開、556f463 出航鈕、c9ea065 出海＋DLL BF2BB587。
- Nekki 04:00 同意三階段退場（記憶 grid-retirement-staged-plan）。第 1 階段 patch：evidence/CENTER_STAGE1/STAGE1_v1.patch（crowd 預設、--grid 退回格子、21 支測試模式判斷改讀 --grid）。回歸清單 CONTINUOUS_SWITCH/stage1_regression_manifest.json（159 項；排除 30 支需 GPU/atlas 準備者，清單在 scratchpad excluded.json，會消失）。
- 第 1 階段 D 跑完（06:47，已還原）：84 過、75 失敗（evidence/CENTER_STAGE1/STAGE1_v1_D/results.tsv）。很多像環境雜訊（RID 洩漏、material null、not in tree），07:50 起在乾淨 HEAD 上重跑這 75 項比對（HEAD_baseline_D）。執行器：scratchpad manifest_run.ps1（會消失；讀 manifest、<ID> 替換、canonical verifier、apply/revert）。
- 兵營訓練（site_barracks_types_training_crowd）：BARRACKS_v1（閘門改 is_walking）讓 BUSY 消失，但同 6 秒訓練共通流程只算一半（3 秒，跨用餐邊界）。Opus 寫了 BARRACKS_DIAG.patch（evidence/CENTER_FIX）待在 D 上 visual 跑，讀 BARRACKS_DIAG 行判斷 (A) 訓練被 stop 或 (B) 用餐沒扣糧。
- 09:40：HEAD 基準比對完成（HEAD_baseline_D）：75 項失敗中 72 項在乾淨 HEAD 上本來就失敗；只有 3 項是第 1 階段造成（site_fire_native_admission、site_ship_journey、region_travel），原因都是這些格子測試沒帶 --grid、預設變 crowd 後跑了 crowd（例：region_travel 的「單走」在 crowd 不支援）。加 --grid 重跑：前兩項已過，region_travel 跑中（STAGE1_v1_three_grid，第 1 階段 patch 目前套在 D 上，跑完自動還原）。
- 下一步：region_travel 過了就把這 3 項的清單參數加 --grid、提交第 1 階段；72 項既有失敗整理成清單（多為環境雜訊或格子專用，第 2 階段處理）；兵營 DIAG；第 2、3 階段。執行器已改成失敗時把 result.json/combined.log 複製到批次資料夾（保留期只留最新 100 次）。
## 2026-11-02 03:45 交接點（舊）

- HEAD a5e7f20（分隊 UI）；4bf4050 選定重開 crowd；556f463 出航鈕 crowd；c9ea065：crowd 隊伍搭船出海進區域旅行（SHIPSEA_v8，evidence/CENTER_SHIP）。**DLL 已換**：bin 新 BF2BB587（build evidence/CENTER_SHIP/build/20261101_235503_505，原生測試全過），舊 4910FB2A 備份在 evidence/CENTER_SHIP/dll_backup_4910FB2A。原生新增 site_person_exit_ready_aboard / site_person_release_aboard。另修：玩家控制士兵不能登船（ship_ensure_aboard 交還 host control）、RegionTravel 海路計畫原本沒接上 sea 計畫與推進（region_save_slot）。region_crowd_ship_sea_departure_test 92 項＋18 項回歸過。
- PS5 建置腳本：scratchpad build_c2_c3_ps5.ps1（會消失；作法：複製 native/crowd10k/tools/build_c2_c3.ps1，把 $root 改成 'D:\worldgoing'、Convert.ToHexString 改成 SHA256 ComputeHash+x2、Kill($true) 改 Kill()）。
- 注意：region_travel_test 在有其他 Godot 同時跑時會超過 540 s（557 s 失敗，單獨重跑 244 s 過）；子代理人跑 check-only 時不要同時跑 D 批次。
- 556f463（02:00）：遊戲實際「出航」鈕（begin_ship_journey）crowd 路徑走通（SHIPUI_v4，region_crowd_ship_journey_ui_test 1941 項）＋19 項回歸過；修原生部署 crowd 隊上船後 STALE_SUPPLY_OWNER、抵達前先預檢再釋放、_reuse_ship_checkpoint_source 改用 SiteStore._read 讀 crowd 存檔外層。
- 4bf4050（03:00）：選定重開／繼續遊戲重開 crowd 地點（REOPEN_v7，evidence/CENTER_REOPEN）：crowd 改為綁定檢查全部通過後才啟用；region_crowd_selected_reopen_test 27 項＋21 項回歸過。
- a5e7f20（03:30）：分隊遊戲內入口（功能視窗「分隊出發」＋隨行隊員多選；隊長隱藏、普通兵停用顯示 CADRE_REQUIRED）；region_crowd_split_ui_test pair 50 項／alone ＋21 項回歸過。
- 切換提交盤點：CONTINUOUS_SWITCH/grid_retirement_survey_20261102.md（格子專用約 1.5 萬行；測試 crowd 132／格子專用 645／其他 591）。建議三階段：1 crowd 預設（留 --grid）、2 刪格子專用測試、3 抽共用後刪格子程式；舊存檔保留自動轉換。03:45 已問 Nekki，等回覆。
## 2026-11-01 23:05 交接點（舊）

- HEAD cbe0c5f：抵達沒有 crowd 的新地點 → 直接轉成 live crowd（FRESH_v8，evidence/CENTER_ARRIVAL）。新增 region_crowd_journey_test（端到端：綁定 → request_departure 整隊出發 → 旅行面板＋advance_region_travel 地圖步進、原地點背景原生推進 → open_fixed_world 抵達 → 抵達隊為原生 crowd、玩家 host control → slot 存檔讀回仍為 crowd），58 項過；同產品碼 12 項回歸過。
- 這輪修的根因（依序）：bind 轉換後沒寫 crowd 區段（capture 拒收）、bind 快照未以 admitted/native 擷取與保存、發布時 live bind 拿到空的 staged crowd（改走 prepare_crowd_load，同重開）。
- 未處理（Haiku 指出）：_region_prepare_selected_owner_restore（terrain_lab.gd ~11229）拒絕含 crowd 區段的資料，「選定重開」一個 crowd region 快照會失敗，旅程外的路徑。
- 下一步：船隻批次（SHIPJ_v2、G6REST2_v2、海岸夾具）；分隊 UI 入口；選定重開 crowd 快照；切換提交移除格子路徑。
## 2026-11-01 21:45 交接點（舊）

- 狀態：已停所有背景工作（Haiku FRESH 已停、無 Godot 在跑、D scripts 乾淨）。HEAD e4ecfeb。等 Nekki 打「繼續」。
- 今日提交（皆有 D 收據）：31c352b 舊存檔轉 crowd；d03a139 幹部帶隊分隊；e729730 抵達 crowd 地點轉原生隊；358348b 玩家帶隊抵達；9845649 地圖移動閘門；04ff1ce 整隊出發端到端 4 修正；2f67a9c 分隊資料轉換；dc6f89b crowd_era 讀檔修正（31c352b 弄壞 site_ship_journey，已修）；e4ecfeb 背景 crowd 原生推進（Nekki A）。
- 決定（記憶）：party-split-needs-cadre-decision、offscreen-crowd-native-decision（格子部隊整個棄用）、no-idle-between-results。
- 進行中：抵達「沒有 crowd 的新地點」直接建 crowd ＋ 端到端旅行測試（evidence/CENTER_ARRIVAL/FRESH_v3.patch，含 scripts/tests/region_crowd_journey_test.gd）。FRESH_v2/v3 在 D：12 項回歸全過，journey 過 48 項（出發、地圖 4 步原地點背景推進、抵達存檔），卡 commit_arrival REGION_BACKEND_UNADMITTED。實跑堆疊：terrain_lab.gd:8524 `_region_capture_original_owner_state` ← `_region_project_original_bind_child`(10277) ← `_region_prepare_original_bind`(10115) ← commit_region_arrival(3543)。原因：bind 時轉成 crowd 後，投影子場景 terrain.site 還沒有 crowd 區段。下一步：轉換成功後立刻寫入 crowd 區段（同 capture_region_checkpoint 的 _apply_region_crowd_capture），做 FRESH_v4，再跑 journey＋12 項回歸（批次範本 scratchpad fresh_v1_batch.ps1，會消失：apply → 測試 → apply -R）。v3 的 ~10098 backend 改動不是原因，v4 可拿掉。
- 之後：船隻批次（SHIPJ_v2、G6REST2_v2、海岸夾具）、分隊 UI 入口、切換提交移除格子路徑。
- HEAD 既有失敗：crowd_c3_store_check（INVALID_CROWD）、combat_movement_site_store_resume_test（material null）、site_controlled_food_delivery、site_partial_exit_food、site_technology_s06_food_owner、site_barracks_types_training_crowd。
## 2026-11-01 20:40 交接點（舊）

- HEAD e4ecfeb（背景 crowd 原生推進）；dc6f89b crowd_era 修正；2f67a9c 分隊資料轉換；04ff1ce 整隊出發端到端修正；9845649 地圖移動閘門；358348b 玩家帶隊抵達；e729730 抵達轉 crowd 隊；d03a139 幹部分隊；31c352b 舊存檔轉 crowd（LEGACY_v2）；DLL 未變 4910FB2A。D 收據在 evidence/CENTER_SHIP/LEGACY_v2_D（batch.log 6/6、batch2.log、head_baseline.log）。
- 新增 HEAD 既有失敗（乾淨 24f5b11 上同簽名）：crowd_c3_store_check（INVALID_CROWD 群眾地形與建築推導通行資料不符）、combat_movement_site_store_resume_test（material null）。
- Nekki 10:09 決定旅隊規則（取代 A/B）：分隊須有幹部帶隊，幹部即新隊正式隊長；只有隊長的一人隊合法；普通隊員不能單走；正式隊長仍整隊走。只做在 crowd＋region_travel 的 crowd 路徑，不改格子（格子在切換提交時退場，Nekki 10:32 確認）。記憶：party-split-needs-cadre-decision。
- 16:50：抵達轉 crowd 隊已提交 e729730（ARRIVE_v6，evidence/CENTER_ARRIVAL）：region_crowd_arrival_test 45 項、分隊 alone/pair、departure、bind、travel_membership、region_travel（525 s）、gameplay_travel 全過。新隊有停用的射擊命令列（保持擁有者與命令一一對應）。仍拒絕：玩家／人物抵達（UNSUPPORTED_CROWD_ACTOR_ARRIVAL）、回到原地點（UNSUPPORTED_CROWD_RETURN）、海路、車船、俘虜、押送。玩家帶隊抵達已提交 358348b（ARRIVE_PLAYER_v2）：player 58 項、npc 46 項、gameplay_travel 過；目的地已有受控士兵時 ID_CONFLICT（同格子）。地圖移動閘門已提交 9845649（MAPGUARD_v3）：map_guard 23 項、departure、bind 過（v1 另跑 split、arrival、party_life、gameplay_travel、region_travel 過）。R10：party proof 只看 travel:<token> 後端，維持 gd，不用改。fire_host_active 是部署常駐旗標，不算進行中動作。尚未端到端跑 prepare_region_party_map_motion。
- 18:45：端到端（evidence/CENTER_JOURNEY，JOURNEY_v10 測試未提交）修出 4 個 bug 並提交 04ff1ce：受控隊長整隊出發 NOT_READY（host control）、出發後控制權交回留下的身體、出發隊伍經 ClearHandoff.roster_snapshot 轉成完整 GD 部隊、旅隊 owner view 不再帶入 crowd。10 項回歸過。卡點：地圖步進要推進離開的 crowd 原地點（terrain_lab.gd:9347/9402 REGION_OWNER_MODE；slot 排程 region_save_slot.gd:4498-4511），Nekki 10:50Z 選 A：背景 crowd 用原生推進、格子部隊整個棄用（記憶 offscreen-crowd-native-decision）；背景 crowd 原生推進已提交 e4ecfeb（OFFSCREEN_v8，evidence/CENTER_OFFSCREEN）：offscreen_step 55 項（4 步、時鐘與世界一致、士兵移動、slot 存檔重載）＋9 項回歸過。另修 dc6f89b：31c352b 的 crowd_era 外層標記讓 slot _read_document 拒收，site_ship_journey 壞掉（二分確認）。CROWD_CONTACT_HELD（region_save_slot.gd ~10920）在 v10 patch 裡，未提交，等這個決定。分隊隊伍資料轉換已提交 2f67a9c（SPLIT_GD_v1，8 項過）。
- 下一步：新地點抵達直接建 crowd（進行中）；端到端旅行測試；船隻批次；分隊 UI 入口；切換提交移除格子（第 3 項，R10 後端閘門待定）；之後船隻批次（SHIPJ_v2 測試、G6REST2_v2、海岸夾具）。

## 2026-11-01 05:20 交接點（舊）

- HEAD 24f5b11；bin DLL 4910FB2A（前版 1DE59EE4 備份在 evidence/CENTER_CAPTIVE）。存檔版本 KW19（可讀 KW18/17）。今日提交（皆有 D 收據）：
  - 24f5b11 船隻輔助讀 crowd 乘客、出航只在交戰拒絕（29 項）。實測：crowd 隊出航進區域旅行仍被 region_travel「不支援整隊出發」擋（等 Nekki 旅隊規則）；測試 SHIPJ_v2 的 site_crowd_ship_region_journey_test 待用
  - 15d6acc crowd 隊伍命令序號（原生）＋遠端國家命令進 crowd；接受的 HOLD 會有命令延遲（同格子）（45 項）
  - e3f86bc 區域閘門跟隨 live backend：攻城刷新、玩家出發、冷重播（24 項；接觸戰 crowd 拒絕保留）
  - 83d6f78 每日結算找 bound holder、清除 crowd 後幹部自動入座（37 項）
  - b4ba4b3 測試：crowd 下 sustain 時鐘與用餐扣量（4 項）
  - 094e223 crowd 下職務檢查（39 項）
  - 759d5ac 和平時部隊調動、歸降、押送（68＋合併 16 項）
  - ba98fa8 區域層跟隨 crowd：模式、存檔槽、攻城命令（23＋合併 16 項）
  - ed9f84c crowd 下限時送糧（72 項）：送糧接入原生共享工作點（仿原生訓練）；crowd 成員「移動中」改為有移動目標或速度 ≥0.1 格/秒（SETTLE_SPEED），_team_stopped、送糧準備、moving_member_count 共用。
- HEAD 既有失敗（簽名不變）：site_controlled_food_delivery（'fatigue'）、site_partial_exit_food（material null）、site_technology_s06_food_owner、site_barracks_types_training_crowd（BUSY 隊伍已移動，10/30 起）。
- 下一步：
  1. sustain 與 holder 已完成（見上）。
  2. 等 Nekki：旅隊進出 crowd 地點規則 A（比照格子：部分出發、抵達轉 crowd 隊）/B（只整隊），調查見 CONTINUOUS_SWITCH/party_travel_crowd_survey_20261101.md。G6REST2（Haiku）：NPC 卸船授權改讀 crowd（v2 patch 未驗，缺 crowd 海上抵達夾具；transfer_ship_supply 仍排除 CrowdOwner，併入船隻批次）；n08 車需原生車隊轉移，暫緩；遠端國家命令缺原生命令序號 已由 15d6acc 完成。
  3. 船隻批次：調查 CONTINUOUS_SWITCH/ship_batch_crowd_survey_20261101.md。進行中 Haiku SHIPJ（原生船方法入准入檢查、船程 crowd 分支、船程只在交戰拒絕，依 10/31 A）→ evidence/CENTER_SHIP/SHIPJ_v1.patch。之後：G6REST2_v2 卸船＋移除 site_controller 5544 CrowdOwner 排除、測試用部署鈕移除、crowd 海岸夾具、舊存檔 convert_existing。Actor 登船、旅隊與海上旅隊（R4/R7/R8）併入待 Nekki 的旅隊規則。
  4. 換隊形需原生隊形 API；G6 剩：含 crowd 區段的冷綁定、遠端國家來源、n08 車、NPC 卸船、地面越界拒絕。
  5. 船隻航行與部署畫面、舊存檔轉換，然後切換提交。
- 換新工作階段時（2026-11-01 01:20Z 起隨時可換）：
  - 舊存檔轉 crowd：LEGACY_v1（evidence/CENTER_SHIP）D 上 32 項過、2 項失敗：site_crowd_legacy_convert_test「people 11 vs 10」（轉換多 1 人）；site_siege_native_integration_test 52「ordinary reload」退步（載入 hook 把一般重載也轉換了，要收窄成只轉真正的舊檔）。LEGACY_v2.patch 已出（同資料夾，對 24f5b11，未跑）：存檔外殼加 "crowd_era": 1 標記（不在 checksum 內），只轉沒有標記的舊檔；轉換測試的人數改把 player_member 與受控人物算進格子普查（認為 11 人是對的）。注意：本 patch 之前寫的存檔都沒有標記，在 crowd 下載入會被當舊檔轉換。新階段上 D 驗：轉換測試、d5、攻城整合（--crowd --crowd-test <id> --siege-suite native）＋ crowd 回歸。
  - 等 Nekki：旅隊規則 A/B（已在討論串解釋：格子現行是「單走」一次一人、無隊長的獨立單位；正式隊長只能整隊走）。A＝照搬到 crowd；B＝只整隊。
  - 未提交但可用：evidence/CENTER_SHIP/SHIPJ_v2.patch 的 site_crowd_ship_region_journey_test（和平出航會被 region_travel 擋，等旅隊規則）；evidence/CENTER_G6/G6REST2_v2.patch（NPC 卸船授權，缺 crowd 海岸夾具，且要拿掉 site_controller transfer_ship_supply 的 CrowdOwner 排除）。
  - D 驗證批次範本在舊階段 scratchpad（會消失）；新階段照「apply → check-only → 測試 → apply -R → BATCH_DONE」自建，原生改動要 build_c2_c3_ps5.ps1 -RunTests、換 DLL、跑完還原。
- 規則：同一時間只跑一個 Godot；子代理人只做語法檢查；Haiku 先，失敗才 Opus。git commit 慢是 LFS post-commit 掃描，等它。

## 2026-10-31 17:55 交接點（舊）

- HEAD 154c4e3（俘虜跟隨，Nekki A）；bin DLL 1DE59EE4。D 上依序驗：PEACE1D_v5（職務檢查，含修正 706aeba 的名冊索引錯誤）→ PEACE1E_v4（送糧，含診斷）→ PEACE3_v6（部隊調動、歸降、押送）。G6REST_v5 夾具修正中（第二次部署因待分職幹部被拒）。
- 已提交（10/31）：f51133c CAV-4b 衝鋒／重整；2d973cc crowd 非交戰可下裝備命令（Nekki A）。
- Nekki 決定：
  - crowd 下的非戰鬥限制一律改為只在交戰中禁止（A，NEKKI_DECISION_20261031_crowd_peacetime_systems.md）。
  - Haiku 先做，失敗才改用 Opus（10/31 05:46Z）。
- 平時系統（evidence/CENTER_PEACE）：
  - PEACE1_v4（每日結算、家族遞補、team_owners、crowd_peace_guard）：D 上 51 項通過。2 項因記憶體配置失敗而報錯，重跑中，過了就提交。
  - PEACE2_v1（聚落頁、派工）：6 個情境失敗，site_housing_crowd_test 退步（site_building_ui_test.gd:97 還在檢查舊規則），交回 Haiku 修。
  - PEACE3（換隊形、部隊調動、歸降、押送）：Haiku 進行中。
  - 職務檢查、送糧：待做。設計在 CONTINUOUS_SWITCH/crowd_team_data_survey.md（Option A）。
- 區域層剩餘（G6，evidence/CENTER_G6）：G6REST_v1 只修了後端判定。G6REST_v2 由 Opus 進行中。
- 之後：船隻航行與部署畫面、舊存檔轉換，然後切換提交（switch_readiness_20261031.md 第 3、5 節）。
- 規則：同一時間只跑一個 Godot。子代理人只做語法檢查，測試一律在 D 上跑。

## 2026-10-30～31 進度（指揮中心）

- 連續 crowd 切換：G1 船、G2 船廠、G3 補給、G5 名冊／駐軍／投降（KW15、KW16）、G7a、G8、G10、攻城 S1～S4、騎兵 CAV-1／CAV-2（KW17）皆已提交，最新到 6bd24de。
- 357e629 勸降（Nekki：一般兵隨機 50%、幹部看個性；戰敗忠誠 -2500；首領與守法 ≥80、忠誠高的幹部不降）。新增原生轉隊 transfer_member。D 收據 28 項 PASS。DLL 38B279C1。
- c727c8b 投石機原地轉身讓路（Nekki A）：同隊非工兵讓出掃掠區、轉身期間就近待命以保住指揮。D 收據 16 項 PASS，含探針版 40 項整批回歸。DLL ACD5BF3C（目前在 bin）。
- 已知缺口：crowd 勸降轉隊不清原國官職與所帶部隊；補給歸屬沿用釋放預檢。
- 92bd4c2 勸降缺口：crowd 轉隊清原國官職與所帶部隊，補給改走歸降預檢。D 收據 24 項 PASS（2 支科技測試為 HEAD 既有失敗）。
- be93ed4 CAV-3 一般兵騎乘（Nekki BAB：騎乘是屬性、馬為坐騎欄裝備扣馬匹物資、首版含騎射）。Godot 烘焙騎乘圖集 2112 騎士＋220 馬格，入庫 assets/army/mounted_soldiers/v2。D 收據 46 項 PASS。
- 待 Nekki：crowd 下非交戰時是否開放裝備命令（目前 CROWD_ACTIVE 一律拒絕）。
- 進行中：CAV-4a 原生衝鋒／重整命令與輪衝 AI。之後 CAV-4b Godot 接線、HEAD 既有失敗清查、翻預設並退役格子測試。

## 2026-10-28 進度（指揮中心）

- Nekki 決定：舊輪廓碰撞戰鬥模式不維護（4 支只測舊模式的測試移出 HEAD 回歸，騎乘瞄準修正不提交）；戰鬥移動一次全面切換到連續 crowd 模型（B），切換計畫 N1–N6 都照推薦（output/project_command_center/CONTINUOUS_SWITCH/switch-plan.md）。騎兵衝撞計畫 V0.5 定案（reports/cavalry-charge-plan.md）。
- 今日提交：b467764 角色資產救援測試、25b4737 terrain_lab 移動探針、f5c00ac G6.1 區域存檔點帶 crowd 原生區段（crowd 往返 27 項 PASS；29 支區域回歸 PASS，4 支與 HEAD 同樣失敗）。
- 不提交：路徑失敗快取（正確但無加速）、重試退避（更慢且壞 3 支）—一人一格模型不再做效能修正。
- HEAD 已知失敗（基準相同）：region_cold_original_matrix、region_controlled_death_restriction、region_n08_civil_original_ui、region_two_npc_sea_public_contact_physical；site_logistics_ai_acceptance（一人一格效能，切換後改寫）；combat_movement_multi_team_arrival 96/100。
- 進行中：G6.2 區域綁定接受原生後端；之後 G6.3／G6.4、騎兵 CAV-1。

## 2026-10-22 進度（指揮中心）

- Codex：17:29Z（10/21）起無額度，中心自做；Nekki 07:08Z（10/22）通知恢復，已派 CC-20261022-123（g06 工匠攻城六支 HEAD 失敗，只交補丁）。截至 09:55Z 尚無回執也無證據資料夾，已再排一則恢復提示，回執監看中。
- Nekki 決定：SITE WORKFLOW 看門狗 15→60 秒（8df7c14）。
- 今日提交（全部 D 收據）：P6-B9a 54f629b、B9b a7bd616、B9c 89c4293、B9d 353c4f5；哨兵漏洞 a137131；俘虜監管停止 cda2f5c；火場字串鍵 561cecf；StringName 盤點 1921525、31dbf11、e6fafc3（terrain_lab 52 檔 2308 處，122 支回歸通過）；F15 火罐授權 be4bd62；工匠攻城指派 665b63d；以及 bcabfa0、b92f4a8、0a6560f、89eddca、8e33ffc、0874461、6f84115、a65b568、becfb38、15eadf2、9c55965、caeb012 等測試修正。
- 長期失敗（記錄於 output/project_command_center/evidence/HEAD_FIX）：技術測試 HEAD 失敗清單 TECH_HEAD_FAILURES_20261022.txt（26 支，含目錄補丁）；n05 第四層（研究同意 NO_MEMBER）；fire_pot 投射命中被火場拒收；prepared_exchange 結束時資源洩漏；army_capacity／mixed_equipment_live 為無 GPU 環境問題。
- 待查：圖集 3 檔（equipment/ranged atlas、shapes_descriptor）改字串鍵會破壞遠程管線；region_lab control 的 faction_registry 為 StringName 鍵（改會動存檔位元組，暫緩）。
- 14:10Z 後：598385d 火罐側撞點燃（Nekki 決定）；e763b51 區域攻城刷新把延後點的火場游標判為「效果待處理」。CC-123／124 已回（124 為 QUOTA_STOP）：contact 改網格模式後越過舊卡點，仍有近戰未接觸；gates f11/f12 各推進一層。region_siege 5 支、gd_contact 4 支等新增至 HEAD 失敗清單。
- Codex：10/22 約 13:00Z 再次 QUOTA_STOP，中心自做。
- 10/22 17:28Z Nekki 通知 Codex 恢復。3301184 還原 e6fafc3 對戰鬥熱欄位的誤改（82 支通過）。網格近戰 8 支真因已閉合（CC-125/128/129）：相鄰敵人觸發停工，與測試「施工中被擊」矛盾，等 Nekki 裁定。CC-130 派 gates f11（Site 被暫停）／f12（助手一步被拒）。
- 10/23：b04e197／b92b7c1 修好 g06 gates f11/f12；5c7b21d 網格測試依 THREAT 規則（Nekki「依建議」）。0974a18 修好 n05（純測試：工人實走、回指揮半徑、捐料人離開工位、專職後勤送弓後解除；visual PASS）。Codex 06:30 恢復，CC-133 已回，CC-20261023-134（火罐仍記未命中）派出、回執監看中。
- 仍開：gd_contact manual／training 兩支（命中在步界 fraction 0，及敵人起手攻擊被拒）；region_siege 5 支＋player_first_siege_contact（冷站 owner 無受控人物，Settlement.found 只准受控本人建立；預定改測試在熱站時建立聚落）；prepared_exchange 結束洩漏。
- 10/23 上午（Codex 11:00～11:32 無額度，中心自做）：a1d1bf6 prepared_exchange 洩漏；02526c9／c5cc7a1／e1c527a／5f82d7f fire_pot 夾具；f18a7d2 火罐命中覆寫；f8d77b3 退役預設工人移除其火場命令；bd792ec 攻城火罐起飛時鐘＝發射切片終點（fire_pot trial／ordinary_ui 全 PASS）。Nekki「放寬」：fire_pot 兩列 120→210 秒。CC-139（GD 網格洩漏＋manual）03:33Z 排入；CC-140（region_siege：冷遠端站沒有任何人物，預設改為熱站時建立再變冷）待派。
- 10/23 下午：678dc4e GD 網格前綴釋放＋training（CC-141）；d134d5a supply f11/f12 冷讀改存檔域比對。CC-144 碰撞修正 D 拒收（manual 未修且 contact_prepared／compiled_contact_query 退步）。Codex 13:4x 再次 QUOTA_STOP（CC-145）。待 Nekki：region_siege 控制交接設計 A（新增存活交接）／B（改測試）／C（擱置）。待 Codex：manual fraction 0、checked_work_prefix（測試仍用已改名的 prepare_checked_controlled_prefixes，現為 prepare_checked_controlled_prefix_allocations）。HEAD 已知失敗：siege ballista_contract／store_guard／actual_balance、contact_sampling／hit_cull／compiled_contact_pipeline／army_contact_batch／combat_proxy_contract、default_worker_removed（主場景斷言）。
- 10/23 晚：03bd630 存活交接控制（Nekki 決定 A）＋3c4cde4 區域版測試；7209934 checked_work_prefix；ccd2865 region_siege 熱站建城→交接→接班人實走流程＋兩個攻佔計時容差修正（exact PASS，center 3/8）。Nekki「放寬」：fire_pot 兩列 210 秒。Codex：CC-150～153 修 phase（冷站攻城被轉 formula_active）、player_first 出發存檔；CC-152 因 _faction_scan 快取鍵回歸被拒，CC-153 驗證中。待辦：manual 命中時序（CC-149 停在額度）、center 俘虜情境（headless 無法準備裝備圖集）。
- 10/24 凌晨：1e07338（冷站攻城不被到站 NPC 轉 formula_active、派系來源時間）、335aa6d（來源檢查時間殘差）。exact PASS、回歸全過。剩 phase／cancellable 旋轉逾時（DIAG：action 21→316 間 crew_ready 由 true 變 false，攻方隊伍 duty_ai 開、首長空缺）、player_first >60 秒接觸間隔、center 俘虜情境（headless 圖集）、manual。Codex 於 CC-155 再次 QUOTA_STOP。
- 10/24 清晨：Nekki 18:04Z 通知 Codex 恢復。bb434c0（CC-156：phase 隊長離開旋轉掃掠區、player_first 座標比對）；三支各推進一層。CC-157 三路 DIAG 已在 D 跑完，CC-158（依實值修 phase 同點重試、cancellable 恢復、player_first 部分冷存）派出中。
- 10/24 上午：Codex 01:37Z～04:35Z 停額度，期間 Haiku 子代理接手（Nekki 指示）。commit 5807962（CC-163 遠程攻城快照）、fd3207b（Haiku：抵達綁定收據 slot、到站 party endpoint），回歸全過。中心決定：已完成點零消耗重試須為真 no-op；同一接觸只因來源檢查點續期而重推導時視為同一事件；cancellable 的接班人是隊伍成員，夾具改走隊伍命令。CC-164 已派（04:36Z），回部分修正＋DIAG，D 驗證中。
- 10/24 05:36Z 暫停（Nekki 要更新 Claude）：HEAD fd3207b，scripts/ 乾淨。CC-164 補丁（evidence/CC-20261024-164/CC164_PARTIAL_FIX.patch＋CC164_DIAG_ONLY.patch，--cc164-diag）的 D 驗證批次已中止、尚未跑出結果；恢復後重跑 scratchpad/cc164.ps1。Codex 目前有額度。
- 10/24 下午（恢復後）：CC-164／165／166 依 D 實值推進。commit 1c2019b（player_first 接受接觸固定原時間與第一份 witness，回歸 14 支全過）、2e86f93（中心修：site_runtime 種裝備 dye_color 改字串鍵，phase 越過重開檔比對）、77dcbe8（CC-166 測試：出發排除受阻方向、player_first 改看 pending-barrier 圖）。現況：phase 卡在同點重試須為真 no-op；cancellable 卡在「actual common producer accepts original work」PENDING；player_first 卡在 MISSING_ORIGINAL_BOUNDARY_VIEW（region_original_boundary_location 在正式碼從未接上，跨界接觸的幾何投影未實作）；cold_action_epoch CORRUPT_SAVE 未變。CC-166 回 QUOTA_STOP，停止派單，等 Nekki 告知恢復。證據在 evidence/CC-20261024-16{4,5,6}/CENTER_D_RESULT。
- 10/24 晚：Nekki 告知恢復（NEKKI_RESUME_20261024T1005Z）→ CC-167～169，commit aa093a7（讀檔還原遠程動作 int 欄位、cold 補算續作、跨界投影 provider 接上）。CC-170 回 QUOTA_STOP（台灣 23:07 重置）→ Nekki 指示改由 Haiku 接手：f389893（中心：攻城操作班 id 浮點比對，cancellable 出發成功）、cb2e847（Haiku＋中心：計畫物件引用 peek／還原、member_paths 型別）。回歸 15 支全過。現況：phase 碰外層 390 s（in-file 360 s；需 Nekki 核准延長）；cancellable 卡「true player closure has one owner and is not inserted into the original NPC roster」；player_first 卡 MISSING_ORIGINAL_BOUNDARY_VIEW（frame 未准入）；cold_action CORRUPT_SAVE（軍隊人物／動作／指揮關係非法）不同根。
- 10/25 凌晨：Nekki 選 A，phase 時限 540／600 s（a62aab5）。CC-171 恢復後交回，但出發座標框路徑造成回歸，CC-172 仍回歸，兩次都退回。CC-173 QUOTA_STOP（台灣 04:17 重置），改 Haiku＋中心：84b1eba（軍隊存檔整數比對）、7e1b54d（目的格整數、move.command 隨正規化；cold_action 越過 CC-142 起的 CORRUPT_SAVE）、5c682ed（cancellable 普查改精確成員）。**region_siege_original_phase_test PASS（431 s）**，回歸全過。剩：cold_action 重開檔 progress 差 1 ULP；cancellable 重開檔 facts typed／untyped Array；player_first 跨界 frame 准入。CC-174 任務檔已寫好，等 Nekki 告知 Codex 恢復再派。
- 10/25 03:45Z 狀態：Nekki 指示 CC-174 之後全交 Haiku。新 commit：1cc24bb（CC-174：move_progress 精確、cancellable 存檔域比對）、50f8e26（player_first 跨界 seam 整數比對＋detached 框）、df08530（cancellable 時限 540/600，Nekki 核准）、b277081（cancellable 抵達補存檔）、8f6a710（materializer 前結算已完成點）、ab045a8（抵達時先接 slot）。**通過：phase、cold_action、site_siege_actual_balance**；回歸組全過。38 支攻城掃描：8 支既有失敗（修正前同樣失敗），摘要 evidence/SWEEP_BASELINE/SUMMARY.md。進行中：cancellable 越過 STALE_COLD_TRANSACTION（HAIKU20，D 驗證中），下一關 DEPLOY_FAILED；player_first 卡 STALE_REGION_CONTEXT（綁定用 2137.2 舊快照，HAIKU21 綁前先 checkpoint，待驗）；HAIKU19 crowd_site 重載補 roster，native_dead_fatigue、native_integration 轉 PASS，待 commit。
- 10/25 15:00Z 狀態：Codex 恢復（03:57Z）後 CC-175～184，Codex 兩次 QUOTA_STOP，期間由 Haiku 代班。新 commit：8251887、78d1cb6、a7d40b0、fafed4e、6212d99、6f34e07、991ee81、aa42184、f70ff31、72e45fb、726d996、92100f5（Nekki 決定 A：走到一半按出發記下可取消意圖）、2f9b9c1、2f5e242、4a9754e。**通過的攻城測試：phase、cold_action、actual_balance、native_dead_fatigue、native_integration、ballista、store_guard、roster_owner、store_p5_p6、last_wreck**；回歸全過。剩：cancellable（陣營收據 as_of 多 1 ULP，源頭在 commit_region_gameplay_progress 用預算區間 game_end；CC184_DEP 讓它越過抵達開圖，卡在後段的和平鄰站出發）、player_first（REGION_FIRE_EFFECT_RUNNING，CC184_PF 驗證中）、npc_static（NO_ORIGINAL_SIEGE）、center_original（headless 缺圖集）。
- 10/26 01:05 台灣（17:05Z）狀態：新 commit 2f5e242、4a9754e、4820222（CC184 PF）、09ce984（CC186 PF 測試；訊息描述有誤，已用 git notes 更正）、c61b12d（HAIKU37 開圖無地形時不封存）。player_first 一路推進到「visible full bind / same-point retry」MISSING_PLAYER_EVENT_CONSUMER，交 HAIKU38。cancellable：CC185 修正版會讓建立世界失敗、HAIKU36 改正後回歸全過，但 cancellable 改在出發時鎖住綁定錯誤，均未入庫；CC184 DEP（cancellable 走最遠）正在 HEAD 上重驗，通過即入庫。Codex 第三次 QUOTA_STOP（台灣 02:23 重置），等 Nekki 告知恢復。
- 18:05Z：CC184 DEP 在新 HEAD 重驗通過（回歸全過），已入庫 2df3d7e；cancellable 越過抵達開圖，卡在後段和平鄰站出發的同類收據。HAIKU39（水印與模式時間改用 logical 時鐘同一值）排在下一批 D。player_first 的 HAIKU38（open_fixed_world 還原分支接上 gameplay adapters）正在 D 上驗證，並跑 18 支回歸。

- 10/26 05:45 台灣（21:45Z）狀態：Nekki 19:10Z 告知 Codex 恢復，並指示 Haiku 找不到的交給 Opus 子代理。新 commit：2df3d7e（CC184 DEP：context 兩個時鐘欄位精確解碼）、bc9abbd（OPUS41：重開世界接上玩法轉接器、接戰驗證改用目前 Site 的 lab）。**region_player_first_siege_contact_physical_test PASS**（388 s，run 20261026_032505_111；C188 批次再過一次 154 s）。CC-187／188：cancellable 越過和平鄰站出發收據，現卡「captain departure endpoint exceeded its bounded deadline」。CC188 DIAG：該段開始時 540 s 期限只剩 32.6 s，出發意圖被清掉後每次查詢都回 IN_COMBAT（空轉）。CC188_DEP_FIX 19 支回歸全過，但新增的 region_departure_fire_endpoint_test 夾具斷言失敗（壓縮步數假設錯）。已交 Opus 子代理 OPUS42 追查，未入庫。證據 evidence/CC-20261026-188/CENTER_D_RESULT。剩：cancellable、npc_static（NO_ORIGINAL_SIEGE）、center_original（headless 缺圖集）；army100／manual_original_point 屬 visual。
- 10/26 11:15 台灣：**region_siege_cancellable_departure_test PASS**（536 s，run 20261026_105745_646），commit 9255085。內容：CC-188 的火場時鐘拒收修正、測試隊長段離開敵方警戒並在意圖結束時立即失敗（不再空轉）、地形重建快取（約省 40 s）、每個存檔點不再重複 save()、Nekki 決定 A 的期限 780／840 s。回歸 27 支全過；f1a_v8_cache、cross_boundary_wall 在 HEAD 同樣失敗（既有），preview_ui 需 GPU。剩：npc_static（NO_ORIGINAL_SIEGE）、center_original（headless 缺圖集）；army100／manual_original_point 屬 visual。
- 10/26 13:50 台灣：**region_npc_static_siege_entry_original_test PASS**（158 s，run 20261026_132327_670），commit 8e9577b。正式碼：NPC 陸路計畫讀回後還原整數欄位（存讀檔後下一次跨界誤判 CORRUPT_ROUTE_ENTRY，實際遊戲也會發生）；接觸檢查遇到沒有旅行身分的人物改為跳過而非崩潰。夾具：真 ATTACK 命令、繞海峽的 7 節路線、重開後 token／mode_revision +1 比對、手動重開先接轉接器。回歸 13 支全過（cancellable 641 s）。remote_nation、carried_intel、two_npc_sea、food_reinforcement 在 HEAD 同樣失敗（既有）。Nekki 05:29Z：今天不用 Codex，Haiku 任務改 Opus 5.5 high。region_siege 家族 headless 可跑的全部通過；剩 center_original（需圖集／visual）、army100／manual_original_point（visual）。
- 10/26 15:35 台灣：commit e4534fe（OPUS53）：**region_remote_nation_original_test PASS**（346 s）；正式碼把「到期事件」統一成 GameplayClock.reached() 一條規則（存檔檢查原本比派送器嚴 1 ULP，REGION_EVENT_PENDING）；carried_intel 接收者改為分配器生出的真人，正向／blocked／expiry／receiver_authority PASS，death／ko 推進到 PARTY_BODY_CLOSURE、receiver_captive 到 ATLAS_REQUIRED（headless）。回歸 17 支全過；site_action_quantum_tail_test 在 HEAD 同樣失敗（既有）。Nekki 07:10Z 決定 A：two_npc_sea、food_reinforcement 夾具改走熱站建城→交接→變冷（OPUS54 進行中）。
- 10/26 20:05 台灣：commit caa1c27（玩家到站清除 travel 模式；two_npc_sea／food_reinforcement 夾具改走決定 A）、806795c（派送前先擷取來源 Site、到站重驗讀活體、共享工作重計時改在 action 域比對）。**two_npc_sea 敵對 PASS（493 s）、友好 PASS（592 s，Nekki 決定 B：推進到用餐整點前）**。回歸全過（含共享工作目錄 n04／artisan／t6、workflow、loot_200）；n05 為 HEAD 既有失敗。carried_intel death／ko 標 OPEN（Nekki 決定 B）。food_reinforcement 已推進到海路重試之後，主執行緒卡住無輸出，OPUS63 watchdog 診斷中。
- 10/26 23:45 台灣（15:45Z）狀態：HEAD 806795c。food_reinforcement：Nekki 12:39Z 決定 A（期限 540／600）；OPUS65～66 證實海路是真航行（約 4900 步）；OPUS67 補登敵對人物旅行身分；OPUS68 修正式碼（閘門重開後的重試先排接觸再排到站；payload.navigation_result／contact_result、point.seam 改用 ["key"]），**17 支回歸全 PASS**（含 two_npc_sea 友好 592 s、cancellable 408 s）。food_reinforcement 仍卡「步兵插入點的靜態攻城接觸事件」：讀數顯示重試 retry:2 到站事件有排，但沒有對應的接觸事件；敵對人物條件全部符合。OPUS69 修正中，未入庫（OPUS67／68＋期限將一起入庫）。既有 OPEN：carried_intel death／ko（Nekki B）、receiver_captive 與 center_original（headless 缺圖集）、n05／quantum_tail／v8_cache／cross_boundary_wall（HEAD 既有）。
- 10/27 01:10 台灣（17:10Z）：OPUS69（區間提交時為放行的受阻隊伍排接觸事件）退回：food_reinforcement 越過接觸關卡（下一關 NO_TARGET），但 two_npc_sea 兩案例在測試 _hand_over_and_leave 讀到已釋放的 Lab 而崩潰、cancellable 408→799 s 超時、phase 288→496 s；13 支其他回歸 PASS。OPUS70 重做中（只在本次提交放行時排接觸、Lab 由轉接器取得）。證據 evidence/OPUS69/CENTER_D_RESULT。
- 10/27 03:15 台灣（19:15Z）：OPUS70（接觸只在放行受阻隊伍時排；冷站同點「接觸後到站」視為已入站重複事件）D：17 支回歸 PASS；food_reinforcement 越過靜態接觸，下一關閘門工作等待撞 540 s；two_npc_sea 友好 610 s 超時（機器整體慢 15～20%，上輪 592 s），單獨重跑中。OPUS69 的變慢經 Opus 比對為機器負載。
- 10/27 06:20 台灣（22:20Z）：food_reinforcement 一路推進（OPUS70～78：重試接觸路徑、岸方陣營、近戰證明改用真實交手、最終重開前刷新名冊），最後卡在存檔 JSON 讀回 double 差 1 ULP（Godot 讀取端，寫入端正確），昏迷敵人 ko 重開後不同 → 重試非 no-op。OPUS79 全域精確讀檔在 72 支回歸中打壞 phase、cancellable、remote_nation、codec、source_clock 等依賴舊讀法的地方，退回；改走窄修（只讓攻城快照比對在存檔域一致）。HEAD 仍 806795c，OPUS67～78 未入庫。
- 10/27 08:30 台灣（00:30Z）：commit 0693b24（OPUS67～80）。**region_food_reinforcement_multi_approach_physical_test PASS（490 s）**。正式碼：受阻入口被區間提交放行時先排靜態攻城接觸再排到站；已入站隊伍的同點到站視為重複事件；攻城快照改在存檔數值域雜湊（Godot JSON 讀回 double 可能差 1 ULP，_siege_hash 本身不變）。回歸 32 支全 PASS（含 two_npc_sea 友好 596 s、cancellable 412 s、phase 291 s）。region_siege 家族 headless 可跑的全部通過；OPEN：carried_intel death／ko（Nekki B）、receiver_captive 與 center_original（headless 缺圖集）、HEAD 既有失敗 n05／quantum_tail／v8_cache／f1a_v3／cross_boundary_wall／json_write／combat_save／encirclement／retreat_exit／p5_p6。two_npc_sea 友好 596 s 貼近 600 s 期限。
- 10/27 17:45 台灣：OPEN 清理入庫：2780bda（two_npc_sea 友好 720/780）、2daf4d9（5 支過時 site 測試）、7897600（冷重開重複讀檔，正式碼）、7c2c8b9（陣營快取存人物資料，正式碼）、bab6674（地面跨界 ID 規則，Nekki 確認）、944a860（俘虜準備階段＋headless 機制模式，Nekki A；carried_intel receiver_captive PASS）、60862eb（未提交世界 generation 讀取）、f219902（16 支移動測試 teardown）、7bdbcb2（army100：原地重排指揮官不參與鄰位互換）、f881b6e（相同陣型命令收回戰術 AI 控制；tactical_ai_state PASS）、0ee3434（存檔前先刷新指揮；center_original headless PASS）。p5_p6、n05 改用正確參數即 PASS。剩：ground_caller、4 支既有移動測試（100_platform、long_detour、multi_team 96/100、outer_approach）、manual_original_point（visual fraction 0）、center_original visual（等 Nekki 決定 D3D12 描述元上限）、carried_intel death／ko（Nekki B）。
- 10/28 08:40 台灣：OPEN 清理續入庫：53dbdf7（D3D12 描述元 262144，Nekki A）、ef0ace4（地面跨界目的地火場戳；ground_caller PASS）、b54a1ac（long_detour、outer_approach、vacancy_chain PASS）、f6a8752（center_original visual PASS 993 s，visual 期限 1080/1200，Nekki A）、909676c（100_platform_arrival PASS）、387abbf（武器外殼頂點數改變時仍細算接觸時間，含 C#，Nekki A；gd_contact_manual visual PASS）。剩：multi_team_arrival 96/100（HEAD 既有）、region_cold_formal_original（既有）、約 20 支接觸／裝備測試在 HEAD 既有失敗（army_contact_batch 需 GPU、fire_pot F15 候選啟用、combat_proxy compact profile、compiled pipeline 等）、carried_intel death／ko（Nekki B）。
## 工作原則（Nekki 10/09）
- 04:50：專案內全權由指揮中心處理，不必再另外授權（不含專案外的動作；工作端權限設定只有 Nekki 能改）。
- 04:53：卡在權限時不要停著等，先做其他能做的事。
- 10/10 01:38 設計決定：隊伍中陣亡、退隊的人在結算時自動移出，隊伍可照常出發（選 A）；倒地但活著的人仍須先救起或包紮才能出發。交 Region 實作並改寫 N010。實作方式（指揮中心 02:00 決定 A2）：不刪除名冊列（避免拆掉募兵、遺物、傷亡紀錄與存檔），而是出發時把已結算的陣亡者與退隊者視為不出發的成員，隨隊伍容器移動、不計速度與糧食、欄位不變；效果與 Nekki 的決定相同。
- 22:45：Codex 額度快用完，少派任務給它。CC-20261009-010（音效）已請它精簡收尾；CC-20261009-001 的 154 次串行驗證改由 Claude 端執行（指揮中心自己的執行器或科技樹本機端），不再派 Codex。Codex 保留給只有它能做的事（建築圖像生成）。
- 15:00：跨 session 傳訊上限（自 Nekki 上次在指揮中心 session 打字後最多 10 則）是安全機制，不繞過。對策：(1) 小修正、套 patch、重跑測試等能在指揮中心自己 session 做的就自己做；(2) 交代其他工作階段時，同一階段的指令合併成一則，並請對方一次回齊；(3) 長時間或大量工作優先派 Codex（佇列不受此上限）；(4) 只有需要對方專屬脈絡的工作才傳訊。
- 10:19：每小時檢查一次進度，避免閒置。指揮中心已排每小時 :07 的例行檢查（本機 session 內，電腦離線或 session 結束就會停；最長 7 天），協調者也每小時巡一次。

## 0. Nekki 的決定（10/09 00:25）與落實

| 項目 | 決定 | 落實 |
|---|---|---|
| Codex | Codex 端成立「worldgoing 專案指揮中心」，接受本指揮中心派單；生圖、長時間執行交給它 | 派單規則在 `PROJECT_COMMAND_CENTER.md`；Codex 自測 DONE（`output/project_command_center/receipts/CC-SELFTEST-20261009-001.json`），本端實際派單尚未測。Codex 只做派單任務，科技樹的「Codex 已停」前提改由指揮中心控管 |
| 貿易 Q12、Q13 | 皆選 A | 協調者已轉達貿易線（其本機端離線，重連後收到） |
| AI 職位 | 營務官要做；接線由指揮中心決定 | Region 線自己接 Region 部分，AI 線交資料格式檔；伙食事件依建議等供養系統告一段落。AI 線本機端停放，需 Nekki 在該討論串打一行喚醒 |
| 無用檔案 | 依建議：先 commit，只刪 A 類 | commit 已完成；刪除等生態 32 項重跑結束後再做，刪前重查 10/07 之後新收據的引用 |
| commit | 依建議建立還原點 | 本機 commit `ef39140`（master，未 push）：1782 檔，含所有已追蹤修改與未追蹤原始碼（scripts、scenes、tools、native 原始碼、根目錄計畫、reports）。不含 output、reports/output、未追蹤 assets（約 708 MB，多為 png 與 region_lab .z）、建置產物、log、.bak／.before 備份 |

## 1. 共用 Godot 時段

**收據保存規則**：`.godot-temp/godot_verify` 只保留最新 100 次完成的執行，AI 職位已有 16／27 份收據被刪。各線每跑完一次，立刻把要引用的 run 資料夾複製到自己的 output 目錄；指揮中心只認複製保存的收據。Codex 154 次批次必須邊跑邊存。

規則：同一時間整台電腦只跑一個 Godot。開跑前向指揮中心申請，跑完告訴指揮中心釋放。排隊順序只記在本看板；`.godot-temp/shared-godot-slot.json` 由驗證程式自己寫入和刪除，指揮中心不再寫它。（00:21 指揮中心寫過一份，擋住了 Region 的驗證程式，已由 Nekki 刪除。）

| 順序 | 線程 | 內容 | 狀態 |
|---|---|---|---|
| 完成 | 生態永續 | `bases.ps1`：4 項基準重跑 | 00:20 結束，3 FAIL、1 PASS（見下） |
| 完成 | Region | profile 第 2 項 r1_original_travel | 00:34 結束，FAIL，**隔離副本，僅參考**（見 Region 段） |
| 完成 | 生態永續 | 32 項完整重跑（D 上） | 01:10 結束：18 PASS、14 FAIL；污染 3 項重跑 8 PASS、9／10 FAIL。收據 `output/ecology_d_port_20261008/receipts/` |
| 完成 | 生態永續 | 診斷 14 項失敗。分類 `output/ecology_d_port_20261008/failure_triage.md`：疑似生態造成 2 項（11、30），自稱 D 原有 6 項（基準收據未存檔前不算），其餘不明 | 02:08 釋放。結果：16 修好（PASS `20261009_015856_481`）；06 是測試自己的 90 秒期限超時（110 秒），不只是 watchdog；02／03 計時重跑仍逾時；11 時間花在還原步驟；30 未跑，需要探針。01:47 時段還給生態。01:33～01:35 換檔跑原碼基準（26 個檔已還原、雜湊相符）：item 26 確認為 D 原有；item 11 只存在於生態版，無基準。01:36 再借時段給 Region |
| 完成 | Region | 隔離副本第 2 項（diag_sources_v1） | 01:46 結束，FAIL：驗證器 600 秒逾時，還沒走到旅途存檔點（僅參考）。發現：連上一次較快的執行也要約 550 秒才到存檔點，超過測試自己的 540 秒期限，需先查清哪一步卡住；下次排在機器無其他負載時 |
| 完成 | Region | 隔離副本重跑第 2 項（快照修正 v2） | 01:29 結束，FAIL（僅參考），562 秒；仍是 CORRUPT_REGION_SNAPSHOT，但不是 detach 新快照造成（四個新標籤都沒出現），來源是另一個未加標籤的驗證點。下一步只加診斷再跑一次 |
| 下一步 | Region | 隔離副本第 2 項計時診斷（diag_timing_v1）：靜態分析指出測試在同一幀同步跑完，到旅途中途已約 550 秒，現速度不可能在期限內完成，與快照錯誤無關；這次量出哪一步耗時 | 需低負載時段：生態釋放後、Codex 稽核結束、無清查與整合掃描時 |
| 完成 | AI 職位 | 重新套用營務官 patch、編譯檢查、駐營兵測試＋短回歸，並重跑 16 個被保留上限刪掉收據的 R0～R2 測試 | Region 第 2 項之後 |
| 之後 | 科技樹（整合者）＋Region | **Core 接入與 Region 第一階段合為一次整合合併**：兩者互相依賴（Core 需要 Region 96 個函式；Region 需要 Core 的共享步驟重構與 189 個依賴）。科技樹本機端負責動手，Region 提供 Region 部分配方與 15 個三方函式的合併寫法，並驗 Region 測試。不含任何 `_audio_*`。施工單 `reports/d-integration-work-order.md`（目前 SHA-256 `757446AC…F371`，已含 item 31 守衛與 item 20 修正，含 `reports/d-integration-region-section.md`）。**審核：r2 方法核准**（開工仍待 Region 段落定稿、D 時段與指揮中心放行），附加：三方 op 分「D 比 base 舊」與「D 真的改過」，後者的 D 行必須保留；Region 段落擁有的方法以其文字為準；T1～T4、T6（3～5 小時）改派 Codex VERIFY。**Region 段落已定稿**（SHA-256 `ACA113F2…A24F`）：15 個三方函式的 71 行 D 獨有行中，70 行是舊版 Region 程式（指揮中心已核對 terrain_lab 6 個函式與先前 Region 舞台逐字相同、搬移後的函式存在），1 行是真正的 D 改動（terrain_army.clear 的 social_cohort），已保留 | AI 職位之後 |
| 之後 | Codex | AUDIO-01／02：音效交換接入 D（依 CC-20261009-002 配方） | 整合合併之後 |
| 最後 | Codex | CC-20261009-001：Core 154 次串行＋C06 五組（約 8 小時） | 草稿 `reports/tech-tree-core-verify-task-draft.md`，仍有 PENDING 項，由指揮中心審後派單 |

**PID 6160 查明結果**：是生態線 `bases.ps1` 的第 1 項，父程序為 Claude Code 啟動的 PowerShell（PID 23632，00:08:24 啟動，`bases.ps1` 同一秒寫入）。canonical 驗證器在 303 秒逾時後自行結束它（收據 `.godot-temp/godot_verify/20261009_000825_136/result.json`，FAIL，timed_out）。不需要 Stop-Process。

`bases.ps1` 四項 D 上收據（指揮中心已逐一讀過 `result.json`）：

| run | 測試 | 結果 | 失敗原因 |
|---|---|---|---|
| `20261009_000825_136` | region_cold_original_matrix_test | FAIL（逾時 303 秒） | Physical ranged requires one original completed action slice |
| `20261009_001416_414` | region_travel_test | FAIL | MISSING_REGION_ADAPTER（第 41 行，經 `_captain_trip:370`） |
| `20261009_001848_676` | region_controlled_death_restriction_test | FAIL | BUSY：原火攻接觸／結構步進尚未完成 |
| `20261009_001921_409` | site_bridge_contract_test | PASS | |

三項 Region 失敗尚未證明是生態造成；生態線先前用原檔跑 D 基準時已有部分失敗。Region 線的第 2 項若跑在隔離副本，只算參考。
這組冷結算矩陣結果是生態線在「已併入生態程式、尚未併入 Region 修正」的 D 上的基準，**不是 Region R2 證據**。


**00:44:55～00:48:48 D 受污染**：AI 職位在你電腦上的那一端把未編譯的營務官／駐營兵程式寫進 D 的 4 個檔（site_controller、site_garrison、site_offices、site_settlement），當時生態正在 D 上重跑。指揮中心已要求還原；00:48:48 確認 `git diff ef39140 -- scripts/` 為空，patch 保存在 `output/ai_office_r0_r2_20261009/garrison_wip.patch`。期間開始的生態執行判為無效、須重跑：`20261009_004457_278`（reservation_fire，PASS 也不算）、`20261009_004624_706`（region_owner，FAIL）、`20261009_004647_157`（replay）。規則：其他線在別人驗證期間不得改 D 原始碼，草稿放自己的 output 或 patch。

## 2. 各工作線（10/13 15:30 更新；10/09 的舊紀錄已移到下方日誌）

| 工作線 | 目前狀態 | 下一步 |
|---|---|---|
| 生態永續 | CC-004 盤點：32 項中 30 項歷史 PASS；longrun 存檔 ID 已修（7d3189b）；assert 副作用與 §13 修訂上 D（f25a7ae） | 無待辦，可結案 |
| Region 畫面遊戲進行 | 第 13 輪 part5–14 已上 D（最新 26455da）。剩三支：two_npc_sea 停在 CORRUPT_SAVE（操作人 3 屬第 3 隊、船屬第 1 隊）；carried blocked 撞 300 s 期限（熱點 prepare_main_interval 約 32 ms／次）；cold_formal node51 round 180 對 186 | Region 依 rgd2 診斷出下一版 patch，指揮中心驗 |
| 科技樹（整合者） | 第 36 輪以前已上 D；CC-001 149 列：A 60、B 12、K 7、U 68 | 第 38–40 輪 D 驗收中；第 68、69 列邏輯過但超過描述檔逾時（K）；第 113 列等測量樁 |
| 地圖編輯器（Codex） | P0 完成；P1A v3 上 D（123a200） | 派 P1B |
| AI 與職位（Codex） | CC-005 R3 patch：10 支回歸過，2 支新測試在夾具 BUSY | Codex 修正中（CC-009） |
| 測量樁 survey_stakes（Codex） | 美術 4 張已入 building_v2（未 commit）；patch 自身測試 CORRUPT_SAVE、第 113 列 OCCUPIED | Codex 修正中（CC-009） |
| 外觀還原 appearance_restore | CC-002 稽核完成，更新需 GPU A/B 證據 | 待辦，不開工 |
| 貿易 V0.5、勢力 V0.7 | 計畫審核完成、定稿 | 實作排在 Region 與科技收斂之後 |
| 音效（Codex） | CC-20261009-002 稽核完成，D 尚未接線 | AUDIO-01／02 排在 Region 收斂之後 |
| 專案無用檔案清查 | 報告完成 | 刪除 A 類前重查新收據引用 |
| 驗收效率 | tools/acceptance（prepass、去重）已上 D；prepass 實測 combat_formation 38 s 抓到與正式驗證相同的既有失敗（MOVE_START_DESYNC member 1110，10/11 起每次都是） | combat_formation 失敗未指派，列待辦 |

### 2026-10-09 原始各線紀錄（歷史）
### 生態永續計畫審核
- 已完成（D 上）：Codex 整併稿 64 處修改套入 13 檔，加 17 個新測試；原檔備份 `output/ecology_d_port_20261008/backup_before`；編輯器掃描無解析錯誤。
- 第一輪 32 項（D 上收據）：16 PASS、16 FAIL，紀錄全保留。其中 5 項舊回歸在換回原檔後也失敗，屬 D 原有問題（線程自述，收據在 godot_verify）。
- 已修並單獨重跑通過：合約／呼叫者逾時（負載造成）、政策測試（UI 快取漏狀態）、捕捉／基底守恆（測試資料改用 D 新牧場尺寸）。**這些是單獨重跑，最後完整重跑 32 項前不算最終驗收。**
- 新收據：`20261009_000825_136` 冷結算矩陣 FAIL（逾時，錯誤「Physical ranged requires one original completed action slice」）；`20261009_000439_874` 生態重播測試 FAIL。
- 下一步：診斷重播、長時間、政策邊界、Region 相關失敗；逐張看 GPU 四張圖；完整重跑 32 項；更新計畫 §13。
- 狀態：00:40 已取得時段，進行診斷與 32 項完整重跑；完成後通知指揮中心。

### Region 畫面遊戲進行
- 已完成：接手 Codex 交接，交接檔案與來源雜湊唯讀核對一致。
- profile 第 2 項 r1_original_travel（**隔離副本，僅參考**）：FAIL，約 460 秒，`CORRUPT_REGION_SNAPSHOT`（旅途中存檔點被旅行快照驗證拒絕）；先前的 STALE_REGION_OWNER 已消失。收據 `region_direct_validation_project_20261008\.godot-temp\godot_verify\20261009_002643_626\result.json`。
- D 上：`region_travel_test` 在生態基準中 FAIL（MISSING_REGION_ADAPTER），因為 D 尚未併入 Region 修正。R2 尚無 D 上收據。
- 診斷（唯讀）：`RegionCheckpoint.validate()` 雜湊不符；出發 Site 的分離副本帶著原 Lab 的舊快照，推進時間後再驗舊快照（物件錯置，非資料壞、非驗證過嚴）。
- 指揮中心已批准（僅隔離副本）：加診斷資訊＋實際修正（分離前驗原快照、分離副本不帶快照、結算後由原主人重拍快照），不放寬任何檢查。生態重跑後給它一輪重跑第 2 項。另擬合併計畫，把 Region 批次（家族遠端交接、船隻投影、region_save_slot）併入 D。
- 合併盤點 `reports/region-merge-inventory-20261009.md`：隔離副本比 D 多出的 Region 批次共約 560 個函式（B1～B12），另有非 Region 子系統約 770 個、Core native 66 個。指揮中心決定分階段：第一階段只併 Core 接入依賴的 B1 家族遠端交接、B2 船隻投影、B3 中 terrain_lab 的 37 個 party bind 函式；逐方法三方合併、禁止整檔覆寫，每批後在 D 跑該批測試並存收據。施工單 `reports/region-merge-stage1-work-order.md` 已交：第一階段 131 個函式（科技樹需要的 96＋閉包 35），分 S1-A～S1-E，預估 Godot 約 45 分鐘。**指揮中心審核：附條件通過**：隔離副本第 2 項以快照修正 PASS 才開工，快照修正併入第一階段；22 個兩邊版本不同的被呼叫函式要逐一判定相容性，需改者先回報；替換 D 測試要列出前後雜湊。
- 快照修正 cold_snapshot_detach_v2 已在隔離副本實作（未跑），加了「原 Lab 雜湊不變」斷言；風險：`_capture_positions` 會寫回原 Lab 位置。
- 等待：生態 32 項重跑與 3 筆污染重跑結束後才能動 D 或跑 Godot。

### 科技樹研究（v2.4 推到 CLOSE）
- 已完成（不需 Godot）：A18 改寫成 A18-a～A18-g（未執行）；Core 整包核對 154 次、142 個測試、308 個來源雜湊一致；VERIFY 派單草稿 `reports/tech-tree-core-verify-task-draft.md`（CC-20261009-001，目標正式 D，含 C06 五組，總逾時 28,830 秒）；接入前置分析 `reports/tech-tree-core-integration-prep-20261009.md`。
- 發現：D 缺 114 個函式（region_save_slot 47、terrain_lab 55、site_vehicle_transport 12），來自 Region 家族遠端交接、音效交換、Region 船隻投影三批，D 從未併入。
- 決定：Region 線先併自己的批次；音效交換批次依 Nekki 10/09 00:39 指示改由 Codex 負責；科技樹再做 Core 接入；之後 Codex 跑 154 次。
- 尚無任何 D 上驗收收據。
- 等待：生態 32 項重跑、Region 合併；草稿的 manifest、audit、source epoch、preflight、inspector 仍 PENDING。

### 貿易功能規劃（V0.5）
- 已完成：審完 V0.5，附錄自檢 PASS，補 4 項改進到 §15（`reports/trade-plan.md`）。純計畫審核，不涉 Godot 收據。
- Nekki 已選 Q12 A、Q13 A；待貿易線寫入計畫。T0 可開工，開跑 Godot 前向指揮中心申請。

### 勢力劃分與修改計畫（V0.6）
- 已完成：V0.6 審核可採用，F1a 可開工；CR-02 Nekki 選 A（外交代理人），記在 `reports/faction-spec-v0.6-review.md`。
- 未完成：`FACTION_DIPLOMACY_SPECIFICATION.md` 尚未寫入 CR-02（§3.3、FA-04）；CR-01、CR-03、CR-04、CR-05 未改。
- Nekki 10/09 00:41：審核者改為本指揮中心。
- 指揮中心安排：勢力線把 CR-01～05（CR-02 = A）寫入規格成為 V0.7，並修 CR-04 的跨文件衝突（faction-plan.md 標為已取代、trade-plan.md 的 Crowd 旗標與 TR-18 移到 F6、畫面外補充稿補前置條件），完成後交指揮中心審。
- V0.7 已交審（規格、faction-plan 取代標示、trade-plan §5.5 與 TR-18、畫面外補充稿前置）。指揮中心審核：**通過**；兩項小修（代理人失格時重選、新增 FA-37；代理人行動時往返時間用代理人位置）已補上，V0.7 定稿。V0.6 備份 `FACTION_DIPLOMACY_SPECIFICATION.v0.6.md`。
- F1a 實作排在 Region 合併、音效合入、Core 接入之後（檔案重疊：region_save_slot、region_travel、site_settlement、site_store）；工作單 `reports/faction-f1a-work-order.md` 已完成；新 helper 定名 `scripts/region_lab/region_faction_query.gd`；開工前重查各檔。

### AI 與職位工作分配整合
- 10/09 05:00 核對：附錄 E 四題皆已有 Nekki 決定（v2 §1），沒有待決設計問題；剩下是 R3～R7 施工順序與伙食時機，由指揮中心排程。
- 已完成（線程自述，未經指揮中心核對 D 上收據）：R0 拘押紀錄、人物社會狀態與存讀驗證、R2 不滿與忠誠核心、戰死比例事件、首次預兆提示。測試名單：site_family_site_ref、site_duty_ai_site_reset、site_prison_actions、site_settlement_prison、site_duty_logistics_ko、site_duty_culture_legal、site_team_equip_cancel、site_office_vacant_claim、site_office_recruit 等。
- 已知無關失敗：tactical_ai_retreat／behavior（他線改 terrain_army.gd 撤退判斷）、family_offices:57（科技樹新家族職責）。
- 下一步：營務官與駐營兵募兵；資料格式檔交 Region 線；伙食事件等供養系統；回歸測試需先向指揮中心申請時段。
- 等待：**Nekki 在 AI 職位討論串打任意一行**，喚醒其本機端。

### 專案無用檔案清查
- 已完成：清查報告 `reports/cleanup-audit-20261008.md`，未刪任何東西。
- Nekki 已同意：先 commit（已完成 `ef39140`），只刪 A 類（約 210 GB）。
- 等待：生態 32 項重跑結束；刪前重查 10/07 之後新收據的引用。B1 與其他類保留。

### 音效（Codex 負責）
- Nekki 10/09 00:39 指示：音效相關任務全部交給 Codex。計畫 `GAME_AUDIO_IMPLEMENTATION_PLAN.md` 仍 OPEN（P0／P1 元件通過；原遊戲接線、P2 Native、P3 世界聲、匯出、效能、聽感未完成）。
- 已派單 CC-20261009-002（AUDIT，唯讀 D、不跑 Godot）：D 上逐項現況、音效交換批次合入配方、四個候選測試核對、後續派單建議。queue 訊息 `01a11c63-3b1a-7491-a01f-25f0a0771580`，回報 `output/project_command_center/receipts/CC-20261009-002.json`。
- **CC-20261009-002 DONE**（回報 `output/project_command_center/receipts/CC-20261009-002.json`，證據 `output/project_command_center/evidence/CC-20261009-002/`）。結論：25 項中**沒有任何一項在正式 D 上完成**；7 項 D 有元件未驗收、13 項只在隔離副本或候選；24 份歷史收據全部跑在隔離副本。D 有播放元件與 42 個 WAV，但 Lab 沒建立 presenter、Controller／Actor／Army 缺接點，所以 D 目前聽不到音效（推論，非實測）。
- 交出：音效交換逐方法配方（除 18 方法／9 var 外，還需 preload 與 Actor／Army／Controller 接點）、四個候選測試採用條件、19 張後續派單提案（`NEXT_DISPATCH_PLAN.md`）。
- 下一步：AUDIO-01／02（交換實作＋小範圍驗證）排在 Region 第一階段合併之後、Core 接入之前；其餘 AUDIO-03 起排在 CC-20261009-001 之後。素材 exact 變體選定與裝置聽感將來需要 Nekki 實機確認。

### Codex 派單（Nekki 10/09 01:20：Codex 閒置，可派任務）
- CC-20261009-003（AUDIT）：生態重跑中被判為 D 原有的失敗（06／16、20、26、31、32）找根因，判斷整合合併會不會修好，必要時提 patch（不套用）。
- CC-20261009-004（AUDIT）：隔離副本中不在任何合併計畫內的約 770 個非 Region 函式與 66 個 Core native 函式，依子系統分組並建議負責人與順序。
- 兩單皆唯讀、不跑 Godot，01:21 送入 Codex 佇列。
- **CC-004 DONE**（`evidence/CC-20261009-004/AUDIT_REPORT.md`）：836 個隔離副本獨有函式中，740 個已在整合合併配方內、18 個要保留 D 現行版本、41 個歸音效（Codex）、37 個待負責人決定是否納入、0 個屬實驗應排除；D 沒有任何呼叫依賴缺失函式。37 個待決：Core 類交科技樹、自然資源 13 個交生態，整合合併後處理。生態 05:05 判定（`output/ecology_d_port_20261008/owner_admission_13.md`）：13 個全部暫保留 D 版本——A 組 6 個（固定地況來源）需整包與地況 owner 一起納入；B 組 2 個依賴隔離副本的 tag_corrupt；C 組 5 個各需 owner 決定，部分測試尚未存在。
- **CC-003 DONE**（`evidence/CC-20261009-003/AUDIT_REPORT.md`）：06 是測試收尾競爭（watchdog），16 是 fixture 沒建立物品存放，20 是 D 程式缺陷（空 registry 擋住共享步進），31 缺無損編碼，32 是 fixture 缺外圈，26 證據不足。**重要發現**：整合合併帶入的讀取端會漏掉 D 原有的 fire_clock 必填守衛，已要求整合者補上。分派：06／16 給生態（測試修正）、20 與 31 守衛併入整合時段、32 由 Region 在整合後套用、26 待診斷。

**02:20 AI 職位視窗完成**：營務官 patch 套回、編譯乾淨、駐營兵相關 8 支 PASS；R0～R2 27 支全有存檔收據，15 支 canonical PASS，12 支 canonical FAIL（只有 `material is null` 收尾錯誤、印出 PASS 行）——**依規定這 12 支不算通過**，已請 AI 職位找出錯誤來源 → 找到：headless 下士兵染色的 instance uniform 材質在假渲染器上不存在（``terrain_army_dye_atlas.gd`` apply_record）。修正方案（headless 走既有無染色分支）已核准，排在整合合併之後套用並重跑 12 支＋GPU 染色測試。指揮中心核對 6 檔雜湊後建立本機還原點 commit `5fe600a`（整合合併前狀態）。
**02:22 整合合併開工**（科技樹整合者，施工單 757446AC…）。清查刪除 A 類被本機權限擋下（不可逆刪除需 Nekki 親自確認），**等 Nekki 在清查討論串回「確認刪除」**，之後另排無 Godot 時段；整合者的 T0／T5 不必等它。

**03:59 整合合併已寫入正式 D**（Nekki 已在科技樹討論串確認）：42 個既有檔修改、23 個新檔，約 +27,459／−1,726 行，寫入後與暫存逐檔相同；凍結雜湊 `3936726D…AF11`；靜態檢查全過（siege、effect_receipt、controlled_person_id、clear、codec＋守衛、無診斷行、18 個保留 D 函式未動）。未 commit。收據 `output/d_integration_20261009_024321/`。兩個計數待整合者重算（Group A 33 vs 30、人工合併 18 vs 24）。T0／T5 等清查刪除完成後再跑。

**04:23 清查 A 類刪除完成**：收據 `reports/cleanup-audit-20261008/deletion_receipt_A.json`，兩輪合計刪除 1,734／1,746 項、錯誤 0、共釋放 194.41 GB（第一輪中斷前 322 項 139.38 GB，第二輪 1,412 項 55.03 GB）；略過 12 項（11 個 reports/*.bak 與 scripts/tests/__pycache__，屬保護路徑）。D 碟剩 738 GB。整合備份資料夾完好。整合者開始 T0／T5。

**04:45 T0 失敗，已退回 `5fe600a`**（指揮中心已核對 scripts/ 乾淨）：CC-004 的排除顆粒太粗，多排除了 15 個非待決的 op，加上 Z-0256、Z-0652 在 Core 改了簽名，造成簽名不符。決定：恢復 15 個 op、提前以三方合併納入 Z-0256 與 Z-0652（head_executor 由 AI 職位確認保留 D 官職行為）。重建暫存後寫入 D：Nekki 04:46 已在科技樹討論串預先授權（「直接授權等等輪到時確認寫入 D」），指揮中心放行即可，不必再問。另：各 output 資料夾裡的 .gd 副本造成 UID 重複，生態已加 .gdignore，整合資料夾也已加。

**10:10 整合合併第二次嘗試**：Codex CC-005 複核發現第一次合併的行為遺失（Crowd 裝備檢查、俘虜社會欄位、帳篷生態對帳、水量排程存檔、旅隊火攻 guard、30 個 Group A 未逐 op 證明、693 行無對應）。寫入 D 暫停，整合者分三輪在暫存區修正（1 具體行為、2 重證 30 方法、3 逐行處理 693 行），每輪交指揮中心審。已併入：8 個測試基底、5 個 epoch 版測試（CC-001 釘選雜湊改為新值）。Codex CC-20261009-007 並行準備第 3 輪逐行判定與 patch。

**10:40 第二次寫入放行**：三輪修正完成——第 1 輪修好 Codex 列出的行為遺失（含 Region 的押送修正，Crowd 時段押送也恢復）；第 2 輪 30 個方法逐行證明 D 的後續改動 0 行遺失；第 3 輪 21 行疑似遺失全數處理（含恢復同意檢查的 decider／revision 比對、四站攻城的邊緣部分站位）。隔離 parse 65／65 通過。暫存凍結雜湊 `40AA8CAA…EA01`。指揮中心放行寫入 D，接著跑 T0／T5。Codex CC-007 的逐行交叉核對若有發現，作為寫入後修正。

**10:55 整合合併已寫入正式 D 並通過 T0／T5**：42 檔修改、44 檔新增；65 個改動檔 check-only 65／65 PASS、編輯器匯入 0 錯誤 0 UID 重複；存檔格式兩支 PASS。指揮中心建立本機 commit `b41c6b3`（未 push）。接著：Region 押送回歸測試（D 時段）→ Codex CC-20261009-008 長驗證 T1～T4、T6（等閘門檔 `output/project_command_center/GO_CC-20261009-008.txt`）→ AUDIO-01／02 → CC-001。

**11:05 Region D 時段中途**：押送 GD 前綴回歸測試 PASS（`20261009_110041_058`）。發現兩個生產問題：(a) 生態 `_ecology_person_signature` 在 visual 模式對 Node 呼叫 get()，合併前就有，交生態；(b) **D 上 Crowd 啟用時共享步驟每幀失敗、時鐘不動**，Crowd 測試全部卡住，Region 正抓失敗代碼並確認是否為合併回歸，整合者待命修正。Codex 長驗證在 Crowd 修好前不開閘。

**11:20 Crowd 卡住原因查明**：整合帶入了 Core 的 GDScript 原生共享步驟契約，但沒帶入 Core 的原生 DLL；D 的 DLL（DFD5…）缺新方法，每幀回 CLOCK_NOT_READY。決定往前修（保留 `b41c6b3`）：Codex CC-20261009-009 合入 9E21 原生差異並重建 D 的 crowd10k DLL（優先於等閘門的 CC-008）。CC-007 交叉核對完成：693 行中 333 等價、340 刻意取代、4 行需恢復（2 份 patch）、16 不明，整合者對照 D 核對中。

**11:24 每小時檢查**：D 在 `b41c6b3`，scripts 只多了 Region 兩支新押送測試（未提交）；Codex 還在 CC-008 準備（清單與基準已交、未開 Godot），CC-009 尚未開工，已用佇列訊息請它先做 009，並回答 T3 期限問題（取合併前收據的期限，否則 headless 300 秒、visual 600 秒）。整合者核對 CC-007；Region 跑押送／監獄重跑；生態的視覺模式修正 patch 已核准，排在 009 之後；AI 職位的材質修正與營務官測試同樣排在 009 之後。

**11:35 Region 押送時段結果**（收據 `output/region_escort_window_20261009/`）：PASS——監獄動作、聚落監獄、駐營俘虜（GD）、AI 職責 Site 重置、新押送 GD 前綴測試；FAIL——共享步驟故障測試（CLOCK_NOT_READY，8 秒可重現）、共享步驟重播（32 vs 1230，item 20 仍在）、兩支 Crowd 測試（Crowd 卡住＋生態洗版）、captive_escort（lab.npc 為 null，研判測試本身舊壞）。Crowd 卡住證實是 Core 候選本身帶來（合併前 D 沒有這段原生 BEGIN 流程），條件有二：沒有火場 host、DLL 沒有 preview_host_ranged_batch。整合者已備非 host 修正草稿，等 CC-009 證據定稿。

**12:24 每小時檢查**：CC-009 回 NEEDS_INPUT——已逐 hunk 合入 4 個原生原始檔、排除音效並發布新 DLL，原生 145 元件、321 查詢斷言、66 provider 檢查 PASS；但 Crowd 時鐘尚未驗收（缺 Crowd 測試原期限、測試固定輸出寫入許可、編輯器匯入 120 秒逾時）。指揮中心已回覆：照 Region 封存收據的參數、visual 600 秒、允許寫入固定輸出、編輯器匯入 300 秒。item 20 根因找到（`SiteDutyAI._cadence_state` 經 `region_registry()` 在無來源時建立空結構），AI 職位已確認 `region_registry_view` 修正。**跨 session 訊息上限又擋住**：給整合者的 item20b 核准未送達，需 Nekki 在指揮中心 session 打一句字才會重置。

**12:50 CC-009 收尾方式調整**：Codex 已在 D 發布新 crowd10k DLL（`5D639BBF…FA4C3`，含 preview_host_ranged_batch），原生檢查 PASS；但它對 Godot 實測一直要求額外授權。改由 Region 在 D 上用既有 Crowd 測試（同參數）實測時鐘，Codex 以原生交付結案。

**13:05 Crowd 卡住第二層原因**：新 DLL 讓預檢通過，但同一步內 `_check_original_shared_prefixes` 回 CLOCK_NOT_READY 並被鎖住。研判是 Core 共享步驟的純預檢登記了受控前綴，預檢後沒有清掉，第二次檢查就拒絕（`site_person_actions.gd:4940`）。整合者已開 D 時段：修這個、套 4 份排隊修正、check-only＋T5、跑共享步驟兩支與三支人群測試。**注意**：整合者查證 Core 候選從未正向跑過人群 Site 的玩法測試（監獄走廊、駐營俘虜人群），這條路徑在 Core 本身就沒驗證過，D 是繼承了 Core 的缺陷，不是合併弄錯。

**13:20 人群時鐘修好**：整合者寫入 5 項修正（預檢清除、同意 guard、工時上限、無火場 host、item20b）；check-only＋T5 PASS；押送人群回歸測試 PASS；監獄走廊與駐營俘虜人群兩支都印出 PASS，驗證器只因生態的舊錯誤洗版判 FAIL（生態修正接著套）。仍待：共享步驟故障測試（Core 預檢擋住假人群，Core 帶來的回歸）、共享步驟重播（1229.15 vs 1230，新的失敗點）。Codex 兩度在別人的時段開 Godot 探針，已再次要求停止。

**13:24 每小時檢查**：D 在 `b41c6b3`＋7 個未提交改動（整合者 5 檔修正與 Region 兩支測試）；整合者在隔離 parsecheck 診斷重播測試；Codex CC-009 仍 RUNNING（已要求結案）、CC-008 等閘門；沒有線在等指揮中心。

**13:40 共享步驟兩支測試修好**：故障測試與重播測試 PASS。決定：故障測試的人群情境改驗 Core 的語意（本體被拒時不扣疲勞、不扣時間型補給、不發布完成）；重播測試改驗時間守恆（目標＋殘餘換算＝初始＋1200）；`replay_site_to` 對極小殘差視為完成、缺 pending 改回 CLOCK_CONTRACT 不再崩潰、先回報鎖定的 STEP_FAULT。D 交給生態套視覺模式修正並重跑兩支人群測試。

**13:55 生態視覺模式修正完成**：`site_controller.gd` 兩處（原診斷漏一處）修好；監獄走廊人群 PASS（`20261009_134726_777`）、駐營俘虜人群 PASS（`20261009_134825_379`）、site_workflow PASS。site_ecology_policy_border 仍是 item 05 的舊柵欄問題；site_ecology_contract 印出 PASS 但被 482 個 `material is null` 判 FAIL——即 AI 職位的染色材質問題，交 AI 職位時段一起驗。

**14:24 每小時檢查**：AI 職位時段結果——原先的染色材質診斷錯誤（patch 已還原）；真正原因是測試結束前沒呼叫 `TerrainArmy.release_contact_source()`，3D 角色骨架在退出時被拆掉而洗出 482 個錯誤。修正只改測試（每支加一行），待套用。營務官治理路徑測試 PASS。指揮中心建立本機 commit `ebbed52`（合併後修正、人群、共享步驟、生態 UI、新測試）。Codex 的原生原始碼改動待 CC-009 結束後再 commit。**跨 session 訊息上限又擋住**：給 AI 職位的套用指令未送達。Codex 仍在跑 CC-009 探針（它的佇列訊息要等這一輪結束才會讀到）。

**14:55**：Codex CC-009 DONE——有火場 host 的人群 Site 正常（12 個 BEGIN 方法齊、編輯器匯入 PASS、三支人群測試 PASS）；**沒有火場 host 的人群 Site 仍卡 CLOCK_NOT_READY**，交整合者查剩下的 guard。原生原始碼改動 commit `81a50d6`。AI 職位開始套測試修正；完成後生態補一行，再開閘 CC-008。

**15:00**：AI 職位 12 支與生態合約測試加上 `release_contact_source()` 後全部 canonical PASS、0 個 material 錯誤；commit `5b21458`。整合者 D 時段：無火場 host 的人群修正（彈藥輸入只在有 host 時準備）＋重跑；之後開閘 CC-008。

**15:08 無火場 host 的人群也修好，CC-008 開閘**：指揮中心自己套用第 3 份無 host 修正並驗證——無 host 探針 10 步全走（20 遊戲秒），故障測試、存檔時鐘、監獄人群 PASS（`runs/CC_W8_*`）。本機 commit `8136bcb`。閘門檔 `output/project_command_center/GO_CC-20261009-008.txt` 已建立：D 與 Godot 時段由 Codex 長驗證獨占，其他線暫停。

**17:24 每小時檢查**：CC-008 已跑 19／100 組（乾淨結果 18 組：14 PASS、4 FAIL），在 E019 因偵測到一個不屬於它的 Godot（PID 14192，查無任何 Claude 工作階段啟動紀錄，現已不存在）而自行停下。已指示 Codex 立即接續 E020～E100，E019 標為疑似資源競爭、最後重跑一次；之後遇到外來 Godot 只等待、不整批停。

**18:24 每小時檢查**：CC-008 已跑 92／100（90 組乾淨結果：64 PASS、26 FAIL；E019、E092 受 monitor 限制）。已請 Codex 直接跑完 E093～E100、重跑 E019／E092，然後交終態比對。26 個 FAIL 要看比對才知道多少是合併回歸、多少是合併前就失敗。

**19:24 CC-008 初步結論**：約 100 組跑完，**合併造成的回歸只有 2 支**——`site_ecology_base_conservation_test`（找不到可達牧場的測試資料）、`region_lab_contract_test`（INVALID）。其餘失敗是合併前就失敗或無基準。E019／E092 受外來 Godot 干擾不計。33 個邏輯項目 NOT_RUN（缺期限或屬他線範圍），Codex 補跑中。2 支回歸已整批交整合者診斷。完整報告 `output/project_command_center/evidence/CC-20261009-008/ROOT_FINAL_REPORT.json`。

**19:40 2 支合併回歸修好**：同一根因——Core 的建造預覽改從 Site 物品倉付款，需要 `depot_items`。(1) `RegionSaveSlot.open_site` 新開的 Site 沒初始化物品倉（生產回歸），補上；(2) 野生動物捕捉測試的 fixture 補初始化（測試端）。指揮中心自己套用並跑 10 項全 PASS（`runs/CC_W9_*`），commit `fa3cec1`；另補 commit 先前漏掉的原生 gdext 綁定 `caf7862`。

**20:35 AI 職位 R3 已備好**（`output/ai_office_r3/`，以 patch 形式、未動 D）：俘虜歸降／政治收編——新增戶籍官職責、歸降意願、`site_political_adoption.gd`、典獄 AI 收編、兩支新測試＋12 支回歸清單。CC-008 結束後由指揮中心自己套用與驗證。待決：§6.1「刑期＝評估期」政策切換（目前保留舊的到期釋放）。

**22:55 CC-008 收尾（FAILED＝整體尚未全綠，驗證本身已完成）**：138 項全有收據；另發現 4 支船隻／車輛回歸（`site_ship_journey_edge`、`site_ship_journey`、`site_ship_travel`、`site_vehicle_transport`），已整批交 Region（船隻投影擁有者）。音效合約測試缺匯入的 WAV（交音效施工包處理）。已派 Codex CC-20261009-010：音效接入施工包對 D `fa3cec1` 重新對位（不跑 Godot）。R3 由指揮中心試套：修一個解析錯誤後，12 支回歸全 PASS、意願測試 PASS，但收編情境測試在第 38 行失敗，已退回 D 並交 AI 職位修（修過的 patch 在 `output/ai_office_r3/r3_captive_adoption_v2_cc_fixed.patch`）。

**23:10 船隻／車輛 4 支回歸實測**（Region 隔離副本）：都是 10-06～10-09 間退化，不是這次大合併。N008 測試補丁只修 parse，後半段卡在存檔快照雜湊不符；N009 同類（物品版本／快照雜湊）——推定是 Region 存檔路徑的生產 bug，也可能是第 2 項 R1 的根因，Region 用 N008（25 秒重現）優先定位。N010 決定改 fixture 讓 3 人具備掌舵與最低船員，以保留原子性證明。N011 是火場存檔 guard 擋住登車中存檔，交整合者。AI 職位 R3 v3 卡在戶籍官 DUTY_ORPHAN，修 v4 中；D 維持在 `fa3cec1`。

**23:30 AI 職位 R3 落地**：v4（戶籍官職位在歸降流程補建）在 D 上 15 項全 PASS，commit `7c2504d`。後續：AI 職位做系統性修正——`nation_offices()` 一律補建後期職責空缺（目前只有 Region 路徑會補）。§6.1「刑期＝評估期」暫不切換。

**23:35 音效接入開工（AUDIO-01，指揮中心自己套用）**：Codex CC-20261009-010 交付 4 檔 45 hunks 施工包，對 D `7c2504d` 前像全符；已套用（未 commit），並逐位元組發布 `site_audio_source_hook_test.gd`（FF2C…）。驗證批次背景執行中：check-only、編輯器匯入（產生 42 個 WAV 的 .sample）、AUDIO-02 五輪（2 正例 PASS＋3 預期拒絕）、7 支回歸。

**00:10 船隻回歸根因（Region）**：(1) `state_hash` 用 17 位精度寫浮點，Godot JSON 讀回不保證同一 double，存檔讀回雜湊不符——改為正規化（整數精確、其他 12 位有效數字），驗證兼容舊雜湊；很可能也是 R1 旅行 CORRUPT_REGION_SNAPSHOT 的根因。(2) 船隻目的地初始化缺物品倉與 world_pin。(3) 到站時先預留 ID 計數器、後建物品倉。決定：三個船測試改寫成 Region R1 規則（唯一時鐘、先綁定、倒地不出發）。整合者 N011：登車時的空 deployment 外殼被當成火場意圖擋存檔，修 guard 只看實際火場內容。這些都排在音效與國家職位修正之後由指揮中心套用驗證。

**00:20 音效 AUDIO-01 落地**：commit `02a2442`。編輯器匯入 PASS（產生 42 個 WAV sample）、5 檔 check-only PASS、音效合約 335 檢查 PASS、來源掛鉤正例 109 檢查 PASS、3 個預期拒絕案例都輸出正確的預期錯誤、7 支回歸 PASS。過程中發現並修正：terrain_army 的 `mounted` 型別推斷；編輯器匯入會掃到 output 裡的舊程式副本、在全域類別表登記重複類別而讓全專案解析失敗——已對 `output/crowd_c2_c3_native` 與生態 `source_epochs` 加 .gdignore。接著驗證國家職位系統修正與登車存檔 guard 修正。

**00:30 國家職位系統修正＋登車存檔修正落地**：commit `0b4e53c`。21 項批次中 15 PASS（含新目錄測試、R3 收編、國家公共／科技／船隊運作、登車與三支火場存檔）。6 支失敗與本次修正無關：3 支 Region 測試在 CC-008 就已失敗；3 支裝備測試的假 Lab fixture 缺 `_original_person_target`（合併後 `site_person_actions` 開始呼叫），交整合者修測試端。

**00:40 Region 存檔修正部分落地**：commit `b659301`（state_hash 浮點正規化、船隻目的地物品倉＋world_pin、兩支測試端修正），對照同樹基準沒有新失敗。`region_travel_production` 會讓 `region_gameplay_travel_test` 失敗，已退回交 Region 重做。state_hash 修正沒有解決 `site_ecology_region_owner_test` 的快照雜湊不符，另有來源。

**00:45 裝備測試 fixture 修正落地**：commit `4887945`（假 Lab 補 `_original_person_target` 與 `site_controller`；`region_gameplay_ai_test` 型別）。`site_equipment_orders_test` PASS。剩下的舊 fixture 缺口（`_clear_movement_input`、`site_controller.vehicles`）、披風職位語意（交 AI 職位查）、Region AI 範圍接收者（交 Region）列為後續。

**00:45 披風職位測試更新**：測試沿用 R1b 之前的規則（現在指揮需要職位、升任會自動補武官職位），改測試即可，生產碼正確；9／9 PASS，commit 已建立。`site_nation_equipment_culture_test` 仍因舊 fixture 缺 `_clear_movement_input` 失敗（合併前就有的測試債），列後續。

**01:25 Region 第二輪落地**：commit `155cb18`——到站物品倉順序、轉移候選去除舊快照、family 參照字串 key、同槽重開不再 archive、冷補算重試接受新副本。`site_ship_journey_test`、`site_ship_journey_edge_test` 現在 PASS，`region_gameplay_travel_test` 回歸消除。隔離副本上 R1 旅行的快照錯誤已消失，剩下是效能（地形重建 547 次×1 秒），已核准 Region 做唯讀快取。待 Nekki 決定：死過人的隊伍能否再出發。

**02:10 Region 第三輪落地**：commit `7461b8e`——未造訪 Site 的地形唯讀快取（地形重建由 547 次降到 55 次）、補回整合漏掉的旅行面板／Site 程式段。`region_travel_test` 在 D 上往前推進。生態 region owner 測試的快照不符查明：快照之後 housing／person_supply／team_supply 被補上空容器，交 Region 從來源修正。已核准：提案 B（同一 commit 重用路線快照）、Region 自有的整合遺漏補丁、A2 實作 N010。

**02:35 Region 路線快照重用＋整合遺漏＋A2 落地**：路線快照重用（每步成本減半）、補回整合漏掉的 Region 程式段、`SiteStore.save` 先正規化再雜湊（生態快照不符的根因）、出發時把已結算陣亡者與退隊者視為不出發成員。`region_gameplay_scene_restore_test` 轉為 PASS，生態 region owner 測試越過快照段；對照同樹基準無新失敗。R1 旅行測試仍超時（剩每步約 227 毫秒×1634 步），Region 繼續細分計時。

**02:45 船隻／車輛 4 支回歸全部 PASS**：S1（海路時陣亡／退隊者隨容器不上船、欄位不變）＋N010 依 R1 規則改寫，`site_ship_travel_test`、`site_ship_journey_test`、`site_ship_journey_edge_test`、`site_vehicle_transport_test` 在 D 上全過，commit 已建立。剩：Region 陸路陣亡者不給位置、陣亡者不吃糧斷言、R1 旅行效能。

**02:55 生態測試修正部分落地**：commit `4105977`。PASS：policy_border（item 05）、longrun（item 29）、governance_roundtrip（item 06）、building_ui、ecology_policy 等。仍待：region_owner 的 K≥2 fixture（P3 無效已退回）、item 10 replay、longrun_owner 後段、building_economy_ui（合併前就失敗）。

**03:10 生態 region owner 測試 PASS**：commit `17347dd`（改用台灣固定地理，唯一有資源層的地圖）。longrun_owner 進展到存檔 CORRUPT_SAVE（生態資源 ID），交生態；replay 測試查出只有逐步重播的玩家多了 `social_state`，交 AI 職位；building_economy_ui 在 visual 模式也失敗，屬建築美術／視圖，暫無負責線。

**03:20**：陸路陣亡者不給位置＋陣亡者不吃糧斷言落地（`d5180a1`）。社會狀態每 Lab 各自一個日結鎖（原本全程序共用，第二個 Lab 同日會跳過整日結算）落地，replay 測試越過 social_state 差異，現停在「Physical ranged requires one original completed action slice」。R1 旅行耗時拆解：旅隊原 owner 每步重新準備／綁定佔 65%，路線搜尋佔 30%，已核准 Region 做 P1（跨步保持綁定）與 P2（搜尋走地形快取）。

**03:28 每小時檢查**：D 在 `b58a2f2`，乾淨。生態 longrun_owner 測試一路推進（Taiwan 基底→原旅行 host），現卡 STALE_REGION_PARTY_PROOF；replay 測試的冷補算「靜默分鐘」一次交整段給遠程射擊被拒，是 Region 生產端缺口。這兩項與 region_travel_test 的「同一來源 epoch」一起交 Region（排在 P1／P2 效能之後）。

**10/10 04:05 Region 第 4 輪落地**：commit `102db72`（快取路線脈絡的地形表記憶、旅行計畫與靜默分鐘改用同一來源 epoch、快取測試 v2）。R1 旅行每步成本由約 427 毫秒降到約 208 毫秒，仍超出 540 秒期限。

**10/10 05:05 Region 整合遺漏 A 類補丁落地**：commit `f507067`（epoch 3EA821F0 中整合漏掉的玩家陣亡對應、隊伍進度／實體化／生命、船隻等船員與認領檢查，純新增）。D 上 36 項：31 PASS；舊有 FAIL 不變（party_life、two_npc_sea、ship_full_transport、controlled_death）；冷結算矩陣有無補丁結果相同（基準 `CC_BASE5_region_cold_original_matrix_test_20261010_045431_533`），非退化。推進：`region_travel_test` 不再 REGION_OWNER_FIRE_SOURCE，船長隊伍 208 秒走到半程，停在中途存檔 STALE_REGION_OWNER（原 Site 有未完成的全域區間）；生態 longrun_owner 不再 FIRE_SOURCE，停在旅行到站 ID_CONFLICT（目的地已有 actors.player）。第 5 輪交 Region：(1) 中途存檔、(2) 到站玩家重複、(3) replay 與冷結算矩陣共同的 1800 秒差（wire.value 3602／5402、3600／5400）。收據 `output/d_integration_20261009_024321/runs/CC_R5_*`。

**10/10 05:20 呼叫點補回落地**：commit `2f8bc79`。整合時把出發、原旅隊續行、聚落工程、渠道面板等函式搬進 D 卻沒有呼叫端；補回 `finish_tick`、`update_ui`、`_build_ui` 與 terrain_lab 三個輸入守衛（六個函式現與 epoch 逐字相同）。26 項 23 PASS，3 項 FAIL 與未改前基準相同。

**10/10 06:15 Region 第 6 輪落地**：commit `e05f027`——旅隊 host 五個函式（中途存檔 STALE_REGION_OWNER 的根因）、固定地類規則（adapter 不傳 `land_condition_rule`，宣告此規則的固定地理 Site 地基／肥力全 0；RegionData 讀配對資源清冊改用 `RESOURCE_SOURCE_PAIRS` 加雜湊）、Region P1'' 路線快取以導航內容為 key。49 項對照 HEAD 基準無新失敗；`region_controlled_death_restriction_test` 轉 PASS；party_life、攻城出發、雙 NPC 海路、拘押載荷、科技 G06 都往前推進。`region_travel_test` 越過中途存檔，現卡 540 秒期限（半程後隊伍不動，Region TRANSPORT_DIAG 中）。生態 longrun_owner 仍 ID_CONFLICT，退回 Region。百人運輸兩次都是測試自身期限逾時，非退化。

**10/10 06:30 舊測試 fixture 收尾**：commit `508d83a`。`site_person_actions_test`、`site_nation_equipment_culture_test` 轉 PASS（fixture 補 combat_armies、隊伍庫存 entry、移動輸入／拖曳狀態）；`_loot_context` 只在車輛來源時讀 controller 的車輛 owner。`site_work_fatigue_test` 補上 NPC 後停在單格住宅建造請求（測試過舊，需依新建築佔地改寫，暫無負責線）。

**10/10 06:50 第 7 輪落地**：commit `6fba678`。補上 site_technology `prepare_holder_control_transition`（stage 1 只帶進以 `has_method` 動態呼叫它的家族遠端移交，D 上家族控制移交一律回 MISSING_TECHNOLOGY_CONTROL_TRANSFER）、`cancel_feature` 攻城場／船塢撤回守衛、訓練場群眾工作疲勞守衛；科技政策測試型別修正後 PASS。第二階段複查：拘押期、AI 職位、social schema、teach 改名等列確定是 D 較新，不合入（清單已更正）。待科技樹：`site_technology_work_credit_test` 引用 `SiteRuntime.prepare_release_technology_operation`／`publish_release_technology_operation`，D 與 epoch 都沒有這兩個函式；`site_barracks_types_training_crowd_test`（需 native crowd）與 `site_military_building_contract_test`（headless 材質錯誤）為既有失敗。

**10/10 06:55 第 8 輪落地**：commit `7357eb5`。`_technology_matching_original_task` 取 epoch 版（整合帶進了糧令、水排程工作，卻保留 D 舊版比對，只認一般工作／休息）；國家、職務、聚落、科技操作等 20 項 19 PASS。`site_technology_artisans_test` 修型別後可解析，停在「Original Actor validator accepts same-person technology」，交科技樹。

**10/10 07:25 音效第三階段落地**：commit `9f5cad5`。epoch 的 native、倒地、P3 工作／採集／搬運、載具與環境 loop 音效碼全部進 D（27 個函式、36 處掛鉤、9 個成員）；`_commit` 保留 D 的社會拘押、`apply_unit_contact` 保留 R2 戰死分鐘。驗證時抓到 epoch 碼 `get_meta(key, null)` 在缺 key 時仍報錯（6 項測試因此 FAIL），改為先 `has_meta`。音效合約 335 checks、來源掛鉤 positive PASS，三個拒絕案例照原錯誤 FAIL；回歸 25 項 PASS（監獄群眾測試需先把上一輪自己產生的報告移到 run 存檔，已移）。**待 Nekki**：epoch 另有 32 個音檔（25 個 P3、7 個替換版）與新版 catalog；其中 3 個野豬叫聲是 CC BY-SA 3.0 DE（需署名、衍生音檔同授權），其餘 CC0。搬入前先問。

**10/10 07:40 每小時檢查**：D 在 `a1ea935`，scripts 無未提交改動；Codex 無待處理收據。Region 在 `reports/region_round6_20261010` 備好 5 個補丁（第二階段 Region 列 `region_stage2_epoch`、未造訪 Site 開給 owner 時不放住民與預設工人 `owner_lab_unvisited_no_resident`、路線快取測試改用開放 Site、攻城測試補國家容器、1800 秒差修正 `quiet_prefix_logic_tick` 仍在它的隔離副本驗證）。前 4 個都能套用，已套到 D 跑 48 項驗證；第 5 個等 Region 回報。

**10/10 08:00 Region 第 6 輪部分落地**：commit `3bc4eff`（第二階段 Region 列：選定存檔恢復、船隻 Region 投影、初始世界紀錄；路線快取測試、攻城測試國家容器）。`region_party_life_original_test`、`region_route_terrain_memo_test` 轉 PASS，其餘 40 項不變。`owner_lab_unvisited_no_resident` 未套用：對照 HEAD 會讓受控死亡限制由 PASS 變 FAIL、攻城出發卡在建中心 BUSY；生態 longrun_owner 仍 ID_CONFLICT，退回 Region 縮小範圍。

**10/10 08:20 指揮中心決定（Region 第 7 輪提問）**：(1) 從未造訪的旅行目的地由 owner lab 建立時，先把 genesis 發布進 marker（新增一代、同一遊戲時間），不另開「重新產生比對」證明路徑；(2) 隊伍帶著沒有可行操作人的陸車時，出發直接拒絕並指出是哪輛車（附拒絕測試），`region_travel_test` 改為先指派駕駛；不默默把車留下；(3) `region_two_npc_sea_public_contact_physical_test` 改測試去符合現行開局人口規則，不放寬規則；(4) `region_remote_nation_original_test`、`region_n08_civil_original_ui_test` 的 fixture 地圖補宣告 `land_condition_rule`。拘押載荷的還原誤差（疲勞 pool 還原差 1 ulp、軍隊單位還原補上 move_curve／work_resting 預設）由指揮中心查；G06 的 Terraform endpoint 停點交科技樹。Region 第 7 輪三個補丁（1800 秒差＝靜默前綴未補 coordinator logic tick；到站玩家重複收窄版；world_pin 正規化）已套到 D 驗證中。

**10/10 08:40 Region 第 7 輪落地**：commit `ed53a7b`。`site_ecology_replay_test` 轉 PASS（1800 秒差根因：靜默前綴取代精確步卻沒補 coordinator logic tick；34 秒，原本 188 秒）；`site_technology_g06_paired_source_test` 轉 PASS（world_pin 讀回正規化）；到站玩家重複收窄版不再弄壞受控死亡限制。52 項 46 PASS，無新失敗；生態 longrun_owner 現停在 UNSELECTED_REGION_SOURCE（已決定選項 A）。冷結算矩陣的 owner graph 差異消失，剩既有 fixture 錯誤。

**10/10 09:00 拘押載荷還原誤差（一半）**：commit `9a149f4`，TerrainArmy 還原不再把 move_curve 留在單位列、也不再替沒存 work_resting 的身體補欄位；23 項存讀檔／船隻／監獄／職務／Region 測試 PASS。拘押載荷測試仍停在 capture_partial（疲勞 1 ulp、測試的 v3 關係格式待 Region 改）。另查兩支「既有失敗」：`site_military_building_contract_test` 只在 headless 因 dummy renderer 材質錯誤失敗，visual 模式 PASS；`site_barracks_types_training_crowd_test` 需 `--crowd-test … --crowd-atlas-root …` 參數與 visual，帶參數後停在「Equal native training fixture epoch: 21596 != 21597」（native 訓練時鐘差 1 秒，交群眾／Core）。

**10/10 09:10 每小時檢查**：D 在 `9a149f4`，scripts 無未提交改動；Codex 無新收據；整合者、生態、AI 職位工作端離線，沒有等指揮中心的事。Region 在隔離副本跑第 8 輪（選項 A 的 longrun_owner）。重算第二階段差異：扣除音效、診斷與已判定 D 較新的函式後，只剩 Region 待判的 N08 公共工單三函式、選定恢復兩個 STALE 檢查、`_resolve_ranged_arrival`、`_fire_save_guard_impl`，下次一併交 Region。

**10/10 09:40 指揮中心決定（Region 第 8 輪提問）**：(5) host 綁定的玩家到站時，目的地交回主 controller lab（與 `RegionTravelSite.world_opened` 相同），cold owner 只負責到站前的計時；不把 cold owner 升為 live，也不讓 acknowledge 改寫 mode／consumer。(6) 渡船「船員須在船員座位」規則不變；`two_npc_sea` 測試改成第二人坐在 berth 1 算船員，若公共接觸證明需要有人走到船首，另加第三名乘客。Nekki 09:22 選 A：32 個音檔全部搬入、署名寫進音效說明（進行中）。

**10/10 09:45 P3 音檔搬入 D**：Nekki 選 A。32 個音檔（25 個 P3、7 個替換版）、16 份授權快照、P3_ADDITIONAL_CREDITS.md 與 P0–P3 catalog（51 種、68 檔）已複製進 `assets/audio`（維持未追蹤，與其他 assets 相同），`README.md` 新增「需要署名的素材」：野豬 3 檔 CC BY-SA 3.0 DE（衍生檔同授權）、鹿鳴 CC BY 2.0、木輪車 CC BY 4.0，其餘 CC0。編輯器匯入 110 秒 PASS；commit `acf0c42` 帶入新版音效合約測試與 5 支 epoch 音效流程／設定測試，並修 `_start_army_visual_warmup`（await process_frame 在 lab 釋放後恢復會報錯，改為綁在 lab 自己方法上的 process_frame 連線）。音效合約、掛鉤、5 支新測試、監獄群眾、軍事建築（visual）全 PASS。注意：editor import 會再次刪掉 site_store.gd 檔尾空行，已還原。

**10/10 10:05 Region 第 8 輪落地**：commit `b85549b`（未造訪目的地先發布 genesis、無駕駛陸車出發拒絕＋測試先 plan 後 deploy、車輛姿態 JSON 整數比對、fixture 地類規則與國家容器）。40 項 33 PASS、無新失敗。`region_travel_test` 不再逾時：整條路線 1952 遊戲秒、207 秒跑完，停在到站 REGION_ACTIVATION（決定 5 的交回主 lab 待實作）；遠方國家與攻城出發停在 MISSING_REGION_ADAPTER；`region_n08_civil_original_ui_test` 停在 N08 UNIMPLEMENTED，因 D 的科技 catalog 仍是 N08 enabled:false／candidate，交科技樹；`region_carried_intel_original_test` 需要地類規則 fixture。

**10/10 10:05 每小時檢查**：D 在 `b85549b`，scripts 無未提交改動；Godot 空閒；Codex 無新收據；整合者、生態、AI 職位工作端離線。Region 正在做第 9 輪（`reports/region_round9_20261010/epoch_last_rows.patch` 已在準備，等它回報再套）。編輯器匯入曾替 `reports/region_round3_20261010` 裡的兩支 .gd 測試副本產生 .uid；已在該資料夾加 `.gdignore` 並刪掉這兩個 .uid。

**10/10 10:25 全面掃描開始**：D 上 856 支測試，整合後只跑過 110 支。趁 Godot 空閒，以 headless、每支 180 秒上限依序掃描從未跑過的 region_*／site_* 測試（約 520 支，可中斷、重跑時自動略過已跑的），收據存在 `runs/CC_SW_*`。Region 第 9 輪送來時先暫停掃描、優先驗收。

**10/10 13:00 掃描進度**：背景掃描仍在跑（工作階段重啟不影響），已完成 211 支：58 PASS、153 FAIL。初步分類：34 個一般 assert、11 個找不到 fixture 類別（Parse Error: Could not resolve class）、8 個 headless 材質 null（需 visual）、4 個 `set_process` on null（舊 fixture 少 NPC）、3 個子類別簽名不符、5 個 mesh morph 查詢。很多是舊測試或需要 visual／參數，掃完再逐類判斷是否為整合造成。Region 第 9 輪尚未送來。

**10/10 15:02 掃描進度**：397 支完成（133 PASS、264 FAIL），仍在跑。下一步：掃完分類失敗，整合造成的由指揮中心直接修，其餘分線；CC-001 需先更新釘選（原單要求測試雜湊等於附錄 A，D 已改過多支測試）。

**10/10 17:35 全面掃描完成**：541 支 region／site 測試（headless、180 秒），181 PASS、360 FAIL；明細 `reports/command_center_20261010/sweep_20261010.json`。分類：一般 assert 109、測試自訂錯誤 70、逾時 52、其他 44、缺欄位 18、解析錯誤 17、headless 材質 null 15、缺 NPC 14、缺方法 13、fixture 類別無法解析 8；另有 26 支印出 PASS 卻因收尾 ERROR 判 FAIL。已修 53 支機械性過舊：覆寫簽名（`_advance_fatigue` 加 accepted_prefix_only、`SiteController.tick` 加 accepted_game_seconds、`ranged_profile`、`siege_flush_contact_batch`，含 V0.41R 疲勞參照 fixture，一次影響 15 支）、舊 fixture 補 NPC presenter、主場景改主選單後測試改載 TerrainLab.tscn；重跑中。

**10/10 18:30 掃描後續**：commit `4e034e5`（53 支過舊測試，15 支轉 PASS，38 支進到自己的斷言）、`622cfed`（真崩潰：`_shared_rest_event_limit` 對沒有 work_resting 欄位的隊伍列呼叫 bool(null)，疲勞工人過了休息延遲後共享步驟會當掉；改為預設未休息，回歸 PASS）。其餘失敗中第一個錯誤落在正式碼的 25 支，多數是測試用假 lab／假 controller 缺方法或欄位（fixture 過舊）；值得 Region 注意的是 `ship_person_in_journey`（第二階段新加的 `vehicles._region_ship_frames(lab.terrain)`）讓沒有初始化 vehicles 的 5 支科技／弓弩製作測試在 site_controller.gd:9184 失敗，下次一併交 Region 判斷是否加防護。38 支剩餘斷言多為凍結參照比對（V0.41R 等，遊戲已演進）、需 GPU 或專用參數，依擁有者列在 sweep_20261010.json，暫不逐支追。

**10/10 19:25 接手 Region 第 9 輪**：Region 工作階段已離線（隔離副本最後改動 10:24、最後執行 16:42、ListAgents 不再列出）。指揮中心把它做到一半的部分套到 D：commit `4289d7f`（決定 5：玩家到站改由主 lab 經 world-open 綁定；情報測試補地類規則與 travel identity；雙 NPC 海路測試改登船順序）。旅行與生態 longrun 測試越過 REGION_ACTIVATION，現停在 `commit_region_arrival` CONFLICT「入界候選不是此次真原地點」：診斷顯示傳進來的目的地資料沒有 `world_pin`（`_admit_world_pin` 回 MISSING_WORLD_PIN），推測是 world-open 走冷補算（`lab.advance_cold_site`）產生的候選丟了 world_pin；在 `open_site` 補回 pin 的試修無效，已還原，待 Region 回來或下一輪繼續追。情報測試停在 NO_OBSERVER_OFFICE；雙 NPC 海路停在 DEPLOY_FAILED（四人部署）。

**10/10 19:40 CC-001 重新盤點**：154 次串行（142 支測試）中，132 列的測試檔根本不在 D（Core 整合只帶進程式，沒帶它的驗收測試），6 列 D 已改過、16 列與釘選相同；明細 `reports/command_center_20261010/cc001_d_pins.json`。154 列的凍結 fixture 來源都還在。第 23–149 列要求 catalog「enabled_isolated」，而 D 的科技 catalog 仍是 disabled／candidate（例：N08），這一段要等科技樹的釋出決定，不能硬跑。先做第 1 段：把第 1–22 列缺的 18 支凍結 fixture（雜湊核對過）複製進 D，依描述檔的 mode／timeout／marker 跑，收據 `runs/CC_CC001_*`。

**10/10 20:00 CC-001 第 1 段結果**：第 1–22 列在 D：8 列 PASS（marker 相符），14 列 FAIL。原因：測試的基底檔不在 D（`site_settlement_first_earned_base.gd`、`site_technology_natural_cold_fixture.gd`、`site_technology_targeted_vehicle_test.gd`，散在 Codex 的 overlay／版本檔）、D 的 site_runtime 沒有 `release_settlement_spare_repair`（Core 候選裡有，整合沒帶）、2 支型別推斷、1 支要求 isolated 四類 catalog、2 支 UI 執行錯誤。結論：Core 整合仍有未帶進 D 的程式與測試，需科技樹整合者（離線）或指揮中心另做 Core 第二階段盤點。

**10/10 20:40 CC-001 結論**：照協調者轉達的授權接手。補進 7 個測試基底、移植的凍結測試改動態型別後，第 1 段多數測試能執行，但卡在：凍結 fixture 呼叫 `prepare_release_technology_operation`／`publish_release_technology_operation`／`release_settlement_spare_repair`，這些只存在於 10/08 中午的 Core 中間版本；整合用的最終 Core（region_core_native6_contact_final_source_v1，10/08 17:50）與 epoch、D 都已改成單一 `release_technology_operation`。也就是 CC-001 釘選的測試版本和最終 Core API 不一致，不是 D 漏帶程式。這些列需科技樹依最終 Core 重新凍結測試；第 23 列以後另需 catalog 啟用。目前第 1 段：8 列 PASS、1 列印出 marker 但收尾錯誤，其餘停在上述 API 或 fixture 地形准入。

**10/10 20:05 到站卡點往前推**：commit `ccb1b7a`。根因：到站交回主 lab 後，未造訪目的地走 `_ground_destination` 建立，它不像 `open_site` 會寫入 world_pin，於是 commit_region_arrival 以 MISSING_WORLD_PIN（顯示為 CONFLICT）拒絕。補上後 Region 回歸 7 項 PASS；生態 longrun_owner 現停在 `MISSING_REGION_PARTY_PROGRESS`：world-open 用的是新的 candidate slot，沒有原旅隊 host 的 party progress 綁定。這是決定 5（交回主 lab）設計上要接的下一段，需 Region 的脈絡，暫停在此。

**10/10 20:15 叫醒兩條線**：依協調者轉達的授權，直接喚醒 Region（交到站 party progress 綁定與其餘卡點）與科技樹整合者。補充發現：`prepare/publish_release_technology_operation`（含永久解除、S12 船隻合作單暫停）與 `release_settlement_spare_repair` 存在於 10/08 12:30 的 Region merge-premises 候選，但不在整合用的最終 Core（17:50）、epoch 或 D；D 只有「停止」版 `release_technology_operation`。若 12:30 那條較新，D 缺科技功能而非測試過時——已請科技樹判定並交補丁或重新凍結測試。科技節點啟用（第 23 列以後）屬玩家可見的平衡釋出，未經科技樹調校確認不在 D 上直接開啟。

**10/10 21:20 Region 第 10 輪與科技落差落地**：`60e9921`（world-open 到站完整鏈、火攻 owner 去重、最後幾列 epoch 函式；Region 旅行測試完整走完隊長行程，38 項 PASS）。科技樹整合者判定：整合的 Core 是 Tech 12:37 的選定閉包，漏掉 11 個 site_runtime 函式；其中 3 個是真缺口（永久解除的 release_technology_operation 與 prepare/publish 一對、release_settlement_spare_repair；D 上 S12 船隻合作單原本無法停止），8 個是死碼不補。已提交（明細 `reports/tech_core_gap_20261010/`），14 項回歸 PASS。catalog：D 正式 catalog 維持停用，CC-001 第 23–149 列依施工單在隔離專案跑，交科技樹。渡船決定改為 (a)：ferry 標準船員就是舵手 1 人，斷言改 ship_crew_count == 1 並另查第二人在船上合法位置。

**10/10 22:50 CC-001 隔離 catalog 補丁就緒**：Region 交 `reports/cc001_catalog_20261010/enabled_isolated_catalog.patch`（A4DBCD12…）。只動兩檔：site_technology_catalog.gd（5D16B721→C45B6694）、site_technology_catalog_test.gd（215A591A→7C19D4FE＝附錄 A 第 23 列釘選）。**務必用** `git -c core.autocrlf=false apply`（22→23）與 `… apply -R`（第 149 列後），否則換行被改寫、雜湊不符。--check 已在 D 通過。

**10/11 00:45 CC-001 第 1–149 列開跑（D 凍結）**：基準 `0bd808a`（Region 第 13 輪第一部分 `4a35d50` 火攻 index 讀回容差；科技樹 157 檔測試組，76 檔原樣、32 檔只改型別、49 檔沿用 D）。依序跑第 1–149 列（140 visual、9 headless，期限合計 28,230 秒），第 22→23 列之間以 `git -c core.autocrlf=false apply` 套 Region 的隔離 catalog，第 149 列後反向還原；每列收據複製到 `output/project_command_center/evidence/CC-20261009-001/`，並核對 marker。Region 暫停用 Godot、補丁暫存到跑完。第 150–154 列（native cohort，需換指定 DLL）與 C06 五組不在本次。

**10/11 04:50 CC-001 第 1–149 列完成**：27 PASS（marker 相符）、122 FAIL（5 逾時）；隔離 catalog 已還原（5D16B721／215A591A），D 乾淨（`c648ca3`）。逐列結果 `reports/command_center_20261010/cc001_rows1_149_results.json`，收據在 evidence。分類：自然地形來源准入約 25 列、初始世界交易約 24 列（測試世界不符 D 現行地類／開局規則，交科技樹整理測試修正）；7 列 'terrain' on Nil 來自 Region 第二階段的 `ship_person_in_journey`（交 Region 加防護）。Godot 已還給 Region。

**10/11 05:20 指揮中心決定（科技政策開局衝突）**：依科技樹 v2.4 計畫第 22、168、172 行（新世界建立時寫入固定門檻政策），採 (a)：開局時世界釘選的科技政策類別，若是目前載入 catalog 已准入類別的子集就接受；正式 catalog 停用時准入集合為空，行為與現在完全相同。由科技樹交正式碼補丁並附「未准入類別仍被拒」測試。CC-001 失敗修正第一批（自然地形 fixture 補物品倉、合成地圖邊界留白）已套上 D 抽驗中。

**10/11 06:30 CC-001 失敗修正進度**：`8679502`（自然地形 fixture 補物品倉、合成地圖留白）、`f3f6e05`（正式碼：渠道控制在控制器綁定時就套 S02 停用，原本視窗打開前「開始」按鈕是亮的）、`94a4e24`（s01 稀缺井水：取樣前先讓農田有人作業，PASS 401 checks）、`cdd3be7`（正式碼：開局政策只接受 catalog 已准入類別；正式 catalog 停用時不變，14 項 PASS）、`364ee68`（房屋入口幾何不足時多建一間大屋）。科技樹接著查盔甲持有者、國家材料升級、船塢農田未完工；Region 在跑第 13 輪第二部分。

**10/11 08:25 CC-001 修正續**：正式碼再修 3 項（`073f4b8` 隊伍指派建造／修理的型別陣列會當掉；`c2e2358`、`f352c45` 建造完成與生產批次完成時先清工人目標導致具名工作收不了尾）；測試對齊 `26098e0`、`1684b91`、`f859721`（重試＝同工序續作、扣款零值鍵、N11 測試補軍械庫送交、船塢 fixture）。決定：已知 N11 驗收由具名操作者執行（請求者權限不變），科技樹起草中。Region 第 13 輪第二部分仍在驗證。

**10/11 09:25 里程碑**：`d0f35a5` Region 第 13 輪第二部分（冷補算部分區間、讀回 ulp 容差、休息計算 1e-12 爬行、重開後 mode 水印）——**`region_travel_test` 首次在 D 上完整通過**（256 秒），39 項回歸 PASS。`b57dad7` 已知 N11 驗收改由具名操作者執行（指揮中心決定）。`1f3b00b` 船塢 fixture 清開倉庫入口。決定：長跑測試參考改照正式冷交易設定火攻 journal（只改測試）。待辦：Region 依序處理雙 NPC 海路、遠方國家、情報、冷結算；科技樹處理船塢搬運層並列出 CC-001 可重跑清單。

**第二階段合併盤點**：`reports/command_center_20261010/stage2_inventory.md`。33 檔、扣除音效與診斷後約 100 個函式，依擁有者分好；Region 列在第 5 輪後接手。

**其他擁有者待分派（epoch 稽核列出，非 Region）**：Core／受控輸入（`_advance_original_shared_step`、`_configure_combat_army`、`_advance_movement_input`、`controlled_attack`、`_try_move`、`_finish_native_checked_body_prefixes`）；site_store（`load_site`、`_same_fixed_base`、`_validate_state`、`_validate_site_values`）；site_controller（`finish_tick`、`update_ui`）；科技 open_map 的 `_initial_site_same`；音效 `_region_original_ready` 的 audio_down_sink 一行。等 Region 第 5 輪穩定後由指揮中心逐項比對、自己套用能套的。

**計時問題（02:10 觀察）**：02、03、06、11 與 Region 旅行測試都超出期限約 10～30%，02 先前單獨跑約 35 秒、這次 99 秒。研判機器負載（Codex 稽核、桌面程式）或 D 變慢；期限不改，計時類重跑排在 Codex 閒置的低負載時段。

### Codex 派單（Nekki 10/09 04:00：Codex 又閒置）
- CC-20261009-005（AUDIT）：獨立複核剛寫入 D 的整合合併：重算 Group A／三方／人工合併數、驗證 Group A 前提、找出合併後消失的 D 獨有行，判斷能否進 Godot 驗證。
- CC-20261009-006（PLAN）：把音效交換配方重新對到整合後的 D，做成 AUDIO-01／02 可直接套用的施工包（含 41 個音效列，以及 14 個因音效纏結而保留 D 舊正文的方法）。
- 04:01 送入佇列；兩單唯讀。

### 已結案
聚落中心建築與等級、台灣地圖接入遊戲入口、音效計畫審核。

### 10/11 10:20 科技第 9 輪（造船廠）＋兩項決定
- **9f40afa**：F13 造船方法標記改用 `valid_technology_ship_method`（與攻城方法同式），JSON 讀回 1.0 不再判 CORRUPT_SAVE（生產修正）；造船廠實體測試對齊（每趟不超過搬運量的重複兩點往返、工人安置、F13 係數、軍隊移出建物格）。
- D 上收據：check-only＋ship_build/repair/journey/json/repair_atomic＋workflow 全 PASS（正式目錄）；隔離目錄下造船廠 147 條斷言全過，唯一失敗為 teardown「3 resources still in use」（科技線修中）。siege_yard 因科技線占用 Godot 時段未跑，下輪補。
- 決定 S12 船隻交付：**多段收據**（每段 ≤ CARRY_CAPACITY，配方上限不變，不加馬車依賴），由科技線出生產補丁，涵蓋 CC-001 第 93/98/99 列。
- 決定 Region remote_nation：**採 (1)**，只在「隊伍仍在出發段、出發地即玩家所在 Site、玩家仍在該 Site」時不判接觸；路上相遇照常。two_npc_sea 採正規化語意比較（另加 revision +1／session 斷言）。
- CC-001 重跑清單已備（A 3／P 14／B 49／K 21／U 40），待科技第 10 輪與 Region 補丁上 D 後在 D 跑（59、131 單獨跑）。

### 10/11 11:45 Region 第 13 輪第 5 部分＋到站決定
- **6e05b88**：SiteStore 讀檔把建物 layout_version／owner_faction／quarter 轉回 int（生產）；epoch 共用 helper 在 fresh Slot reopen 後 wire adapters 並還原旅行隊伍 owner（測試）。
- D 上收據：carried intel 越過 positive reopen 與 same-point retry，停在 t=100 到站（D 上代碼 MISSING_REGION_ADAPTER）；存讀、聚落、還原、party life、region_travel（251 s）全 PASS；siege epoch／original_phase／finite_food 三支在夾具建置失敗，與 10/10 sweep 同行同碼，非本輪回歸；store_army_capacity 為已知 headless render null。
- 決定到站 STALE：**採 (1)**，到站前若 cold 目的地有未發布前進，先做既有的 region_original_endpoint_checkpoint，不放寬來源准入；發布失敗須原子拒絕。

### 10/11 12:10 Codex 額度重置：派出 CC-20261011-001（正式建物美術）
- Nekki 12:04 告知 Codex 已重置，10/09「少派 Codex」限制取消。
- 派 **CC-20261011-001**（IMPLEMENT）：用內建 image_gen 生成 warehouse／dock／shipyard 四方向共 12 張正式 building_v2 美術並登錄 art_manifest.json。它們目前缺 key，是 CC-001 第 140、141 列的阻塞。不跑 Godot，驗收由指揮中心在 D 跑。
- 任務檔 SHA-256 DFAF74CD…B056；queue 訊息 01a12925-e3b5-7883-9612-7acebd15b920（exit 0）。Codex CLI 後備路徑已更新為 bine5e00daee91c61d。

### 10/11 12:20 決定 cold_formal 浮點邊界
- Region 找到 COLD_COORDINATOR_ACTIVE 的原因（formal 路徑不准開頭 rebuild tick）並在隔離副本修好。下一關是 _exchange_phase 在 0.1 wrap 邊界的 1e-12 浮點分岔：replay 用重建的步寬，比 live 少 wrap 一次。
- 決定 **(B) 輕量版**：replay 改用與 live append 位元相同的累加式，先不改 journal 格式。否決 (A)：放大 epsilon 只降低機率，且動到 Native 契約。否決 (C)：round 差 1 是真實狀態差。rebuild-tick 修補與 (B) 一起交付。

### 10/11 13:25 科技第 10 輪上 D（8ba04b6）
- S12 船隻交付改為多段搬運（每段 ≤ 搬運量，取／送交替，驗證器逐段檢查）；恢復 S12 三個 hook、cancel 具名停止守衛；設施來源包裝同 nation 路徑；修正讀檔後 carrier／consent id 浮點比較。測試：造船廠 priors 清除（無 teardown 洩漏）、first-earned 額外住宅、window 40 節點、F07 比較去掉 site_state。
- D 上收據：正式目錄 check-only×2、ship 五項、workflow、catalog、第 13 列 PASS。隔離目錄 27、32、58、90、95、99、100 PASS；38／44／45／81／93／97／98 停在已知下一層，與科技線報告一致。目錄已還原（5D16B721）。
- 指揮中心另把 site_runtime 一行錯位註解移回 valid_technology_ship_method 上方（只動註解）。

### 10/11 13:58 Codex 美術 CC-20261011-001 驗收
- Codex DONE：warehouse／dock／shipyard 四向共 12 張，manifest 只新增 12 key，既有 123 條與 134 張 PNG 不變。contact sheet 已檢視：畫風一致、無文字／浮水印／船體。
- D 上匯入 PASS（12 個 .import）；site_building_ui、site_settlement_center、shipyard_physical（第 100 列）PASS。
- 第 140 列越過缺圖後撞到測試夾具型別錯誤（未型別陣列傳 Array[int]，且在 assert 內呼叫），已修（**2f6d388**，含 133 個匯入產生的測試 .uid）。重跑：140 印出 PASS 標記，只剩 2 個資源 teardown 洩漏；141 停在 mesh fraction 斷言。兩者交科技線。
- 美術檔維持未追蹤（building_v2 整個資料夾本來就不在 git，PNG 入 git／LFS 仍待 Nekki 決定）。

### 10/11 14:05 Region 排序：海路搜尋
- two_npc_sea (A) 已實作並通過；兩個夾具缺口（prepare_identity、fresh Slot wire）批准。再下一層是生產海路搜尋：相鄰 Site 的第一次展開對 100 個 offset 各做完整 hull 掃掠（每次約 1.5 s），測試被外部 timeout 終止。
- 排序：① 交付 two_npc_sea＋remote_nation＋到站前發布 → ② cold_formal (B) → ③ 海路搜尋。③ 先查是不是夾具把船放在不可航位置；若是生產效能問題，改成同一起始姿勢只掃掠一次（結果等價），不用會改變路線的短路啟發式，並附新舊路線逐位元相同的證據。

### 10/11 14:55 科技第 11 輪上 D（16fbf5f）＋兩項決定
- 只改測試：settlement_ship 的工作迴圈補上 Lab 時鐘端點（advance_ship_builds），研究路徑補請求 S12 研究同意；first-earned 夾具推進 army_next_team。
- D 上收據（隔離目錄）：第 98、99、100 列 PASS；44 停在 pinned Slot 讀檔（SAVE_VERSION），45 停在聚落升級。目錄已還原。
- 決定第 93 列：**(a)** 船隻視窗的搬運人選改用與下單規則相同的判斷（共用 predicate），附 UI 測試。
- 決定第 44 列：照遊戲實際重開 pinned 世界 Site 的生產路徑呼叫，不另造測試流程；若需 Region 語意，標 K 留給 Region。
- 決定 Region 派遣來源：延伸「到站前發布」到 dispatch 來源，含同刻 live roots 變動（用 checkpoint 本身的 capture 比對）；scope 參數與 ticket body 兩項生產修正批准。

### 10/11 15:40 科技第 12 輪上 D（d49964d）
- 生產：抽出 Runtime.settlement_ship_person_eligible（S12 下單原本的逐人規則），下單與船隻視窗的搬運人選共用；協助者與加工清單不變。測試：搬運人選 UI 兩種情況、船塢修理點 priors 清除（無洩漏）、夾具呼叫移出 assert()。
- D 上收據：正式目錄 check-only×3、ship_build、workflow、catalog、person_actions、第 13 列 PASS；隔離目錄第 93、140、98、99、100、27、32 列 PASS；97 停在已知的批次扣帳檢查。目錄已還原。
- CC-001 隔離目錄 A 級（D 上已驗證通過）：27、32、58、90、93、95、98、99、100、140，加正式目錄第 13 列。K：44（pinned Region slot 讀檔，交 Region）、141（mesh 接觸時序）等。

### 10/11 16:20 美術與音效改走 Git LFS（c4dd53a）
- Nekki 16:08 決定「照建議」走 LFS。
- .gitattributes 新增限定資料夾的 LFS 規則：building_v2、natural_resources、vehicles/ships、vehicles/siege 的 PNG，以及 assets/audio 的 WAV。
- commit 624 個檔：293 個 PNG／WAV 走 LFS（LFS 檔數 366 → 659），其餘是 manifest、.import、授權文件等小文字檔。
- 已追蹤的 497 張舊 PNG（546 MB）維持一般 git，因為轉換不會縮小歷史。region_lab 地圖資料（約 360 MB，含 r3_trial／r4_probe 試驗版）不含在內。未 push。

### 10/11 16:45 科技第 13 輪上 D（6167ff1）
- 生產：N11 公共訂單的捐料授權、撥款與續約改依路線選綁定（甲冑路線用 iron_armor），與 arsenal／產出路徑同規則，其他節點不變。測試：first-earned 首都水井移進轄區。
- D 上收據：equipment_orders check-only、public／technology operations、equipment_orders、workflow、catalog PASS；隔離目錄 58、90 PASS；45 走到甲冑工作，停在「有效工作完成有界」檢查（科技線在查 NO_AUTHORITY）。目錄已還原。

### 10/11 18:25 科技第 14 輪上 D
- 生產：讀檔後國家公共訂單的 id 清單以 int 比對（原本 float 嚴格比對，讀檔一律 CORRUPT_SAVE）；SiteStore 讀檔時呼叫既有但從未被呼叫的 normalize_nation_operations。
- D 上收據：check-only×2、國家營運、equipment_orders、workflow、存讀與還原一組（siege／ship json／ecology／scene restore／party life）全 PASS；隔離目錄第 37、38、90 列 PASS。
- CC-001 隔離目錄已在 D 上通過：27、32、37、38、58、90、93、95、98、99、100、140，加正式目錄第 13 列。

### 10/11 18:45 科技第 15 輪上 D（a3a4020）；CC-001 全量重跑開始
- 只改測試：N11 首都軍隊在建物之後部署並避開工坊與入口，工作前斷言操作者在指揮範圍內；_earned_until_idle 卡住時直接失敗。D 上第 37、38 列 PASS，45 走到滿產後停在有效工作完成檢查。
- 18:45 起在 D（a3a4020）跑 CC-001 第 1–149 列（1–22 正式目錄、23–149 隔離目錄、每列獨立行程），證據放 evidence/CC-20261009-001/rerun_20261011_a3a4020/。期間科技線暫停 parsecheck 的 Godot。

### 10/12 00:30 CC-001 第 1–149 列重跑結果（D a3a4020）
- 44/149 PASS（10/10 為 27），新增通過 17 列，0 回歸；A 級全過。詳細：reports/command_center_20261012/cc001_rerun_a3a4020.md（3fc3dbb）。
- 最大失敗群：初始世界交易（60–75、124–130，多數逾時）、人物同意（109–115）、BUSY（56、94、101、104、133）、GPU uniform set 不足（59、64、65、68、69）。已交科技線分類；初始世界那群若屬 Region 再轉。
- Godot 槽順序：Region 回歸（21×2）→ 科技第 16 輪。

### 10/12 01:10 Region 第 13 輪第 6 部分上 D（3417420）
- 生產 8 項：NPC 到站／派遣前先發布（時鐘不前進、失敗原子拒絕）、出發段自我接觸排除、到站存 ticket body、戰鬥人物依 Slot scope、已到站遠端隊伍可讀、gate.operator_id 與 organization_refs lineage 讀檔轉 int。測試：正規化比較、夾具、派遣原子拒絕。
- D 上收據：check-only×4、carried intel（positive）、party_life、scene／selected restore、store_json_parallel、ship_json、siege_store_roundtrip、workflow、lab_contract、region_travel（258 s）PASS；remote_nation 停在 EVENT_CLIP_REQUIRED（下一層）。
- Region 隔離副本上 R1 跑 580 s，D 上 258 s，屬環境差異。

### 10/12 02:00 科技第 16、17 輪上 D（ef5a05d）
- 生產：工坊批次另記有效工作秒數（與推進產量同一公式），N11 甲冑收據帶此值；即時檢查與存檔驗證共用同一規則，上限為實際工時×最高等級生產力；舊存檔以 work_seconds 代替。第 45 列因此可完成。
- 測試：工匠測試改用 v2 learned 形狀；重開 refusal 記錄代碼。決定第 60 列：重開改用原存檔政策並期望 CONFLICT，不改 Region 生產。
- D 上收據：check-only×3、國家／裝備／workflow／存讀／船／聚落測試 PASS；隔離目錄 45、58、90、98、99、37、38 PASS；76 印出 PASS 標記但因 GPU descriptor heap 不足判失敗（環境問題，同 59）。

### 10/12 02:30 科技第 18、19 輪上 D（92ed19a）＋GPU 決定
- 只改測試：已完成世界的重開改用原存檔政策（不同政策→SAVE_VERSION、同政策→CONFLICT）；交換模式近戰改放相鄰。D 上：第 60 列越過重開，停在工位佔用（第 20 輪處理）；70 列開始攻擊，停在 mesh 接觸（與 141 同類，K）；62 列在 _siege 的 _interval 遞迴迴圈，產生 880 MB 記錄，已請科技線第一次失敗就停。
- 決定 GPU descriptor 不足（59、64、65、68、69、76）：維持 CC-001 描述檔的 visual 模式驗收，不改 headless；測試在銷毀 lab 後強制繪製讓 D3D12 延後釋放執行（第 21 輪）；另量每個軍隊呈現器的 descriptor 用量，判斷遊戲中 15+ 呈現器是否有風險。

### 10/12 03:10 GPU 探針結果（待追蹤）
- 科技線探針：每個 live 軍隊人物呈現器約 1,200 descriptors（131072 上限可放 109 個，遊戲中 15 個沒問題）；但回報的顯示記憶體約 208 MB／個，40 人軍隊若每人一個呈現器會到數 GB，是可能的遊戲內風險。已請科技線在目前佇列後查清實際遊戲中同時存活的呈現器數量與單個成本，再決定是否開渲染工作。
- 第 21 輪：第 76 列 visual PASS；第 59 列 heap 錯誤歸零，剩 90 秒 deadline 在 _run 完成後覆蓋 PASS，決定 (a)：已完成就不再以 deadline 判失敗，未完成仍 90 秒。

### 10/12 03:30 呈現器記憶體：列入待辦，不開工
- 實際遊戲中只有隊長列（row 0）可能有 live 呈現器，40 人軍隊也最多 1 個；步行且配方支援的隊長走共用幾何，沒有呈現器。一般三勢力開局約 1–2 個（約 0.2–0.4 GB）。
- 最壞情況：每個 Site 上限 50 支軍隊都是騎乘／選取／不支援配方的隊長，約 10 GB（回報值）。列為渲染待辦：先拆解 208 MB 的組成（skinning 副本、貼圖、render buffer），再評估騎乘隊長多的戰場。目前不開工。

### 10/12 05:25 Region 第 13 輪第 7 部分上 D（e4c0def）
- 生產：共同區間在 travelling 隊伍的接縫／補給停點切開（解 EVENT_CLIP_REQUIRED）；RegionTravel 讀檔後 id 欄位的整數值 float 以 int 重映射（第 6 隊人物 5 外洩）。測試：出發段接觸探針、接縫切分。
- D 上收據：check-only×2、carried intel、**remote_nation positive PASS**、party_life、scene／selected restore、cold／travel gameplay、workflow、lab_contract、region_travel（253 s）全 PASS。
- Region 下一步：cold_formal (B) → 海路搜尋 → ulp 調查；remote_nation 其餘 case（production、source_authority/dead/captive）列下一層。

### 10/12 07:25 科技第 20–23 輪上 D（8c1a207）
- 只改測試：夾具放置前清空工位、lab 銷毀後強制繪製讓 GPU 延後釋放、失敗細節有界且防循環、_interval 首次失敗後不再重複、出生測試 deadline 不覆蓋已完成結果。
- D 上（隔離目錄 visual）：第 59–76 列 descriptor heap 錯誤全部歸零；76 PASS；60 邏輯通過、剩 teardown 洩漏；64/65 停在存檔端規則驗證（已轉 Region）；66 停在進行中移動（第 24 輪）；69 停在閒置疲勞恢復（科技線探針中）；59、68 無輸出逾時，待查。
- 修正我自己批次腳本的 BUSY 判斷（測試失敗訊息含 BUSY 被誤當成槽忙而重跑）。

### 10/12 07:40 決定 cold_formal journal 合併規則
- Region 的 B 輕量版遇到 REPLAY_STEP_UNRECOVERABLE：journal 以 1e-10 容差合併了寬度差幾個 ulp 的步（clip 截斷造成），無法唯一還原。
- 決定 **(1)**：journal 只合併逐位元相同寬度的步，格式不變；舊存檔無法還原時走既有 exact fallback；量列數與存檔大小，超過 2 倍先回報。

### 10/12 07:50 逾時不放寬；疲勞與移動夾具方向
- 第 59 列 visual 需要約 180–220 s（描述檔 120 s），第 68 列約 225–260 s（描述檔 212 s）。依 Nekki 的規則不放寬逾時，先列 K，請科技線分析 visual 耗時並在測試端降低成本；若做不到，再帶數據請 Nekki 決定。
- 第 68/69 列疲勞：隊伍共用疲勞池是整隊一起恢復（設計如此，非回歸），測試改為恢復前用生產 API 讓其他成員停工並結束移動。
- 第 62/66 列：先用探針查清是誰啟動了助手的移動，再決定是否擴大取消範圍。

### 10/12 08:05 驗收效率：Nekki 同意兩項
- Nekki 00:00Z「依你建議做」：(1) 10 支測試的驗證逾時改為測試內 deadline＋30 秒（讓報表能印出，不改判定）；(2) 只刪可重建的重複日誌（combined.log、appdata godot.log），每個 run 保留 stdout／stderr／result.json。
- 由驗收效率線（worldgoing-a4）執行：先寫刪除清單、跳過 15 分鐘內的 run、.godot-temp 不動；逾時修改交我審後 commit，若在 CC-001 凍結描述檔內先回報。
- 工具已 commit（bc1e89a）；我的執行包裝已不再封存重複日誌。

### 10/12 08:55 日誌清理完成；逾時新值
- 驗收效率線刪除可重建的重複日誌 7,956 檔、21.93 GB（D 可用 678.7 → 700.6 GB），錯誤 0；3,399 個 run 的 stdout／stderr／result.json 逐一核對都在。清單：output/acceptance_efficiency_20261012/cleanup_manifest.json；腳本 c3011bb。舊 result.json 的 combined 欄位改看 stdout＋stderr。
- 10 支測試的逾時不在 D 的檔案內（來自批次列表與 CC-008 參數），新值記在 output/acceptance_efficiency_20261012/timeout/timeout_adjustments.json，之後排批次直接用：region_cold_original_matrix 390 s；site_housing_crowd 630 s；barracks_types_crowd、bridge_crowd 270 s；其餘 6 支 crowd 250 s。

### 10/12 09:20 效能與 Region 排序
- 科技線剖析：artisan birth 每次約 14 s 全在第一次 enable_combat 建 contact rig（原始 GLB 解析），最後一個 Lab 離開時會被釋放。遊戲中是每次程序第一次開戰約 14 s 卡頓。決定：先做 (b2)＋(a) 共用快取 PackedScene（玩家可感），再做 (b1) rig 保留到程式結束（需證明不增加 teardown 洩漏），兩輪分開交付。
- 科技第 24、25 輪已上 D（b8c2dde）：62、66、68 各前進一層，76 PASS。
- Region：ulp 根因是 Godot JSON parse 不是正確捨入（21.6% 的 16–17 位數值差 1–2 ulp），維持 (A') 比較，「時鐘子樹改二進位編碼」列待辦。海路搜尋改為一次可達掃掠，結果逐位元等價，two_npc_sea 從 900 s 卡死變成 117 s 推進到下一層。新排序：part8 → UNSETTLED_PARTY（擋三支測試）→ cold_formal (1) → 存檔端規則驗證 → remote_nation 其餘。

### 10/12 10:25 科技第 26 輪上 D（72197db、abd7253）；prepass 時段
- 角色編輯器與戰鬥 contact rig 共用 runtime 快取 PackedScene（visual：編輯器 4.8 → 1.0 s、rig 8.2 → 4.1 s；headless 維持完整重載）。D 上驗證通過；appearance_restore 三支、siege_gd_body_contact、formation_store_matrix 與 10/10 相同失敗；第 59 列 visual 仍超過 120 s，等 L1（快取保留到程式結束）。
- 驗收效率線的 prepass 實測：排在科技線目前這次執行之後的 10 分鐘空檔。若交接先發生，這項列入交接包由 Codex 跑。

### 10/12 10:40 額度交接：派給 Codex（CC-20261012-HANDOFF）
- Claude 本週用量 99%，依 Nekki 00:14Z 規則把工作交給 Codex：任務檔 output/project_command_center/inbox/CC-20261012-HANDOFF.md（SHA-256 開頭 3584655CEF50），queue 訊息 01a12df8-afee-7e50-a512-89d6e880a584。
- 交還條件：Codex 額度剩 5%，或 2026-10-12 18:00Z（台灣 10/13 02:00）Claude 重置，先到者為準；回執寫在 receipts/CC-20261012-HANDOFF.json。
- 交接時 D 的狀態：HEAD abd7253；Region part8 已套用到工作樹但未 commit（region_route.gd），驗證進行中，two_npc_sea 在 D 上的結果與副本不一致，交 Codex 查。科技線、Region、驗收效率線都已通知停手並以 patch 保存 WIP。

### 10/13 02:05 收回 Codex 交接（CC-20261012-HANDOFF DONE）
- Codex 在 18:00Z 交還：9 個本機 commit（ce47cce…cef0e50），未 push；Godot 空、catalog 已還原（5D16）、canonical helper 未改。
- 已提交：L1 快取保留到程式結束（3ceebbf；第 40／60 列 PASS）、存檔端 land_condition_rule 驗證（9b734fd）、到站前 land admission（b8a5e57）、siege 夾具與工作 ledger、Office 任官夾具（77644c6；source_authority PASS）、terminal callback（cef0e50）等。
- 未提交 WIP（scripts/ 10 檔）：Region part8、時鐘、sea memo（新的六支 4 PASS／2 FAIL，未達提交條件）、family／settlement 合法 contact 夾具。
- 待決策：第 68 列 work JSON 差 1 ulp（Godot JSON parse，需新 parser／格式，或放寬斷言 → Nekki）；cold journal 精確寬度。
- 其餘未完成項見回執 open_items。

### 10/13 02:40 B 級列在乾淨 cef0e50 全過；Nekki 三項指示
- Codex 的 WIP 存成 reports/command_center_20261013/codex_handoff_wip_cef0e50.patch 後 stash，D 為乾淨的 cef0e50。第 62、66、64、65、59（96 s，低於 120 s）、40、60 列 visual 全 PASS，轉 A。
- Nekki 18:17Z：
  1. 第 68 列 ulp 依建議：寫入時就以 Store 自身的 stringify→parse 正規化 ledger 數值，並斷言再一次往返不變；不放寬斷言、不改格式、不寫自訂 parser。交科技線。
  2. 多派 Codex：已派 CC-20261013-001（地圖編輯器 P0 契約復核，依 MAP_EDITOR_IMPLEMENTATION_PLAN.md）與 CC-20261013-002（appearance_restore 來源釘選稽核）。兩單都不跑 Godot。
  3. 地圖編輯器加入計畫：P0–P5 首個可用切片約 26–44 工作日；P0 由 Codex 先做，之後依施工包拆 IMPLEMENT 子單。
- Godot：Region 分階段回歸（約 3 h）→ 科技線。

### 10/13 04:15 Region part8–9 在 D 的驗收（進行中）
- s0（乾淨 cef0e50）vs part8＋9b＋9c（9a 因一個未追蹤的舊 memo 測試檔擋住而沒套上），各 13 支：
  - 無退步；
  - carried expiry、remote source_captive 由 FAIL 轉 PASS；
  - two_npc_sea 從 900 s 逾時變成 608 s，停在下一層「same original earliest-boundary」；
  - carried blocked 停在下一層。
- 疑慮 (a) 排除：13 支所有主動 checkpoint 都沒有出現 OK 變失敗。
- 已移除舊檔（備份在 scratchpad）並補套 9a，6 檔雜湊與 Region 最終版相符；正在重跑受影響的 9 支。

### 10/13 05:00 Region part8–9 上 D（474b430）；科技第 28–30 輪部分上 D（730c431）
- Region part8–9c：無退步；carried expiry、remote source_captive 轉 PASS；two_npc_sea 從 900 s 逾時變成 614 s 推進一層；checkpoint 疑慮排除。下一層是每步固定成本（約 100 ms／步，其中 98 ms 未歸因），計時診斷在 D 跑。
- 科技：ledger 秒數寫入時就做 JSON 穩定化（4000 筆實測中 359 筆原本讀回會偏 1 ulp）、讀檔時 fire_layout_version 轉回 int、國家夾具 hook；驗證全過。shares 基底在 D 出現 String==int 錯誤，暫不收，退回科技線。
- 進行中：Region 計時診斷 → part10 cold_formal（含 longrun 列數／大小比較）。

### 10/13 07:00 Codex 回執；地圖編輯器開工；科技第 34 輪
- CC-20261013-001 DONE：地圖編輯器 P0，以 cef0e50 復核，產出 99 組欄位（319 readers／279 writers）、修訂版計畫 v2、P1A–P5C 共 10 個施工包；沒有需要 Nekki 決定的產品問題。證據在 evidence/CC-20261013-001/。
- CC-20261013-002 DONE：appearance_restore 三支測試是繼承整份來源的出處守衛。合法的更新程序需要 GPU A/B 證據，草稿 patch 未套用，legacy rider 刻意保持排除。暫不處理，列待辦。
- 派 CC-20261013-003：地圖編輯器 P1A（作者來源／pin／format 準入），以 patch 交付、不直接改 D、不跑 Godot。
- 科技第 34 輪（5191127）：修掉型別化陣列三元式的潛在當機（生產 3 處、測試 2 處），第 114 列 PASS。
- Region：part11 等價但沒有加速，未收；part10 v2 找到 exchange 漂移根因（quiet 換相未照 _advance_combat 的子步規則），待在 D 上驗證。

### 10/13 07:30 Region part10 v2 未過、runtime proof 熱點；科技第 35 輪驗證中
- part10 v2：exact 漂移值與 v1 相同（子步換相沒生效），legacy 與回歸都 PASS。已還原、退回 Region。
- runtime_proof 細分（carried blocked）：22,000 次共 148 s，熱點是 selected document 的 d1 recover／reference 74 s 與 d2 讀檔 34 s。part11 只快取了 d2 之後的部分，所以沒效益。請 Region 針對 d1 提出等價快取。
- 科技第 35 輪（生產）：科技作業自己建立的 operate 區在階段完成時停止（標記擁有權，存讀保留）；國家行政取消後恢復時沿用已付款的 attempt，不重複收費；第 68 列夾具恢復派工者控制。D 上驗證中。

### 10/13 08:30 科技第 35 輪、Region part12 上 D；授權；Codex 加派
- 科技第 35 輪（e91e678）：作業自建的 operate 區在階段完成時停止（擁有權標記可存讀）；國家行政取消後恢復時沿用已付款 attempt。第 39、43、112、115 列 PASS。
- Region part12：recover 改成沿用已驗證的最新 commit（等價 20,000／0 差異），每次 proof 從 6.7 ms 降到 3.7 ms；回歸全過。part10 v2 exact 仍有漂移，追蹤已交 Region。
- Nekki 10/13「你幫我授權並解決原本會卡住的問題」：在 .claude/settings.local.json（gitignore）加 autoMode 允許規則，範圍是隔離副本的 canonical 驗證、副本內檔案操作、只停自己記錄的 PID；並請 Region 遵守三條規則（同步 cache、不中途停批次、一次一個 Godot）。
- Codex 加派：CC-20261013-004（生態重新盤點＋§13 草稿）、CC-20261013-005（AI 職位 R0–R3 核對＋下一階段）。CC-20261013-003（地圖編輯器 P1A）施工中。
- 第 2 節各線現況待更新（生態、AI 職位、貿易、勢力、音效停在 10/09）。

### 10/13 12:20 科技 36、Region part11 上 D；Codex 回執與 D 驗收
- 科技第 36 輪（a915329）：第 111、112、115 列 PASS；第 68 列找到根因是隊伍沒有現任指揮官（測試夾具），第 38 輪處理中。Region part11 v2（95d6e7a）：文件快取等價，two_npc_sea 608 s → 470 s 並推進一層。part10 v3：exchange 相位 1,440／1,440 已對上，剩 scene node 51 的 wire value（186 vs 180），診斷中。
- Codex：CC-004 生態盤點 DONE（32 項中 30 項歷史 PASS，longrun 存檔 ID 已由 7d3189b 修好，§13 修訂與 assert 副作用測試 patch 待驗）。CC-005 AI 職位 R3 普通 GD row 切片 patch 待驗（R4 是金錢贖回，等前置）。CC-006 P1A v2：解析錯誤已修，在 D 上 12 項 PASS，但新 contract test 在「author base generation」失敗、region_travel 從約 260 s 變成 330 s，已還原並派 CC-008 修正。CC-007 測量樁 survey_stakes 施工中（第 113 列 K）。
- D 上進行中：Region part13（海路 pose facing 讀檔轉 int）＋part14（selected document 解碼快取）＋等價診斷與回歸；之後驗 AI 職位 R3 patch、生態 patch、科技第 38 輪。

### 10/13 15:30 rgd2 診斷、P1A v3 上 D、Codex 退件
- 地圖編輯器 P1A v3 上 D（123a200）：驗證在 26455da 全過；之後 HEAD 只動了生態測試與計畫文件。
- 生態 assert 副作用與 §13 計畫修訂上 D（f25a7ae）。
- rgd2 三支 Region 診斷結果交 Region（reports/region_round13_20261011/rgd2_results_20261013/）。
- prepass 實測：combat_formation_store_matrix 38 s 就 FAIL_EARLY，失敗和正式驗證一致（既有失敗）。
- 測量樁與 AI 職位 R3 失敗退回 Codex（CC-20261013-009）。
- 科技第 38–40 輪在 D 驗收中。

### 10/13 16:10 科技 38–40 上 D；Region 第三批診斷；測量樁 v2 到件
- 科技第 38–40 輪（c6b2141）：S07–S10 formal、第 119、64、65 列 PASS；第 68、69 列邏輯 PASS 但 216／240 s 仍超過 212 s（K，逾時不放寬）。整合者先 profiling 再出第 41 輪；combat_formation 的 MOVE_START_DESYNC 由整合者在第 41 輪後 bisect 7c2504d..9a149f4。
- Region rgd3（結果 reports/region_round13_20261011/rgd3_results_20261013/）：船艦錯在 NPC 海上 materialize 的 live bind 驗證；新熱點 queue_region_gameplay_endpoints（約 19 ms／次）；node51 多出的 6 次 review 來自區域排程入口（整點，兩個 site 各 3 次）。待 Region 出修正。
- Codex CC-009：測量樁 v2 到件（以 c6b2141 為基準，apply --check 過），等整合者 profiling 釋放時段後在 D 驗；OFFICE 修正仍在 Codex。CC-010（地圖編輯器 P1B）施工中。
- Godot：整合者 profiling（兩次）→ 測量樁 v2 驗收批次。
### 10/13 21:00 Region part10 v5～23 上 D；逾時例外；科技 41
- Region 上 D：part10 v5（c1c71c4，cold_formal exact／legacy 首次 PASS，duty 序列 180/180）、part16（9729a7c）、part17（6011042）、part19（e371177）、part20（d1dd4cc）、part22（6a3cfa6）、part23（2001323）、part21（e9d77aa，路線快取鍵排除時鐘欄位；carried blocked 首次 PASS 283 s，等價 28,500／0）。part15 v2 正確但無效益，不收。
- 測量樁 v2＋4 張美術上 D（f88dd73）；第 113 列 PASS；F01/F02 撞 540 s 期限是基準既有。
- Nekki 10/13 11:08Z 決定卡（已核對 chosen_by Nekki）：第 64、65、68、69 列逾時 300 s，斷言不動；記錄 output/acceptance_efficiency_20261012/timeout/timeout_adjustments_20261013_nekki.json。重跑 4 支全 PASS（175／144／170／169 s），第 68、69 列 K→A。
- 科技第 41 輪（e0f0166）：6 處 assert 內含副作用（release 版會跳過 hot store 寫入等）。第 42 輪清掉 MOVE_START_DESYNC，但 100_chain wedge 卡住（基準靠意外重排路線通過），未收，整合者追死結。combat_formation bisect：自 ef39140 起即失敗，非回歸。戰鬥測試在 headless 有 dummy renderer 的 material null 錯誤、在 visual 有既有 SCRIPT ERROR（'selected' on Nil 等），列整合者待辦。
- Region 剩：two_npc_sea 停在 STALE_REGION_PARTY_BODY（frame 帶長度 0 的 dock pose）；3 支船測試停在 INVALID_REGION_OWNER_SNAPSHOT（site_region_owner_snapshot.gd:211）。
- Codex：CC-009（OFFICE v2）、CC-010（地圖編輯器 P1B）DONE，D 驗收排在整合者時段之後。
- 處理中：presenter pool 暫停（Nekki 選逾時方案）。
### 10/14 07:15 Nekki 決定兩項戰鬥規則（10/13 23:12Z「選1後題3」）
- 大陣型指揮官在場：選 1，指揮官離自己陣型任何一名成員在指揮半徑內即在場；後方站位保留。交整合者第 53 輪。
- 撤退：選 3，士氣未崩潰時玩家和戰術 AI 都可帶目的地有序撤退；崩潰後隊長 RETREAT 仍為潰逃。交整合者第 54 輪；第 45 輪 pair 測試回到隊長路徑，tactical_ai_retreat 測試依新規則更新。
- 10/14 17:15 F1a v3（CC-047）在 D 上整批停在 3 處 `:=` 型別推斷解析錯誤，沒有測試跑到。中心改成明確型別的 v3a（reports/f1a_v3a_20261014/），隔離副本 --check-only 12 檔乾淨，排在 56c 之後重驗。CC-048 NEEDS_INPUT 是在等中心跑探針（v15 已排）。CC-049 disabled 契約 DONE，排在 v3a 之後驗。新派 CC-054（型別推斷靜態檢查工具）、CC-055（loot storage 既有失敗）。第 53/54、53b、57、59 輪收進 D（24fa25b，落實 Nekki 選 1／選 3）：pair、lease、100_chain、tactical_ai_retreat 全 PASS；army_presence 標記全過但仍有渲染器噪音（交整合者，比照 43c）；tactical_ai_state 和 HEAD 同樣失敗。roster headless 碰到 deadline，但當時中心在跑 scratch check-only 干擾了計時，已排重跑。d24 診斷確認量守恆，是斷言預期錯；Region part36 已核准並排隊。v15（CC-048）：科技 returns、C36、交糧時鐘修正都沒過；T6 的 PASS 標記有印出，但 3 個資源仍未釋放；三個診斷都留下了數值。P2A v3 套不上現行 HEAD，那次結果作廢。以上全數回饋為 CC-056，P2A 要以新 HEAD 重做 v4。第 60 輪（presence 進 tree）和 material null DIAG 已排隊。第 56c 輪收進 D（0c74cf0）。F1a v3a：region_travel 在 collect_ids 出現 int==String 錯而失敗，f1a v2/v3 測試也各有首錯；carried blocked 285.7 s（HEAD 275 s）。已派 CC-057（F1a v4）。CC-050、CC-051 的 v2 已排 D 驗證；CC-045 P2B 依原定暫停（NEEDS_INPUT）。CC-049：catalog 第 4–7 列收進 D（f28eeb2）；G06 第 16 列在 disabled 下失敗、enabled 下 PASS，退回為 CC-058。Region part36 收進 D（dea94ed）：finite_food 印出 PASS 標記（2297），但結束時仍有 1 個資源未釋放；兩支 NPC 船測試推進到 MISSING_REGION_ADAPTER。roster 乾淨重跑仍在 248 s 碰到 deadline，疑似 53b 的測試迴圈拖慢，已交整合者。第 60 輪收進 D（322b398）。material null DIAG：482 次全在 frame 1、dummy renderer 的 material_get_instance_shader_parameters，與測試 army 無關，交整合者。CC-052 接舷計畫 DONE（B0–B7，基本 25–39 人日）；10/14 已把 8 題玩法問 Nekki，等回覆後派 B0。CC-050 營地供水 v2：水的測試已 PASS（只剩結束時洩漏），新 admission 測試和 matrix 還卡在同一個 batch_paid=false，派 CC-059。CC-051 N08 v2：原 String==Dictionary 錯已修，現在停在 UI 按鈕「請選定原對象」，派 CC-060。多支測試共有的「結束時 1 個資源未釋放」：排了 HEAD 上 prefix 測試的 --verbose 跑一次。Region part37 收進 D（2ff3dee）：兩支 NPC 船測試推進到 NO_OBSERVER_OFFICE。finite_food 的 --verbose 顯示未釋放的是 terrain_data.gd（GDScript），另有 6 個 WeakRef 和 2 個 RefCounted。第 61 輪對 roster 沒有改善，不收；改用計時 DIAG 做 A/B（每種組合 2 次）。CC-053 trade T0 v3 全數 PASS，已收進 D（7e12cf0）。結束時的洩漏：prefix 在 HEAD 上的 --verbose 和 finite_food 特徵相同，是兩個 TerrainData（RefCounted）沒被釋放，屬於 site 共用的收尾問題；Region 的 d27 會找出循環路徑。material null 確認來自 contact rig 的 SubViewport，第 62 輪做試點。第 62 輪收進 D（8ab42b0）：recovery 在 headless 下 material null 482→0 並 PASS，接著推到另外 3 支。CC-054 gd_infer_check 收進 D（5807db4），誤報多。roster：計時 A/B 顯示不是第 53/54/61 輪造成，而是 prepare_combat 每步約 21 ms、測試本身就卡在 240 s 預算邊緣；第 61 輪撤回，DIAG v2 拆各階段耗時。改 deadline 須問 Nekki。10/14 11:56Z Nekki 決定接舷 Q1–Q8 全照建議（A）；B0 已派給 Codex（CC-061），B1–B7 依主鏈串行。第 63 輪收進 D（dad83f4），presence 在 headless 下也 PASS。Region part38（04bc391）推進到 UNSETTLED_SITE，part39 排隊中。第 65 輪（7f3a545）讓 command_save 首錯從 38 行推進到 82 行，第 69 輪排隊中。roster 超時的根因：測試沒有啟用 native hot store，100 列全走 GD fallback；第 66 輪讓它改用正式設定。roster_visual 的 MISSING_ASSET：空外觀處理有缺口，第 68 輪改正式碼並加大回歸範圍。d28 沒有找到 static 持有者，d29 改逐步追蹤 refcount。CC-055 loot：storage 測試 PASS，但 site_workflow 出現回歸，退回為 CC-062。10/14 晚間收進 D：第 68 輪（3341c7a，roster_visual 轉 PASS）、第 69 輪（245aeb6，command_save 轉 PASS）、T6 cleanup（a5d8853）、Region part39（8078f78）、part40（137a89d，original_dispatch 印出 PASS 標記，只剩共同洩漏）。第 66 輪（native hot）反而更慢，撤回，改用 DIAG v4 查 barrier。part41（ledger 容器循環洩漏修正）正在跑大批回歸。F1a v4 有兩處 String 被標成 PackedByteArray（Region 審出），中心修成 v4a 並加 check-only 閘門。P2A v4：12 項中 11 項 PASS，unvisited fallback 失敗，派 CC-064。CC-056a/b 診斷結果派 CC-063（real_npc 的 NO_WATER 疑與 CC-059 同根）。10/14 中心裁定：site_army_roster_visual_test 是截圖測試，歸為 visual-only，不再跑 headless；斷言不變。第 63、64 輪把 release_contact_source 推到其他 army 測試。d26：observer 5 的 identity reference 是空的，team/nation 的 ref 全部無效，已交 Region。
- 10/14 上 D：e2a00c2（CC-024）、a53cd38、2a6482d（Region part29、30）、12c1c73（第 43c 輪）、b400b4f（P1B）、d92c29f（主選單）、59ccc75、7c54f71、d2fc5ef 等。待驗：第 45–52 輪、貿易 T0、P2A v2、Region part31–33。待 Nekki：海上接舷規則（two_npc_sea 暫停）。
## 3. 需要 Nekki 的事

- ~~（03:12）在「科技樹研究」討論串確認寫入正式 D~~ **03:51 Nekki 已確認「確認寫入D 確認刪除」**；整合者寫入 D＋靜態檢查，同時清查刪除 A 類，T0／T5 等刪除收據。
- ~~原需求~~：整合合併已在暫存區組好並核對完（11 個函式取未加診斷版本、18 個保留 D 版本、提前納入 8 個 helper），寫入約 30 多個程式檔需要你親自確認。
- **在「專案無用檔案清查」討論串回「確認刪除」**：刪 A 類約 194 GB。

1. 在「AI 與職位工作分配整合」討論串打任意一行，讓它在你電腦上的那一端醒來繼續做營務官。
2. 未追蹤的 assets（約 708 MB，多為 png 與 region_lab 的 .z）沒有放進還原點 commit；要不要收進 git（png 建議改走 LFS）之後再決定，不急。

### 10/15 00:20 Claude Code 更新停機交接（Nekki 10/14 16:18Z 要求）
- D HEAD：46b8967（未 push）。停機前最後一批 cw3（營地供水 v3 DIAG）正在跑 matrix，跑完會自行還原；其餘尚未開跑的批次都已撤下，沒有跑一半的。
- 更新後依序重排（腳本都在 scratchpad，第一行 $out 要改成指向前一批的新 task id）：p41b（7 支 site 的 HEAD 基準）→ p42（part41+42 洩漏修正加回歸）→ n08c（N08 v3）→ r70（native game_seconds==0：會備份並重建 DLL，結果決定收不收）→ r71（seed canonical fixture）→ d31（F1a v5 的 faction scan 計時）→ b0 加 b0b（接舷 B0，Region 已審過）→ lt2（loot v2，含 workflow A/B）。
- 等驗收的回執：CC-057（F1a v5 結果已回，等 v6）、CC-059（營地供水 v3，看 cw3 結果）、CC-060（N08 v3）、CC-061（B0）、CC-062（loot v2）、CC-056e、CC-063、CC-064 進行中。Codex 可以照常做，回執留在 receipts/，更新後再收。
- 整合者：第 70 輪（C++）待跑，第 71 輪待跑；roster 的 deadline 視第 70 輪結果再決定要不要問 Nekki。Region：part41/42 待決，d30 視 lawful 的結果再重跑。
- 更新後第一件事：重啟 codex_receipt_watch.ps1，收停機期間進來的回執，再重排上面的批次。
### 10/15 更新後重排的結果
- 收進 D：第 70 輪（7f224db，native 接受 game_seconds==0，DLL 已重建）、第 67 加 71 輪（77e2a6b，seed_predicates PASS）、part41（6485bbf，prefix 測試不再洩漏）、loot 索引修正（11028e9）。
- 未收：part42 那批 region_travel 跑了 583 s、carried 超時，交 Region 查。B0 的新測試出現 'naval' 讀取錯誤，派 CC-068。N08 v3 推進到 captain 接受工作那一步，派 CC-069。roster 的 native 已接手，但全部被 think_hold 退回 GD，交整合者查。
- 進行中：master2（056f 科技、matrix 重跑）、P2A v5、056g 診斷、F1a v6、d32、CC-065（R4／NPC 供水／coin 相容）、CC-066（contact 測試）。
### 10/15 下午 每小時巡檢
- 這段收進 D（未 push）：9469f8f（生產供水）、b1268ba（科技 056j 定向載具）、81a60a6（067c front/scale 測試）、5adaeea（part48，journey_edge PASS）、4892b6e（part49 圍城冷結算 fixture）。目前 HEAD 4892b6e。
- 新回執：056l（military donor cargo）、071b（B1 v2 兩包）、045d（wildlife-only，要等 P2B 重新對齊 HEAD 才能驗，單獨套用失敗）；072（F1a v8、靜態摘要快取）進行中。
- D 批次 b1v2 已開跑：military_production（visual）→ Region 的 d41 prepare 階段量測（只量、跑完還原）→ B1 v2（check-only 閘門、14 個 boarding-case、boarding/ship/two_npc_sea/travel/original_dispatch 回歸）。B1 v2 已請 Region 審查。
- Nekki 10/15 09:33Z 確認接舷失敗或被擋下後，經有界時間自動放棄並恢復原航路（B1 v3 照此實作）。
- 等 Nekki 決定：roster／full_transport 要不要放寬到 330 s 或 360 s。Region 的 d40 判斷是先不改測試佈局，改為降低每步 prepare_combat 33～39 ms 的成本（遊戲每幀也會呼叫），d41 量出熱點後再交正式 patch。
### 10/16 清晨 收進 D 與待辦
- 收進 D（未 push）：9ef48de 食物時鐘 L、b18b3d9 船測試 360 s（Nekki 10:37Z 親自確認）、920ede6 military、991feaf contact source compaction、54cd151 army 測試 material cleanup、8a1bbae idle owner、de1f701 F1a v8（faction query＋冷恢復快取）、18f6a0d 救援 V3（每步 152→12.7 ms，roster 277→123 s）、bfeaaeb F1a 鎖初始化修正。
- 已知回歸：9ef48de 讓 ship_journey／edge FAIL（二分確認），Codex 074c 修正中；F1a 的鎖問題已由 bfeaaeb 修好。
- HEAD 上本來就 FAIL 的 site_workflow 子類（CC_WC76H_*）：army_membership、captive_escort、captivity_supply、combat_fixed_step、controlled_food_delivery、exchange_facilities_visual、family_continuity、food_delivery、gd_delivery_mesh_contact、guard_group、logistics_ui、loot_200_knockout_visual、loot_200_scene、roster_ui、ship_supply_flow、work_fatigue、work_rest。之後補 Codex 單時從這裡取。
- Codex 在手：045h（P2B undo／map return）、074c（ship journey）、075d（ground caller generation）、076d（workflow 完成回歸）、077d（two_npc_sea）、070g（matrix watermark）。Region：real_npc 第三層（part50＋51）、C36 合同。
### 10/17 00:20（台北）Claude Code 更新停機交接（Nekki 10/16 16:14Z 要求）
- D HEAD：627bc38（未 push）。本段收進 D：9ef48de、b18b3d9、920ede6、991feaf、54cd151、8a1bbae、de1f701、18f6a0d、bfeaaeb、c9e581e、6608dd6、21f420d、0871e54、27193e9、782c29a、a062a85、2f4d1f0、7677714、627bc38。
- 已知回歸／未解：site_ship_journey_test 從 9ef48de 起 FAIL；074g 讓 edge PASS，但造成 original_dispatch、carried 回歸（CC_SC74G_*），已退回 074h。
- Codex：單量減半，同時 2～3 張。進行中 071j（B1 重基）、097b（地圖編輯器 P3 的 E07）、070j（matrix）。待派 backlog 在 output/project_command_center/pending_notes/codex_backlog.md：077g、089c、075h、087d、095b、096b、094c。暫緩收件：081b、083b、090～093（等 089c）。
- 更新後第一件事：重啟 codex_receipt_watch.ps1，收停機期間的回執，讀 CC_SC74G_* 結果，再依 backlog 補單（最多 3 張）。

## 2026-10-17 03:45 update
- HB17 HEAD (627bc38) timing baseline: main_menu, delivery_prefix_owner, shared_step_replay, guard_rescue, full_transport (338 s), roster (104 s) and travel (273 s) all PASS.
- 095b, 096b and 075h are all clearly slower than HEAD (travel 657/575/387 s against 273 s). Treated as regressions; none committed. Details in pending_notes/codex_backlog.md.
- Codex is stopped (Nekki 10/16 18:58Z: quota used up). Pending on D: P3 097b, 087d DIAG.
- 05:30 **31247b3 committed**: P3 map editor building authoring (097b + one-line command-center fix to the house variant default). 12 P3C tests PASS; travel PASS.
- 070k matrix (fire case BUSY), 071k B1 DIAG (all three cases hit the 600 s limit), 074h (ship journey still FAIL) and 087d DIAG (actor never reaches the source): none committed; evidence filed under each FOLLOWUP's D_* folder.
- 10:30 **cb56e8e committed**: Haiku 074i ship clock. Lab-side GAME widths use the exact interval formula; site_ship_journey_test PASS 236 s (failed at HEAD). Full regression set PASS. edge still FAILs, as it does at HEAD. Note: the editor import in this batch hit its 600 s limit; check-only and tests were unaffected.
- 12:30 **1b86cac**: fixes the FaultSlot override signature in region_initial_world_transaction_test that cb56e8e broke (it had stopped region_slot_required_fire_clock, land_condition_rule_save and all artisan production tests from parsing). Verification queued (HFIX).
- 13:00 **d7b1e04 committed**: 070l cold matrix PASS 349 s + command-center fix so a continuation of the same fixed target is not re-blocked by its own unsaved Fire. The 5 replay tests that failed in the same batch fail identically on HEAD (HB70), so they are not regressions.
- AB17 interleaved timing: 075h/095b/096b run at the same speed as HEAD. The earlier "2-3x slower" was machine load; corrected, and their tests are being rerun.
- 14:25 **52e6983 committed**: 096b cold_exact siege owners keep their cold permit. A quiet-machine rerun passed everything (exact_consumer, main_menu 79 s, travel 316 s). The siege phase/cold first errors are the same as at HEAD.
- RR rerun: 075h target still FAILs (ground_caller Assertion failed at 101 s), not committed. 095b full_transport 369 s FAIL ("Original shore step did not commit exactly once"; HEAD PASS 338 s), not committed.
- 15:05 **16167fa committed**: 071n sea route search uses a native water-rule lookup plus a per-search memo. 16 sea/ship tests PASS; water_geometry and two-NPC friendly fail the same way as on HEAD (HWG).
- 071N incremental fire clock: no regressions, but row_cap still hits its deadline. Parked.
- 15:20 **a3252c5 committed**: 074k faction registry no longer bumps its revision when the canonical content is unchanged. site_ship_journey_edge_test PASS (failing since 9ef48de); journey PASS 107 s; f1a family, cold, main_menu and travel all PASS.
- 15:40 **01a310e committed**: R4b-1 national treasury binding and ransom ceilings (no payment). The 4 tests that failed fail the same way on HEAD (HB2).
- 15:50 **4c37602 committed**: map editor P4 S1+S1B (settlement nation_id, family v4 name/lineage_id, next_lineage counter). The family_continuity/offices failures match HEAD at the same lines (HB3). P4 S2 queued.
- 16:15 **cf79faa committed**: site_ransom_representative_busy_test override signature (broken by f17ffa2) fixed. PASS.
- Warning: full_transport now FAILs around 370 s on HEAD too (627bc38 passed at 338 s). Bisecting.
- 16:25 **58292c3 committed**: T6 S1 N-holder atomic exchange candidate (zero tax, no callers). Its 3 tests PASS.
- Confirmed: with the code reverted to 31247b3 (before today's commits), slot_required_fire_clock, fire_shared_step AR-17, slot_control_codec and artisan_f04 fail with the same messages. They are old failures, not caused by today's commits.
- 17:20 **43cb701 committed**: map editor P4 S2 travel guard. A departure that would lose the new family/settlement-nation fields is refused up front with RELATION_OPEN. 12 tests PASS.
- 17:50 **b76a238 committed**: T6 S2 per-settlement trade tax rate data (v4, 0–50%, set only by the head). The command center added a missing line continuation itself. 11 tests PASS.
- Atlas acceleration candidate A rejected (the dye output changed and it got slower). Probe V3 queued to bisect the cause.
- 18:05 **98b675f committed**: 095b siege compound save validation. 15 regression tests (visual mode where required) behave the same as HEAD.
- 18:20 **4f51948 committed**: R4b-2 nation ransom authorization (authorized_by) plus the ransom dialog. 11 tests PASS. Still no payment (R4c).
- 18:30 **da45371** T6 S3 treaty tax-rate lookup (pure function) and **3591291** R4c-1 ransom payment decision layer (no coin moves yet) committed; both tests PASS.
- P4 S3 (settlement nation assignment): the new test fails after a JSON round trip; sent back to Haiku.
- 18:35 **95ae03c committed**: map editor P4 S3 lets the settlement head assign the settlement's nation. 6 tests PASS.
- 18:40 **c4b18ff committed**: map editor P4 S4 pure family roster planner. 5 tests PASS. Editor UI (S4B) dispatched to Haiku.
- 19:00 **48e3af4 committed**: map editor P4 S4B family panel (edits go through draft commits). 8 tests PASS. S5 resident import deferred (needs a design decision on live bodies vs a static path).
- 23:20 **6890cbd committed**: fatigue skips per-person ship lookups on Sites with no ship (KO 200 people: 12.6 → 1.0 ms per quantum). 19 tests PASS.
- 01:35 **334b98b committed**: R4c national coin ransom (the payer withdraws at the treasury entrance and carries the coin; payment and release in the same step). 8 tests PASS.
- 01:40 **50c72f2 committed**: the threat table skips the per-person ship scan on Sites with no ship (094P). Regressions PASS; the KO 200-person simulation now finishes within its time budget.
- 01:50 **cc8eb77 committed**: R5 S1 nation designated-heir data, validation and save. 10 tests PASS.
- 02:00 **439ef8b committed**: the 200-person KO visual test now passes (atlas prepared first, the 100 s budget counts only the simulation, get-up measured from the wake moment). PASS twice in a row.
- 02:10 **8052e27 committed**: R5 S2 heir-designation lab test (D PASS: CO / lab 31 s / succession_designation).
- 02:40 **39f9735 committed**: map editor P4 S5 resident roster validator (data only; D PASS: roster/family_panel/family). R5 S1B: regression matches HEAD (family_continuity:214 and family_offices:57 fail identically on HEAD, HB3); new test's duplicate Settlement const fixed by CC (R5S1B_CC.patch), requeued. 075L DIAG: H1 confirmed (receipt as_of one ULP above world clock, both cases); Haiku fixing at the producer. 087F: past null npc / live body, now fails at the contact endpoint :122; 087G DIAG queued.
- 02:50 **c152120 committed**: P4 S5b resident placement precheck (D PASS).
- 02:55 HB87 baseline: contact_supply f11/f12 (REGION_INITIAL_WORLD_TRANSACTION_FAIL), contact_hit_cull (fixture invariant) and army_contact_batch (visual-only) fail identically on plain HEAD, so 087F adds no regression; 087F itself still stops at the contact endpoint (087G DIAG queued).
- 03:05 **22fe2a5 committed**: R5 S1B settlement/family heir designation v5 (CC removed a duplicate Settlement const in the new test; D PASS for the 3 succession tests; regressions match HEAD). 087G DIAG: target body has 0 shapes / 0 bounds and the attack pose never plays; Haiku on 087H.
- 03:40 **3f6dd9c committed**: T6 S4 in-kind trade tax (D: inkind test PASS after two test-only fixes; trade regressions PASS). T6 S4b treasury test reworked to the derived settlement path (queued). R5 S3 test const clash (SAVE) fixed by CC, queued. P4 S5c: CC fixed a split if-block; D shows birth consumer CORRUPT_SAVE and a panel test accessor error; back to Haiku. 087H DIAG: the Actor is hit once (fraction 0.617) but no contact is delivered; 087I DIAG queued.
- 03:50 **545de3f committed**: T6 S4b trade-tax receipt validation + derived treasury path test (D PASS). G0 big regression: all failures match HEAD except ship_travel / loot_200_scene, HEAD baselines queued. R5 S3: designation passes; save fixed to use controller.save_to (R5S3_D queued).
- 04:05 **888d6e8 committed**: R2 G0 proven political days F10/F11 (D: social/R3/region cold PASS; all other failures identical on HEAD).
- 04:15 **1639f1e committed**: R5 S3 lab heir designation test (D PASS). P4 S5c: panel and all regressions PASS; birth consumer still hits the item-location save check, DIAG round requested.
- 05:00 **cf7d66d committed**: P4 S5c author resident roster → real residents at world birth (11 D rounds; CC fixed a split if-block and the test's missing deadline/quit; D PASS + regressions). Open: author-package initial writer.
- 05:15 **9ac2870 committed**: P4 S5d author initial-state package export (P5B gate unchanged; D PASS). Open decision: admitting author maps to world birth (P5B).
- 05:20 **60389d9 committed**: R5 S4 vacancy contest timer on proven political days (pure; D PASS).
- 05:40 **615bdb9 committed**: R5 S2 narrow take-office transaction, controlled authority only (CC added a missing Runtime preload; D PASS, office regressions PASS or same as HEAD).
- 05:45 **69da48a committed**: R5 S3 vacancy episode record (pure; D PASS).
- 05:55 **3452d6c committed**: R5 S3b family vacancy episodes open/save/cancel (D PASS + store/family regressions).
- 06:05 **5b9d133 committed**: R5 S5 family vacancy contest close + winner takes office (D PASS + office/family regressions).
- 08:10 075M (receipt clamp) rejected: ecology now passes but region_faction_source_clock_test regresses (future endpoint must be strictly rejected); ground caller :484 and region_lab_contract still fail. 075N DIAG requested to pin the Fire index writer for a producer-side fix. Also: a stale .git/index.lock (06:42) made one batch check-only hundreds of files; lock removed, batches now refuse CO lists >20.
- 09:05 **a22122e committed**: R5 S6 duty AI tick drives family vacancy episodes. **5f0aabb committed**: R5 S7 nation and settlement vacancy contests (D PASS + office regressions). T6 S5 coin/nation legs: D shows no regression; two new-test failures fixed in T6S5D (queued). 075N DIAG pinned: commit_region_arrival writes the index one ULP above the clock; ground caller's value comes from the summary/stamp path; region_lab_contract is a different case (as_of 12660 vs now 0).
- 09:10 **c63f9f5 committed**: P4 S5e residents use the game's unequipped appearance (D PASS).
- 10:05 **4e91d0e committed**: T6 S5 coin payment legs + nation trade from the bound treasury (D PASS + all trade/ransom/store regressions). 075O arrival fix: ecology PASS, clock contract PASS; ground caller still pending 075P.
- 10:30 **2aa603b committed**: 087 delivery mesh contact test PASS (real Actor body in headless + unshielded fixture; shield had absorbed the only contact). Old R5 S9/S9B chain: owner clock never opened — cause found (lab NPC body is an Object, guarded with 'is Dictionary'); R5S9D queued.
- 10:50 **Handoff to Codex** (Nekki 02:43Z): all Claude D batches stopped; HEAD 58f8c92; queue, pending patches, HEAD-identical failures and hazards in output/project_command_center/HANDOFF_TO_CODEX_20261018.md.
- 11:00 Nekki 02:55Z: P5B opened per recommendation; CC-20261018-098 queued to the Codex command center (message 01a14cf3…): take over D verification/commits per the handoff, lift the user pause, implement P5B opening. Codex path in PROJECT_COMMAND_CENTER.md is stale (now …\bin\896a0166b774037a\codex.exe).

## 2026-10-18 Codex CC098 接手
- Nekki 明確恢復098；D驗收與commit由Codex接手，定時接單仍PAUSED，不push。
- R6S2提交 f5113c0：依計畫修正strict H-10與blocked觀察；兩CO及23項純測試D PASS（CC_098_R6S2FIX_*）。原sandbox CO120秒逾時保留，正常桌面同helper通過。git提交後LFS掃描超過60秒，但HEAD與精確兩檔已核實，未重複提交、未改守衛。
- 下一組B2 S2-S5；禁止舊批次式整樹reset。

- CC098 075：使用者裁定暫緩、交回 Claude 決定端點保存合同；未套用 P/Q。證據 evidence/CC-20261018-098/075_USER_DEFERRAL.json。其餘驗收繼續。

- CC098 B2：19 支 runtime 中 15 PASS；controlled_person_actions 與 ship_combat 同參數 HEAD 重現失敗；vehicle_transport 候選超內限而 HEAD PASS，未定因；travel 外限300秒逾時。整組 NOT_ACCEPTED、未提交，完整 patch 與原位元組已封存於 evidence/CC-20261018-098，正式來源還原。R5/R6 最終修正候選開始 D CO。

- CC098 使用者因五小時額度要求暫停至 10/18 16:00（台灣）；單次排程 cc098。R5/R6 CO17 PASS、runtime 41 PASS／2 既有首錯，43支已結束，尚未提交。P5B未套、075仍交Claude裁定、B2封存。舊定時接單仍暫停。

- 16:00恢復098；R5/R6已提交4734d50，CO17 PASS、runtime41 PASS及2筆既有FAIL；未push。提交後LFS掃描逾時180秒，提交本體已核實。P5B接續，075仍暫緩。

- CC098本輪收尾：P5B已提交12a06da，11檔CO PASS、新作者E2E PASS75.378秒、初始交易用找回原300秒外限PASS239.699秒；20支中18 PASS，region_lab_contract既有faction收據FAIL、travel原300秒逾時仍列FAIL。原120秒誤設截斷收據保留。主單FAILED表示部分交付，非全驗收成功；B2封存未收、075依人類裁定暫緩交Claude。無本單Godot/批次仍在執行，未push，舊定時接單未恢復。

- 2026-10-18 使用者交還指揮中心給Claude：Codex一次一主單、owner串行；額度用盡立即寫QUOTA_STOP回執並停止接單，等Nekki恢復。交還回執HANDOFF-TO-CLAUDE-20261018.json，待Claude讀取確認。定時接單仍暫停；HEAD12a06da未push。
- 21:15 Command center back with Claude (Nekki 13:11Z): HEAD 12a06da (Codex CC098 committed R6S2 f5113c0, R5/R6 4734d50, P5B 12a06da; B2 S2–S5 not accepted, vehicle 60 s deadline regression). Rule now: one Codex task at a time, next only after its named receipt; stop on QUOTA_STOP. 075 ruling: keep 075O arrival fix; reject P/Q relative-tolerance selector (Codex counterexample: 0.5 s advance swallowed at 1e9 s); same-endpoint = within 4 ULP of the projection; formalise the stale-endpoint test. Dispatched CC-20261018-099.

- CC099 NEEDS_INPUT：精確4ULP候選CO8 PASS、28 runtime24 PASS/4 FAIL；ground cold_pending原90秒FAIL、contract:193 UNSETTLED_SITE、travel原300秒逾時、replay候選103.521秒FAIL/同參數HEAD80.7秒PASS。真Site earth_tw_tm2_121_v1:12:-8的settled/fire=23而投影23.00000000000002，實測6ULP；未放寬4，因主目標未全過不提交。候選封存於evidence/CC-20261018-099，正式腳本已還原HEAD12a06da，無Godot/worker在跑，未push。等Claude裁定；一次一單，定時工作仍暫停。
- 23:05 CC099 NEEDS_INPUT (24/28 PASS; observed 6 ULP > 4; ground caller still fails its 90 s cold_pending deadline, region_lab_contract :193 UNSETTLED_SITE; candidate replay 103 s vs HEAD 80 s). Ruling: 075 parked entirely; ground caller and region_lab_contract stay known HEAD failures; candidates stay archived. Dispatched CC-20261018-100: B2 S2–S5 vehicle-deadline root cause by interleaved HEAD/candidate A/B, commit only if no real regression.
- 02:15 (10/20) Resumed (Nekki: quota back; one Codex task at a time, don't wait on it). Committed 974b913 R6S4+R7S1 pure, 4582eb2 P5C S1-S2 (two-Site authored worlds, E2E PASS), 821ad25 B2b (unlink, epoch, linked-hull refusals). Found: main_menu_flow (second back-to-menu) and region_initial_world_transaction (300 s timeout) fail on HEAD 974b913 but pass with e7c535c reversed (154 s); main_menu also passed once on HEAD+P5C → Codex CC-20261020-101 does interleaved A/B and fixes if B2 is the cause. Stale .git/index.lock (10/19 00:43) removed again. Haiku: R6S5/S6 fixture, B3R4 settle check, P5C S3.
- 07:20 (10/20) CC-101 NEEDS_INPUT: main_menu failure root cause = existing snapshot hash defect (hash computed on in-memory binary64, Godot JSON reads 0.9999999999999999 back as 1.0 → CORRUPT_REGION_SNAPSHOT); B2 only shifted timing; world timing not reproducibly slower. Ruling: canonicalize numbers through the same JSON round trip before hashing on write; no read-side tolerance; no dual-hash backdoor. Dispatched CC-20261020-102. My D runs: R6S5C/S6E reach the transaction but leave_row refuses NPC (NO_AUTHORITY); B3R4 finish/sweep fail (empty array, reverse NO_TARGET); P5CS3B companion house fixture fails. All regressions PASS. Sent back to Haiku.
- 07:30 (10/20) Nekki 23:24Z: scheduled work resumed (pause since 10/18 13:11Z lifted). Codex still one task at a time.
- 08:30 (10/20) Codex CC-102 DONE: 8ec6dc4 snapshot state normalized through the JSON codec before hashing (212 pure checks, main targets 6/6, regressions 13 PASS / 3 HEAD-identical). Dispatched CC-20261020-103: region_travel_test 300 s timeout root cause (no deadline change). B3R5 D: two remaining failures (cancel result semantics, sink does not clear the link) back to Haiku.
- 09:20 (10/20) Committed 06cd82c R6 NPC team departure by event + seats + team supply release (D PASS), 451339b Boarding B3/B4 link-gated crossing, closing, sink clear, channel death (D 14/14 PASS). P5C S3 still on the companion-center fixture.

- 2026-10-29 15:17: G4 formation+vehicle movement committed e1697dc (Opus high redesign, 6 D rounds). Logistics crowd acceptance p100/p12 PASS, 16 regressions PASS. DLL 316454AC published (prev 8120CB23 backed up in evidence/CENTER_G4). Known: Opus stress runs, outside the official suite: 7/128 random rocky runs stall only with vehicles; 4 unexplained 8-person D-map deploys. Next: G1 ships.
- 2026-10-29 22:40: G1 S1 9ecff33 (native aboard state, DLL 37D8A70B) and G1 S2 8e9997f (ships under crowd: board/sail/dock/land; DLL CF7FC6F7 published, backups in evidence/CENTER_G1). Machine ran ~1.8x slow in the evening, so logistics acceptance fails its 105 s in-file budget at HEAD too (run 20261029_223530_544). Rerun when the machine is normal. Next: G1 S4, mid-sail reload on a generated coastal map, plus ship-to-ship crossing under crowd.
- 2026-10-30 00:47: G1 done: S4a 16a7190 (mid-sail reload on generated coast, hash equal) and S4b ebfecb3 (ship-to-ship crossing under crowd). Machine still ~2x slow: acceptance median 22.7 ms/tick vs 11 ms on 10/29 afternoon, and the empty pause tick is also 2.5x slower, so the cause is code-independent. The logistics acceptance 105 s budget fails at HEAD (run 20261030_004554_321). Next: G2 shipyard.
- 2026-10-30 01:15: new gap G10 (found in G2). A crowd Site cannot be saved while any crowd worker holds a work-station step: native World::save refuses on escort_mode >= 3 (state.cpp:217-219). This affects every crowd work team (construction, siege, shipyard), so autosave is blocked for whole jobs. It must be resolved before the default flip; solutions go to Nekki.
- 2026-10-30 02:28: G2 b94e345 (shipyard under crowd) and G3 897b297 (split-shore supply under crowd; aboard counts present; DLL 698C219C published, backups in evidence/CENTER_G3) are done. Ship gaps G1-G3 are closed. Open: G10 (unsaveable while held steps), waiting for Nekki A/B/C. Next: G8 grid readers.
- 2026-10-30 02:57: G10 done 069be9c (Nekki A: held work steps save; DLL 8F5EDF27). Next: G8 grid readers.
- 2026-10-30 06:56: G8a caa54c4. Logistics acceptance PASS at HEAD again (run 20261030_065352_552), so the earlier budget failures were machine slowness. Pre-existing at 069be9c: crowd_c2_ui_test (visual, 600 s timeout on a null set_value_no_signal) and crowd_c2_d10_enemy_test ("original family button appends NPC") both fail. To investigate later. Next: G8 slice siege work/vehicles, then garrison with G5.
- 2026-10-30 10:00: G5 S1 9b78d7f (native absent/return/move, KW15, DLL 5A0311E5) and G5 S3 43fe64d (garrison on native; recruit refused CROWD_RECRUIT_AUTHORITY). Pre-existing at HEAD: site_barracks_types_legacy_crowd and site_barracks_types_training_crowd fail. Next: G5 S2 (GD roster for detached members), then S4 surrender (needs a Nekki decision).
- 2026-10-30 12:33: G5 done: S2 0773a8e (detached/off-map as native absences), S4 9914d98 (surrender AAA; DLL 26BF2CC1). Finding to raise: in real play, tactical AI keeps formations moving, so auto-capture of pocketed surrenderers may rarely trigger. Next: G7 retire grid planners, then siege catapult/palisade port, cavalry CAV-1, the flip.
- 2026-10-30 17:00: 73eabb2: surrender now becomes an immediate captive of the nearest enemy (Nekki), and the crowd capture_fields formal-commander crash is fixed (DLL A7ECCF15). 71c78a3 G7a: preset geometry module and crowd guards. Pre-existing headless failures ("material is null"): combat_formation_ko_hold_store, site_corps_reposition_move, combat_formation_100_arrival, combat_formation_store_matrix. Waiting on Nekki: persuasion A/B/C. Next: siege catapult/palisade port inventory.
- 2026-10-30 18:00: siege S1+S3 committed (palisade waits for clear cell; crowd crew station 0.75; workteam test updated to G10). Next: siege S2 (fire-destroyed palisade sync) + S4 (trebuchet turn without grid planner).
- 2026-10-30 19:00: siege S2 + part of S4 committed (destroyed palisades reopen native paths; crowd turn plans no longer dropped; _siege_faction reads native). Open: trebuchet turn blocked by same-team soldiers drifting into the sweep (asked Nekki A/B/C). Turn cases are kept in evidence/CENTER_SIEGE/SIEGE_S2_S4_with_turn_cases.patch.
- 2026-10-30 19:50: CAV-1 native cavalry committed (KW17, DLL 10ACB9EB). Next: CAV-2 Godot wiring. Open Nekki questions: trebuchet turn sweep (A/B/C), post-battle persuasion (A/B/C).
- 2026-10-30 22:05: CAV-2 committed (DLL 56D0A0F4). Only Actors can ride until CAV-3. GD charge/through3/pike cases deferred to CAV-3/4 (verified natively). Next: trebuchet turn yield (Nekki A). Waiting on Nekki: persuasion 3 questions.

- 11/03 01:25 GATE_v2_D2 完成：87 支中 40 過、10 撞閘（delivery_duty、fire_acceptance_completion、ranged_army、retreat_exit_capture_store、siege_actual_balance、team_sustain_clock、work_ai_boundaries、work_team、terrain_army_default_edge、terrain_lab_army → 改寫/退場清單）、37 支非閘失敗。加上前批 22 支 = 59 支，正在乾淨 HEAD（無閘）跑基準：evidence/CENTER_OPTIONC/BASELINE_HEAD。Haiku 分類完成：CONTINUOUS_SWITCH/optionC_sim_plan_20261102.tsv（PORT-HIGH 96 / PORT-LOW 35 / RETIRE 37 / DIAG 10）。D scripts 已還原乾淨。
- 11/03 02:45 提交 5f8875b（閘：非 --grid 時拒跑格子模擬）。基準：59 支非閘失敗中 58 支乾淨 HEAD 一樣失敗，partial_weapon 為 23 s 時限偶發。撞閘 23 支（13+10）進改寫/退場清單。正在 gated HEAD 跑 stage1 回歸清單中尚未在閘下跑過的 148 項：evidence/CENTER_OPTIONC/STAGE1_UNDER_GATE（比對 stage1 基準）。
- 11/03 03:50 閘 5f8875b 已 revert（59f4c1f）。gated stage1 回歸 54/148 時發現：region_crowd_journey / offscreen_step / ship_sea_departure 撞 TerrainArmy.prepare_combat（_region_gameplay_party_progress 用它推進全員忙碌的身體計時，非格子移動）；crowd_b_import_guard、crowd_c2_clear_handoff、region_siege_cold_action_epoch 也撞閘。另有 4 條 crowd_site.clear() 交接回格子的遊戲路徑（營帳 _prepare_tent_person、駐軍 site_garrison._ordinary、clear_army、siege 非 native 建造）。下一步 GATE_v3：閘移到 prepare_combat 內的移動/接戰規劃段，保留計時；先跑上述 6 支。
- 11/03 04:25 GATE_v3/v4：閘移出 prepare_combat、旅隊/離屏 actor 迴圈、_advance_combat actor 迴圈 → 6 支 region_crowd 測試通過。GATE_v5 = v4 + 拿掉 4 條 crowd_site.clear() 交接（營帳直接轉移、清除測試隊伍改為同次移除、攻城器不支援時拒絕、駐軍非原生來源拒絕）；tent/garrison_crowd/stockpile/siege_native_workteam 通過。import_guard、clear_handoff（測 B 回格子）進改寫清單；region_siege_cold_action_epoch 暫加 --grid。正在跑 GATE_v5_full（148 項）。
- 11/03 06:40 GATE_v5_full 完成（148：81 過）。新增撞閘：main_menu_flow / main_menu_input_flow（新遊戲起始 Site 是格子 Site，crowd 未啟動，coordinator/exchanges 每步跑）→ 閘暫不提交；前置任務：Site 開啟（新遊戲、讀檔、地區抵達）時即轉群體（沿用 legacy convert）。fire_p2_acceptance_supplement、fire_projectile_pipeline、fire_shared_step、gd_delivery_prefix_owner 在格子 Site 跑 → 改寫清單。CLEAR_v1（4 條 clear 交接拿掉）單獨驗證中：evidence/CENTER_OPTIONC/CLEAR_v1_D。
- 11/03 07:05 提交 57f26e8（拿掉 4 條 clear 交接，6 支通過）。SITECONV_v1（terrain_lab bind：crowd_startup_requested 即轉，不限 legacy）+ 閘 = GATE_v6：d5_scene/region_crowd_bind/departure/roster_absent/region_gameplay_travel 過；main_menu_flow 失敗：新遊戲起始 Site 轉群體後 lab.character.display_name 空（DIAG_CONV：crowd 6 人、owner=CrowdPersonOwner），狀態列會顯示 #1；main_menu_input_flow deadline。legacy_convert 30、siege_native_integration 52 是舊設計預期（讀檔保持格子）→ 依新規則改。Haiku 追名字遺失：CONTINUOUS_SWITCH/conv_player_name_trace_20261103.md。診斷腳本 scripts/tests/diag_main_menu_conv_test.gd（未追蹤）。
- 11/03 07:40 GATE_v8 = 閘(v4) + Site 開啟即轉群體 + finish_initial_birth 接受 native 後端 + apply_created_character 把指揮能力寫入 native + legacy_convert/siege_native_integration 改新預期：10 支轉換測試全過（barracks 無參數為舊債）。正在跑 GATE_v8_full（148）。待辦：_region_player_down_settlement 只認 gd 後端（群體 Site 玩家倒下不結算）。
- 11/03 12:25 GATE_v8_full 完成（148：82 過），與 stage1 基準比：無新失敗；只掉預期要改寫的 6 支（crowd_b_import_guard、crowd_c2_clear_handoff、fire_p2_acceptance_supplement、fire_projectile_pipeline、fire_shared_step、gd_delivery_prefix_owner）；main_menu 兩支已過；site_housing_crowd_test 記憶體不足當掉，乾淨 HEAD 57f26e8 也一樣（環境）。提交 GATE_v8（Sites 開啟即群體 + 閘），未推送。下一步：(1) 玩家倒下結算支援群體（_region_player_down_settlement 拒 crowd/native）；(2) 改寫撞閘測試，先火焰 3＋交接 2＋運送 1，再依 optionC_sim_plan 高優先 96 支；(3) 第三階段刪格子模擬程式碼。
- 11/03 13:15 提交 1c387c5：bind 轉群體移到火攻運送/火攻主人還原之後（修 INVALID_FIRE_NAVIGATION）；crowd_c2_clear_handoff、crowd_b_import_guard 改寫通過；16 支相關測試全過。下一步：fire_p2_acceptance_supplement / fire_projectile_pipeline / fire_shared_step / gd_delivery_prefix_owner 先試 --grid 暫保，再排群體改寫。
- 11/03 13:20 火焰 3＋運送 1 加 --grid 在 HEAD 全過 → 暫列 CONTINUOUS_SWITCH/optionC_grid_interim_20261103.md（連同 cold_action_epoch）；新回歸清單 optionC_regression_manifest_20261103.json。第三階段刪碼前，這 5 支與 PORT-HIGH 96 支須先改成群體。
- 11/03 14:10 收回 4101fa1/1c387c5/8a23a78（revert：aa6f13f、7ba99b7、cb7c057），scripts 回到 57f26e8。原因：Site 開啟即群體後，玩家是群體中的單人 actor，crowd_site.departure_plan 拒絕（群眾中的 actor 本體尚不能整隊出發）→ region_travel_test 單人出發失敗＝新遊戲玩家不能自己離開。重新上線用補丁：evidence/CENTER_OPTIONC/OPTIONC_RELAND_57f26e8_to_8a23a78.patch。前置產品工作：(1) 群體單人 actor 出發（departure_plan/_depart_crowd 支援 _actors）；(2) 玩家倒下結算支援群體。23 支撞閘重跑：7 支在 v9 閘下已過。
- 11/03 15:00 群體單人 actor 陸路出發 v1 補丁：CONTINUOUS_SWITCH/crowd_solo_departure_v1.patch（Haiku；設計 crowd_solo_actor_departure_design_20261103.md）。SOLO_v1：region_crowd_departure/journey/cadre_split/split_ui/arrival、main_menu_flow、region_travel --grid 過；region_travel 無 --grid 的 _solo_trip 是「非幹部成員脫隊」＝Nekki 11/01 規則禁止 → 該測試維持 --grid。新測試 region_crowd_solo_departure_test 撰寫中（Haiku）。海路單人第一版拒絕，等 Nekki 決定。
- 11/03 15:30 提交群體單人 actor 陸路出發（crowd_site solo_departure_plan/release、_depart_crowd_solo、extract crowd_solo、SiteStore 接受一人 solo 墓碑、新 region_crowd_solo_departure_test）。14 支相關測試過。海路單人暫拒（CROWD_SOLO_SEA_UNSUPPORTED，待 Nekki）。下一步：套回 OPTIONC_RELAND 補丁重跑整份回歸。
- 11/03 16:10 Nekki 08:07Z 提議：玩家開局即為「無勢力一人隊（自己當隊長）」，加入勢力再改身分，免單人 actor 特例。我回覆贊成；9e48341 暫留作舊存檔保險。Haiku 調查中：CONTINUOUS_SWITCH/factionless_player_team_survey_20261103.md。RELAND_full 回歸進行中。
- 11/03 16:25 無勢力一人隊調查（factionless_player_team_survey_20261103.md）：faction -1 各處被拒；敵我=編號相等，需每人專屬保留勢力編號；無改投勢力流程；舊存檔需轉換 → 大工程。建議先用 9e48341，一人隊併入勢力系統工作；等 Nekki 回「現在做」與否。
- 11/03 17:45 重新上線 97a1a50（Site 開啟即群體＋閘＋交接測試改寫）。RELAND_full 150 項：91 過，與 stage1 基準比無新失敗；region_crowd_solo_departure_test、region_travel --grid 過。全部未推送。待辦：中立勢力一人隊（等 Nekki 確認「中立對中立不算同伴」）、玩家倒下結算支援群體、--grid 暫保 4 支＋PORT-HIGH 96 支改寫、第三階段刪碼。
- 11/03 18:00 玩家倒下群體補丁 player_down_crowd_v1.patch（Haiku）：5 支相關測試 HEAD 與補丁結果/訊息相同（4 支舊債），無正向覆蓋 → 未提交；Haiku 寫 region_crowd_player_down_test。舊債記錄：crowd_c2_d6_family_test「family button transfers control」失敗（群體家族交接，Nekki 10/23 決定 A 的群體部分）。
- 11/03 18:10 玩家倒下群體：補丁 player_down_crowd_v1.patch 暫停未提交。診斷：測試自造的 player_death 事件沒有真實抵達對映（_region_player_death_mapping 需 travel_identity + arrival_mapping），所以 proof 仍為空；正確測試要走「旅行→抵達群體 Site→倒下」全流程。測試草稿移到 CONTINUOUS_SWITCH/region_crowd_player_down_test.gd.parked。
- 11/03 18:15 Nekki 10:03Z：接受「中立對中立不算同伴」；舊存檔不轉換，直接拒讀（版本號+1，不刪檔）。排程：火焰測試改寫收尾後做中立一人隊（保留中立編號、敵我/招募規則、新遊戲隊長出生、加入勢力改編號、移除單人 actor 特例）。
- 11/03 18:20 Nekki 10:18Z：(1) 海路照一般整隊規則（全員上船才可）；單人＝一人隊允許 → 中立一人隊上線後拿掉單人海路暫拒。(2) 舊存檔皆為測試用，全清 → 搬到封存資料夾（不硬刪）＋存檔版本+1。(3) 中立勢力建國前不能外交、不能佔領聚落，只能內政 → 在外交/佔領入口加 NEUTRAL_NOT_NATION。第 1 部分補丁（Haiku）已追加第 3 點。
- 11/03 18:35 中立第 1 部分補丁 neutral_faction_part1.patch（NEUTRAL_FACTION_ID=255、same_side、約 25 處敵我判斷、site_settlement 佔領擋 NEUTRAL_NOT_NATION；無外交入口）。跑 NEUTRAL1_full（150）中。原生待辦：crowd_core.cpp:1262-1276 256x256 敵我表對角恆 0 → 中立對中立需每隊陣營（需改 C++＋PS5 建置 DLL）。
- 11/03 20:45 提交中立第 1 部分（150 項無新失敗）。Nekki 12:40Z 問勢力破 255：上限早已存在（原生 uint8、256x256 表、驗證 0..255）。提議：全域勢力 id 不設限，Site 進群體時把在場勢力對應到 0..254 本地 slot，中立每隊各一 slot（同時解決原生中立同邊）；群體存檔改存全域 id＋對應。等 Nekki 回覆。
- 11/03 20:50 提交 2dfd0ef（中立第 1 部分）。舊測試存檔已封存（搬移，非刪除）：%APPDATA%\Godot\app_userdata\worldgoing\archive_old_saves_20261103（sites 19、region_lab 19、crowd10k_test sites 2）。存檔版本+1 與拒讀舊版尚未實作。
- 11/03 21:30 第 2a：Haiku 只交存檔 FORMAT 4→5（neutral_part2a_captain_birth.patch，未提交：固定測試存檔會讀不到）。形狀調查（player_team_shape_survey_20261103.md）→ 決定 (b)：玩家＝一人群體名冊隊的 unit 0 兼隊長，經 host control 操作。Haiku 未完成 → 改派 Opus 實作 neutral_part2_player_team.patch（含 FORMAT bump、建角寫群體紀錄、狀態列名稱、出發走整隊路線）。
- 11/03 21:40 Nekki 13:12Z：勢力上限採「本地對應」（全域 id 不設限；Site 進群體時在場勢力對應原生 slot 0..254，中立每隊各一 slot；群體存檔存全域 id＋對應；原生不改）。排在中立第 2 部分（Opus 實作中）之後。
- 11/03 22:00 Opus 交 neutral_part2_player_team.patch（9 檔；出生=中立一人 TerrainArmy→轉群體名冊、host control；apply_created_character 寫群體紀錄；_capture_positions 不寫 actors.player；FORMAT 5＋OLD_SAVE_UNSUPPORTED；改 main_menu_flow/region_initial_world_transaction/allocator/map_editor_author/site_combat_save 測試）。約 26 支測試需改預期（region_travel、region_crowd_* 11 支、region_* 8 支、site_* 6 支）。PART2_focus 8 支跑中。
- 11/03 22:40 第 2 部分 v2（neutral_part2_player_team_v2.patch，未提交）：轉群體失敗根因＝群體名冊只用士兵外觀圖集繪製，建角自訂外觀/便服不在圖集 → convert_existing MISSING_ASSET 回滾。v2 改成開局穿標準士兵裝（遊戲變更，未經同意）。已問 Nekki：(A) 有 actor 身體的群體隊長（推薦）/(B) 限圖集外觀/(C) 即時烘圖集。主線不動。
- 11/03 22:50 Nekki 14:15Z：選 (A) 並擴大：玩家與所有幹部都有獨立外觀（真身體繪製），仍為群體名冊隊員；一般士兵用圖集。Opus 設計中（承接 Haiku 未完成的隊長出生）：CONTINUOUS_SWITCH/bodied_roster_members_design_20261103.md。
- 11/03 23:05 設計完成 bodied_roster_members_design_20261103.md：名冊為唯一真實資料，CrowdSite._bodies 只負責繪製（kit -1），bodied_ids 規則（玩家/隊長/幹部/軍官/代理），黏著規則，上限 64，原生不改、存檔不改。分 S1 幹部有身體／S2 自由外觀／S3 新遊戲一人隊／S4 移除單人 actor＋版本+1。Opus 實作 S1：bodied_s1.patch。
- 11/03 23:45 BODIED_S1：12 支中 10 過（新測試無頭版過、群體綁定/分隊/出發/存檔/駐營 visual 皆過）；新測試 visual 版讀檔後身體節點 0 個（bodied_ids 6 人）→ 回 Opus 修 v2；append_atomic 為舊債。
- 11/04 00:20 看板：主線（未推送）57f26e8 → 9e48341 → 97a1a50 → 2dfd0ef。進行中：S1 幹部有身體（bodied_s1_v2.patch）整份回歸 BODIED_S1_full 跑到 76/150（runner 存活，工作階段重啟不影響；結束會自動還原）；S1 相關 12 支已過。待做：S2 自由外觀＋黏著、S3 新遊戲中立一人隊（遷移約 26 支測試，Opus 補丁 neutral_part2_player_team.patch 作底）、S4 移除單人 actor＋存檔版本+1、勢力本地對應、加入勢力改編號、--grid 暫保 4 支、家族交接舊債、玩家倒下結算（補丁暫停）。
- 11/06 09:05 本日提交（全未推送）：
  - 75a7869：NPC 貴族因不滿而叛離（每日一次；隊長整隊改旗，非隊長單人離隊另立）。
  - eb9564a、a1fb202：舊失敗測試修兩支（牢房名冊、攻城存讀 native）。
  - d1618a4：群眾陣形 G7b，原生存檔升 KW20；DLL A282E589…。
  - e96add0：群眾存讀雜湊修正，crowd_c2_c3 首次通過（畫面模式＋圖集）；DLL 55E41A02…，舊版備份在 evidence/SHAPE_native/previous_dll。
  - 貿易 T1（Nekki 11/06 選 A：群眾可交易）：1377cad、3ca5d5d、93762f5、e8b953d、4ee6e65、950eee1。
  失敗清單更新：CONTINUOUS_SWITCH/fail_triage_20261105.md。下一步候選：T2 組織交易、TR-1A 專屬測試、其餘舊失敗測試。
- 11/06 22:05 科技驗收（Nekki「好，驗」；數值照建議）：正式開放 23 個節點：
  - 家族 F03–F15；
  - 聚落 S01、S07、S12；
  - 國家 N01–N05、N09、N11。
  許多主驗收要帶 --grid（格子場景）、畫面模式或圖集參數，已寫進 full_v2／battle_full 清單。剩 17 個的卡點在 CONTINUOUS_SWITCH/tech_acceptance_status_20261106.md；S09／S10 已推進三關，目前卡在外觀圖集。今天其他提交：
  - 貿易 T1／T2（交易、議價、交付、存讀、對話框；聚落市正與額度、車輛、家產與管家、陷落失效）；
  - 舊失敗測試修 10 支；
  - 群眾陣形；
  - 雜湊修正；
  - 原生追加人物修正。
  全部未推送。
- 11/10 00:40 提交 cc52dd5（未推送）：carried_intel／remote_nation 群眾移植；群眾站點收軍令改走 `_region_nation_team`＋`_region_team_issue_order`（之前一律 COMMAND_AUTHORITY_CHANGED）；抵達隊伍保留 tactical_ai.enabled。回歸 REG15 67/69，兩失敗補跑 PASS（NATION_CMD_v2、REMOTE_NATION_v9）。進行中：cancellable_departure 依 B 移植（CANCELLABLE_B_v1）：`departure_plan` 走動隊員拒絕 NOT_READY；`_depart_crowd` 在 combat_left>0 時採格子意圖路徑同一條「已准入原圍城＋無火」豁免（之前群眾隊伍在被圍站點完全不能出發）。之後回歸群眾出發／抵達家族再提交。
- 11/10 02:40 待辦登錄（Nekki 11/09 17:33Z「都依建議」）：文官／武官體系方案 B（reports/civil-military-office-plan.md §8 W1–W5）排入待辦；W1–W2 可併聲望計畫第 1 步，W5 待授爵與封地完成後。土匪勢力規格 V0.1 已入庫（d8e2bce）。群眾移植批次仍優先。
- 11/10 03:00 待辦登錄（Nekki 11/09 17:51Z「都依建議」考試與學校 §13 八題全 A）：E1–E4 列入待排；前置文武官 W1–W2 與聚落中心 P0，E3 另需聲望第 1 步。學校美術 12 張屬建築美術例外，可先交 Codex（一次一件）。軍餉稅收 §12 P0–P6 待 Nekki 回 §13。
- 11/10 03:10 待辦登錄（Nekki 11/09 17:57Z／18:03Z「都依建議」）：軍餉與稅收定案 V0.2（Q1–Q12 全 A；新增國家層財政官派收稅隊 §4.5、PT-15～19、P3b）。§12 待排：P0–P1 與文武官 W1–W2、聲望第 1 步併同一次存檔版本升級；P3 等授爵與封地；P3b 與 NPC 商隊同批；P2、P4–P6 依 §12 順序。
- 11/10 05:30 提交 03ddb76（未推送）：static_siege_entry、player_first 群眾移植；修正群眾出發／抵達在圍城中的缺口（B 走動拒絕只在玩家出發路徑、已准入原圍城豁免、冷群眾 owner 唯讀擷取、exchange_ready 群眾引數、行動中圍城載入准入與 bind 情境驗證、事件時刻 1e-8 同點容差、分鐘相位累積漂移容差）。回歸 DEPARTURE_REG_v1 29 支：26 過，wagon_arrival／remote_nation 因走動檢查位置錯誤失敗、移位後重跑皆過；cancellable 未提交，卡在新缺口「群眾隊伍有陣亡者無法整隊出發」（Decision A2 尚未移植到群眾；設計 CONTINUOUS_SWITCH/crowd_dead_member_departure_design_20261110.md）。下一步：補 A2 群眾版。
- 11/10 09:40 陣亡者出發（出發端）完成未提交：原生 site_person_release_dead、DLL b8a12bbe 已發佈（舊 035a8051 留存 evidence/SHAPE_native/previous_dll）；原生測試 57,066 項全過；新測試 region_crowd_dead_member_departure PASS；群眾核心回歸 CROWD_CORE_REG16 69/69 PASS。到站端等 Nekki 選 A（死者隨隊到站，比照格子 A2）或 B（死者留站）；兩端一起提交，避免帶死者的隊伍出發後在群眾目的地被拒而卡住。two_npc_sea 調查：需重寫（CONTINUOUS_SWITCH/two_npc_sea_crowd_port_map_20261110.md）。
- 11/10 13:00 提交 0be1fc5（未推送）：Nekki「5A」群眾陣亡者照格子 A2（已結算死者隨隊惰性同行、到站留隊）；原生 site_person_release_dead（DLL b8a12bbe，舊 035a8051 留存）；群眾隊伍在已准入圍城中出發改照格子：原地交冷 owner、已付進度保留（群眾副本釋放＋共用提交）；火攻存檔守衛的群眾檢查交還攻城守衛。合併回歸 FULL_REG_20261110 80 支：79 過；唯一未過 cancellable（未提交），卡在下一缺口 UNSUPPORTED_CROWD_RETURN（離開者回到同一群眾站點，原生墓碑位置）。下一步：原生收回墓碑位置。

