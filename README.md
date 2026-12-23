# 三关教学营 BetterTutorial v0.5.0（安卓真机可用性修复版）

> 作者 CPY｜`mod_name` BetterTutorial｜Steam Windows 实测 **0.72.10** / Godot 4.6｜离线只中文｜仍只 **3 张新卡**（22 基础操作 / 23 基础技巧 / 24 进阶技巧）追加在旧 21 关后，共 24 张；旧两关/首页/旧 21 关不动。  
> **0.5.0 先修用户安卓真机反馈的三个核心 blocker；0.4 后原计划的“继续补未落地高阶技巧”按用户指示暂停，待真机可用性验证后再继续。**

## 0. 本次三个真机 blocker：根因、原版对照、修复、证据

### 0.1 “无法开启锁定视角”
- **根因（已定位）**：移动端右上官方 `ButtonBox/FirstPerson`（文字“锁定视角”）调用 `GameCanvs.FirstPerson = !FirstPerson`；setter 执行 `Game.camera.unit = Game.cur_player`。但 0.4 相机修复让教程相机 `cam.is_manual = true`，而官方 `Camera.unit` setter 第一行就是 `if is_manual: return`。所以按钮状态变了、相机却完全不动，用户看起来就是“无法开启锁定视角”。另外 HUD 的 `slow_label` 设了 `MOUSE_FILTER_STOP` 且默认占宽 840，虽然主要在顶部面板内，但存在拦截触控的风险。
- **原版对照**：`Scene/camera.gd` 的 `unit` 跟随 `cur_player` 受 `is_manual` 门控；官方 `TutorialSpotlight.lock_camera()` 也自己 `is_manual=true` 后每帧写 `manual_target_position`（发球教程锁定发球人）。即官方“锁定/跟随”本质是每帧把相机目标设为受控球员，而非依赖 `unit` setter。
- **修复**：`_v4_camera_target()` 每帧读 `GameCanvs.FirstPerson`：开启且 `Game.cur_player` 有效时目标位置＝该球员 `global_position`，仍用按视口算的清晰 zoom；`_process` 持续写入 manual local target 实现真实跟锁；关闭即回球场固定全景。`_v4_camera_end()` 恢复旧相机后若 `FirstPerson` 仍开，则把 `cam.unit` 交还官方跟随逻辑。HUD `panel/vb` 显式 `MOUSE_FILTER_IGNORE`；`slow_label` 改为收缩到文字宽度，仅慢动作站激活时可点，其余 IGNORE。
- **实测证据（`_tutorial_lab/v050_mobile_lab/game.out`，PC 上挂真实 MobileControl 控件处理器）**：
  - 按真实 `ButtonBox/FirstPerson` 按钮信号前 `state=false,target=(-245,-195)`；按后 `state=true,cam_manual=true,target=(-23.075,-20.075)=player`；用摇杆推动后 `LOCKED follow: cam_center=(-13.09,-20.08)` 跟到球员附近；再按关闭 `UNLOCK: state=false, cam_center=(-244.48,-194.60), target=(-245,-195)` 回全景。
  - 开启锁定状态直接释放教程：`AFTER LEAVE: state=true, cam_manual=false, cam_unit_is_player=true, cam_parent=SecondAtker, Engine.ts=1.0`——官方锁定在离开教程后仍有效，不被教程残留 manual 卡死。
  - 真实安卓触屏按钮仍需用户复测（本机无 Android 设备；Windows 版真实 MobileControl 会在 `_ready` 自毁，测试用同源 `extends MobileControl` 子类绕过 PC 自毁守卫，输入方法/信号/事件全是官方实现）。

