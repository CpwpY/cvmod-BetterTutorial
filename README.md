# 三关教学营 BetterTutorial v0.10.0（兼容 0.73.1 与 0.73.2）

> **0.10.0 现行（2026-12-31，0.73.2 弹反适配）**：新 ID **`_v10`**（旧 0.1–0.9 含 `_v9` 星键 inert）；仍 3 卡/24 Level（22=7、23=15、24=8），课程口径与 0.9.0 相同。同时兼容 Steam 当前 0.73.1 与最新 0.73.2。
>
> **改动**：① 教学高速弹反球速由 (-1700,-260)（speed≈1719，0.73.2 的 >2000 门槛下失效）提高为 **(-2400,-360)（实测 ball.speed=2426）**，两版均过门槛；运行时能力检测 `attacker.has_method("is_parry_ball")`，0.73.2 打印原生 `is_parry_ball/is_parry_forbidden`，0.73.1 走旧门槛；判定仍以原生 `on_player_atk value=5000000` 为准。② `_bt_apply_tutorial_match_settings()` 运行时检测 MatchSettings 是否支持 `no_parry_zone_percent`：仅在 0.73.2 加入教学默认 `no_parry_zone_percent=0`；0.73.1 不支持该键时**不传未知键**（0.73.1 `parse_patch` 对未知键整包拒绝）；保存/恢复仍用完整 `get_match_settings_data()`，用户原值（如 50）在完成/离开后恢复。③ 弹反提示/meta 不再写死 1500，meta 写“定点高速球（超过弹反门槛）”；旧未路由文案也同步更新。④ 未改其它课程/口径；0.73.2 装饰透明度拆分不影响角色/HUD（启动实测6人可见、HUD 2标签正常）。
>
> **实测（真实 0.73.2 恢复源 `lab_bt_0732/proj_pc`，Godot 4.6 headless；Steam 实际 0.73.1）**：
> - **0.73.2 弹反通过**：`pc_parry_ok`（0.5x慢→正常）`PARRY_BALL speed=2426 native_gate=true is_parry_ball=true forbidden=false`；慢动作 `EV atk type=1 p=MainAtker value=5000000`→“正常速度考核”；正常速度再次 `value=5000000`→进入站4完美拦网；`pc_parry_userzone`（用户原 `no_parry_zone_percent=50, back_row_count=2, court1.3`）tutorial_defaults 中 `no_parry_zone_percent=0`，同样两次 `value=5000000` 通过，离开后恢复 `no_parry_zone_percent=50`。
> - **0.73.2 禁区/低速门控**：`pc_gate_zone` 在弹反站内把官方 `no_parry_zone_percent` 置 50：`GATE speed=2426 is_parry_ball=true forbidden=true zone=50`→无 `value=5000000`、无弹反 atk 事件、提示停留站3（未通过）；`pc_gate_low_speed` 把同一球速降为 1910：`GATE speed=1910 is_parry_ball=false forbidden=false`→`EV atk value=32818283`（普通攻球非弹反）→站3未通过。
> - **0.73.2 用户设置恢复**：`pc_finish_restore` 真实完成23站15：种子 `no_parry_zone_percent=50, back_row_count=2, line30, court1.3`→`tutorial_defaults` 为 `...back_row_count=0, back_row_line_percent=0, no_parry_zone_percent=0`→`COMPLETE level=Tutor02_BasicSkills_v10`+星→`MATCH_SETTINGS restored`/`FINAL_MATCH_SETTINGS` 原值（含 no_parry=50、back_row_count=2）均恢复。`pc_smoke`：0.73.2 `Game.version=0.73.2`，match_keys 含 `no_parry_zone_percent`，22关启动 `players=6 visible_active=6 hud_labels=2`（装饰透明度拆分无碍显示）。
> - **Steam 实际 0.73.1**：`st731_parry_ok` `ENTER level=Tutor03_Advanced_v10 version=0.73.1`；`PARRY_BALL speed=2426 native_gate=false`；慢0.5x `value=5000000`→正常再 `value=5000000`→进入站4；MATCH_SETTINGS defaults 不含 no_parry 键、`no_parry_supported=false`，apply/restore 均 succeed。`st731_finish_restore` 种子旧设置（无 no_parry 键）→23站15真实完成+`Tutor02_BasicSkills_v10:1`→旧设置原值恢复且不传未知键。`st731_smoke` 0.73.1 22启动6人可见/HUD2标签。
> - **限制**：无 Android 真机/APK 安装；0.73.2 为恢复源 Godot 4.6 headless 实测，“三关流程”在0.73.2上覆盖：22启动/角色显示/设置归一、23真实完成站15+星+设置恢复、24弹反站慢/正常双通过与禁区/低速反例；其余未受0.73.2 diff 影响的关卡行为沿用0.73.1/0.73.0实测，未在0.73.2上逐站重跑全15/8站；BPB0.2.0在0.73.2的PB代码未变故本轮未重跑（0.73.1已测）；0.73.2装饰透明度拆分未测实际像素透明度，只确认角色/HUD可见；旧打手出界/看拦网变线/张臂轻碰仍未落地；24-1分段保留；证据见 `mod_projects/BetterTutorial_0.10.0_evidence/`。
>
> 以下 0.9.0/0.8.0 正文为历史记录；版本/ID/兼容范围以本段为准。

