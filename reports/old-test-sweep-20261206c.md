# 舊測試清掃第三輪（2026-12-06）

範圍：第二輪退役後，`scripts/tests` 裡仍不在 FULL 的 257 支測試。目的跟前兩輪一樣：能過的加進 FULL，壞掉的修好，真的沒用的退役。

## 0. 結果摘要

- 257 支直接跑（SWEEP1206C）：121 支通過。
- 其中 37 項用正確參數或畫面模式重跑（SWEEP1206D）：再過 20 項。
- 修好後通過 18 項：8 支收尾問題、攻城相關 6 項、B 移交、染色契約、morph 匯入、繳獲來源，加上新增的財政測試。
- 共 159 項加進下一輪 FULL（FULL_1206C，1055 項）。
- 產品修正 2 項，兩個都是「之後每次存檔都被拒」（見 §1）：攻城器殘骸清掉後的財政紀錄；繳獲的攻城器跨 Site 後的來源紀錄。
- 依 Nekki 11/14 A 規則退役：刪 22 支，5 支改成「只當父類別」，1 支剪掉網格段落（見 §3）。
- 找到 visual 測試變慢的環境原因：螢幕關掉時視窗只剩約 6 fps（見 §5.1）。
- 請 Nekki 決定 3 件：§4.1、§4.2 共 30 支測試，§4.3 房屋受損畫法。
- 提交（本機未推送）：8aa086f6、8ab4f968（產品修正）、e088019e（測試修正與退役）。
- 其餘約 40 支我接著修，不用決定（見 §5）；其中 visual 的要等螢幕開著再跑。
- 10:00–11:00 螢幕開著補跑 visual（見 §6）：
  - FULL 裡 96 項 visual 全部通過。
  - 補跑候選 19 項：7 項直接通過，再修好 8 項（產品修 1 處：工具視窗標題列蓋住頂部橫幅）。
  - 另依 11/14 A 退役 GD 測試 4 支，加上 2 支診斷。
  - FULL_1206D 共 1070 項，比 1206C 多 15 項。
- FULL_1206D 全綠：headless 964 項 10:58–14:15 全過（FULL1206DH），visual 106 項早上螢幕開著時已全過。
- 剩下的 visual 失敗先改 7 支測試，14:17 起螢幕開著重驗（見 §6.4）。新增一個要決定的：房屋受損畫法（見 §4.3）。
- `site_loot_lifecycle` 戰鬥中叫醒卡住查清楚了，是產品問題：擊倒醒來的切步用 ÷60 換算，但擊倒在戰鬥中是 1:1 倒數，每步只走剩下的 1/60，永遠到不了。正式遊戲在「擊倒剛好在另一場戰鬥中結束」時世界會幾乎停住。已修（見 §6.5）。
- F04 工藝門檻時好時壞查清楚了：技能 K1b 讓熟練工人做得較快，收據記實際工時，測試門檻沒跟上。改測試後 8 支全過，加進 FULL_1206E（1081 項）（見 §5.2）。

## 1. 產品修正（2 項）

### 1.1 攻城器清掉後財政紀錄指著不存在的車

- 現象：NPC 隊伍每天的財政 AI 會把隊上第一台車綁成軍餉來源，攻城衝車也算。衝車打成殘骸、殘骸清掉後，財政紀錄還指著那台車。之後 `SiteFinance.validate` 每次都回 `CORRUPT_SAVE 財政來源車輛不存在`，整個 Site 再也存不了檔。
- 怎麼抓到的：`site_siege_last_wreck_event_guard_test --siege-edge-case gd_flight` 最後一步「清完後正常存檔」失敗。
- 修法：新增 `SiteRuntime.release_finance_vehicle(site, vehicle_id)`。三個刪車的地方會呼叫它：取消建造中的攻城器、`remove_siege_vehicle`、`clear_siege_wreck`。呼叫後，凡是指向這台車的軍餉來源、稅收來源和國庫綁定都會解除，組織之後再重新綁。旅行帶走車的情況，`RegionTravel` 早在 11/19 就用同樣規則處理了。
- 驗證：
  - 新測試 `site_finance_vehicle_release_test` 通過（6 項檢查：修前會被拒、修後通過、別隊的車和別的 Site 同 id 的車不受影響）。
  - 殘骸測試的 gd_flight 跑到最後並印出 PASS（41 項）。
  - 財政家族回歸全數通過：`site_pay_finance_p0`、`site_finance_page_p4`、`site_finance_ai_p6`。
  - 攻城家族回歸全數通過：`site_siege_native_integration`（native 組）、`site_siege_runtime_contract`、`site_siege_boundary_rules`、`region_siege_original_phase`、`site_technology_siege_yard`。

### 1.2 繳獲的攻城器跨 Site 後，目的地 Site 存不了檔

