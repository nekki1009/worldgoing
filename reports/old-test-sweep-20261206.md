# 舊測試清掃第二輪（2026-12-06）

接續 [old-test-sweep-20261203.md](old-test-sweep-20261203.md)：把 12/03 沒解決、也不在 FULL 裡的舊測試全部重跑一次。逐支看失敗原因，能在測試端修的就修（TCM 分鐘鐘、夾具、收尾、參數），修不了、也不該修的整理成一份退役名單，請 Nekki 一次批准。

本輪跑過的批次（都在 `output/project_command_center/CONTINUOUS_SWITCH`）：

- SWEEP1206A/B：116 支無頭重跑，預設參數。
- SWEEP1206G：68 支加 `--grid` 重跑。
- SWEEP1206W：30 支畫面模式。
- SWEEP1206X：18 支 GPU 畫面模式。
- FIX1206A/B、PROBE1206C/D/F/T：修正後重跑，以及試參數。

## 1. 已修好（測試端修正，已提交；產品程式沒動）

| 測試 | 提交 | 改了什麼 | 跑法 |
|---|---|---|---|
| site_equipment_preparation_jobs | c8d3cace | 夾具補上動作會讀的人物與船隻 owner | 無頭 |
| site_knockout_recovery | 31e9fe2d | 昏迷計時改用 `tactical_seconds`（TCM M2 A） | 無頭 |
| site_resource_contract | 31e9fe2d | 戰鬥中一秒也是一分鐘；只標 2 秒戰鬥，存檔不會 BUSY | 無頭 |
| site_ship_build | 31e9fe2d | 造船進度跟分鐘鐘走 | 無頭 |
| site_fire_exposure_shared_step | 31e9fe2d | 時鐘檢查改用 `game_seconds` | 無頭 |
| site_move_encounter | 31e9fe2d | 收尾先 `release_contact_source` 再等一格 | 無頭 |
| site_fire_transport_persistence | 65761b03 | 綁定檢查失敗時印出看到的值和拒絕原因 | 無頭 `--grid` |
| site_t6_analysis_public_ui | 26a880c8 | 冷 Site 的 NPC 分析半速（1198+2 秒） | 無頭 |
| site_building_surface | 57d5f20f | 分鐘鐘；依 11/14 A 刪掉格子批次那段 | 無頭 |
| site_ecology_contract | a016bb9f | 舊存檔重啟夾具用合法的資源鍵 | 無頭 |
| site_stockpile_transport | bfd05793 | 群眾拒絕只在戰鬥中檢查（Nekki 10/31） | 無頭 |
| site_equipment_depot_ui | 50932a1b | 視窗 `queue_free` 後等一格再檢查 | 無頭 |
| site_controlled_person_actions | 27db137d | 沿用 workflow 的 60 秒看門狗（Nekki 10/22） | 無頭 `--grid` |
| site_partial_exit_food | 27db137d | 收尾先 `release_contact_source` 再等一格 | 無頭 |
| site_exchange_animation_actor | 013e9896 | 重箭昏迷時間改用常數（V0.5R 起是 4 遊戲小時） | 無頭 |
| site_army_batch_pixels | 229afb0c | 軍隊給一份平地 TerrainData | 畫面 |
| site_crowd_raw_model_share | 229afb0c | 結束前釋放靜態快取 | 畫面 |
| site_fire_clock_journal | fa99e73f | 改成 TCM 一個 Site 速率；以前一失敗就卡到 600 秒逾時 | 無頭 |
| site_army_retained_batch | 6763fdab | 平地 TerrainData，夾具人物有血量 | 無頭 |
| site_army_buffer_pack | acfe4b99 | 夾具補上兩種打包都會讀的火焰欄 | 無頭 |

## 2. 不用改，帶對參數就通過

- 無參數，無頭：site_morale_retreat_resolution、site_exchange_readiness_render。
- `--grid`，無頭：site_army_gender_admission、site_ship_naval_lifecycle、site_siege_store_roundtrip、site_single_troop_contract、site_team_fatigue_runtime、site_vehicle_morale_retreat。
- `--grid --site-test-ui`，無頭：site_camp_faction_ui、site_trial_roles、site_three_armies。
- `--grid --crowd-test <新 id>`，無頭：site_building_longplay。
- 畫面模式、無參數（27 支）：
  - site_actor_hair_lookup、site_actor_loop_prepare、site_actor_morph_zero、site_actor_preview_rotation、site_actor_weapon_groups、site_actor_exchange_seek
  - site_army_compiled_source_lifetime、site_army_armor_query_reuse、site_army_held_state_reuse、site_army_native_bound_export、site_army_rotation_guard、site_army_terminal_pose
  - site_army_baseline_key、site_army_cape_query、site_army_collision_mesh_lookup、site_army_lining_batch、site_army_morph_reset、site_army_paused_assigned、site_army_query_labels
  - site_audio_source_hook、site_compiled_contact_pose、site_ecology_gpu、site_gpu_skinning、site_aim_lazy_bones、site_continuous_pose_parity
  - site_armor_triangle_reuse、site_army_partial_weapon（12/03 是無頭跑才逾時）