# 三关教学营 BetterTutorial v0.9.0（历史：0.73.0 适配记录）

> **0.9.0 历史（2026-12-23）**：适配游戏 0.73.0 / Godot 4.6，`_v9`；0.10.0 已兼容0.73.1/0.73.2并升级 `_v10`。以下为历史正文。
>
> **0.73 实测改动**：① `_prepare_session` 新增 0.73 官方 `MatchSettings` 适配——教学期间临时应用官方默认场地/网高/球大小/后排规则（`back_row_count=0`,`back_row_line_percent=0` 等），`_restore_flags` 完整恢复用户原设置；防新设置 `atk_rpc` 后排拦截、`is_block`/`can_block_by_rule` 门控与场地缩放卡住教学，不改用户配置/存档。② 普通拦网真实日志改记 `is_block_pose`（手臂姿态）与 `is_block_rule`（0.73 规则门控）；判定仍以真实 Defend/PlayerColl 碰撞 + `last_blocker`。③ 完美拦网按 0.73 原生 `on_perfect_block_result` 判定，不依赖 `perfect_outline`；0.15s dig 锁/默认 Glow 由官方管理，慢动作 0.5x→正常仍过。④ BPB **0.2.0** 接口：`_applied/_skill_triggers/_allow_jump/intercept_skill` 联动正常，实测 active `legacy_golden_shield=true skill_triggers=true allow_jump=false`、hints `mode=skill_only`、慢/正常 `pb_result=true`。⑤ MobileControl/输入动作名按 0.73 未变（recon 字节相同）；手机文案+官方处理器路径（is_jumping/run_action("Defend"/"DefendDig"/"SoftAtk")+MoveButton）实测。⑥ 本地化/新设置入口/卡片/关卡加载在 0.73 实际 Steam 与恢复 Godot 4.6 工程均正常；本 mod 自有中文 HUD 不依赖游戏翻译键；玩家快语/其他 mod 未改。
>
> **0.9 证据（Steam 0.73.0 实际，除注明）**：`v090_basic_0730` 22 全过+`Tutor01_BasicOps_v9:1`（起播种子非默认 back_row_count=2/line30/court1.3/net1.2/ball1.4→教学临时默认通过→`MATCH_SETTINGS restored` 原值恢复；`is_block_pose=true is_block_rule=true`）；`v090_new15_0730` 23站10–15全过+`Tutor02_BasicSkills_v9:1`；`v090_new24_0730` 24站5–8全过+`Tutor03_Advanced_v9:1`；`v090_cont24_0730` 同球连续 `CONT24_SUCCESS same_ball=true h_seq=0->1->2 pick_type=0 pick_py=-59 atk_p=MainAtker atk_type=1 fx=673 fall_team=1 same_ball_final=true`（含非默认设置归一/恢复）；`v090_bpb_tail_0730` BPB0.2.0 active+hints skill_only+parry/完美拦网慢/正常 `pb_result=true`；`v090_modes_0730` 8环境×265 raw `TOTAL_BANNED=0`；`v090_legacy_0730` 含_v8全旧星inert/24关24卡/无v9星；`v090_resume_0730` v9进度2→站3无星；恢复 `cybervolley0730` 工程 `run_probe0730.py` 亦通过加载/22站4–7/24连续/弹反完美拦网。0.73实际旧9站/新24/手机连续曾用同源 `_v8` 构建实测后改名v9；最终v9重跑上述关键项。
>
> **仍未做/待用户**：无 Android 真机/APK 安装；手机处理器路径为 PC 子类直接 feed 官方方法/gui_input，非真实屏幕命中；真机需用户用 0.73.0 APK 复测 0.9.0。后排规则通过“教学临时默认设置”规避而非按后排规则改写每站站位；Apocalypse AI 完美拦网/新 AI 助跑冲刺跳在真实对局中的表现未逐局单独回放（脚本拦网站对手冻结，22真实3v3由原生AI自然行为）；打手出界/看拦网变线/张臂轻碰仍未落地；旧24-1补扣分段保留。0.35x新站阶梯沿用0.8验证，本轮0.73只复测0.5x旧弹反/完美拦网与新冲刺扣/提前起跳/二触早攻。

