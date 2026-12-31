# Changelog

## 0.10.0 — 2026-12-31（兼容 0.73.1 与 0.73.2：弹反门槛 >2000、弹反禁区；`_v10`）

- **范围**：在 0.9.0 基础上仅做 0.73.2 弹反适配；新 ID `_v10`，旧 0.1–0.9（含 `_v9`）星键 inert；仍3卡/24关（22=7、23=15、24=8），口径不变（22张臂接一真实3v3、23十五站零摘球、24站2摘拦网球同球连续/24-1分段）。同时兼容 Steam 当前 0.73.1 与 0.73.2。
- **弹反门槛/速度**：0.73.2 `PARRY_MIN_BALL_SPEED=2000.0`（`is_parry_ball` 要求 shooter.team!=team 且 speed>2000）；0.73.1 为 >1500。教学弹反球 `_v3_adv_parry`（及两个未路由旧函数）速度由 (-1700,-260) 改为 **(-2400,-360)**，实测 `ball.speed=2426`，两版均过门槛。运行时 `attacker.has_method("is_parry_ball")` 能力检测，0.73.2 记录原生 `is_parry_ball/is_parry_forbidden`；判定仍只认原生 `on_player_atk value=5000000`。提示/meta 改为“超过弹反门槛”，不再写死1500（旧文案/旧注释一并更新）。
- **no_parry_zone_percent/禁区**：`_bt_apply_tutorial_match_settings` 运行时检查 `_bt_saved_match_settings.has("no_parry_zone_percent") or Game.get_match_settings_data().has("no_parry_zone_percent")`：支持（0.73.2）才在默认字典加入 `"no_parry_zone_percent":0`；0.73.1 不支持时**不传未知键**（0.73.1 `parse_patch` 遇未知键整包 `ok:false`，实测0.73.1 defaults 不含该键、apply/restore succeed）。`_bt_restore_match_settings` 用保存的完整用户字典原样恢复（0.73.2 含 no_parry 用户原值）。
- **实测 0.73.2（恢复源 `lab_bt_0732/proj_pc`，Godot4.6 headless，D隔离）**：`pc_parry_ok` 0.5x慢→正常：`PARRY_BALL speed=2426 native_gate=true is_parry_ball=true forbidden=false`；慢 `EV atk type=1 p=MainAtker value=5000000`→正常再 `value=5000000`→进入站4完美拦网；`pc_parry_userzone`（用户原 `no_parry_zone_percent=50, back_row_count=2, court1.3`）教学 defaults `no_parry_zone_percent=0`，两次 `value=5000000` 通过→恢复原值50。`pc_gate_zone`（站内把官方 no_parry 置50）：`GATE speed=2426 is_parry_ball=true forbidden=true zone=50`→无 `value=5000000`、无弹反 atk、站3未通过；`pc_gate_low_speed`（球速1910）：`is_parry_ball=false forbidden=false`→`EV atk value=32818283`普通攻球、站3未通过。`pc_finish_restore` 种子 `no_parry_zone_percent=50,back_row_count=2,line30,court1.3`→tutorial defaults all default/no_parry0→真实完成23站15 `COMPLETE level=Tutor02_BasicSkills_v10`+星→`MATCH_SETTINGS restored`/`FINAL_MATCH_SETTINGS` 原值（no_parry50、backrow2、court1.3）全恢复。`pc_smoke`：0.73.2 22关启动 `players=6 visible_active=6 hud_labels=2`（0.73.2 装饰透明度拆分不影响角色可见/HUD；未测实际透明度像素）。
- **Steam 实际 0.73.1 回归**：`st731_parry_ok` (`Game.version=0.73.1`) `PARRY_BALL speed=2426 native_gate=false`，慢0.5x `value=5000000`→正常再 `value=5000000`→站4；MATCH_SETTINGS defaults 不含 no_parry键、`no_parry_supported=false`、apply/restore succeed。`st731_finish_restore` 旧种设置（backrow2,line30,court1.3,net1.2，无 no_parry键）→真实完成23站15+`Tutor02_BasicSkills_v10:1`→原值恢复且不传未知键。`st731_smoke` 0.73.1 22启动6人可见/HUD2标签。
- **限制**：无Android真机/APK；0.73.2为恢复源Godot4.6 headless实测（三关覆盖：22启动/显示/设置、23站15完成+星+恢复、24弹反慢/正常+禁区/低速反例）；其余未受0.73.2 diff影响关卡沿用0.73.1/0.73.0回归，未在0.73.2逐站重跑全15/8站；BPB 0.2.0/完美拦网0.73.2 PB部分未改故未重跑（0.73.1已验）；旧未落地项/24-1分段不变。

## 0.9.0 — 2026-12-23（仅适配游戏 0.73.0 / Godot 4.6；`_v9`）