- 現象：攻城器被繳獲時會記下來源（`technology_capture`：原 Site、原車號、繳獲編號，研究 F11/F12 分析要用）。車子跨 Site 移動時，如果在目的地被重新編號，旅行的編號轉換會連來源紀錄裡的車號一起改掉，但繳獲編號裡的原車號沒改。`SiteRuntime.technology_capture_valid` 要求兩者一致，所以目的地 Site 之後每次存檔都回 `CORRUPT_SAVE 攻城繳獲來源`。
- 怎麼抓到的：`site_t6_capture_provenance` 的「跨 Site 換號後，來源和分析紀錄保持原值」檢查失敗。
- 修法：`region_travel.gd` 的 `_remap_current` 把 `technology_capture` 列進「歷史紀錄，不轉換」清單，跟 `technology_construction`、收據、家族紀錄同一類。車子本身的現行車號照常轉換。
- 驗證：`site_t6_capture_provenance` 通過；旅行家族回歸 `region_travel`、`region_gameplay_travel`、`region_crowd_travel_membership`、`region_faction_f1a`、`site_technology_completed_vehicle_lineage` 通過。

## 2. 測試端修正（產品程式沒動）

- **8 支無頭測試的收尾**：結束前沒有釋放共用接觸來源，印出 PASS 後仍被判失敗（`material is null`）。補上 `release_contact_source` 加等一格，8/8 通過，已提交 8aa086f6。
  - `combat_movement_direct_route_fast_path`、`combat_movement_local_route_cost`、`combat_movement_route_budget_actual_expansion`、`combat_movement_route_failure_profile`、`combat_movement_route_scheduler_profile`、`combat_movement_target_lookup`、`combat_movement_test_helper`
  - `crowd_b_handoff_presence`
  - 這些路徑搜尋測試仍有用，因為車輛運輸還在用 `_find_local_route`。
- **site_siege_native_compound_edges（stop、ko）**：
  - 測試沒跟上 TCM（1 行動秒 = 1 遊戲分鐘），每一步的遊戲時鐘改用 `SiteRuntime.game_seconds(DT)`。
  - KO 流血照 M2/M3 A 用戰術時鐘算。
  - 「收尾那一步推運命令被拒」改成依操作班實際有沒有在走來判斷該由哪個檢查拒絕（12/01 原生走路後，最後一步會在同一格內走完）。命令仍然一定被拒、狀態不變。
- **site_siege_last_wreck_event_guard（native_flight）**：11/10 起，主動 Native 的存檔拒絕由 Fire 守門先給出「原非 Fire 投射物仍未到保存邊界」，不再是攻城守門的訊息。拒絕和「什麼都沒變」的檢查都保留。
  - gd_flight、gd_contact 兩組走的是已退役的網格模擬（GRID_SIMULATION_RETIRED），照規則不再當驗收。
- **site_siege_actual_balance、crowd_c2_kit_admission**：照檔頭要求帶 `--crowd --crowd-test <id>`（後者再加 `--crowd-atlas-root`）就通過，測試沒改。
- **crowd_b_move_handoff**：見 §3 最後一項。
- **equipment_dye_contract**：
  - 夾具用點語法寫新鍵（`original.equipment_dyes = …`），GDScript 會把它存成 StringName 鍵，外觀驗證器因此拒收、投影回空字典。改成中括號寫法。
  - 夾具把 8 個裝備槽都填進外觀部位，但 CAV-3a 之後坐騎是裝備槽、不是外觀部位（是否騎乘由坐騎槽推出），外觀因此多一格、被拒。改用 `APPEARANCE_EQUIPMENT_SLOTS`。
- **morph_uv_import**：CIV-A1（23f8e6a2）在男女角色包各加了 36 個有法線貼圖的稻草平民面，期待值 78／75 改成 114／111。測試現在斷言前先印出數量，下次變動一次就看得到全部。
- **12 支畫面測試的入口**：正式入口現在是主選單，這些測試還以為主場景是 TerrainLab。改成直接載 TerrainLab，並檢查入口是主選單。入口問題修好了，但後面還有別的失敗，見 §5。
  - `site_mount_fatigue_visual`、`site_ui_window_visual`、`site_ui_window_contract`、`site_vehicle_main_visual`、`site_wildlife_capture_ui`、`site_natural_resource_art`、`v03r_cleanup`
  - `site_tactical_ai_ui`、`site_three_armies_visual`、`site_three_faction_presenter_capacity`、`site_tactical_ai_formal_visual`、`site_support_main`（這 5 支還要 `--grid --site-test-ui`）

## 3. 依 11/14 A 規則退役（已套用）

規則是：只測 GD 軍隊或網格模擬的測試直接退役，不用再問。每個檔案刪除前都 grep 過 `scripts` 和 `tools`，也確認不在 FULL_1206B。被其他通過中測試繼承或載入的檔案保留，第 2 行加註「12/06 base only」。

**刪除（22 支，連 .uid）**
- 跑出 GRID_SIMULATION_RETIRED（11 支）：
  - `combat_movement_task2`、`combat_movement_supply_rout_transition`、`terrain_lab_army`
  - `site_knockout_visual`、`site_loot_200_knockout_visual`、`site_loot_200_scene`
  - `site_retreat_exit_capture_store`、`site_ship_fleet_performance`
  - `site_siege_real_geometry_visual` 和它唯一的父類別 `site_siege_formal_visual`
  - `site_siege_contact_edges_gpu`