> 作者 CPY｜以下为 0.8.0 历史正文（0.72.10 实测记录；站数/口径仍相同，版本/ID/兼容平台以顶部 0.9.0 为准）｜仍只 **3 张新卡 / 24 个 Level**：**22 基础操作 7 站、23 基础技巧 15 站、24 进阶技巧 8 站**，各关全过 1★；新 ID **`_v8`**，0.1–0.7 全部旧星留档 inert（含 `_v7`）。旧两关/首页/旧 21 关不动。0.7.0 README 归档 `_tutorial_lab/../mod_projects/_archive_before_080/README_070.md`。

## 1. 术语/口径（沿用 0.7.0，未松口）

- **摘球＝用传球类动作做第一触**；地面摘＝地面第一触传球；空摘＝空中第一触传球。**唯一摘球教学在 24 站2「摘拦网球（反拦网）」**。
- 张臂（Defend 被动碰撞）、拦网、弹反、挑球、一触直接攻不是摘球；**二传＝第二触传球不是摘球**。补扣＝拦回球第一触直接攻（对照）；摘拦网球＝拦回球先摘住再调整攻；二传＝二触传球。
- **K=`DefendDig`=慢传；I=`AtkDig`=垫高**。22/23 仍然**零玩家摘球要求、零摘球教学/隐藏前置**；23 新站也不引入摘球，低球调整/二触早攻都是第二/第三触攻击，保护站不做救球摘球。24 仅站2教摘球，其余新站（横移/落地/下冲/跳法）不教摘球。
- **本条为教学判定口径**：22 站3/站5保留真实 AI 对局，原生 AI 在真实回合中会自然做出游戏允许的防守动作，不是课程教的摘球动作/前置；23 活动函数无任何 `dig_rpc`/队友自动接；24 仅站2含摘球判定（`dig type0 py<-50` 第一触）。

## 2. 0.8.0 新增/变更总览

| 关卡 | 0.7.0 | 0.8.0 | 变化 |
|---|---|---|---|
| 22 基础操作 | 7 站 | **7 站** | 原样保留：张臂接一（按 S/防御真实 Defend 碰撞）、真实 3v3 发球/回位/拦网/规则；`v080_basic`、`v080_mobile22` 过 |
| 23 基础技巧 | 9 站 | **15 站** | 前 9 站原样保留（`v080_skills_old9` 过）；新增站10–15：冲刺扣、助跑扣、提前起跳、二触早攻、低球调整、完整三轮保护；全部玩家零摘球 |
| 24 进阶技巧 | 4 站 | **8 站** | 站1补扣（分段保留，新增“拦回直接攻”对照标注）；**站2摘拦网球改为同一颗球真实连续物理（不再分段/重喂）**；站3弹反/站4完美拦网保留；新增站5空中横移追球、站6落地再起、站7下冲、站8保护跳/拦网跳分用 |

**未落地（按用户“逐项如实报告”，不冒充）**：打手出界、看拦网变线、张臂轻碰做球式假动作未做站；详细实验/阻塞/替代见 §7。旧文档未落地中的“移动来球弹反/弹反→二触攻连招/连续版补扣”不在本轮明确清单或用户指定 24-1 保留；未做新站，如实列在此。

## 3. 22 基础操作（7 站，v0.8.0 原样回归）

沿用 0.7.0：站1移动冲刺、站2蓄力跳/空中上冲、站3真实发球+后退回位×2（击球唤醒真实 AI 打完整回合）、站4张臂接一（cur=MainAtker 按 S/官方 Defend，真实发球撞 `Defend.player==cur` 臂；AI 队友只在之后二传/进攻）、站5张臂+真实对手跳扣真实拦网+队友保护、站6张臂接一→真实 AI 二传/第三拍过网→对手防守、站7规则问答（6人满编可见）。证据：`v080_basic` `ARM_RECEIVE got=true hit=Defend`、`ARM_RECEIVE_TEAM_FOLLOW followed=true`、`ARM_THREE ... own_attacked=true crossed=true`、`REAL_BLOCK blocked=true`、`COMPLETE level=Tutor01_BasicOps_v8`+星；`v080_mobile22` 官方 MobileControl 处理器路径（按键文案、`run_action("Defend")`、`is_jumping`、HUD按钮）同样过站+星。

## 4. 23 基础技巧（15 站；前 9 站保留 + 6 新站；全程零摘球）