- **范围**：0.8.0 功能/口径全保留，仅做 0.73.0 适配；新 ID `_v9`，旧 0.1–0.8（含 `_v8`）星键 inert；仍3卡/24关（22=7、23=15、24=8）；不做旧版兼容。官方 0.73 变化据 `mod_projects/release_0.73.0_recon.md` + 恢复工程 `apk-lift/cybervolley0730` + Steam 实际 0.73.0 `Game.version=0.73.0`。
- **新比赛设置/后排规则**：`_prepare_session` 保存用户 `Game.get_match_settings_data()` 后临时 `apply_match_settings` 官方默认（court/net/ball factors=1.0、serve_rotation=false、back_row_count=0、back_row_line_percent=0、match_count=0、regular25/final15、serve_rotation false）并 `apply_match_settings_to_map`；`_restore_flags` 调用 `_bt_restore_match_settings` 恢复原完整设置（含地图）。防 `atk_rpc/atk/atk_angle` 后排拦截、`is_block` 被 `can_block_by_rule()` 置 false、场地/网高/球大小缩放使教学几何失效；不写用户配置/存档。实测 Steam 0.73 起播种子 `back_row_count=2,line30,court1.3,net1.2,ball1.4` → 教学默认通过 22 七站 → `MATCH_SETTINGS restored` 原值全恢复；24连续也通过并恢复。
- **拦网姿态/新门控**：普通拦网真实日志改记 `is_block_pose`（手臂姿态）与 `is_block_rule`（`cur.is_block` 规则门控）；判定仍用真实 Defend/PlayerColl 碰撞 + `last_blocker`。实测 0.73 `REAL_BLOCK ... is_block_pose=true is_block_rule=true`。
- **完美拦网 0.15s 锁 / 默认 Glow / AI perfect block**：教程只以原生 `on_perfect_block_result`/`on_perfect_block_window` 判定，不依赖 `perfect_outline`（0.73 Glow 改 `defend.modulate` 不影响）；`clear_perfect_block_dig_lock` 保留；0.15s 锁/慢动作下 24 站3弹反/站4完美拦网实际 0.73.0 慢0.5x→正常1.0x均过（`PARRY_BALL`、`pb_result=true`）；Apocalypse AI 完美拦网仅其原生触发，未改其行为；脚本拦网站对手冻结不受干扰。
- **BPB 0.2.0 联动**：沿用 `perfect_block_skill_prehook/_applied/_skill_triggers/_allow_jump/intercept_skill` 接口；实际 0.73.0 装 BPB 0.2.0：`[BetterPerfectBlock] active: legacy_golden_shield=true skill_triggers=true allow_jump=false`、教程 hints `mode=skill_only jump=空格 skill=R`、24站3/4 慢/正常 `pb_result=true`（pf7476→7812）通过。
- **慢动作/AI助跑/本地化/MobileControl**：`_v4_slow_*` 继续用 Engine.time_scale；0.73 实际 0.5x→正常新冲刺扣/提前起跳/二触早攻/空中横移阶梯过；AI 后排 runup/`dash_jump()` 不改教程脚本站（22真实3v3仍原生AI自然行为，脚本拦网站冻结）；0.73 本地化只改官方 UI/快捷语/卡片文本，本 mod 自有中文 HUD/config/卡片加载、星保存正常；MobileControl/输入动作名未变（recon 字节相同），官方处理器路径手机按键文案连续24-2/22/24站8等过。未改其他 mod。
- **实际 Steam 0.73.0 证据**：`v090_basic_0730` 22全过+`Tutor01_BasicOps_v9:1`（含种子非默认设置归一→恢复；is_block_pose/rule true）；`v090_new15_0730` 23新站10–15过+`Tutor02_BasicSkills_v9:1`；`v090_new24_0730` 站点5–8过+`Tutor03_Advanced_v9:1`；`v090_cont24_0730` 同球连续 `CONT24_SUCCESS same_ball=true h_seq=0->1->2 pick_type=0 pick_py=-59 atk_p=MainAtker atk_type=1 fx=673 fall_team=1 same_ball_final=true`（非默认设置归一/恢复）；`v090_bpb_tail_0730` BPB0.2.0+弹反完美拦网慢/正常；`v090_modes_0730` 8环境×265 raw `TOTAL_BANNED=0`；`v090_legacy_0730` 含_v8全部旧星 inert/24关24卡/无v9星；`v090_resume_0730` v9进度2→站3无星。恢复工程 `cybervolley0730`（Godot4.6 console headless，D隔离）`p0730_list`/`r0730_22seed3`/`r0730_adv_tail`/`r0730_cont24`过；0.73实际同源_v8构建亦测过旧23站1–9、新24站5–8、手机连续24-2、BPB/完美拦网，后改名v9重跑关键项。
- **未真机/边界**：无Android真机/APK安装；MobileControl为PC扩展子类绕自毁直接feed官方方法/ScreenTouch/Drag，不是实际屏幕命中；真机由用户用0.73.0 APK复测0.9.0。教学以临时默认规则规避新设置，不按后排规则重写各站；0.35x新站沿用0.8验证，0.73只复测0.5x；旧打手出界/看拦网变线/张臂轻碰未落地；24-1分段保留；24全站/23新站按seed分段验证。发布/备份/镜像结果见 `_tutorial_lab/upload_090*.log` 与本日志末尾记录。

## 0.8.0 — 2026-12-23（高手技巧补齐 · 24-2 摘拦网球同一颗连续物理）

