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
- 請 Nekki 決定 2 組，共 26 支（見 §4）。
- 提交（本機未推送）：8aa086f6、8ab4f968（產品修正）、e088019e（測試修正與退役）。
- 其餘約 40 支我接著修，不用決定（見 §5）；其中 visual 的要等螢幕開著再跑。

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

## 4. 請 Nekki 決定

### 4.1 舊同伴 NPC、GD 軍隊展示和前提已不存在的測試：建議退役（12 支）

預設場景已經沒有同伴 NPC（`lab.npc` 只在 Site 存檔帶 npc 演員時才建立）。這幾支一開場就用 `lab.npc`、`opposing_army` 或 GD 軍隊的展示層，都是 Crowd 之前主地圖舊模型的畫面或對打檢查。

- `terrain_lab_combat`、`terrain_lab_weapon_reach`：主角對同伴 NPC 對打、武器距離。
- `equipment_dye_army_visual` 和繼承它的 `weapon_materials_npc_scene`：GD 軍隊染色畫面。
- `site_player_soldier_visual`、`site_army_equipment_formal_visual`：GD 軍隊裝備畫面。
- `site_exchange_realtime`：繼承第二輪已退役的 GD 長跑測試。
- `site_vehicle_rider_batch`：繼承第二輪已退役的 GD 車輛路線測試。
- `v03r_cleanup`：印出 PASS，但 100 人 GD 軍隊跑 `advance_frame` 撞到網格退役。
- `site_siege_work_original_gpu`：建 GD 軍隊時在角色編輯器載 GLB 當掉（signal 11）。群眾模式不走這條路。
- `weapon_materials_geometry`：拿 GD 軍隊的戰鬥烘焙和舊測試角色比對武器材質幾何，父類別第二輪已改成只當父類別。
- `site_f11_joinery_disabled`：前提是「正式驗收前生產目錄保持停用」。科技節點 11/07 已全部驗收、目錄已啟用，F11/F12 生產測試也在 11/12（B）退役，這支的前提已不存在。

建議：直接刪檔，跟第二輪一樣。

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

- 入口修好後的第二層失敗（visual，等螢幕開著再查）：
  - `site_mount_fatigue_visual`：上方玩家橫幅和右側面板重疊。要先看是真的版面問題，還是右側面板改寬了。
  - `site_ui_window_contract`、`site_ui_window_visual`：隊伍資訊視窗還在找 GD 的 HOLD 隊伍。
  - `site_vehicle_main_visual`：`occupies_cell` 不存在。
  - `site_wildlife_capture_ui`：開場逾時。
  - `site_natural_resource_art`：存讀後 `site.changes` 不同，還有展示層暖機的記憶體錯誤。
  - `v03r_cleanup`：見 §4.1。
- 舊 API：`scheme_c_viewport_decoupling`（headless 下測試角色沒有編輯器，要改用 visual 重跑）、`terrain_cliff_readability`（`PANEL_SPACE`）、`weapon_refresh_gameplay`、`site_terrain_brush_batch_visual`、`site_terrain_cliff_batch_visual`。
- 用到同伴 NPC 但測的是非戰鬥功能（改成用 Site 演員建立 NPC，或拿掉 NPC 那段）：`site_resource_visual`、`site_loot_lifecycle`、`site_building_occlusion_recheck`、`mingguang_low_pose`。
- 要 `--grid --site-test-ui` 的 visual 重跑（VERIFY1206W）：`site_tactical_ai_ui`、`site_three_armies_visual`、`site_three_faction_presenter_capacity`、`site_tactical_ai_formal_visual`、`site_support_main`、`site_battle_window`、`combat_movement_facing_gui_cancel`。
- 參數重跑的 visual 部分（VERIFY1206W）：`crowd_c2_ui`、`site_siege_formal_gpu_performance`、`site_mixed_equipment_live`、`site_siege_close_visual`。
- 其他失敗，逐支查：
  - 監獄、射擊：`site_prison_ui`、`site_ranged_realtime`
  - 建築：`site_building_close_visual`、`site_building_economy_ui`、`site_military_building_visual`
  - 交換設施、資源列、攻城方向校正：`site_exchange_facilities_visual`、`site_resource_retained_rows`、`site_siege_direction_calibration_visual`
  - 角色編輯器：`human_character_3d_editor_clipping`
  - Region、地形：`region_lab_async`、`terrain_lab`
  - `crowd_c3_replay`：B-native 960 秒逾時，D 要先有 B 的基準
- `site_technology_artisan_g06_f04_gates`：沒在 FULL（同家族的 F06 在，上限 540 秒）。今天 7 次裡 4 次失敗、3 次通過，每次約 170 秒，不是逾時。
  - 失敗點是「完工收據要記滿 720 秒工時」：通過時收據記 719.9999996 秒，失敗時記 719.9994 秒，少了 0.0006 秒，其他欄位（替補工、配方、產出、付費序號）都對。測試容許 0.0001 秒。
  - 產品端完工判定是「產量 + 1e-8 ≥ 週期」，工時帳本另外累計；同一份程式、同一個固定世界，有時少記一小段工時。少記的來源還沒找到（可能是 KO 換替補工那一步的切段）。這支的收據檢查現在失敗時會印出欄位。
  - 查清楚前不放進 FULL，也不放寬容許值。
- 已知、先不動：
  - `region_cold_original_matrix`：浮點殘差 1e-14，第二輪就記錄過。
  - `site_siege_army100_orders`：單支要 2760 秒，等有空檔再跑。

### 5.3 等計畫中的圖集重繪一起做

`crowd_c2_atlas_admission`、`crowd_c2_atlas_visual`、`crowd_c2_recipe_admission`、`equipment_walk_atlas`、`western_iron_army_atlas`、`cloth_hats_atlas`：圖集來源指紋在 CIV-A1 等改動後已經不收舊頁，要全部重烤。照 12/03 的決定，重烤跟 Nekki 計畫中的圖集重繪一起做，現在不先動。

## 6. 檔案

- 批次清單：`output/project_command_center/CONTINUOUS_SWITCH/`
  - SWEEP1206C、SWEEP1206D
  - VERIFY1206T、U、V、K、L、M、O、AA、AB（headless 重驗）；X、Z、Q、P、Y（garrison 重跑）；W（visual，未跑）
  - PROBE1206F、F2、I、J（空視窗 fps）
  - FULL_1206C（1055 項）
- 退役套用腳本：留在指揮中心暫存區，刪檔清單已寫在本報告 §3。