前 9 站：1发球落点·深区、2扣球两条线、3探头·一触攻、4二触攻、5高球·上冲够高、6跳传、7背传、8挑球、9假动作·平快传（正常第二/三触传球与攻击，均非摘球）。`v080_skills_old9` S1–S9全部 done，过 S9 后提示进入站10；开场“十五站全过”，进度 x/15。

| 新站 | HUD/prompt（PC） | 玩家真实动作 | 真实判定与实测证据 |
|---|---|---|---|
| 10 冲刺扣 | “冲刺扣：按住 D 再按 Shift 冲刺，接着蓄力跳按 J。” | MainAtker 从 x=-480 按住右+Shift 真实 `dash`，向前冲到球位附近松方向、蓄力跳按 J | `events["dash"]` p=MainAtker `dir=(1.0,0.0)` 且 `dir.x>0.25`、真实 atk type1、落点 0<x≤900。`v080_new15`：`SKILL_DASH_SPIKE attempt=1 dash=true dash_dir=(1.0,0.0) jump_x=-25 atk_x=-25 fx=718`；慢动作：`v080_slow_final` 0.5x `fx=730`→正常 `fx=718` |
| 11 助跑扣 | “助跑扣：按住 D 跑近球，再蓄力跳按 J。” | 从 x=-480 正常按右跑近（不用冲刺），到约 -126 起跳，高点按 J | 起跳时真实位移 `jump_x-(-480)≥110`、atk type1、落点界内。`v080_new15`：`SKILL_RUNUP run_dist_before_jump=354 jump_x=-126 fx=669` |
| 12 提前起跳 | “提前起跳：蓄满力先跳起，高点按 J 扣球。” | 面对 hung 在 y=-300 的更高球，提前蓄满力跳起，高点 J 扣 | 真实 jump 事件 + 全程 `min_y≤-142`（真实跳峰足够高）+ 击球瞬间 `atk_py≤-142` + atk type1 + 落点界内。`v080_new15`：`jumped=true min_y=-174 atk_py=-174 fx=675`；慢 0.5x `min_y=-153 fx=678`→正常 `-174 fx=675`；慢 0.35x `min_y=-150 fx=671`→正常 `-174 fx=675` |
| 13 二触早攻 | “二触早攻：提前蓄力跳起，高点按 J 直接打第二触。” | 脚本给的是**第二触球**（held `hit_times=1`，高球 y=-290）；玩家提前蓄力起跳，不等到第三触，高点 J 直接打第二触 | 真实 jump + atk type1 + 攻击事件时 `hit_times==2`（1→2，即打的是第二触）+ `atk_py≤-135` + 落点界内；无玩家 dig。`v080_new15`：`jumped=true atk_py=-163 atk_h=2 fx=671`；慢 0.5x `atk_py=-153 fx=665`→正常 `-163 fx=671`；慢 0.35x `atk_py=-146 fx=660`→正常 `-163 fx=671` |
| 14 低球调整 | “低球调整：球很低也别等，蓄力跳高点按 J 压过网。” | 来球/回球低于常规高点 held 在 y=-150；仍蓄力起跳，高点按 J 压过网（第三触调整攻，不摘球） | 真实 atk type1、击球时球 `y>-190`（实测 `-151`，确实低球）、落点界内。`v080_new15`：`SKILL_LOW_BALL atk_type=1 ball_y_at_hit=-151 atk_py=-103 fx=566`；`v080_slow035` 后续同站正常速度 fx=566 通过 |
| 15 完整多轮保护 | 第1轮：“第1轮保护：按住 A 退到左后场，按 S 张臂。”；第2轮：“第2轮保护：按住 D 到中路后场，保持张臂。”；第3轮：“第3轮保护：按住 D 到右后场，保持张臂。” | SubAtker：按 S 张臂保护→按住 A 退到左后场 x≤-700→按住 D 到中路后场 x∈[-520,-430]→按住 D 到右后场 x≥-300；全程保持 `is_defend=true` | 三轮每轮真实位移阈值+`is_defend` 必须同时成立才进入下一轮；无任何球/救球/摘球要求。`v080_new15`：`SKILL_MULTI_PROTECT x=-251 defend=true`、`COMPLETE level=Tutor02_BasicSkills_v8`+星 |