- 只測 GD 軍隊的 TerrainArmy 100 對 100 或預設邊界（6 支）：
  - `combat_movement_formal_mountain_arrival` 和繼承它的 3 支探針：`combat_movement_mountain_cursor_157_probe`、`combat_movement_mountain_platform_ownership_probe`、`combat_movement_transit_graph_coverage_probe`
  - `terrain_army_default_edge` 和載入它的 `terrain_lab_default_edge_visual`
- 火要由 GD 弓手的真箭射出才能進場的火災介面鏈，加上兩支只測 GD 擁有者的（5 支）：
  - `site_fire_lab_ui` 和繼承它的 `site_fire_m1_complete`、`site_fire_p4_controls`（記錄裡有 GRID_SIMULATION_RETIRED；群眾火箭點燃已由 FULL 的 `site_fire_rain_arrow`、`site_fire_ranged_*` 等涵蓋）
  - `combat_movement_local_isolation_progress`：GD 陣形卡住時重分配位置的規劃器單元測試，只有網格移動用到。
  - `site_ecology_acceptance_gap`：檔頭自己寫「STAGED / NOT_RUN，只測原 GD 擁有者」。

**改用正確參數重跑，不刪**：`site_tactical_ai_ui`、`site_three_armies_visual`、`site_three_faction_presenter_capacity`、`site_tactical_ai_formal_visual`。第二輪保留了用 `--grid --site-test-ui` 還能跑的網格試驗介面測試，我一開始誤刪了 `site_tactical_ai_ui`，已從 git 還原。這 4 支排進 visual 重驗。

**只當父類別（5 支）**
- `site_army_oracle_calibration`、`site_garrison_captivity`、`site_siege_crew_movement`、`site_siege_generated_art_visual`、`site_work_team_clock`：FULL 裡有測試繼承它們。

父類別保留後，子測試都驗過：`site_siege_boundary_rules`、`site_controlled_person_actions`、`site_equipment_depot_ui`、`site_army_mechanism_gate` 通過，`site_garrison_captivity_crowd` 單獨重跑 4 次都通過（見 §5.1）。

**部分修剪（1 支）**：`crowd_b_move_handoff` 最後一段讓還原後的移動命令實際走路，走的是已退役的網格模擬，剪掉這段；前面的移交合約檢查全部保留，39 項通過。

## 4. 請 Nekki 決定（12/06 19:06 Nekki：都照建議）

### 4.1 舊同伴 NPC、GD 軍隊展示和前提已不存在的測試：建議退役（刪 14 支，2 支改成只當父類別）

預設場景已經沒有同伴 NPC（`lab.npc` 只在 Site 存檔帶 npc 演員時才建立）。這幾支一開場就用 `lab.npc`、`opposing_army` 或 GD 軍隊的展示層，都是 Crowd 之前主地圖舊模型的畫面或對打檢查。

- `terrain_lab_combat`、`terrain_lab_weapon_reach`：主角對同伴 NPC 對打、武器距離。
- `equipment_dye_army_visual` 和繼承它的 `weapon_materials_npc_scene`：GD 軍隊染色畫面。
- `site_player_soldier_visual`、`site_army_equipment_formal_visual`：GD 軍隊裝備畫面。後者不刪、改成只當父類別：15:55 刪檔前 grep 發現 `western_iron_army_atlas`（等圖集重繪，§5.3）繼承它。
- `site_exchange_realtime`：繼承第二輪已退役的 GD 長跑測試。
- `site_vehicle_rider_batch`：繼承第二輪已退役的 GD 車輛路線測試。
- `v03r_cleanup`：印出 PASS，但 100 人 GD 軍隊跑 `advance_frame` 撞到網格退役。
- `site_siege_work_original_gpu`：建 GD 軍隊時在角色編輯器載 GLB 當掉（signal 11）。群眾模式不走這條路。不刪、改成只當父類別：FULL 裡的 `site_siege_crew_asset_prep_visual` 繼承它。
- `site_vehicle_main_visual`：找空地時要避開 `lab.npc`（已不存在），再用網格試戰介面（trial_roles）擺 GD 友軍和敵軍加馬車。
- `weapon_materials_geometry`：拿 GD 軍隊的戰鬥烘焙和舊測試角色比對武器材質幾何，父類別第二輪已改成只當父類別。
- `site_f11_joinery_disabled`：前提是「正式驗收前生產目錄保持停用」。科技節點 11/07 已全部驗收、目錄已啟用，F11/F12 生產測試也在 11/12（B）退役，這支的前提已不存在。

- 14:30 補：拿 9 月的舊版程式快照比對畫面的一次性等價測試（3 支）。當時用來證明重構前後畫面一模一樣，之後地形和資源畫法改過很多次，舊快照已經不代表「該有的畫面」：
  - `site_terrain_brush_batch_visual`、`site_terrain_cliff_batch_visual`：把正在用的 `terrain_renderer.gd` 換成舊版原始碼再重載，Godot 直接當掉（signal 11）。
  - `site_resource_retained_rows`：拿 9/15 的舊 `draw_row` 當參考，畫面跟現在的資源列不同。
  - 舊快照檔 `terrain_renderer_phase24.gd.txt` 還有 `site_army_scale_realtime` 在用，留著不刪。

建議：14 支直接刪檔，2 支父類別第 2 行加「只當父類別」，跟第二輪一樣。