- **版本/ID**：0.8.0，三关改 `_v8`；仍3新卡/24关，但 **22=7站、23=15站、24=8站**（22/24-1分段/23旧9站按用户第二条先保留）。旧 `_v7` 六文件从包/仓库/镜像退休，0.1–0.7 全部旧星 inert。
- **口径保持**：摘球＝用传球类动作做第一触；唯一摘球教学在24站2摘拦网球；张臂/拦网/弹反/挑球/一触直接攻非摘球；二传第二触传球非摘球；K=慢传、I=垫高。22/23零玩家摘球要求/教学/前置；23新增站也无dig_rpc/队友自动；24仅站2教摘球。
- **23 新站10–15**（前9站原样保留）：10 冲刺扣（真实 dash `dir.x>0.25`+atk，fx718；慢0.5 fx730→正常718）；11 助跑扣（起跳前真实位移354≥110+atk，fx669）；12 提前起跳（真实跳峰/击球高≤-142，正常 min_y=-174 fx675；0.5x -153 fx678→正常-174；0.35x -150 fx671→正常-174）；13 二触早攻（held hit_times=1，真实 atk 时 hit_times=2、atk_py≤-135，正常-163 fx671；0.5x -153 fx665→正常-163；0.35x -146 fx660→正常-163）；14 低球调整（held y=-150，真实 atk、击球时球高-151低球、fx566）；15 完整多轮保护（S张臂+左后场≤-700→中路[-520,-430]→右后场≥-300，逐轮位置&&is_defend，x=-251 defend=true；无球/无摘球）。开场十五站全过、进度x/15；`v080_new15`/`v080_slow_final` 0.5x全过/`v080_slow035` 0.35x→正常全过并 COMPLETE `Tutor02_BasicSkills_v8`+星；`v080_skills_old9` S1–S9过。
- **24-2 摘拦网球改同一颗连续物理**：不再两颗held分段/重喂。流程：队友 SubAtker 在 -120/-220 原生 `atk_rpc(Normal)` 打真实攻球（辅助起手）→真实对手 MainAtker 布景跳起张臂（`jump(1.4)`+上速）以真实 `Defend` 碰撞挡回本方场内（`CONT24_BLOCK same_ball=true blocker=MainAtker h_after_block=0`；colls Defend、last_blocker敌、belong2、球回本方上空）→玩家先按住跳跃蓄能，看到松跳提示松手，py<-50 时空中按 K（DefendDig 慢传）真实 `EV dig type=0 SecondAtker py=-59` = 同球空摘（hit_times 0→1、belong1，球弹高）→自动轮班 MainAtker，玩家追球蓄力起跳高点 J 真实 `EV atk type=1 p=MainAtker value=32818295` = 同球第二触调整攻（hit_times 1→2），过网落 `fx=673`、fall_team=1；`CONT24_SUCCESS same_ball=true h_seq=0->1->2 ... same_ball_final=true`。中间无 `_hold_ball`/重喂/重置球；同一 Ball 实例；初始攻球1→拦回重置0→空摘1→调整攻2。HUD/meta 去掉“分段”，写“按住跳跃蓄能，等队友攻球被拦回”→“跳起！松开跳跃，空中按 K 摘住拦回球。”→“调整攻：追球起跳，高点按 J 把球打回去。”。手机按键文案+官方MobileControl处理器路径 `v080_cont24_mobile`（is_jumping/run_action DefendDig/SoftAtk+MoveButton gui_input）py=-58 fx674 同样成功。**诚实边界：初始攻球与对手跳拦起手为教学布景辅助，不是AI自主拦网或玩家手动第一板；从拦网接触到调整攻落地为同球真实连续物理。24-1补扣仍分段（按用户保留）。**
- **24 新站5–8**：5 空中横移追球（真实jump_x=-330→atk_x=-204 air_dx126 atk_y=-281 fx611；慢0.5 air_dx114 fx612→正常 air_dx118 fx613）；6 落地再起（第一次落地→第二跳 regap_frames=1、jumps=2、atk after second、fx688）；7 下冲（jump true+真实 dash dir=(0,1)）；8 保护跳/拦网跳分用（保护跳 is_defend=false jump=true；拦网跳 is_defend=true jump=true；`SKILL_JUMP_ROLES protect_jump=true block_jump=true defend=true`）。`v080_new24_final`/`v080_slow24` 站5–8全过 `COMPLETE Tutor03_Advanced_v8`+星；`v080_mobile_jump` 手机文案+官方 is_jumping/run_action("Defend") 过站8+星。
- **慢动作阶梯**：新站23-10/12/13、24-5接入既有0.5x/0.35x→正常考核（慢前缀HUD、正常速度考核提示、Engine回1.0同判过、结束恢复）；`v080_slow_final`0.5x四站→正常全过+星；`v080_slow035`0.35x提前起跳/二触早攻→正常全过并完成15站+星；0.35x未单独跑空中横移/四站全集，0.5x全验。旧弹反/完美拦网阶梯与BPB保持：`v080_bpb_tail` BPB active legacy skill_triggers、慢/正常 `pb_result=true`。
- **多模式**：`_bt_touch_rules` 新增29+条新站提示/失败/手机/手柄映射（按键/箭头/手柄）；修正“拦网跳”按S张臂句式和“摇杆向左 退”空格；K统一慢传键；`v080_modes_final` 8环境×265 raw `TOTAL_BANNED=0`。锁定视角/摇杆/箭头手势/相机/续玩/旧星保持；`v080_legacy`含_v7旧星 inert/24关24卡/无v8星；`v080_resume` v8进度2→站3无星。
- **未落地（逐项如实，非漏报）**：打手出界（真实Defend碰撞 labs `exp_block_back` 网格：vx+1900被反射-38~-103、球弹回拦网方/本方，无碰手出界可控物理或独立判定，不做假站）；看拦网变线（仅单点拦网布景，无官方双人拦网站位/空档可重复接口，无法稳定读拦网位置变线，拒绝做简单J/U两线冒充）；张臂轻碰做球式假动作（张臂轻碰与接一/拦网同一种Defend被动碰撞，无独立事件，不能与张臂接一区分；保留Ctrl+J平快传假动作）；移动来球弹反/弹反→二触攻连招/连续版补扣未做（24-1按用户保留分段）。README §7/断言 §5记录实验证据、原因、替代。
- **实测范围/边界**：`v080_basic`/`v080_mobile22` 22全过+星；23 `v080_skills_old9`（站1–9）+`v080_new15`（站10–15完成+星）+慢阶梯过；24 `v080_adv_s1`（站1补扣）、`v080_cont24_final/mobile`（站2连续）、`v080_adv_tail/bpb_tail`（站3–4）、`v080_new24_final`/`v080_slow24`（站5–8完成+星）。**24全8站按seed分段验证，非一次单进程全程；23前9/后6也分段；不冒充单次整关录像**。无Android真机/APK；手机路径为PC扩展子类绕过自毁直接feed官方方法/gui_input，非真实屏幕命中；真机由用户复测0.8.0。23/24新站除24-2连续段外为脚本定点/held；真实AI随机、探针重试；0.35x未测真机帧率/性能/后台。
- **文件/发布**：仍12文件；备份 `_archive/BetterTutorial_0.7.0_20261223/`保留；0.8.0备份/zip/SHA/上传/镜像结果见 `_tutorial_lab/upload_080*.log` 与本日志末尾补记。

## 0.7.0 — 2026-12-23（张臂接一；23 九站零摘球；24 唯一摘拦网球）