**慢动作阶梯（新）**：站10冲刺扣、站12提前起跳、站13二触早攻（以及 24 站5空中横移，见 §5）接入既有 `_v4_slow_station_begin/_v4_slow_to_validation/_v4_slow_station_end`：偏好 0.5x/0.35x 时先慢动作完成，HUD 切“正常速度考核：…”，Engine.ts 回 1.0 再同判定通过才记过；站完成后恢复常速/清慢状态。`v080_slow_final`（0.5x，seed9）四站慢→正常全过并 `COMPLETE`+星；`v080_slow035`（0.35x，seed11）提前起跳/二触早攻 0.35x→正常全过、并继续低球/保护到 `COMPLETE`+星。0.35x 未单独跑满 0.5x 那四站全集（同一 helper，0.5x 已全验）；0.35x 的空中横移未单独跑，0.5x 已跑。

**23 零摘球证据**：`v080_terminology_audit.txt` L23 15 个活动函数 **103 条 raw**：命中 `摘/接发/一传/救/垫` 全部为 0；正常 `K` 只在旧站6/7跳传背传及发球/失败提示（第二触传球/发球抛球，非摘球）；无 `mate.dig_rpc`/队友自动接球；`_release_on_dig` 只用于玩家自己的第二触 K（跳传/背传），它把 held 第二触球传给玩家同人完成二传，不是队友摘球或第一触摘球。

## 5. 24 进阶技巧（8 站；唯一摘球课 = 站2 连续真球）

| 站 | 内容/操作/判定 | 证据 |
|---|---|---|
| 1 补扣（拦回直接攻，对照，分段保留） | 第一板蓄力跳高点 J 攻→“被拦回了！（分段喂回）”→分段第二板再跳 J；第二板真实 atk 落 0<x≤900；第一触是攻击不是摘球 | `v080_adv_s1`：S1 putback rig=true、S1 done=true；随后进入站2提示；`v070_adv_final` 完整 + `v080` 分段未改 |
| **2 摘拦网球（反拦网）——唯一摘球课，升级同一颗球连续物理** | 见 §6 全流程 | `v080_cont24_final`（PC）、`v080_cont24_mobile`（官方MobileControl按钮文案路径）均同球连续成功；`CONT24_SUCCESS same_ball=true h_seq=0->1->2` |
| 3 高速弹反 | 保留：原生 `on_player_atk value=5000000`、慢0.5x→正常1.0x考核、失败/非弹反提示 | `v080_adv_tail` S3 done=true；`v080_bpb_tail` S3 done=true |
| 4 完美拦网 | 保留：原生 `pb_result=true`、慢/正常阶梯、BPB active legacy 开窗 | `v080_adv_tail` S3/S4 均过；`v080_bpb_tail`：BPB active `legacy_golden_shield=true skill_triggers=true allow_jump=false`、慢/正常 `pb_result=true` |
| 5 空中横移追球 | 起跳后按住 D 在空向右追球到横向球，高点 J；判定真实 jump→atk 期间 `atk_x-jump_x≥70`、atk 时仍离地 `atk_y<-45`、atk type1、落点 0<x≤900；慢阶梯接入 | `v080_new24_final`：`SKILL_AIR_STRAFE jump_x=-330 atk_x=-204 air_dx=126 atk_y=-281 atk_type=1 fx=611`；`v080_slow24` 0.5x `air_dx=114 atk_y=-273 fx=612`→正常 `air_dx=118 fx=613`，之后站6–8全过 `COMPLETE`+星 |
| 6 落地再起 | 第一跳后落地立刻再起跳（第二跳蓄力在空中就按住、落地松手），第二跳高点 J；判定真实 jump 事件≥2、记录首次落地帧→第二跳帧 gap∈[0,16]、atk 在第二跳之后且落点界内 | `v080_new24_final`：`SKILL_LAND_REJUMP jumps=2 lands=1 regap_frames=1 atk_after_second=true atk_type=1 fx=688` |
| 7 下冲 | 先起跳，空中按住 S（Down）再按 Shift；判定真实 `on_player_dash` 方向 `dir.y>0.5` | `v080_new24_final`：`SKILL_DOWN_DASH jumped=true dash_dir=(0.0,1.0)` |
| 8 跳法分用（独立保护跳/拦网跳） | 第1步保护跳：不张臂、`is_defend=false` 时蓄力起跳；第2步拦网跳：先按 S 张臂 `is_defend=true` 再蓄力起跳；两步分别用真实 `on_player_jump` + 当时 `is_defend` 状态判定，不混为同一动作 | `v080_new24_final`：`SKILL_JUMP_ROLES protect_jump=true block_jump=true defend=true`；`v080_mobile_jump` 官方 MobileControl 处理器（按键文案 `is_jumping`+`run_action("Defend")`）也 `protect_jump=true block_jump=true defend=true` → `COMPLETE level=Tutor03_Advanced_v8` |