**已套用（19:10）**：刪 14 支（含 .uid），`site_army_equipment_formal_visual`、`site_siege_work_original_gpu` 第 2 行加「12/06 base only (Nekki approved…)」。加註時 FULL_1206E 的 visual 批次正在跑，`site_siege_work_original_gpu` 是其中 `site_siege_crew_asset_prep_visual` 的父類別；只加一行註解，不影響解析。

### 4.2 工具、量測和缺資產：建議標成「不是驗收測試」，移出掃描，不刪（14 支加註，1 支只記錄）

- 互動檢視器或截圖工具，不是 SceneTree 測試：
  - `human_base_v1`、`q35_base_body`：Node3D 互動實驗場景，跑起來不會自己結束。
  - `human_base_v1_visual_capture`、`q35_base_body_visual_capture`
  - `crossbow_stance`、`weapon_axe_options`、`western_iron_editor`：要給性別和階段參數的預覽工具。
- 量測工具：
  - `time_climate_tc0_measure`，只量冷補算速度，沒有通過條件。
  - `crowd_supply_subphase_parity`：補給子階段計時工具。它複製了一份生產函式 `advance_crowd_sustain`，並釘住整個 `site_controller.gd` 的雜湊，這個檔案幾乎每天都在改，所以它一定拒跑；要量時再同步副本。
- 分段工具：`site_army_oracle_stream` 只由 `tools/rebuild_army_mechanism.py` 帶 `--oracle-role` 分段呼叫，自己跑會要求參數。這支不加註，因為 FULL 裡的 `site_army_mechanism_gate` 會比對它的檔案內容，改一個字就會讓那支失敗。
- 缺 GLB（LFS 額度滿，檔案不在 repo）：`base_body_series_female_standard_anime_import`、`base_body_series_male_q35_box_model_import`、`base_body_series_male_q35_dressed_preview_import`、`base_body_series_male_q35_import_contract`、`base_body_series_male_q35_standard_anime_import`。

建議：除 `site_army_oracle_stream` 外，每支第 2 行加「工具，不是驗收測試」，以後的清掃名單自動跳過。資產回來後再把 base_body_series 那 5 支放回來。

**已套用（19:10）**：14 支加註（`q35_base_body` 第 1 行是文件字串，註解放在第 1 行）。下一輪清掃腳本要跳過含「工具，不是驗收測試」的檔案。

### 4.3 房屋一受損就改畫成色塊（建議 A）

- 現況（10/09 起）：房屋、工坊這類有屋頂的建築改用多部件火攻布局（牆身、屋頂分開算血）。只要任一部件掉一點血，畫面就從原本的建築圖改成每格一個純色方塊（木頭棕、石頭灰）。倉庫不管有沒有受損，一律畫方塊。
- 兩支舊測試還在等「受損時同一張圖變暗、倒塌後變成地面瓦礫」，所以一直失敗：`site_building_economy_ui`（183 行）、`site_building_occlusion_recheck`（343 行）。
- A（建議）：部件都還在時繼續畫原本的建築圖，依受損最重的部件變暗；牆身倒了就照原本做法，把原圖切成地面瓦礫；只有屋頂燒掉、牆還站著時才分部件畫。不用新圖，兩支測試照現有期待就能驗。
- B：維持現在的方塊，兩支測試改成期待方塊。
- 倉庫一律畫方塊這點，A 和 B 都先不動（`site_fire_inventory_components` 明確要求倉庫分部件畫），要改的話另外決定。

**已套用 A（19:31）**：`site_resource_view.gd` 的 `_fire_component_presentation` 對民用建築改成：牆身站著且只是受損時畫原圖（依最重受損部件變暗），牆身倒了回到原本的地面瓦礫，只有屋頂燒掉、牆身還站著時才分部件畫；倉庫和其他種類照舊。VERIFY1206AW（建築、火攻、資源畫面相關 56 項＋`site_building_economy_ui`、`site_building_occlusion_recheck`）58 項全過；其中 `site_military_building_visual` 平行跑超過自己的時限、單跑過（FULL_1206E visual 也一樣）。兩支受損房屋測試加進下一輪 FULL。

## 5. 我接著處理（不用決定）

### 5.1 環境：螢幕關掉時 visual 測試慢 3 倍

- 現象：`site_garrison_captivity_crowd` 平常 60 秒通過（12/04–12/06 凌晨 9 次都在 56–62 秒），今天 07:31 之後單獨跑 4 次都要 182–185 秒（都通過），批次裡則逾時。
- 原因：07:31 起系統記錄螢幕關閉（Kernel-Power 566）。螢幕關著時，Windows 把本機所有開了垂直同步的視窗壓到約 6 fps。空視窗實測 120 幀要 20.8 秒（5.8 fps），關掉垂直同步則是 4615 fps。靠畫面幀數推進的 visual 測試因此慢 3 倍左右或撞到時限。跟程式無關，也跟我早上以為的背景 grep 無關（關掉後一樣慢）。
- 試過：用 Windows「保持螢幕開啟」請求（像影片播放器那樣），無法喚醒已經關掉的螢幕，仍是 5.8 fps。我不模擬滑鼠鍵盤輸入去叫醒螢幕。
- 對策：
  - 新增 `scripts/tools/display_fps_probe.gd`：visual 批次前先跑，空視窗低於 30 fps 就以 exit 1 回報 `DISPLAY_FPS_PROBE_THROTTLED`，批次改跑 headless。
  - 新增 `output/project_command_center/CONTINUOUS_SWITCH/keep_display_on.ps1`：螢幕開著時啟動 visual 批次，批次期間保持螢幕不睡，批次結束自動解除，不改任何電源設定。
  - 07:31 之後的 visual 逾時先不判定，等螢幕開著時重跑：`site_housing_crowd`（611 秒）、`site_natural_resource_art`（300 秒）、`site_garrison_captivity_crowd`。
  - 不是每支 visual 都受影響：螢幕關著時 `site_garrison_crowd`（43 秒）和 `site_actor_visual_lazy_bones`（21 秒）照常通過。07:31 之前的 visual 失敗（SWEEP1206C 大部分）照一般失敗處理。