第 1、2 節的測試全部加進 FULL_1206A：從 FULL_1205D 的 836 支增加到 895 支，執行 id 全部換成 1206a。

## 3. 建議退役（請 Nekki 一次批准）

依 Nekki 11/14 A 的規則：只測 GD 軍隊或格子戰鬥的測試退役。這些測試都不在 FULL 裡，刪掉不影響 FULL。

3.2 的檔案是其他通過中測試的父類別，所以只停止單獨執行，檔案保留，並在檔頭註明。3.1 的直接刪檔。

### 3.1 直接刪檔（61 支）

**甲、格子戰鬥模擬已退役（13 支）**。都報 `GRID_SIMULATION_RETIRED`，加 `--grid` 也一樣：

- site_delivery_duty、site_duty_ai_lab、site_fire_shooting_policy、site_fire_work_multi
- site_gd_contact_controlled_f11、site_gd_contact_training_original_point、site_gd_shiprepair_mesh、site_gd_shiprepair_point
- site_opened_food_retention、site_ranged_orders、site_team_sustain_slow_frame、site_vehicle_takeover、site_mount_fatigue_clock

**乙、GD 軍隊或 GD 單兵戰鬥流程（26 支）**。群眾和 `--grid` 兩種跑法都失敗，失敗點都在舊的 TerrainArmy 介面或試驗 UI：

- 戰鬥時序：site_combat_fixed_step、site_combat_idle_append、site_combat_slow_frame、site_combat_timing_scalar、site_combat_movement_idle_fast_path
- GD 軍隊與單兵：site_player_soldier、site_player_army、site_ranged_army、site_third_team_runtime、site_npc_combat_orders、site_mount_fatigue、site_battle_movement_exit、site_battle_spawn_direction、site_roster_ui
- GD 一對一交手：site_exchange_flow、site_exchange_facilities。群眾戰鬥另有自己的工事加成（native `terrain.facility`），所以工事不是沒作用。
- GD 點位與戰利品：site_gd_same_unit_sum_original_point、site_gd_typed_loot_point
- 船：site_ship_roster_command、site_ship_water_geometry。父類別已改成群眾版，這兩支還在呼叫 TerrainArmy 的指揮幾何。
- 5k 與長跑：site_multi_army_realtime、site_army_combat_longrun_report
- 其他：
  - site_actor_batch_bounds
  - site_work_ai_main
  - site_scene：假設開局有同伴 NPC；11/03 改成中立一人隊後就沒有了。
  - site_logistics_ai_acceptance：`--grid --site-test-ui` 單獨跑也只走到 MOVE 1800 步中的第 116 步，就超過檔內 105 秒預算。

**丙、九月的 A/B 候選稽核（21 支）**。這些測試要求「編輯器只改了某一處」，或是要切換已經拿掉的候選開關；那些候選早已採用：

- 圖集：site_appearance_restore_atlas、site_appearance_restore_batch、site_appearance_restore_recipes、site_loop_atlas_revalidation、site_loop_prepare_atlas、site_weapon_groups_atlas、site_weapon_prefix_atlas、site_empty_component_atlas、site_component_atlas_revalidation、site_fire_female_atlas_validation
- 演員：site_actor_cache_retention、site_actor_component_search、site_actor_loop_assignment、site_actor_constant_morph、site_soldier_pose_parity
- 軍隊：site_army_animation_cache、site_army_component_lookup、site_army_scale_rules、site_command_review_stagger
- 疲勞：site_fatigue_threat_fast、site_fatigue_two_hop

**丁、舊存檔已拒絕（1 支）**：site_vehicle_review。它讀的是舊存檔，Nekki 11/03 定了舊存檔一律拒絕。

### 3.2 只停止單獨執行，檔案保留（20 支）

這些檔案是其他通過中測試的父類別，或被別的測試載入，刪了會連帶打壞。檔頭會加一行說明「僅作父類別，12/06 起不單獨執行」。