### 0.2 “推动摇杆半天检测不到”
- **根因审计**：`tutorial_core.gd` 全量搜 `Input.is_action* / Input.get_axis / InputEventKey`：没有用键盘轮询做移动/击球判定（只有 F8 慢动作与 1/2 答案是键盘事件，触屏另有可点控件）。移动/回位本来就是 `global_position` 位移；击球是 `on_player_jump/dash/dig/atk/defend` 真实事件。真正的问题在 **时序/交互**：
  1. 旧站1要相对同一原点先 `dx<-40` 再 `dx>+40`，没有分步反馈；触屏用户不知道哪边已算、短推或先右后左容易困惑。
  2. 旧站2 蓄力跳成功后先 `await _flash(...,0.7秒)` 才切“空中上冲”提示并开始监听；手机玩家看到提示时人已快落地，空中窗口被白白吃掉。
  3. 旧提示“空中向上双击左侧摇杆”没说明要双击摇杆**上半部**；实际官方 `MoveButton` 双击方向＝触点相对摇杆中心向量，点中间只有水平分量，不算上冲。
  4. 网络/真机日志未回传，无法证明是触控拦截还是窗口错过；本轮把所有可能拦触控的 HUD 控件收窄（见 0.1），并让判定更宽容、反馈更即时。
- **官方对照**：`新手教程.gd::_step_move` 用 `player.global_position.x - start_x` 的 ±40 位置阈值；`on_player_dash/on_player_jump` 等真实信号；`发球教程.gd` 同样只等 `on_player_move/on_player_dash/on_player_jump` 与真实回合，不读键盘码。我们沿用同一思路并把分步/时序做得更适合触屏。
- **修复**：站1拆成两段短断言：“先向左：A。”→手机“先向左推摇杆。”，检测 `dx<-28` 或（速度<-35 且 `move_dir<0`）→“✓ 向左”→“再向右：D。”→“再向右推摇杆。”，从当前位置重新量 `dx>+28` 或速度/方向→“✓ 向右”→再进冲刺等待；冲刺只认 `p.on_player_dash`（`_dash_seen(p)`）不再被别的对象事件误触发；触屏/按键/手柄各有整句适配。站2：蓄力跳成功立即切“空中…”提示并开始监听，不再 await 阻塞；上冲阈值任何 `dir.y < -0.05` 即算；支持真实 `dash`；提示补齐：按键自由/箭头为“空中向上双击左侧摇杆。”，按键触控为“摇杆向上推，点「冲刺」。”，自动上冲设置开启时显示“松开跳跃即可上冲。”。慢动作站仍共用官方 `Game.time_scale` 管线。
- **实测证据（真实官方 MobileControl 控件处理器，`probe_mobile_station.gd`，强制移动环境仅用于让 PC 走移动文案，触控事件由真实 MobileControl 方法消费）**：
  - `v050_mob_s1`（Tutor01 正式站1，不 freeplay）：标题“手机·箭头滑动·辅助进攻”；初始提示“先向左推摇杆。”；在 `MoveButton.gui_input` 发真实 `InputEventScreenTouch/ScreenDrag`：`player=(-717,-20)`，`prompt=再向右推摇杆。`；向右推：`player=(-23,-20)`，`prompt=推住摇杆，双击摇杆冲刺。`；在官方 MoveButton 上半部双击：触发官方 `dash`，`prompt=按住右侧屏幕蓄力，松开跳。`、`meta=进度 2/7 ｜ 站2 蓄力跳与空中上冲`——站1由真实触控处理器驱动通过。
  - `v050_mob_s7`（Tutor02 预置进度6，从站7背传开始）：在真实 `ActionDragControl.gui_input` 发 `ScreenTouch+ScreenDrag` 向左上长滑→官方手势返回 `CancelDefendDig`→`Game._input`→`Player.input`→真实 `EV dig type=0 p=SecondAtker`；`next_prompt=挑球：跳起，先右下再拖右上松手。`、`back-set arrow mode pass=true`——官方箭头手势路径真实过站。
  - **未验证/边界**：本机无 Android 真机/模拟器，PC 的 viewport `push_input(ScreenTouch)`/`Input.parse_input_event(ScreenTouch)` 在 headless/window 未能把 ScreenTouch 路由到克隆控件（上两项测试是直接 emit 官方控件 `gui_input` 信号，走完整官方 handler→Input→Game→Player→球/事件链，但不是真实屏幕命中测试）。真实安卓触屏命中、长按摇杆、多点触控、真实手势时序需用户按新版复测；不能声称真机已过。若真机仍出现某站无法推进，请把该站 HUD 提示/元信息/是否换行截图或描述发回。