- **版本/ID**：0.7.0，三关改 `_v7`（仍3张新卡/24关；22=7站、23=**9站**、24=4站）；旧 `_v6` 六文件从包/仓库/镜像退休，0.1–0.6 全部旧星 inert。
- **术语定稿**：摘球＝用传球类动作做第一触（地面摘＝地面第一触传球；空摘＝空中第一触传球）；张臂（Defend 被动碰球）、拦网、弹反、挑球、一触直接攻不是摘球；二传＝第二触传球不是摘球。摘球只作反拦网技术，唯一摘球教学在 24 站2「摘拦网球（反拦网）」。K=`DefendDig`=慢传；I=`AtkDig`=垫高；不再把 K 写垫高/垫球。
- **0.6 误点清理**：删除旧 22-4“接发：按 K 把球垫高/轮班一传”+玩家二传轮班；删除旧 22-6“第一拍：按 K 把球垫高/轮班一传”；删除旧触控规则“接发/按K …→右侧向上长滑/上方传球键/垫高键”；23 原站10“配合三球”（第一球 S 后隐藏队友自动 dig_rpc；第二球“你的球：按 K 垫高。”玩家地面摘；第三球“保护救球：按 K 垫起。”玩家救球）**整站取消**：`_v4_skill_coop_multi` 实现/触控规则/提示全部删除，23 进度改 n/9、开场“九站全过”，S9 假动作后直接通关，无 S10。23 挑球/假动作失败提示改“不用慢传键”；K 的手柄映射改“慢传键”。旧 `_v3_adv_air_adjust` 空摘函数移除（保留 `_v4_adv_air_adjust` 改造为摘拦网球）。
- **22 接发改张臂接一**：`_v7_receive_arm_real`：真实 3v3；对手 AI 发球（static_team=team2;next_round）；人类 cur=MainAtker（主攻接应位）按 S/官方 Defend 张臂 `is_defend=true`，来球真实撞 `Defend` 碰撞体（`coll_log`含 `Defend.player==cur`）弹起即接一；之后才唤醒真实 AI 队友二传/后续进攻；无玩家 K/上滑/传球键，无二传轮班。`ARM_RECEIVE arm_on=true got=true hit=Defend is_defend=true c_collisions=2`、`ARM_RECEIVE_TEAM_FOLLOW followed=true`。站6 `_v7_three_touch_arm`：同一张臂接一做第一触→真实 AI 队友二传+第三拍进攻过网→真实对手防守；`ARM_THREE hit=Defend touches_by_team_mates=2 own_attacked=true crossed=true last=SubAtker/atk2`。站3 真实发球回合/站5 真实对手跳扣拦网/站7问答满编保留。HUD：站4“站4 张臂接一｜主攻张臂接一｜队友自动二传/攻”；“张臂接一：按 S 张开双臂。”→手机按键“点轮盘下键张开双臂。”/箭头“右侧向下滑张开双臂。”/手柄“按防守键张开双臂。”；张臂后“张开双臂，接住来球。”；✓“张臂接一”“队友接应”；失败“先按 S 张开双臂。”“张开双臂，迎住来球。”。
- **23 最终 9 站零摘球**：1 发球落点；2 扣球两条线；3 探头·一触攻（直接攻不是摘球）；4 二触攻；5 高球上冲攻；6 跳传（空中 K=慢传，第二触 hit_times=1，py<-50）；7 背传（Ctrl+K/官方替代，第二触）；8 挑球（Ctrl+U，非摘球）；9 假动作·平快传（Ctrl+J，第三触/处理，非摘球）。玩家无摘球要求；无队友自动 dig_rpc。`v070_terminology_audit.txt` L23 53条 raw 命中摘/接发/一传/救/垫=0。`v070_skills` 九站全过 `COMPLETE level=Tutor02_BasicSkills_v7`+`{"Tutor02_BasicSkills_v7":1}`。
- **24 唯一摘球课“摘拦网球（反拦网）”**：原站2 空摘调整攻改名/改造；HUD meta“站2 摘拦网球（反拦网）｜第一下：跳起，空中按 K 摘住”；prompt“摘拦网球：对方拦回来的球，跳起按 K 摘住。”；✓“摘住拦回球”；meta“第二下：再跳按 J 调整攻（分段）”；prompt“调整攻：再跳，高点按 J 把球打回去。”；✓“摘拦网球调整攻成功”。来源＝对方拦回我方攻球；第一触用 K/慢传做空摘（held 对方归属 hit_times=0 enemy shooter，真实 dig type=0 py<-50）；第二触 held hit_times=1 真实 J 调整攻过网入界。**诚实边界：两段脚本分段喂球，不是同一颗球连续物理**。站1 补扣 meta 改“补扣（拦回直接攻）”对照（第一触直接 J 攻，非摘球；脚本分段喂回）；弹反/完美拦网不教其它摘球。`v070_adv`：`AIR_PICK_FIRST type=0 py=-68`、S2 air done、`SHOT type=1 x=664`、慢0.5 pf5006→正常1.0 pf5338、`COMPLETE level=Tutor03_Advanced_v7`+星；`v070_bpb_adv2` BPB active 慢/正常 pf5534→5870、COMPLETE+星。
- **多模式**：`v070_modes` 8环境×185 raw `TOTAL_BANNED=0`；张臂 PC S／手机按键轮盘下键／手机箭头右侧向下滑／手柄防守键；摘拦网球仅24：PC 空中 K／按键上方传球键／箭头上长滑／手柄慢传键；PC 自由/辅助只改攻击瞄准，不改张臂；K 的手柄/失败提示慢传键，“垫高”只用于 I 的替代说明；旧“接发按K→上滑/传球键”映射已删。
- **实测**：`v070_basic` PC真实输入 22七站全过（站3两次有效发球回合；站4/6张臂真碰撞；站5真拦网；站7问答）`COMPLETE`+`_v7:1`；`v070_mobile_real` 手机按键文案+官方MobileControl路径（MoveButton gui_input、run_action("Defend")、is_jumping、HUD按钮pressed）站4张臂/队 follow、站5拦网、站6三拍、站7问答全过 `COMPLETE`+`_v7:1`；`v070_skills`、`v070_adv`、`v070_bpb_adv2` COMPLETE+各 `_v7:1`；`v070_modes`、`v070_legacy`（含_v6旧星 inert/24卡/无_v7星）、`v070_resume`过；0脚本错误。真实窗口截图1920×1200：`v070_real22_arm_receive_ready/hit/follow.png`、`v070_adv_pick_blocked_prompt/caught.png`。
- **未真机/边界**：无Android真机/APK；MobileControl为Windows子类绕过自毁直接feed官方方法/gui_input，非真实屏幕命中；用户真机复测0.7.0为准。真实AI随机：手机路径站4张臂曾一次未撞重试后成功、站6多次rally凑足三拍；PC路径一次过。23/24仍脚本定点/分段，24-2摘拦网球与补扣均非连续真实拦回物理，HUD标分段；23未改真实3v3；0.4未落地高阶补齐暂缓；官方原关卡/存档未改。