### 5.2 測試沒跟上現行程式（逐支修）

- 入口修好後的第二層失敗：`site_mount_fatigue_visual`、`site_ui_window_contract`、`site_ui_window_visual`、`site_wildlife_capture_ui`、`site_natural_resource_art` 都已在 §6 處理完並通過；`v03r_cleanup` 見 §4.1。
- 舊 API：`terrain_cliff_readability`（`PANEL_SPACE`）、`weapon_refresh_gameplay`、`site_terrain_brush_batch_visual`、`site_terrain_cliff_batch_visual`。（`scheme_c_viewport_decoupling` 改用 visual 跑已通過。）
- 用到同伴 NPC 但測的是非戰鬥功能（改成用 Site 演員建立 NPC，或拿掉 NPC 那段）：`site_resource_visual`、`site_loot_lifecycle`、`site_building_occlusion_recheck`、`mingguang_low_pose`。
- 要 `--grid --site-test-ui` 和參數重跑的 visual（原 VERIFY1206W）：結果見 §6，只剩 `site_siege_formal_gpu_performance` 的效能關卡沒過。
- 其他失敗，逐支查：
  - 監獄、射擊：`site_prison_ui`、`site_ranged_realtime`
  - 建築：`site_building_close_visual`、`site_building_economy_ui`、`site_military_building_visual`
  - 交換設施、資源列、攻城方向校正：`site_exchange_facilities_visual`、`site_resource_retained_rows`、`site_siege_direction_calibration_visual`
  - 角色編輯器：`human_character_3d_editor_clipping`
  - Region、地形：`region_lab_async`、`terrain_lab`
  - `crowd_c3_replay`：B-native 960 秒逾時，D 要先有 B 的基準
- `site_technology_artisan_g06_f04_gates`：已修好（測試端），加進 FULL_1206E。
  - 原本 7 次裡 4 次失敗：完工收據要記滿 720 秒工時，失敗時記 719.9994 秒。
  - 原因是技能 K1b，不是工時漏記。熟練工人做得比較快：生產乘上工作倍率（0.5＋技能等級／100），收據記的是實際工時，不乘倍率。替補工在測試途中碰到每日技能結算，工藝升到 50.001，倍率 1.00001，所以 720 秒的批次實際做 719.9994 秒就完成。結算會不會落在替補那一段每次不同，所以時好時壞。
  - 找法：逐點比對產量和收據工時的探針（PROBE1206F04A，3 次中 1 次重現）。失敗那次從替補開始每 0.5 秒的點都差 1.00001 倍，通過的兩次完全不差。
  - 改法：收據下限改成「週期 ÷ 參與工人裡最快的技能倍率」（`_k1b_work_floor`，在 `site_technology_artisan_production_base.gd`）。同樣的檢查也在 `site_technology_artisan_fixed_processing_base.gd`，一起改。沒有放寬容許值，也沒動產品程式。
  - 驗證 VERIFY1206AT：F04 門檻 3 次、F06 門檻、固定 F04／F06、F04／F06 生產，8 支全過。
- 已知、先不動：
  - `region_cold_original_matrix`：浮點殘差 1e-14，第二輪就記錄過。
  - `site_siege_army100_orders`：單支要 2760 秒，等有空檔再跑。

### 5.3 等計畫中的圖集重繪一起做

`crowd_c2_atlas_admission`、`crowd_c2_atlas_visual`、`crowd_c2_recipe_admission`、`equipment_walk_atlas`、`western_iron_army_atlas`、`cloth_hats_atlas`：圖集來源指紋在 CIV-A1 等改動後已經不收舊頁，要全部重烤。照 12/03 的決定，重烤跟 Nekki 計畫中的圖集重繪一起做，現在不先動。

## 6. 螢幕開著補跑 visual（12/06 09:55–11:00）

批次 VISUAL1206A 共 115 項：FULL 的 visual 96 項，加上要重跑的 19 項。全程保持螢幕開著，空視窗實測 60 fps。

- FULL 的 visual 96 項全部通過。
- 補跑的 19 項裡 7 項直接通過：`site_siege_close_visual`、`site_tactical_ai_ui`、`site_three_faction_presenter_capacity`、`site_ui_window_visual --grid`、`scheme_c_viewport_decoupling`、`site_battle_window`、`combat_movement_facing_gui_cancel`。
- 失敗的 12 項原因都很明確，所以我停掉批次最後的單獨重跑，直接修測試再重驗（VERIFY1206AE～AH）。