## 6. 【第三条】24-2「摘拦网球」同一颗球连续物理：实现/判定/证据/边界

**HUD**：第一下“摘拦网球：按住跳跃蓄能，等队友攻球被拦回。”→（真实拦回后）“跳起！松开跳跃，空中按 K 摘住拦回球。”→“✓ 摘住拦回球”→自动轮班“调整攻：追球起跳，高点按 J 把球打回去。”→成功“✓ 摘拦网球调整攻成功”。meta 第一下/第二下分别写“同一颗球/蓄能等拦回/追球起跳”，**不再有“分段”字样**。

**真实连续流程（一个 Ball 实例从初始攻球→被拦回→空摘→二触调整攻落地；中间无 `_hold_ball`、无重喂、无重置球）**：
1. 教学布景（辅助起手/布景）：cur=`SecondAtker`（主攻接应位 -55）为空摘手；队友 `SubAtker` 在 -120/-220，初始 held 球 (-120,-250) hit_times=0 own；朝手按真实 `atk_rpc(AtkType.Normal)` 打出真实攻球（`EV atk type=1 p=SubAtker value=31666666`）；对手 `MainAtker` 真人 AI 角色在 +70 跳起、`is_defend=true`（`jump(1.4)` + 起跳速度 -1000 的教学布景），以原生 Defend 碰撞体真实拦网。玩家需先按住跳跃蓄能，HUD 才触发这次队友起手（人类提前做空摘准备）。
2. 真实拦回：球撞对手 `Defend`，`EV/碰撞`：`coll_log` 有 `MainAtker/t2/Defend`，`last_blocker=MainAtker`，`h=1→0`、`belong=1→2`，球被反弹回本方场内上空（`CONT24_BLOCK ... ball_after_pick≈(-30,-245)`）；同一 Ball，未落地/未重置。**这里不是脚本改速度/位置，是原生物理碰撞结果。**
3. 人类第一触（空摘）：玩家松开跳跃起跳，`py<-50` 时空中按 K（DefendDig 慢传）→ 真实 `EV dig type=0 p=SecondAtker py=-59`（移动端 -58），满足 `type==0 && py<-50`；同一球 `hit_times 0→1`、`belong=1`，球被 K 真实弹到高空（同球上抛到 -500 以上）。
4. 自动轮班到不同球员 `MainAtker`（-190 起）：玩家继续控制，按住跳跃并向右移到高球下方，落地蓄力满后松开起跳，高点按 J → 真实 `EV atk type=1 p=MainAtker value=32818295`（移动端 32981528），同一球 `hit_times 1→2`；球越过网落对方界内 `fx=673`（移动端 674）、`fall_team=1`（我方得分）；`same_ball=true`、`same_ball_final=true`。第二触是真实调整攻（非摘球）。
5. 全程日志：`CONT24_SUCCESS same_ball=true h_seq=0->1->2 pick_type=0 pick_py=-59 atk_p=MainAtker atk_type=1 fx=673 fall_team=1 same_ball_final=true`；PC `v080_cont24_final`、手机官方按钮路径 `v080_cont24_mobile` 均通过。证明 `hit_times`：初始攻球后为1；对手真实拦网触碰后回到0；同球空摘→1；同球调整攻→2。无 `_hold_ball` 在本段调用，无 `balls` 替换。

**诚实边界**：为实现可复现教学，**初始攻球由队友自动原生 atk_rpc 起手、对手拦网手由脚本安排起跳与张臂**（不是 AI 自主判断拦网，也不是玩家先手动打第一板）；从拦网接触到空摘到调整攻落地是同一颗球真实连续物理，人类真实执行第一触空摘 K+第二触调整攻 J/U。24-1补扣仍是分段脚本喂回（按用户“第二条先保留/优先不改”）。旧“空摘调整攻分段/重喂”描述已从 HUD/README/断言清除（归档0.7文档保留历史）。

## 7. 未落地高阶项：逐项原因/实验证据/替代