## 0.6.0 — 2026-12-23（22 基础操作真实 3v3 配合重做）

- **版本/ID**：0.6.0，三关改 `_v6` ID（仍3张新卡/24关）；旧 `_v5` 六文件从包/仓库/镜像退休，0.1–0.5 全部旧星 inert。
- **原版核对（真实0.72.10隔离+源码）**：index0 `发球教程`开局仅己方2人(发球cur+MainAtker AI)、无对手、缩场120，只教发球；index1 `进攻教程`先买SubAtker再 `static_team=team2;next_round` 真实对手发球→真实AI队友接一传→切玩家副攻二传→切攻手进攻；index2 初见（首个正式闯关关，fresh 2v2）4人全可见、state AI/cur Player、physics/AI 全开真实对打；index20 新手教程冻结对手 State.Empty+悬停定点球仅单触练习。0.5 只参考了后者、未恢复真实对手/队友。
- **0.5 为何仍单人**：`_prepare_session` 把对手隐藏停到x≥3600，己方队友禁AI并由 `_bench_except` 搬走；各站 `_park_enemies/_bench_except/_ball_stash` 清场+定点击球，0.5 只改角色标签/自动dig，没恢复真实对局。
- **22 重做（满编玩家+2真实队友+3对手）**：新增 `_real22_wait_serve/_real22_enable_everyone/_real22_make_visible_roster/_real22_rally_start/_real22_set_teammates_ai`、碰撞 `coll_log`；不再 park/hide/Empty。站1/2 `SecondAtker` 移动/双击冲刺/蓄力跳/上冲，另5人可见列阵；站3 `SecondAtker` 真实发球2次+真实后退回位，击球即唤醒全部AI：对手真实接发/组织/回球、队友AI补位/接应，整回合真实打完；站4轮班：一传 cur SubAtker 只K接发→开AI队友接应/二传/攻(`REAL_RECV first_touch=true teammates_followed=true`)；二传切 SecondAtker，真实对手发球→AI队友真实一传→人类K第二触→AI队友真实第三触进攻(`REAL_SET second_touch=true teammate_third_touch=true`)；站5 cur SubAtker 真实S张臂+蓄力跳，对手 MainAtker 网前跳起原生 `atk_rpc(Normal)` 真实扣球，AI队友/另两对手先列阵、扣球出球2帧后唤醒保护/跟进；真实碰撞 `REAL_BLOCK blocked=true is_block=true c_collisions=1`、队友真实覆盖 `teammates_covered=true`；站6 cur SubAtker 只做第一拍真实一传，AI队友真实第二拍传球+第三拍进攻过网、AI对手防守尝试回球；仅1次后续触/被挡回不算，须 `own_attacked && crossed && touches_by_team_mates>=2`；站7规则问答仍6人列阵在场、按钮作答。站1/2/7及扣球前为官方式可见待机站位，不是隐藏/空场。
- **保留**：0.5 锁定视角跟锁/关闭/离站交还、官方 MobileControl 摇杆两段移动/双击冲刺/箭头手势、动态键位/手机多模式文案（raw 221句 `v060_modes` 8环境 `TOTAL_BANNED=0`）、相机修复、BPB兼容、慢动作阶梯、进度续玩。
- **实测**：`v060_basic_final` PC真实输入 22七站全过 `COMPLETE`+`Tutor01_BasicOps_v6:1`（真实发球回合、一传/二传轮班、真实拦网、三拍AI配合）；`v060_mobile_real2` 手机按键文案+官方MobileControl处理器路径（MoveButton gui_input/`run_action("DefendDig"/"Defend")`/`is_jumping`）站4一传/二传、站5拦网、站6三拍、站7按钮问答全过 `COMPLETE`+星；`v060_mob_s1` 官方摇杆左右+双击冲刺进站2；`v060_mob_s7` 箭头左上长滑背传过站；`v060_skills`、`v060_adv`（24慢0.5 pb_result=true pf5458→正常1.0 pf5790→COMPLETE+星）回归通过；`v060_legacy` 含_v5全旧键24关24卡无_v6星；`v060_resume` 预置v6进度2→站3无星。真实窗口截图 `v060_real22_station1_full_3v3.png`（6人列阵）、`v060_real22_serve_rally_a/b.png`（发球后真实6人回合/球轨迹）、`v060_real22_block_swing/block_contact.png`（真实对手跳扣/玩家腾空拦网/队友防守/✓普通拦网）。0脚本错误。
- **未真机/未做**：无Android真机/APK；MobileControl为PC子类绕过自毁并直接feed官方方法/gui_input，非真实屏幕命中；用户真机0.6.0复测为准。真实AI回合有随机性（站4自动探针13次发球才完成二传、站3部分发球需重试，均真实对抗无假判）。23/24仍脚本单触教学；0.4未落地高阶技巧补齐按用户指示继续暂缓；未修改官方原关卡/玩家存档。