### 0.3 “接一传、二传、拦网怎么可能只有我一个人就能做到？”——多人角色的合法化
- **旧版问题**：0.4 把己方/对手都冻结成单点喂球；22-4 同一个 `own[0]` 先接一传再当二传，违反同人连触；配合三球第一球玩家按完 S 后还被切去操作队友按 K；三拍/空摘虽用了不同角色但 HUD 没说是轮班，看起来像一个人包办；没有说明拦网是单人合法角色动作。
- **原版对照**：`发球教程.gd` 只让玩家做发球人自己的合法动作（真实 `cur_player`、真实信号）；`新手教程.gd::_freeze_enemy` 把对手设为 `State.Empty`，单触练习用 `_hover_ball + _release_ball_on(player.on_player_atk)` 定点喂球，只等玩家自己这一拍真实事件；`进攻教程.gd` 用真实 3v3 队伍：先让真实 AI 队友接起对手发球，再切到副攻玩家做二传，再切到攻手进攻（`await Game.cur_player.on_player_dig` / `on_player_atk`，消息“现在队友接起来了一传”“请你切换…”），是**不同球员轮班，不是一个人连做多拍**。
- **修复（保持单触定点教学 + 明确轮班/自动助手，不把不可能任务留给玩家）**：
  - **22-4 接发与二传**：第一段玩家是 `own[0]`（副攻/自由人）只做一传 K 垫高；判定成功“✓ 一传垫起”。第二段控制切换到 `own[1]`（二传，不同球员）只做二传 K 传高；HUD meta 明示“轮班：一传 / 轮班：二传”，成功“✓ 二传传高”。不再让同一角色连续触球。
  - **22-6 三拍过网**：三拍分别由 `own[0]`、`own[1]`、`own[2]` 三个不同球员完成，meta 明示“轮班：一传 / 轮班：二传 / 轮班：攻手”；每拍仍是官方式定点单触，不要求玩家一人连触。
  - **22-5 张臂与普通拦网**：meta 明示“角色：拦网手”；单人张臂+起跳拦网是游戏合法单人动作（对手球为定点喂球），不需要该玩家同时接一传/二传。
  - **23-4 二触攻**：meta“轮班：攻手”——玩家只做第二触进攻，第一触是助手/队友已完成的前置。
  - **23-10 配合三球**：第一球用户只按 S 张臂表示“不抢”；之后**自动助手切换队友 `own[0]` 用原生 `dig_rpc(Defend)` 真正把球垫起**（真实 `EV dig type=0 p=SecondAtker`、真实球力/物理，HUD“队友自动接球。”→“✓ 队友自动接起”），不再让玩家操作队友按 K；第二球切回用户 K、第三球用户真实后退+K 保护。
  - **24-2 空摘调整攻**：meta 改“轮班：二传空摘 / 轮班：主攻调整攻（分段）”，明确是两个不同角色依次由玩家轮班操作（官方进攻教程同模式），不是同一人连续触球。
- **仍未做到的诚实边界**：本轮是“合法角色分工 + 真实单触事件 + 队友原生自动动作/官方式定点喂球”，并非每一站都改造成真实 3v3 AI 连续对拉；24-1 补扣的“被拦回”仍是站内明示的脚本喂回，24-2 仍是两段分段（不声称同一颗物理球），0.4 未落地的高阶技巧补齐暂缓。若用户要求全部站都改为真实 AI 队友/对手整回合，需要下一阶段按官方 `进攻教程` 的完整 3v3 流程逐站重做并做真机回归。

## 1. 三关站点（`_v5` 新 ID；仍 3 张新卡、24 总关卡）