| 项 | 状态 | 真实尝试/阻塞证据 | 替代/保留 |
|---|---|---|---|
| 打手出界 | **未做站** | `exp_block_back.gd` 调真实对手跳起张臂拦网：`bb_4_-900`等碰撞 `cols=["MainAtker/t2/Defend"]`、`lastBlock=MainAtker`，球 vx=+1900 被反射为 -38~-103 且弹回拦网方/近网本方侧（如 s6-7 落点 x≈-20~-42，own side），未产生可控“碰手后出界”结果；原生 Defend 只给反弹物理，无独立打手/出界判定事件；不同起跳时序/速度只会弹回场内或早落。 | 未做假站；真实拦网碰撞已用于 24-2 连续摘拦网球（不冒充打手出界）。后续需更细的碰撞角/角色属性实验再上站。 |
| 看拦网变线 | **未做站** | 真实拦网布景只有单点跳起 Defend 碰撞（`bb_*` 日志）；球碰臂即横向速度反向弹回，J/U/位置变化无法稳定得到“读真实双人拦网站位/空档→按实际线路过网”的可重复判定；双人真实 AI 拦网站位/移动无官方可直接摆位接口，静态摆放易变成简单 J/U 两线（用户明确不要）。 | 未做假“变线”；23站2扣球两条线仍只是 J 打深/U 压前，不称变线。 |
| 张臂轻碰做球式假动作 | **未做站** | 张臂轻碰在官方只有 `Defend` 被动碰撞；与22张臂接一/24拦网是同一物理，无独立轻碰/做球事件可区分；现有 `Ctrl+J` 是真实 `AtkType.HighPass type3` 平快传假动作（23站9，保留）。 | 保留平快传假动作；不把张臂接一冒充做球假动作。 |
| 移动来球弹反/弹反→二触攻连招/连续版补扣 | 未在本轮新增 | 用户本轮指定24-1补扣保留分段，弹反/完美拦网保留；移动来球弹反需重做高速球时序和慢动作验证，本轮未做。 | 站3弹反/站4完美拦网原样；补扣分段保留；不声称已支持连招。 |
| 其他旧清单长尾（如打手/变线以外新的真实AI拦网站、发球速度/落点细分等） | 未新增 | 无独立真实判定设计/未验证，不列已落地。 | 未做假站。 |

## 8. 多平台/多输入文案（v0.8.0 新站全部适配）

- 新增 station 提示/失败/meta 全部经 `_bt_render_touch` 映射；`v080_modes_final`：8 环境（PC辅助/自由、手机按键辅助/自由、手机箭头辅助/自由/自动上冲、手柄）× **265 条**活动 raw，`TOTAL_BANNED=0`（手机/手柄无 PC 键名泄漏）。
- 示例（矩阵实测）：冲刺扣 PC“按住 D 再按 Shift 冲刺…”→按键“推住右摇杆点「冲刺」…按住跳跃键蓄力，高点按轻击。”/箭头“向右推摇杆并双击冲刺…按住右屏蓄力，高点向右滑。”/手柄“推右摇杆按冲刺键…按轻击。”；提前起跳/二触早攻/低球调整/落地再起同理；空中横移按键“推住右摇杆向右追球，高点按轻击。”；下冲按键“跳起后按住下方向，再点「冲刺」键向下冲。”箭头“向下推摇杆，再双击冲刺”；保护站按键“推住左摇杆退到左后场，点轮盘下键张臂。”；拦网跳按键“先点轮盘下键张臂，再蓄力起跳。”；手柄慢传/重击/取消键对应正确。
- 连续24-2 新词：按键“摘拦网球：按住跳跃键蓄能，等队友攻球被拦回。”→“跳起！松开跳跃，空中点上方传球键摘住拦回球。”→“调整攻：追球起跳，高点按轻击把球打回去。”；箭头“按住右侧屏幕/向上长滑摘住/向右滑打回去”；手柄“按住跳跃键/按慢传键摘住/按轻击打回去”。`v080_cont24_mobile` 实跑手机按键文案+官方 MobileControl（MoveButton.gui_input、`is_jumping`、`run_action("DefendDig")`、`run_action("SoftAtk")`）同球连续成功。24-8 `v080_mobile_jump` 实测 `is_jumping`+`run_action("Defend")` 保护跳/拦网跳均过。仍**不是 Android 真机**：无真实屏幕命中/多点触控/后台/权限验证；需用户真机复测 0.8.0。
- 辅助/自由出球：不变张臂/攻击操作映射；新提示 in free 下无额外替代歧义；旧锁定视角跟锁/退出交还、摇杆两段移动/双击冲刺/箭头手势、相机修复、续玩保持。

## 9. 回归与最终证据（v0.8.0 最终 ID `_v8`）