## 0.5.0 — 2026-12-23（安卓真机可用性修复版）

- **版本/ID**：升至 0.5.0；三关改新 ID `Tutor01_BasicOps_v5 / Tutor02_BasicSkills_v5 / Tutor03_Advanced_v5`（仍7/10/4站、3张新卡、总24关）；旧 `_v4` 六文件从包/仓库/镜像移除（RETIRED），0.1–0.4 全部旧星键留档 inert；预置含 `_v4` 全旧键仍24关/24卡/存档原样/无 `_v5` 星。
- **修「锁定视角」无效**：根因＝教程强制 `Game.camera.is_manual=true`，而官方 `Camera.unit` setter 在 manual 时直接 return；官方 `GameCanvs.FirstPerson` 按钮虽切成 true，`unit=cur_player` 被忽略，相机不动。修复：`_v4_camera_target/_process` 每帧读官方 `GameCanvs.FirstPerson`，开启则 manual 目标跟当前 `Game.cur_player.global_position`（保留可读 zoom），关闭回全景；离站 `_v4_camera_end` 若 FirstPerson 仍开则把 `cam.unit` 交还官方跟随。HUD panel/vb 显式 IGNORE，慢动作标签仅激活站可点并收缩宽度。实测真实 MobileControl `ButtonBox/FirstPerson`：开→target=player、cam_center 跟到球员；关→回(-245,-195)；开锁定后释放教程→cam_manual=false、cam_unit=player、parent=球员、time_scale=1。
- **修摇杆/触控检测**：全量审计无键盘轮询判定（仅 F8/1/2 键有键盘入口，另有可点按钮）；根因是站1单原点±40阈值/无分步反馈，站2蓄力跳后 `await flash(0.7s)` 阻塞空冲提示与监听吃掉空中窗口，且未说明双击摇杆上半部；HUD 触控拦截风险收窄。修复：站1两段式提示“先向左：A。/再向右：D。”（手机“先向左/再向右推摇杆。”），各从当前点测 `dx±28` 或速度/方向；冲刺只认本球员真实 `on_player_dash`；站2蓄力跳成功立即切“空中…”提示并监听，不阻塞；阈值 `dash.dir.y<-0.05`；按钮/箭头/自动上冲提示保持。真实 MobileControl 官方处理器实测：`v050_mob_s1` 摇杆左(-430→-717)→右(→-23)→双击上半部冲刺→进入站2；`v050_mob_s7` 箭头左上长滑→真实 `EV dig typ0`→背传过站进挑球。限制：Windows 无 Android，MobileControl 在 PC 自毁，测试用 `extends MobileControl` 子类绕过自毁守卫后直接 emit 官方 `gui_input`（完整官方 handler→Input→Game→Player→物理链），不是真实屏幕命中/真机多点触控；需用户在真机 0.5.0 复测。
- **修“一个人做不到”多人角色**：对照官方 `发球教程`（单人合法发球/真实事件）、`新手教程`（冻结对手 State.Empty + 单触定点喂球）、`进攻教程`（真实队友 AI + 不同球员轮班二传/进攻）。修复：22-4 一传 `own[0]` 与二传 `own[1]` 分属不同球员并标注“轮班：一传/二传”；22-6 三拍本已用 `own[0]/[1]/[2]` 三人，现明示“轮班：一传/二传/攻手”；22-5 标注“角色：拦网手”（单人拦网合法）；23-4 标注“轮班：攻手”；23-10 配合三球第一球玩家只 S 不抢，队友改用原生 `dig_rpc(Defend)` 自动接起（真实 `EV dig`，不再让玩家操作队友 K），后两球仍由玩家接/后退保护；24-2 标注“轮班：二传空摘/主攻调整攻（分段）”。不为不可能单人连触设计假判定；补扣/空摘仍为脚本/分段近似并保留明示。
- **范围说明**：按用户“先停下补技巧，优先修核心 blocker”，0.4 未落地的高阶技巧补齐（打手出界/看拦网变线/冲刺扣/提前起跳/助跑/二触早攻/张臂轻碰/真实拦回补扣/同球空摘/低球调整等）暂缓，不在 0.5.0 冒充；待本轮真机确认后继续。
- **回归**：PC 真实 0.72.10 `v050_basic`、`v050_final_skills`、`v050_slow_native`、`v050_bpb`、`v050_bpb_allowjump` 全过并写 `_v5:1`；`v050_legacy`、`v050_resume`、`v050_env`、`v050_modes`（8环境×最新raw，TOTAL_BANNED=0）、`v040_slow_modes`（0.35x持久/失焦/原生暂停/释放1.0）通过；真实 MobileControl 处理器 `v050_mobile_lab`/`v050_mob_s1`/`v050_mob_s7` 通过；0.5 最终2388×1080截图2张干净；无 SCRIPT/Parse ERROR。**未真机验收**：用户 Android 实测反馈为准。

## 0.4.0 — 2026-12-23

- **仍只 3 张新卡 22/23/24，新关卡 ID `_v4`**：`Tutor01_BasicOps_v4`（7站）、`Tutor02_BasicSkills_v4`（10站）、`Tutor03_Advanced_v4`（4站）；旧 `_v3`/0.2/0.1 文件全部移除不注册，旧星键留档 inert（预置全旧键仍24关/24卡、存档原样、不写新星）。全站通过才写 `_v4:1`；站点完成数写 mod 私有 `user://BetterTutorial_progress.json` 可续玩，通关清空，非官方存档。
- **完整技巧补齐（已落地部分，未落地见 README §6 不冒充）**：
  - 22 站3 发球与回位改为连续 **2 次**真实发球+击球后按住后退真实位移>55px 才计数；规则四问新增可点「对」「错」按钮（PC 1/2 仍可）。
  - 23 增至 **10 站**：新增 跳传（空中 K，真实 Dig、py<-50）、背传（Ctrl+K 反向 Dig dx<-8；触屏按键模式无取消键→明确替代快传键并判真实 PassBall）、挑球（Ctrl+U HighUnPass type4、真实上升；按键辅助摇杆直上/箭头两段拖；按键自由→替代垫高键起高球）、假动作·平快传（Ctrl+J HighPass type3、真实前向；按键辅助斜拖/箭头两段拖；按键自由→替代快传键）、配合三球升级为队友让开→队友接→自己接→真实后退保护救球；保留原有前5站。
  - 24 空摘第一触改为真实对方来球（`hit_times=0, team2, enemy shooter`）+第二触调整攻分段；补扣 meta/反馈明示“脚本喂回”；弹反/完美拦网 BPB三态保留。