| 檔案 | 誰還在用它 |
|---|---|
| site_fire_exposure、site_fire_projectile_pipeline、site_fire_exposure_surface_death、site_fire_building_parts | 火災系列，FULL 有 7 支繼承它們 |
| site_fire_shared_step | region_legacy_noise、region_party_runtime_mapping、site_fire_p2_acceptance_supplement（FULL），加上本輪修好的兩支 |
| site_garrison | site_garrison_crowd、site_garrison_governed、site_garrison_recruit、site_barracks_types_contract（FULL） |
| site_movement_input_clock | site_mount_key_feedback、site_movement_steer_input（FULL） |
| site_tactical_ai_retreat | site_retreat_exit_capture_store |
| site_army_contact_batch | site_contact_hit_cull（FULL） |
| site_combat_weapon_matrix | weapon_refresh_gameplay |
| site_vehicle_route_review | site_wagon_cloth（FULL）、site_vehicle_rider_batch |
| site_army_scale_realtime、site_army_mechanism | site_army_mechanism_gate（FULL）讀它產生的證據 |
| site_actor_cloth_batch | site_actor_preview_rotation 等 4 支 |
| site_animation_loop_prepare | site_actor_loop_prepare（本輪通過） |
| site_army_constant_morph | site_army_cape_query（本輪通過）、site_rigid_hull_dedup（FULL） |
| site_army_equipment_query、site_army_exact_seek | site_army_terminal_pose、site_army_paused_assigned 等本輪通過的畫面測試 |
| site_army_source_bounds、site_combat_proxy_contract | terrain_army_recipe_bake_plan 檢查它們能解析 |

有一點要說清楚。site_army_equipment_query 失敗的原因是：接觸來源（contact source）複製出來的 `down` 動畫，關鍵影格數和演員本身不同。我判斷這是後來採用的減量管線造成的，跟丙類同性質，但沒有逐軌驗證。

## 4. 不退役，要移植

- **region_controlled_death_restriction**：用舊的 `actor_key "player"`、`team_id 0` 出發。玩家改成中立一人隊（11/03）之後，Travel 找不到人，回傳 NO_TARGET；群眾和 `--grid` 兩種跑法都失敗。
  - 這支測的是「受控人物在 Region 事件中死亡」。12/04 記錄的未解問題正好在這裡：活的群眾 Site 回報 `native`，死亡許可只收 `gd`，世界會卡住，目前沒有測試蓋到。
  - 建議改寫成群眾版，順便把這個缺口補上。

## 5. 怎麼套用

1. Nekki 批准後，刪除 3.1 的 61 支，連同它們的 `.uid`。
2. 3.2 的 20 支在檔頭加註。
3. 跑 site_actor_loop_prepare、site_army_cape_query、site_wagon_cloth、terrain_army_recipe_bake_plan 這幾支父類使用者，確認沒有被打壞。
4. 刪檔要等 FULL_1206A 跑完再動，避免批次中途改到載入中的檔案。

## 6. 套用結果（12/06 05:43–06:01）

- **FULL_1206A**：895 支 02:20–05:43 全數通過（3 工平行）。
- **退役**：Nekki 03:15 批准，FULL 跑完後套用（46e462ca）。刪 61 支連同 `.uid`，3.2 的 20 支檔頭加註。
- **父類使用者**（VERIFY1206R）全過：site_actor_loop_prepare、site_army_cape_query、site_wagon_cloth、site_army_mechanism_gate、site_contact_hit_cull、site_rigid_hull_dedup、terrain_army_recipe_bake_plan。

### 6.1 region_controlled_death_restriction 移植

- 新測試 **region_crowd_controlled_death**（跑法：`--crowd --crowd-test <新 id>`，無頭）。
  - 新世界的第一個 Site 是活的群眾 Site，受控人物是中立一人隊的隊長。
  - 情境：Region 事件判受控人物死亡，目的地就是這個 Site。
  - 檢查：真的玩家事件消費者給 HP0 和倒地計時，倒地期間每一步都推進世界時鐘，事件保持不變；倒地完留下唯一遺體，家族視窗暫停世界；暫停後不再前進，重算也不重複留遺體。
- **重現**：沒修正時在「死亡許可」那一步失敗。模式 backend 是 `native`，`_region_player_down_settlement` 只收 `gd`，所以每一步都是 PLAYER_BARRIER，世界停住。
- **修正**（region_save_slot.gd）：Site 的模式收 `native`，但必須和綁定的 Lab 回報的 `region_backend_expected()` 一致。旅隊（party）仍只收 `gd`，因為旅隊 Lab 的模式不跟群眾切換。
- 修正後 855 項檢查全過：倒地 2.875 秒分 87 步付完（172.5 遊戲秒），遺體收走 6 件裝備。
- 相關回歸全過：region_party_life_original、region_gameplay_clock／ai／battle、region_siege_original_phase、region_siege_cancellable_departure、region_bandit_toll_road 三種、region_crowd_bind。
- **舊檔保留為父類**：原本要刪 region_controlled_death_restriction，套用時發現有 4 支 FULL 測試繼承它（region_live_family_handover、region_n08_civil_original_ui、region_siege_center_original、site_ecology_region_owner）。所以改成和 3.2 一樣只加註、不單獨跑。這 4 支在修正後重跑也全過（VERIFY1206S）。
- 下一輪全套 FULL_1206B.json：896 支＝FULL_1206A 換 id 1206b，加上這支新測試。