### 6.1 產品修正（1 處）

- 工具視窗蓋住頂部橫幅：內嵌視窗的標題列畫在 `position` 上方。原本只限制視窗 y ≥ 104，「功能」視窗預設在 y 112，36 像素高的標題列頂端到 76，蓋住橫幅底部（94）右端，FPS 也被蓋到。
- 修法：`site_controller.gd` 新增 `_tool_window_top`（橫幅底 + 標題列高）。`_clamp_tool_window` 用它當上限，最大高度跟著改。
- 驗證：`site_mount_fatigue_visual` 的新檢查通過（每個開著的工具視窗含標題列都不蓋橫幅）；`site_ui_window_contract` 兩組、`site_ui_window_visual` 通過。用到工具視窗的 FULL visual 測試另外重跑一次（VERIFY1206AI）。

### 6.2 測試沒跟上現行程式（修好 8 項）

- `crowd_c2_ui`：
  - 試戰控制項現在在 Site 測試視窗裡，要帶 `--site-test-ui`。
  - 隊伍清單只在部署頁開著時更新，跟玩家看到的一樣，所以測試先打開部署頁。
  - 結果：5,000 人通過。
- `site_wildlife_capture_ui`：
  - 模式從 7 個變 8 個（加了「復育原生植被區」），改成跟 `SiteController.MODES` 比。
  - 牧羊區和育馬場現在是矩形建築，最小 3×3 和 4×4，原本 2 格的夾具永遠不合法，改用各自的最小矩形。
- `site_mount_fatigue_visual`：
  - 右側面板改成浮動工具視窗了，所以「橫幅不能蓋到右側面板」改成「開著的工具視窗含標題列都不能蓋到橫幅」。這項檢查抓到了 §6.1 的問題。
  - 最後一段「騎士加入隊伍共用疲勞」用的是 GD 隊伍，帶 `--grid` 才會成立。
- `site_natural_resource_art`（visual 和 headless 各一項）：
  - 讀檔時會做生態對齊，替被吃掉的野生動物排下次恢復時間。夾具直接用 `Env.change` 改庫存，沒有對齊，所以存讀前後不同。現在存檔前先對齊，跟實際遊玩一樣。
  - 資源展示層多了共用的建築地面，有建築圖的列再多兩個建築節點，節點數期待值照實際結構更新。RegionLab 自己建的展示層不在場景樹裡，沒有建築地面，也照實算。
- `site_ui_window_contract`（兩組參數）：
  - R1b 之後代理隊長必須是在任軍官，士兵不能代理。
  - 夾具改成在拍下隊伍快照前，先用正式升任路徑 `set_military_role` 把 1 號升成軍官。
- `site_housing_crowd`：
  - 照檔頭要帶 `--grid`。
  - 11/26 起原生端會把走到一半的人存成站在原地，不再拒存，所以拿掉「原生狀態為空」和「直接呼叫 Store 會被拒」兩個期待。
  - 玩家下令的回家路程仍由人物作業檢查拒存，這部分照舊檢查。
  - 結果：102 秒通過。
- `site_siege_formal_gpu_performance`：
  - 時鐘守恆少了 TCM 換算：Site 時鐘是遊戲秒，1 行動秒 = 60 遊戲秒。修好後這項通過。
  - 接下來的畫面時間檢查沒過：單獨跑 p50 39 ms、p95 74 ms，標準是 33 ms 和 50 ms。這是效能項目，不放寬，先記著，不進 FULL。

### 6.3 依 11/14 A 退役（GD 專用，單獨跑也失敗）

- `site_tactical_ai_formal_visual`，連同繼承它的 2 支診斷 `site_tactical_ai_function_profile_diagnostic`、`site_tactical_ai_repeated_work_diagnostic`：三方 GD 實戰單獨跑只有 19 fps，「各方真的撤退」和「正常行動時鐘」兩道關卡沒過。
- `site_three_armies_visual`：先修好兩個介面問題（摘要要在診斷頁開著時才更新、按鈕外層的捲動容器改了），之後 30 秒 GD 三方實戰裡，第二隊和第三隊從沒交手。
- `site_support_main`：GD 工作隊「避開危險改走遠路」的回歸。原本靠地圖剛好讓敵隊擋在回程最短路上，現在試戰隊伍改成從地圖邊緣進場，整張圖找不到這種情況（測試改成主動搜尋也找不到）。
- `site_mixed_equipment_live`：測 GD 隊伍裡單人的現場 3D 展示。群眾模式預設下試戰隊伍的 GD 容器是空的（隊長 -1），所以國家文化設定回 `NO_AUTHORITY`。

刪檔前都 grep 過繼承和載入，也都不在 FULL。

### 6.4 headless 全套跑的時候先改、還沒驗（等螢幕開著跑 VERIFY1206AJ）

§5.2 剩下的 visual 失敗大多是 06:48 前後螢幕關著時跑的，要重跑才算數。下面是讀錯誤後先改的測試端修正，產品程式沒動：