- **相机 P0 修复**：切到新地图 `BaseMap2/Camera` 并 manual、固定世界画框按视口逻辑尺寸算 zoom（0.34~0.80），不再被停用陪练/球 stash 拉塌自动 zoom；退出恢复旧相机。真实窗口实测 2388×1080、2.21:1 1592×720、1920×1080 清晰；证据 `v4cam_*` 新图。
- **慢动作教学脚手架（24 弹反+完美拦网）**：默认 0.5x；F8/点 HUD 标签循环 0.5→0.35→1.0(关)→0.5，`BetterTutorial_slowmo.json` 持久化；慢动作成功只进“正常速度考核 1.0x”，必须在 1.0x 成功才过站；HUD 徽标明确；`Game.time_scale` 官方管线同慢球/人/蓄力/窗口，原生0.25s窗口按游戏时间一致（0.5x到期31物理帧、0.35x到期43物理帧 vs 1.0x 16帧）；站间/退出/失焦/原生暂停后恢复/保持1.0；BPB默认技能R、allow_jump、无BPB三态慢动作+正常考核全过并写星；0.35x整站也全过（`v040_slow_035`）。调试修掉站3耐心上限固定150过程帧在慢速蓄力/起手时误判miss的bug，现耐心随倍率放大，判定仍只认原生事件/窗口；详见 README §2。
- **双端/多输入模式自动适配**：基于官方 `GameCanvs.is_mobile_app()`、`mobile_control.IsButtonControl`（按键触控/箭头滑动）、`SupportAtk`（辅助进攻/自由进攻）、`AutoUpDashOnJumpRelease`、PC `MouseNode.is_active_mode`（F2 自由出球，左键攻/右键传）与最近手柄输入；HUD 模式徽标+全部活动提示/反馈/元信息/BPB/规则/慢动作徽标动态渲染；PC 键名实时取 InputMap（自定义键测试通过）；手机按键/箭头与辅助/自由、手柄分别整句文案；矩阵8环境×205句无 PC 键字面残留；手机按键自由替代判定、自由方向 `is_custom` 落点验收；规则/慢动作可点控件。**限制**：本机无 Android 设备/模拟器/APK，Windows 构建 MobileControl 自释放；手机模式通过源码映射+强制模式矩阵/2388×1080 HUD截图验证，未真实触屏实机；详见 README §3/§7。
- 实测：PC 默认键鼠 22/23/24 全部 `COMPLETE`+各自 `_v4:1`、进度清空、0脚本错误；BPB默认R/allow_jump慢动作全过；F8/持久化/失焦/暂停/queue_free恢复1.0；旧档测试；封面/README/配置/策划/断言清单升0.4.0。

## 0.3.0 — 2026-12-23

- **按用户新三档口径重排三张新卡（仍只 3 张，22/23/24；旧两关/首页/旧 21 关不动）**，并改用全新关卡 ID 防止旧星误完成：
  - **22 基础操作 `Tutor01_BasicOps_v3`**（7 站）：移动与冲刺、蓄力跳与空中上冲、发球入界、接发与二传（K 地面垫高+K 高传）、张臂(S)与普通拦网、三拍过网（K→K→J，第三拍真实过网入界）、规则四问（三触/压线界内/同人连触/发完回位）。基础发球/接发/二传/J 扣球与普通拦网归此关。
  - **23 基础技巧 `Tutor02_BasicSkills_v3`**（6 站）：发球落点·深区（x>380）、扣球两条线（高点 J 深≥450/U 压前<600）、探头（一触直接 J 攻）、二触攻（二传自己第二触 J 攻）、高球·跳+W/Shift 上冲够高后 J 攻、不抢球（按 S 张臂让队友，队友 K 垫高）。
  - **24 进阶技巧 `Tutor03_Advanced_v3`**（4 站，仅游戏专属）：补扣（第一板 J→模拟被拦回→再跳 J 补扣）、空摘调整攻（跳起空中 K 空摘 py<-50→调整攻 J）、高速弹反（原生 value=5000000）、完美拦网（原生 pb_result=true；BPB 默认技能键 R/未装或回退 Jump 动态提示）。
- **游戏内文案改为短断言/动作指令**：HUD/成功失败反馈每屏一个核心指令、尽量≤20字；去掉原因、长解释、故事；完整论证移至 `三关教学关_策划稿.md` 与 `赛博排球理论教程.md`；新增 `mod_projects/BetterTutorial_教学断言清单.md` 逐站映射理论教程并标出待补论证项。保留轻量中文/安全失败/全站通过才 1★；没有假装实现未做的跳过/断点/多球金标。
- **存档迁移**：旧 0.2.0 的 `Tutor01_BasicOps/Tutor02_BasicSkills/Tutor03_Advanced` 与 0.1.x 的 `Tutor03_Control/Tutor04_Adapt/Tutor05_Clutch` 全部文件移除、不注册；旧星键留档 inert、不删除/不合并、不使新关自动完成；预置所有旧键的隔离测试仍 24 关/24 卡，新关只写 `_v3` 键。总关卡 24。
- **BetterPerfectBlock 兼容保留**：进入 24 时读 `perfect_block_skill_prehook` 已生效状态；未装/旧版或 BPB `allow_jump=true` 提示 Jump；BPB 默认（`skill_triggers=true, allow_jump=false`）提示“技能键 R 开完美拦网（不用改设置）”；不改 BPB/不代按；站4 只认原生结果。
- 版本/配置/README/封面/打包/仓库/镜像升至 0.3.0（12 文件）。真实 0.72.10 隔离实测：24 关/24 卡、新 ID 且旧键不生效；22七站、23六站、24四站全部真实输入完成并各写 1★；24 未装 BPB（Jump）、BPB 默认（原始 R 键）、BPB 开跳跃回退（Jump）均通过；无脚本错误。未落地项（23 挑球/跳传/背传/假动作/打手出界/变线/冲刺扣/提前起跳/完整保护，22 发后回位动作，24 连续物理版补扣/空摘/连招等）在 README/策划稿如实列明。