旧 `_v4`、`_v3`、0.2.0、0.1.x 全部关卡文件/星键留档 inert、不注册；全站通过才写 `_v5:1`。`Tutor01_BasicOps_v5` 7 站、`Tutor02_BasicSkills_v5` 10 站、`Tutor03_Advanced_v5` 4 站。站点内容同 0.4 已落地范围（移动/冲刺/蓄力跳/空中上冲/两次发球+回位/接发二传轮班/张臂普通拦网/三拍轮班/规则四问；发球深区、J-U 两条线、探头、二触攻、高球上冲、跳传、背传、挑球、假动作平快传、配合三球；补扣脚本喂回、空摘调整攻真实对方第一触+第二触分段、高速弹反、完美拦网）。具体游戏内短句见 `mod_projects/BetterTutorial_教学断言清单.md` 0.4 增补表及 0.5 变更。

## 2. 保留的 0.4 能力（回归通过）

- **相机 P0**：新地图 `BaseMap2/Camera` manual 固定画框（中心 -245,-195；zoom=clamp(min(vp.x/2020,vp.y/700),0.34,0.8)）不被停用陪练/球 stash 拉塌；0.5 最终 2388×1080（逻辑1381×625，zoom0.683663）截图 `_tutorial_lab/shots/v4cam_22_station3_v050_pc22_2388.png`、`v4cam_Tutor03_Advanced_v5_v050_slow24_2388.png`（干净启动、慢动作 HUD 正常）。锁定视角修复见 §0.1。
- **慢动作阶梯（24 站3 弹反/站4 完美拦网）**：默认0.5x；F8/点 HUD 标签循环0.5→0.35→1.0(关)→0.5，`BetterTutorial_slowmo.json` 持久化；慢成功只进1.0x正常考核，1.0x真实成功才过站；站间/离站/失焦/原生暂停保持或恢复1.0；0.25s窗口按游戏时间（0.5x到期31物理帧、0.35x到期43物理帧、1.0x为16帧）。v5 回归 `v050_slow_native`（0.5x慢+1.0x正常 `value=5000000`、`pb_result=true`、`COMPLETE`+`Tutor03_Advanced_v5:1`）；`v050_bpb`（默认仅技能 R：慢 `pb_result=true pf=4339 Engine.ts=0.5`，正常 `pf=4667 Engine.ts=1.0`，`COMPLETE`+星）；`v050_bpb_allowjump`（Jump 慢 `pf=4881 .5`、正常 `pf=5213 1.0`，`COMPLETE`+星）；BPB配置未改。F8/失焦/暂停/释放 1.0 回归 `v040_slow_modes` 日志仍通过（0.35x 持久偏好读回、失焦转正常考核、queue_free Engine/Game=1.0）。0.35x整站/BPB 三态0.5x见 0.4 README 历史记录；v5 核心的慢动作代码未改坏，仅在其上做相机/HUD/站位改动。
- **BPB 兼容**：默认 skill_only 原始 R 过站；allow_jump Jump；两路都关阻断提示；默认/旧版/双开按原逻辑，不改 BPB、不代按。
- **进度续玩**：`user://BetterTutorial_progress.json`，`_v5` key；`v050_resume` 预置 `{"Tutor01_BasicOps_v5":2}` → 直接站3发球、meta 进度3/7、无星；通关清 `{}`；旧 `_v4` 进度不匹配自动忽略。
- **旧键/幽灵卡**：`v050_legacy` 预置 0.1.x+0.2+0.3 `_v3`+`_v4` 全部星键+旧发球教程：levels=24、cards_visible=24、三张 v5 卡文字正确、存档原样、无 `_v5` 星。`Tutor*_v4` 六文件已加入 `_btt_upload.py` RETIRED 并从包/仓库/镜像删除。
- **双端/多模式自动文案**：官方 `is_mobile_app/IsButtonControl/SupportAtk/AutoUpDashOnJumpRelease/MouseNode.is_active_mode`+最近手柄输入；`_bt_render` 覆盖所有活动句；`v050_modes` 8环境×最新 raw 全量断言 `TOTAL_BANNED=0`（无 PC 键名残留手机/手柄）；`v050_env` 真实 F2 自由出球切换标题/徽标、InputMap SoftAtk=Y 实测提示“Y 平扣…按 Y”；强制手机 HUD 文案仍可读（旧强制截图仅布局模拟，非真机验收；真机以 §0 修复为准）。
- **短断言**：游戏内仍只有动作/断言/轮班角色标签，无长解释；离线中文。