- `site_building_close_visual`：P5C-S4 起「去過」的意思是進過且存過檔，只被寫過一代的 Site 算「設定好但沒去過」。夾具沒有出生紀錄，只存一次所以摘要說沒去過。改成存第二次（等同進入後再存），再讀摘要。
- `site_resource_visual`：新局不再有預設的 GD 同伴 NPC（玩家是 1 人中立隊）。NPC 相關檢查改成有 NPC 才做。
- `human_character_3d_editor_clipping`：裝備選單依材質分組，第 0 項是分組標題（停用、沒有 id），所以「選第一個盔甲」失敗。改成選第一個能選的項目。
- `region_lab_async`：資源來源表現在要用「種類:格子」當 key，欄位要齊（水體、阻擋、恢復時間）。夾具還用 `tree`、`animal` 這種舊 key，被環境初始化拒收。照現行格式改寫夾具。
- `terrain_lab`：方向鍵現在是「按住的方向」，每個共用行動刻取樣一次，按下去不會立刻走一步。改成按住到身體進入目標格、放開、等這一步走完再檢查。
- `terrain_cliff_readability`：固定右側面板（`PANEL_SPACE`）改成浮動工具視窗了，鏡頭改用共用的可用地圖範圍置中。
- `site_exchange_facilities_visual`：資源展示層多了共用的建築地面節點，節點數照實算。
- 其他要換參數重跑：`site_ranged_realtime`、`site_prison_ui` 帶 `--grid`（GD 試戰）；`mingguang_low_pose` 帶 `male baseline`（不帶參數會找 .godot-temp 裡不存在的候選模型）；`weapon_refresh_gameplay` 帶 `--formal`。
- 直接重跑看螢幕開著的結果：`site_military_building_visual`（上次是 60 秒期限到）、`site_resource_retained_rows`（畫面像素不同）、`site_siege_direction_calibration_visual`、`site_loot_lifecycle`、`site_terrain_brush_batch_visual`、`site_terrain_cliff_batch_visual`。
- `site_building_economy_ui`、`site_building_occlusion_recheck` 卡在 §4.3，等決定。
- 繼承被改檔案的 FULL 測試 `site_settlement_center_visual`、`site_ecology_gpu` 也一起重跑。

### 6.5 螢幕開著重驗結果（14:17–15:10）

- VERIFY1206AJ（21 項）通過 11 項：§6.4 先改的 7 支過了 6 支（`site_building_close_visual`、`human_character_3d_editor_clipping`、`region_lab_async`、`terrain_lab --grid --site-test-ui`、`terrain_cliff_readability`、`site_exchange_facilities_visual`，以及繼承它們的 `site_settlement_center_visual`、`site_ecology_gpu`），換參數就過的 `site_prison_ui --grid`、`mingguang_low_pose male baseline`，重跑就過的 `site_military_building_visual`（早上是螢幕關著逾時）。提交 83608af4。
- 再修再驗：
  - `site_resource_visual`（§6.4 先改的第 7 支，AJ 時過了 NPC 那段，後面又失敗）：除了沒有預設 NPC，鏡頭也改用共用可用範圍置中（`PANEL_SPACE` 已拿掉）；建物地基要用建物自己的占地，房屋 3×3、農田最小 2×2，一格的地基永遠不合法。VERIFY1206AN 通過。
  - `site_loot_lifecycle`（還沒過）：人物作業走世界遊戲秒（TCM 後 1 動作秒 = 60 遊戲秒），卸下盔甲的 5 秒是 5 遊戲秒。原本呼叫 `_process(4.9)` 等於 294 遊戲秒，早就做完。改成一次推 1 遊戲秒：4 下後盔甲還在身上，第 6 下完成（實測開工後有一下不記工時）。這段已通過。
    - 下一段卡住（18:45 查清，產品修正）：夾具在戰鬥中把被擊倒的 NPC 設成 `knockout_left = 0.001` 讓他醒來。逐步探針（PROBE1206LOOTA）顯示每一步只走剩下的 1/60，600 步只走了 0.001 秒、還沒醒，是永遠到不了終點的切段，不是單步慢。
    - 原因：`TerrainLab._region_owner_action_limit` 用遊戲倍率（`action_for_game`，÷60）換算醒來時刻來切步，但擊倒時間在戰鬥中用戰術時鐘 1:1 倒數（TCM M2）。兩邊換算不一致，醒來前每一步都被切成剩下的 1/60。
    - 正式遊戲也會碰到：M2 A 讓擊倒持續到戰鬥結束再加 4 遊戲小時，若這 4 小時內又打起來、擊倒剛好在新戰鬥中結束，世界時間就會幾乎停住（每格畫面只前進一點點）。
    - 修正：新增 `_action_for_tactical`（`SiteRuntime.tactical_seconds` 的反算：戰鬥中 1:1，其餘 ÷60），擊倒的切點改用它。戰鬥外結果和原本完全一樣。
    - VERIFY1206AU：探針第一步就切在 0.001 秒醒來、2.23 秒後能行動；`site_loot_lifecycle` 群眾和 `--grid` 兩種都過（各約 11 秒）。擊倒、步進時鐘、冷熱重播相關 81 項回歸 VERIFY1206AV 全過（18:48–19:00）。兩種模式加進下一輪 FULL（FULL_1206E 的 visual 跑完後再組，id 要換）。