## 0.2.0 — 2026-12-23

- **按用户纠正，新增关卡由 5 张改为总共 3 张**：22 基础操作 `Tutor01_BasicOps`、23 基础技巧 `Tutor02_BasicSkills`、24 进阶技巧 `Tutor03_Advanced`（一张卡）。旧 `Tutor03_Control/Tutor04_Adapt/Tutor05_Clutch` 的独立 JSON/包装脚本移除，不再注册为关卡；总关卡 24（旧 21 + 新 3）。
- `Tutor03_Advanced` 三章六站（同一关内顺序流程，HUD 显示进度 n/6、章印闪示）：
  - 3-1 控点：站1 真实发球定点（深区 x≥320，实测 x=425/417）；站2 高点 J 打深（x=660）+ U 压前（x=403）。
  - 3-2 应变：站3 K 高传 + O 吊球（真实过网 x=155）；站4 定点高速训练球 J 弹反（`value=5000000`）。
  - 3-3 硬仗：站5 完美拦网（原生 `pb_result=true`）；站6 保护与续航·关键分（跑到后场后第一球 K、连续第二球 K；关键分为教学标签模拟）。
  - **全部六站通过才 `COMPLETE` 并写 `Tutor03_Advanced:1`（只此一次/最多 1★）**；中途章通过只闪示、不单独存档、不注册旧星卡。
- **BetterPerfectBlock 兼容保留**：进入进阶技巧时按 `perfect_block_skill_prehook` 组已生效状态给提示（默认 BPB 用技能键 R、不用改设置；未装/旧版或开跳跃回退用 Jump；两路均可用提示两者；两路都关给出明确阻断提示）。原生判定只认 `pb_result=true`；不代按、不改 BPB 配置。BPB 默认下用原始 R 键回归通过整关。
- **旧存档迁移**：旧 24/25/26 星键不再注册，不生成幽灵卡；旧键保留在存档中 inert（不删除、不改写、不自动合并为第 3 关星）。新关需本版三章六站全过才记 `Tutor03_Advanced:1`。旧两关/首页/其它旧关/旧存档键不动。
- 版本/配置/封面/README/压缩包/镜像/仓库升至 0.2.0（12 文件）；真实 0.72.10 隔离回归：列表 24、新三卡文字正确；三关分别通关写入各自星；进阶技巧 BT 单装 Jump 与 BT+BPB 默认 R 键六站全过，BPB 开跳跃回退也通过；旧键预置不产生幽灵卡；脚本错误 0。压缩边界见 README。

## 0.1.1 — 2026-12-22

- 兼容 BetterPerfectBlock 0.1.0：26 关「进阶·硬仗」的完美拦网提示改为运行时检测 BPB 生效设置（`_skill_triggers` / `_allow_jump`）与实际 `InputMap` 键名。
  - 未装 BPB / 旧版 / 开了跳跃回退：提示使用跳跃键（默认空格）。
  - 装 BPB 默认（仅技能键开窗）：提示使用技能键（默认 R，PC）；跳跃键只负责起跳；**无需先改 BPB 设置**，按 R 即可通关。
  - 同时允许跳跃与技能：提示两者皆可；玩家手动把两者都关闭（非默认）：明确提示到设置恢复一项或暂时停用 BPB，不再反复空按。
- 开场判定仍只认真实原生 `on_perfect_block_result(true)`；教程不代玩家按 Jump/Skill，不修改 BPB 文件/配置。旧版/BT 单装路径保留。
- 隔离 Steam 0.72.10 回归：BT 单装五关全通；BT+BPB 默认五关全通（26 关用真实 R 键事件经 BPB 开窗 `pb_result=true`、星落盘）；BPB 开启跳跃回退时 Jump 路径通；BPB 两路全关时提示正确。
- 版本/配置/封面/README/二进制包/镜像/仓库同步升至 0.1.1；其余四关玩法与压缩边界同 0.1.0。

## 0.1.0 — 2026-12-22

- 首个可玩精简版：在闯关模式末尾追加 5 张本地中文教学卡（index 21–25，列表第 22–26 张），不改旧两关/首页教程。
- `Tutor01_BasicOps` 基础操作：移动/冲刺/蓄力跳/真实发球。
- `Tutor02_BasicSkills` 基础技巧：分段喂球的三拍接力 K→K→J。
- `Tutor03_Control` 进阶·控点：J 平扣打深（≥450）、U 钉地板压前（<600）。
- `Tutor04_Adapt` 进阶·应变：K 高传、O 吊球、J 对定点高速训练球触发原生弹反。
- `Tutor05_Clutch` 进阶·硬仗：原生完美拦网（0.25s/−0.3/恢复/0.6s 锁）与后场保护 K。
- 教练 HUD（黑底金边，位于比分板下方）、自动中文卡片标签、每关 1★ 原生存档；隔离 Windows 0.72.10 实测五关可通、星可存。
- 已知边界：教学压缩为单次成功任务、无金标/跳过按钮/回放隔离/触屏专门适配，详见 README。