## 3. 真实测试汇总（PC 0.72.10 隔离 appdata）

- `v050_basic`：7站全过；发球回位 x=415/419 returned=true；一传→轮班二传；三拍轮班；`COMPLETE`+`Tutor01_BasicOps_v5:1`。
- `v050_final_skills`：10站全过；自动助手队友真实 `EV dig type=0 p=SecondAtker py=-20`；背传 dx=-16/vx=-30；挑球 type4 rise=1222；假动作 type3 dx=53/vx=83；`COMPLETE`+`Tutor02_BasicSkills_v5:1`。
- `v050_slow_native` / `v050_bpb` / `v050_bpb_allowjump`：24四站全过，详见 §2。
- `v050_legacy` / `v050_resume` / `v050_env` / `v050_modes`：旧键/续玩/动态适配/矩阵全过，无 SCRIPT/Parse ERROR。
- `v050_mobile_lab` / `v050_mob_s1` / `v050_mob_s7`：真实 MobileControl 处理器摇杆移动→双击冲刺站1通过、箭头左上长滑背传站7通过、锁定/解锁/退出相机状态正确，详见 §0。
- 以上最终运行无 SCRIPT/Parse ERROR；仅退出时引擎常规资源泄漏提示（非本mod脚本错误）。

## 4. 未验证 / 未做（如实）

- **未真机验收**：没有 Android 真机/模拟器/APK 可跑；用户真机反馈的摇杆/触控/锁定视角须在新版 0.5.0 上复测。PC 上无法把 `ScreenTouch` 通过真实屏幕命中路由到自毁的 MobileControl；我们用真实 MobileControl 官方处理器直接消费 `ScreenTouch/ScreenDrag` 并走完整 Input→Game→Player→物理/事件链，但**不是**真实安卓触屏/多点/长按压力测试；不声称 Android 已实测通过。强制模式截图/矩阵仍只是文案与布局模拟。
- **手机真实按键轮盘**：箭头模式摇杆/双击/左上滑背传已实处理器验证；按键触控轮盘按钮（抛球/蓄力跳/技能按钮/方向滑摇杆等）仍只有源码映射+强制文案矩阵，未真实控件事件全流程；`SupportAtk=false` 自由/替代按钮、手柄未实机。
- **多角色边界**：见 §0.3；没有把全部站改成真实 3v3 AI 连续回合；补扣/空摘调整攻仍是脚本/分段近似并明示。
- **未完技巧补齐（按用户指示暂停）**：打手出界、看拦网变线、冲刺扣、提前起跳、助跑、二触早攻、张臂轻碰做球式假动作、完整真实多轮保护、真实拦回物理补扣、同球连续空摘调整攻、低球调整/落地再起/空中横移/下冲/独立保护跳/拦网跳等 0.4 未落地项尚未实现，不在 0.5.0 冒充；待核心 blocker 真机确认后再继续。
- 真实暂停菜单/真实 OS 切后台仍是字段/通知模拟；真人试玩/完成率未做。

## 5. 文件与版本（12 文件）

```
BetterTutorial/config.json (0.5.0) / BetterTutorial.gd / cover.png / README.md / CHANGELOG.md
Level/Levels/Tutor01_BasicOps_v5.json / Tutor02_BasicSkills_v5.json / Tutor03_Advanced_v5.json
Level/Scripts/Tutor01_BasicOps_v5.gd / Tutor02_BasicSkills_v5.gd / Tutor03_Advanced_v5.gd / tutorial_core.gd
```
0.3.0 备份 `mods/_archive/BetterTutorial_0.3.0_20261223/`；0.4.0 原版备份 `mods/_archive/BetterTutorial_0.4.0_20261223/`（含原 v4 zip）；0.5.0 最终备份/zip/上架/镜像结果见 `CHANGELOG.md` 与 `_tutorial_lab/upload_050.log`。