- 依規則退役（都不在 FULL，刪檔前 grep 過）：
  - `site_ranged_realtime`（11/14 A）：要 `--grid` 才有隊伍，是 200 名 GD 射手的效能測試，實測 7.9 fps，動作時鐘和彈藥扣帳關卡都沒過。製作面板的檢查改到現行 10 種配方後已通過，問題只剩 GD 效能。
  - `site_combat_weapon_matrix` 和繼承它的 `weapon_refresh_gameplay`（10/28 決定：舊輪廓碰撞模式不維護）：兩個 `TerrainTestCharacter` 用 `start_attack` 和 `contact_sink` 收接觸封包，帶不帶 `--grid` 都收到 0 個。
- 剩下：
  - `site_building_economy_ui`、`site_building_occlusion_recheck`：等 §4.3。
  - `site_terrain_brush_batch_visual`、`site_terrain_cliff_batch_visual`、`site_resource_retained_rows`：拿舊版程式快照比畫面，已加進 §4.1 建議退役。
  - `site_siege_direction_calibration_visual`：攻城梯朝下那張圖的著地點比梯子的 1 格寬了 3 像素（35.2 像素，上限 32＋1）。這張圖的校正狀態本來就是「GPU 驗收待定」，不是測試寫錯。要改得動圖的比例或著地點，先記著。

### 6.6 兩項效能修正（12/06 19:45–20:25）

兩支都先量出時間花在哪，再修產品程式，答案不變：

- `site_military_building_visual`（平行跑超過自己的 90 秒期限）：
  - 量測：78 秒裡有 40 秒在把建築蓋完。50×50 兵營要做 5000 分鐘，每分鐘一個施工片段，每片段 1.49 ms；其中 1.39 ms 是生態檢查把 2500 格占地整個掃一遍（每格一次輔助函式呼叫、建一個空陣列）。
  - 這也是實際遊玩的成本：工人蓋大建築時，每一幀都付一次。
  - 修正（ca432826）：一般的整數格直接判斷，沒資源的格不建陣列，擴建時原占地改用集合（原本是陣列逐一比對，平方成長）。答案和 int/float 嚴格比較都跟原本相同。
  - 結果：施工片段 1.49 → 0.47 ms；這支測試單獨跑 88 → 62 秒；生態、建築、工作流程相關 8 項（VERIFY1206AX）全過。
- `site_siege_formal_gpu_performance`（p50 39 ms、p95 74 ms，標準 33／50）：
  - 量測：GPU 每幀只用 0.7 ms，時間都在 CPU。攻城推進每幀 12 ms，其中弩箭飛行 7 ms、衝車撞擊 4.5 ms，幾乎都在「這個人會不會被掃到」的前置判斷：每次掃描把全場約 100 人的姿勢逐一取樣。有弩箭在飛的那幾幀約 40 ms，就是 p95 的來源。
  - 修正（3590e0dd）：先用既有的 256 像素身體範圍（SourceBounds.FALLBACK，火攻延後取樣用的同一個範圍）粗篩，接觸原點在範圍外的人不取樣。範圍內照舊精確判定。
  - 結果：單獨跑 p50 27.1 ms、p95 43.7 ms，通過；60 秒內畫面數 1386 → 2065。攻城相關 41 項（VERIFY1206AY）全過。
  - 這項的餘裕只有 6 ms 左右，平行跑可能不過，放進 FULL 時靠單獨重跑判定。
- FULL_1206F（1086 項，含本報告所有修正與新加入的 5 項）：visual 119／119（正式攻城 GPU 單獨重跑過）、headless 967／967，12/07 00:54 全過。

## 7. 檔案

- 批次清單：`output/project_command_center/CONTINUOUS_SWITCH/`
  - SWEEP1206C、SWEEP1206D
  - VERIFY1206T、U、V、K、L、M、O、AA、AB（headless 重驗）；X、Z、Q、P、Y（garrison 重跑）；W（visual，螢幕關著時跑，不採用）
  - VISUAL1206A（螢幕開著的 visual 115 項）、VERIFY1206AE～AI（修正後重驗）、VERIFY1206AJ（§6.4 的 21 項）、AK～AP（再修後的診斷與重驗）
  - PROBE1206F04A（F04 產量與工時逐點探針）、VERIFY1206AT（F04 修正後 8 支）
  - PROBE1206LOOTA（擊倒醒來逐步探針）、VERIFY1206AU（修正後探針與 loot 兩種模式）、VERIFY1206AV（擊倒與步進時鐘相關 81 項）
  - PROBE1206F、F2、I、J（空視窗 fps）
  - PROBE1206MILA–MILE、PROBE1206SGPA–SGPD（量測探針，探針腳本不提交）、VERIFY1206AX（施工掃描 8 項）、VERIFY1206AY（攻城 41 項）
  - FULL_1206C（1055 項）；FULL_1206D（1070 項，分成 _H 964 項 headless、_V 106 項 visual）；FULL_1206E（1081 項，_H 965、_V 116）
- 退役套用腳本：留在指揮中心暫存區，刪檔清單已寫在本報告 §3。