- **PC 22** `v080_basic`：7/7过，`ARM_RECEIVE got=true hit=Defend is_defend=true`、`ARM_RECEIVE_TEAM_FOLLOW followed=true`、`ARM_THREE touches_by_team_mates=4 own_attacked=true crossed=true`、`REAL_BLOCK blocked=true is_block=true`、`COMPLETE level=Tutor01_BasicOps_v8`+星。**手机路径** `v080_mobile22`：官方MobileControl站4–7过+星。
- **23** `v080_skills_old9`：S1–S9全过，S9后进入站10；`v080_new15`（seed进度9）：站10–15全部过（SKILL_DASH_SPIKE fx718、RUNUP run_dist354 fx669、EARLY_JUMP -174 fx675、SECOND_EARLY atk_h2 fx671、LOW_BALL ball_y-151 fx566、MULTI_PROTECT x-251 defend=true）→`COMPLETE level=Tutor02_BasicSkills_v8`+星。`v080_slow_final`（0.5x four ladder stations→normal→lowball/multi）COMPLETE+星；`v080_slow035`（0.35x early/second→normal→lowball/multi）COMPLETE+星。
- **24** `v080_adv_s1` S1补扣分段过→站2 prompt；`v080_cont24_final` / `v080_cont24_mobile` 站2连续真球过（`CONT24_SUCCESS same_ball=true h_seq=0->1->2 pick_type=0 ... fx=673/674`）；`v080_adv_tail`/`v080_bpb_tail` 站3弹反/站4完美拦网慢→正常过（BPB active legacy, `pb_result=true` 慢/正常）；`v080_new24_final` 站5–8全过（SKILL_AIR_STRAFE air_dx126 fx611、LAND_REJUMP jumps2 lands1 regap1 fx688、DOWN_DASH dir(0,1)、JUMP_ROLES true/true）→`COMPLETE level=Tutor03_Advanced_v8`+星；`v080_slow24` 站5 0.5x→正常全过并继续站6–8 COMPLETE+星。**注意**：因24-2改为连续真球，旧的 S1/S2 分段探针 `probe_v4_advanced` 不再适合站2输入；站1/3/4用其分段；站2使用 `probe_v8_cont24`。本轮证据按此分段合并，未声称一次 seed0 连续跑完24全部8站（见 §10 边界）。
- **旧星/续玩** `v080_legacy`：预置0.1.x/0.2/_v3/_v4/_v5/_v6/_v7全部旧星+旧发球教程 → 24关/24卡、三张_v8卡、`v8_star_present=False`；`v080_resume`：进度{"Tutor01_BasicOps_v8":2}→站3发球无星。
- **术语审计** `v080_terminology_audit.txt`：L22 62 raw 摘/接发/一传/救/垫=0；L23 15函数 103 raw 上述=0（仅正常二触攻/二触早攻表述、K第二触跳传背传、发球抛球）；L24 11函数 83 raw “摘”只命中 `_v4_adv_air_adjust`（站2摘拦网球）；无 mate/auto pickup。
- **截图/额外**：0.7 截图仍留作22站1/3/5/6证据；0.8 新站截图未单独大量拍摄（有时间可补），判定以日志/事件/物理/官方控件路径为准；24-2连续过程有完整日志 `v080_cont24_final/game.out`、`v080_cont24_mobile/game.out`。旧 `probe_v6_shots` 仍可拍22/24旧图标；不把旧截图冒充新站截图。
- **未做/待验**：Android 真机/模拟器/APK 未测；官方 MobileControl 是 Windows 扩展子类绕过自毁后直接 feed 真实 ScreenTouch/Drag/官方方法，不是实际手机触屏；所有真实 AI 回合有随机性，探针曾重试；23/24 新站为脚本定点 held/分段教学（除24-2连续物理外），不是完整3v3；24-2初始攻球/拦网起手为教学布景辅助；打手出界/看拦网变线/张臂轻碰未落地（§7）；旧长尾连招/移动弹反未做；未覆盖性能/安全区/真实手柄硬件/真机慢动作帧率。
- **完成边界**：全部三关路径均真实通过至各 `_v8` 星；但如 §9 所述，24 全8站是用不同 seed 分段验证（站1 seed0、站2 seed1、站3–4 seed2、站5–8 seed4），不是一次从头到尾单进程跑完；22/23旧9/新15也分别分段验证；不冒充单次整关全程录像。真机待用户复测。

## 10. 发布/文件

- 版本 `0.8.0`；`Tutor01_BasicOps_v8`/`Tutor02_BasicSkills_v8`/`Tutor03_Advanced_v8`；仍3卡/24关（22=7、23=15、24=8）。旧 `_v7` 六文件退休；0.7.0 源+zip 备份 `_archive/BetterTutorial_0.7.0_20261223/`。
- 打包/上传/镜像/备份具体字节/SHA/pushed_at/commit 见 CHANGELOG 0.8.0 与 `_tutorial_lab/upload_080*.log`（本 README §10 随发布记录；最终值由 `_pack_bettertutorial.py` 与 `_btt_upload.py` 产出）。
- 12文件同前结构，新ID；旧星全部 inert；玩家存档不动。
