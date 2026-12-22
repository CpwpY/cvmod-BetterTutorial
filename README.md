# 三关教学营 BetterTutorial v0.4.0

> 完整技巧补齐 + 相机缩放修复 + 短窗口慢动作教学 + 双端/多输入模式自动文案。作者 CPY｜`mod_name` BetterTutorial｜实测 Steam Windows **0.72.10** / Godot 4.6｜离线、只中文、短断言 HUD。  
> 仍只 **3 张新卡**（22 基础操作 / 23 基础技巧 / 24 进阶技巧），追加在旧 21 关后共 24 张；旧两关/首页教程/旧 21 关不动。每关全站通过才写 1★（最多 +3★）。

## 1. 三关与全部站点（提示随平台/模式动态生成，不写死键名）

### 22 基础操作 `Tutor01_BasicOps_v4` —— 7 站，全过 1★
1. **移动与冲刺**：走左、走右、推摇杆/按键；按住方向+冲刺或双击左侧摇杆；冲刺位移≥55px。
2. **蓄力跳与空中上冲**：按住跳跃键/右侧屏幕/轮盘左键蓄力≥75% 松手；空中再 W+Shift / 摇杆向上+冲刺 / 向上双击摇杆；若开了官方“跳跃时自动上冲”，提示直接改为“松开跳跃会自动上冲”。判定真实 `on_player_jump`、起跳高度与 `on_player_dash` 方向向上。
3. **发球与回位（v0.4 加强）**：连续 **2 次**真实发球入界；每次击球后按住后退方向使真实位置相对击球点左移>55px；不靠传送凑数。
4. **接发与二传**：低球垫高（真实 Dig）→再传高。
5. **张臂与普通拦网**：真实 `Defend` 张臂→蓄力跳到高点用身体挡回（不按二跳/不开完美窗口）。
6. **三拍过网**：分段喂球 K 垫高→K 传高→蓄力跳 J 平扣，第三拍真实过网落对方界内。
7. **规则四问**：三触/压线界内/同人连触/发完回位；对/错。PC 按 1/2 **或**点/点触屏幕「对」「错」按钮；触屏/手柄只显示按钮。四题全对过站。

### 23 基础技巧 `Tutor02_BasicSkills_v4` —— 10 站，全过 1★
1. 发球落点·深区：真实发球 x∈(380,900]。
2. 扣球两条线：先 J 打深 x≥450；再 U 钉地板压前 x<600。实机落点 x≈651 与 x≈359。
3. 探头：一触 `hit_times=0` 高点 J/U 攻，落界内。
4. 二触攻：二传自己第二触 `hit_times=1` 跳起攻，落界内。
5. 高球·上冲够高：y=-380 高球，跳后上冲够高再攻过网落界内。
6. **跳传（新）**：第二触高球，跳起在空中按传球；要求真实 Dig、触发时 y<-50。实测 py≈-51/-68。
7. **背传（新）**：PC 按住取消+传球，真实 `on_player_dig is_cancel=true` 且球反向回飞 dx<-8（实测36帧 dx=-16、vx=-30）。触屏**按键模式无取消键**：给出并判定真实替代——点轮盘「快传」键前传（`DigType.PassBall`）；箭头模式用“右侧向左上长滑”→官方 `CancelDefendDig`。
8. **挑球（新）**：PC 按住取消+重击（`HighUnPass` type=4），真实高挑上升>100（实测 rise≈1222）。按键辅助=右侧摇杆向上直拖（`ActionControl.vec_get_atk_type` 向上→HighUnPass）；箭头模式=先向右下拖再拖向右上（先置官方 `is_hight_atk`，终态 DropBall/AtkDig→HeavyAtk+Cancel）；按键自由模式无法产生 typed HighUnPass，明确替代为点轮盘上方垫高键（真实 `AtkDig`）起高球，站内文案/判定同步为“替代高球”。
9. **假动作·平快传（新）**：PC 取消+轻击（`HighPass` type=3），球向前平快 dx>20 或 vx>100（实测 dx=+53、vx=+83）。按键辅助=右侧摇杆向右上斜拖（HighPass）；箭头模式=先右下再拖向正上方（终态 PassBall/DefendDig→SoftAtk+Cancel）；按键自由模式明确替代为点轮盘快传键（真实 `PassBall`）。只做平快传这一种；张臂轻碰做球未做。
10. **配合三球（升级）**：①队友的球：先张臂让开→队友真实传球；②你的球：你接起；③保护站位：真实后退到后场（x<-430）→保护救球。全部真实输入/位移/事件；仍脚本依次喂球，非活球多轮。

### 24 进阶技巧 `Tutor03_Advanced_v4` —— 4 站，全过 1★（仅游戏专属）
1. **补扣（脚本喂回，站内明示）**：第一板真实攻；脚本模拟“被拦回了！（脚本喂回）”再喂同一高球；第二板真实补扣落界内（实测 x≈659）。不是真实对手拦网回弹。
2. **空摘调整攻（v0.4 修正为真实第一触来球）**：第一触是**对方来球**（`belonging=对方, hit_times=0, shooter=对方`）高球，二传跳起空中 K 真实空摘（type=0、py≈-68）；再对 `hit_times=1` 调整高球跳起攻过网（实测 x≈664）。两段分段喂球，不是同一颗连续物理球。
3. **高速弹反**：定点高速训练球，蓄力跳高点攻；原生 `cur_atk_value=5000000`。**带慢动作教学→正常速度考核（见 §2）**。
4. **完美拦网（BPB 兼容）**：张臂自动就绪；未装/旧版/BPB 开跳跃回退→空中再按跳跃；BPB 0.1.0 默认→**空中按技能键开窗，不用改设置**；双开→两者皆可；两路都关（非默认）→明确阻断。只认原生 `on_perfect_block_result(true)`；不改 BPB/不代按。**带慢动作教学→正常速度考核（见 §2）**。

## 2. 慢动作教学（v0.4 新增；只给短窗口两站）

- **范围**：仅 24 站3 高速弹反、站4 完美拦网。其余站不强行慢放。默认 **0.5x**。
- **流程**：进入该站→HUD 顶部显示“慢动作 0.5x ｜ F8 切换”（手机为“慢动作 0.5x ｜ 点此切换”），先慢速反复看清来球/窗口；**慢动作成功只算练习通过**，闪“✓ 慢动作通过：进入正常速度考核”，立即自动切回 **1.0x**，提示改为“正常速度考核：…”（HUD “正常速度考核 1.0x”）。**必须在 1.0x 再做成功一次才过站/写星**。若在慢速阶段就中途按 F8 切到 1.0x（关闭慢放）或配置本关偏好=1.0，则直接进入正常速度考核；正常速度成功即过。验证阶段忽略 F8/点按，不能用慢动作混过验证。成功/失败反馈仍短断言。
- **调速/开关/持久化**：练习阶段按 **F8**（PC）或点/点触 HUD 慢动作标签循环 **0.5x → 0.35x → 1.0x（关闭）→ 0.5x**；偏好写 `user://BetterTutorial_slowmo.json`（`{"speed":0.5}` / `0.35` / `1.0`），下次进入 24 自动读；删除文件恢复默认 0.5x。进入验证后自动回 1.0x，不改变已保存偏好。非慢动作站 HUD 不显示慢动作标签；无 F8 行为。
- **引擎机制（真实 0.72.10）**：调用官方 `Game.time_scale` setter（`GameFlow._apply_time_scale`，原生 `Game.slowmo` 也走这条），同时驱动 `Engine.time_scale`、物理帧频率与游戏内 delta；球、球员、蓄力条、动画、输入缓冲、完美拦网窗口计时与弹反窗口全部按缩放后的游戏时间走，**0.25s 窗口/0.6s 垫球锁等规则仍按游戏时间计**，不修改游戏规则文件。教学自己的 `_sleep` 实时等待不受影响。原生 `Game.slowmo(0.3)` 在成功瞬间可能临时写 0.4/1.0，`_process` 持续把练习/验证目标校正回来；站间/离站恢复 1.0。
- **退出/暂停/后台/切站恢复**：每站结束 `_v4_slow_station_end()`、`_v4_common_finish()`、`_restore_flags()`、`_exit_tree()` 均把 `Game.time_scale` 置 1.0 并清目标、隐藏标签；验证阶段目标即 1.0。失焦/切后台 `NOTIFICATION_APPLICATION_FOCUS_OUT`：立即回 1.0、退出慢练习并转“正常速度考核”，回来后保持 1.0；原生暂停 `Game.is_stop=true` 由游戏置 0 冻结界面，`_process` 同时把慢练习转为正常考核，`is_stop=false` 后保持 1.0（不会重新自动慢放）。真实暂停菜单与真实 OS 失焦事件未人工点按，用 `Game.is_stop` 与直接调用通知验证（见 §5）。
- **实测（真实隔离 0.72.10；帧数 `Engine.get_physics_frames()`，慢时游戏时间=物理帧数×0.5）**：
  - 无 BPB 原生 `v040_slow_native_final`：站3 慢动作命中 `EV atk type=1 p=MainAtker value=5000000 Engine.ts=0.5`→自动 `SLOW_ENGINE target=1.0`→正常考核再次 `EV atk type=1 value=5000000 Engine.ts=1.0`→站4；站4 慢命中 `EV pb_result=true pf=7009 Engine.ts=0.5`→自动1.0→正常考核 `pb_result=true pf=7341 Engine.ts=1.0`→`COMPLETE`、写 `Tutor03_Advanced_v4:1`、进度清空；0 脚本错误。
  - **窗口时长一致性**：0.5x 失败到期 `pb_window=true pf=6618 → false pf=6649`＝31 物理帧（游戏时间 15.5 帧当量）；1.0x 失败到期 `pf=7035→7051`＝16 帧；均为原生 0.25s 窗口（约15–16个1.0x帧）。慢速成功时窗口被真实接触提前关闭（`pf=6992→7009`，`pb_result=true`），与正常接触成功（`pf=7331→7341`，`pb_result=true`）一致地只在有效窗口内触发；面板“开晚了/等球到手臂前”与慢速下实际开窗时机均按同一原生判定。
  - BPB 0.1.0 默认 `v040_slow_bpb`：`mode=skill_only`、提示“蓄力跳；空中按技能键 R 开完美拦网（不用改设置）”；原始 R 键慢命中 `EV pb_result=true pf=5943 Engine.ts=0.5`；自动正常考核 1.0x 再次 `pb_result=true pf=6279 Engine.ts=1.0`；`COMPLETE` + `Tutor03_Advanced_v4:1`；BPB 配置未改。
  - BPB `allow_jump_perfect_block=true` `v040_slow_bpb_allowjump`：`mode=both`；Jump 路径慢命中 `pb_result=true pf=5152 Engine.ts=0.5`；正常考核 `pb_result=true pf=5484 Engine.ts=1.0`；`COMPLETE`+星。
  - 倍率/持久化/恢复 `v040_slow_modes`：默认 0.5x 徽标“慢动作 0.5x ｜ F8 切换”；F8→`Engine.ts=0.35`、徽标“慢动作 0.35x”；再→1.0、徽标“正常速度 1.0x ｜ F8 慢动作”；再→0.5；再→0.35 写 `{"speed":0.35}`；保留 appdata 重启读到 0.35 并显示 0.35x。失焦通知→`Engine.ts=1.0/Game.ts=1.0`、徽标“正常速度考核 1.0x”、提示转正常考核；回焦保持1.0；`Game.is_stop=true`→原生 `Engine.ts=0.0`（游戏暂停冻结）；`is_stop=false`→`Engine.ts=1.0/Game.ts=1.0` 且仍为正常考核；`core.queue_free()`→`Engine.ts=1.0/Game.ts=1.0`、视口相机恢复旧相机有效对象。
  - **0.35x 整站实测 `v040_slow_035`**（原生无 BPB，默认偏好预置0.35）：站3 慢动作命中 `EV atk type=1 value=5000000 Engine.ts=0.35`→自动1.0→正常考核再次 value=5000000 Engine.ts=1.0→站4；站4 慢命中 `EV pb_result=true pf=6454 Engine.ts=0.35`→自动1.0→正常考核 `EV pb_result=true pf=6651 Engine.ts=1.0`→`COMPLETE`+`Tutor03_Advanced_v4:1`；0脚本错误。0.35x 窗口到期实测 `pf=6152→6195`＝43 物理帧≈0.25/(0.35/60)=42.9，规则仍0.25s游戏时间。调试中发现并修掉一个真实慢动作教学bug：站3 等待过程帧上限原150固定，0.35x下玩家蓄力跳+起手动画真实耗时变长会被耐心上限误判 `miss`；已把耐心预算随慢动作倍率缩放（`round(180/max(target,0.2))`），只延长等待，判定仍只认原生5000000事件和窗口。
  - **边界说明**：BPB 慢动作三态（默认R/allow_jump）在0.5x完整跑并过；0.35x完整跑的是原生(无BPB)站3+4+前两站。真实暂停菜单未人工点、未真实切后台 OS 事件（用原生字段/通知直测）；失败退出时 `_finish(false)` 先恢复 1.0，再进游戏原生 GameOver 模态（原生会把 time_scale 设 0 等待玩家；回主页由原生恢复1）；未在回放/联机中启用慢动作（教程不进入这些模式）。

## 3. 双端/多输入模式自动适配（v0.4 新增）

### 3.1 官方依据（真实源码/运行字段）
- **平台**：`GameCanvs.is_mobile_app()` 定义为 `OS.get_name() in ["Android","iOS"]`（`Game/GameCanvs.gd:270`）。官方 `发球教程.gd`/`进攻教程.gd` 用它切换 PC/移动文案与滚动提示；Windows 上为 false。
- **触屏控制方式**：`GameCanvs.mobile_control.IsButtonControl`（官方 SettingResolver 属性注册，设置项 UiButtonTouch“按键触控”，默认 false；`mobile_control.gd:359` 切 ActionButtonControl/ActionDragControl 可见）。官方教程用 `if GameCanvs.is_mobile_app(): if ...IsButtonControl` 在按键提示与滑动提示间切换（发球教程抛球/蓄力跳/击球、进攻教程防守/传球/击球）。
- **触屏瞄准辅助**：`mobile_control.SupportAtk`（官方属性，设置 UiAssistAttack“辅助进攻”，默认 true）。`atk_control.gd:50`：true 时滚轮摇杆拖拽方向→`vec_get_atk_type` 自动映射 Normal/Kill/HighPass/HighUnPass；false（UiFreeAtk/自由进攻）时 `atk_rpc(Normal, 方向)` 连续自由方向。`mobile_control.action()` 对非按键手势也有 `!SupportAtk` 分支。官方 `UiFreeAtk`/`UiFreeDig` 字面是自由进攻/自由传球；本 docs 沿用用户“自由出球”统称官方自由瞄准/自由进攻类模式。
- **自动上冲**：`mobile_control.AutoUpDashOnJumpRelease`（官方属性 UiAutoJumpDash），`mobile_control.gd:334` 空中松开跳跃且未拖太远时自动 `dash(0,-1)`。
- **动作事件映射**：`mobile_control.gd` `action_event_text_getter`/`action()`（右滑=SoftAtk；右下=HeavyAtk；向上长滑=DefendDig；向上中滑=PassBall；向下=Defend；向右下起拖使 `is_hight_atk=true` 后再拖向右上/正上→DropBall/AtkDig 或 PassBall/DefendDig，经 `action()` 映射为 HeavyAtk+Cancel=HighUnPass 或 SoftAtk+Cancel=HighPass；CancelDefendDig=左上长滑；ActionControl `vec_get_atk_type` 拖向角度分 Normal/Kill/HighPass/HighUnPass）；`atk_control.gd`/`mobile_action_button.gd` 提供实际按钮动作；`mouse_node.gd` F2 进入 is_active_mode，`project.godot` FreeAtk=鼠标左键、FreeDig=鼠标右键（native atk_rpc(Null,方向)/dig_rpc 自由角度）。
- **手柄**：`_input` 最近输入事件为 JoypadButton/JoypadMotion 时切“手柄”。官方 InputMap 有 joypad 映射，但本轮未实机用手柄打。
- **官方“会自动检测”核对**：官方教程确实用 `is_mobile_app()`+`IsButtonControl` 切平台/按键vs滑动；未见它按 `SupportAtk` 切教学文案（我们补上）；官方 `新手教程.gd` 的 `TutorialKeyPanel` 是 PC 键位卡（U/I/O/J/K/L），不负责 PC/手机双端；`tutorial_key_panel.gd` 不检测移动端。故我们基于上述官方运行字段/事件映射实现统一适配，不猜平台名、不写死 PC 键位。

### 3.2 检测与刷新（`tutorial_core.gd` `_bt_env`）
- 每次渲染/每次 `_process` 读实时状态：platform=mobile/PC；control=button（按键触控）或 arrow（箭头/滑动手势）；aim=assist（辅助进攻）或 free（自由进攻/出球）；auto_up；PC→`Game.map/MouseNode.is_active_mode`（F2 自由出球）；最近设备=gamepad。
- HUD 标题显示当前模式徽标（如“电脑键鼠·辅助进攻”“电脑·自由出球（左键攻/右键传）”“手机·按键·辅助进攻”“手机·箭头滑动·自由进攻”“手柄”）。每次 `_set_prompt/_set_meta/_flash` 经 `_bt_render`；`_process` 发现模式签名变化立即重渲标题、当前提示/元信息/反馈、慢动作徽标——不缓存开场平台。实测 PC F2 真实按键切换标题/徽标（`v040_env_dyn`）；InputMap 自定义 SoftAtk=Y 时提示立即渲染为“Y 平扣：蓄力跳，高点按 Y。”（同一日志）。
- **PC 键位全部动态取 InputMap 实际键名**（`_action_key_label` 已有），覆盖 A/D/W/S/空格/Shift/K/J/U/R/Ctrl 全部从 raw 占位替换；不写死显示名。PC F2 自由出球下 J/U/K 等键盘仍有效（`Player.input` 不受 F2 禁用），同时左键攻/右键传的自定义方向事件在适用站按 `is_custom` 真实落点/效果接受；HUD 徽标给自由出球操作提示。
- **触屏/手柄整句适配**：`_bt_touch_rules()` 对活动 22/23/24 全部中文 raw 句（205 条，含成功/失败/元信息/BPB 动态提示/规则题）按 [按键, 箭头滑动, 手柄] 三列整句或关键短语改写，末尾再兜底清除 PC 键名。`v040_modes` 对 8 种运行/强制状态逐条渲染 205 条断言：`TOTAL_BANNED=0`（无残留 A/D/W/S/K/J/U/R/空格/Shift/Ctrl/按J… 等 PC 字面）。静态矩阵输出 `_tutorial_lab/v4_modes_matrix.txt`。
- **测试钩子说明**：Windows 构建里 `MobileControl._ready` 在非 editor 且 `!is_mobile_app()` 时 `queue_free()`，而本机无 Android 设备/模拟器/APK，所以手机模式在 PC 自动检测永远 false。为验证文案/布局，自动化探针仅通过根节点 meta `BTUT_TEST_INPUT_ENV` 强制目标环境（生产环境从不设置，实际手机/PC 一律走官方字段）。这**不是**真实 Android 触屏运行；限制见 §5。

### 3.3 平台×模式文案矩阵（核心动作；整句由规则表生成）
| 操作 | PC 键鼠（动态键名；F2 自由出球同理） | 手机·按键辅助 | 手机·按键自由 | 手机·箭头/滑动辅助/自由 | 手柄（通用动作名） |
|---|---|---|---|---|---|
| 左/右走 | A / D（实际键名） | 推左侧摇杆 | 同左 | 推左侧摇杆 | 左摇杆左右 |
| 冲刺 | 方向+Shift | 推住摇杆点「冲刺」或双击移动键 | 同左 | 推住双击左侧摇杆 | 方向+冲刺键 |
| 蓄力跳 | 按住空格/跳跃键，松开跳 | 按住右侧轮盘左键蓄力，松开跳 | 同左 | 按住右侧屏幕蓄力，松开跳 | 按住跳跃键 |
| 空中上冲 | 空中 W+Shift（或自动上冲设置对应） | 摇杆向上+「冲刺」；若 AutoUpDashOnJumpRelease→松开自动上冲 | 同左 | 空中向上双击左侧摇杆；自动上冲设置→松开自动上冲 | 摇杆向上+冲刺键 |
| 抛球（发球节拍） | K | 轮盘上键 | 同左 | 向上长滑 | 抛球键 |
| 垫高/传球 K | K | 轮盘上方传球键 | 同左 | 右侧向上长滑 | 垫高键 |
| 张臂 S | S | 轮盘下键 | 同左 | 右侧向下滑 | 防守键 |
| 平扣 J / 深区 | J（鼠标左键自由方向可替） | 向右滑摇杆（辅助：Normal；自由：自定义方向） | 向右滑摇杆（自定义方向；判定按落点/效果） | 右侧向右滑（同上） | 轻击键 |
| 重击 U / 压前 | U（左键自由方向可替） | 向右下滑摇杆 | 同左（自定义方向按落点） | 右侧向右下滑 | 重击键 |
| 背传 | Ctrl+K | **替代**：快传键（真实 PassBall） | 替代：快传键 | 右侧向左上长滑（CancelDefendDig） | 取消+垫高键 |
| 挑球/高挑 | Ctrl+U | 摇杆向上直拖（HighUnPass） | **替代**：轮盘上方垫高键（AtkDig 起高球） | 先右下再拖右上松手（HeavyAtk+Cancel） | 取消+重击键 |
| 假动作平快传 | Ctrl+J | 摇杆向右上斜拖（HighPass） | **替代**：轮盘快传键（PassBall） | 先右下再拖正上松手（SoftAtk+Cancel） | 取消+轻击键 |
| 完美拦网开窗 | BPB 默认：技能键 R；未装/allow_jump：再按跳跃；双开皆可 | BPB 默认：点「技能」键；未装：空中再按一次跳跃键；双开两者 | 同按键辅助（技能按钮不受 SupportAtk 影响） | BPB 默认：右侧向左下滑（官方 Skill 手势）；未装：空中再点一下右侧屏幕；双开两者 | 技能键/跳跃键按 BPB 状态 |
| 规则题 对/错 | 1/2 或点 HUD「对」「错」 | 点 HUD「对」「错」 | 同左 | 同左 | 选 HUD「对」「错」 |
| 慢动作切换 | F8 或点 HUD 标签 | 点 HUD 慢动作标签（显示“慢动作 0.5x ｜ 点此切换”） | 同左 | 同左 | 同左 |

- **自由模式说明**：PC F2 与手机自由进攻下，普通 J/U 类站仍可按上表滑/拖方向出自由球，判定把 `is_custom=true` 的真实事件与落点纳入（normal/kill 目标站按其落点验收，不假装是 typed Kill）；挑球/假动作/背传在按键自由下无法出 typed Cancel 组合，已改为明确标注的替代真实动作/按钮并按其真实 Dig 结果判定，不混过原技巧。按键辅助下 HighPass/HighUnPass 用官方 ActionControl 拖动角度可出 typed 事件；箭头模式用官方手势取消/高拖语义。手机/手柄行由源码映射与强制模式矩阵验证，未 Android/手柄实机（见 §5）。
- 互斥/边界：手柄未验证具体 Joypad 键名图标，只给通用动作名；手机系统返回键/多指同时操作、自定义触控布局（MobileCustomPanel）不改文案物理位置名（“轮盘左键/右摇杆/右侧屏幕”随官方默认布局/可拖动位置，若用户把轮盘移到左边，文案方向词需自行对应；未读 Custom 坐标生成动态位置词）；多语言仅中文；触屏真实手势未实机。

## 4. v0.4.0 相机修复（P0，保留已验证）

- **根因**：`LevelManager.load_defalut_level()` 新建 `BaseMap2/Camera`，旧 `/root/BaseMap/Camera` 仍是 viewport 当前相机；同时原生 camera 自动 zoom 会把停在 ±5000 的陪练、3600+ 敌人、-4800 stash 球纳入跨度，zoom 塌到约 0.05，球场缩成细条，高分辨率/超宽屏更明显。
- **修复**：进入教学保存旧相机状态→对新地图 `Game.camera` `make_current()`→游戏自带手动取景 `is_manual=true`，按视口逻辑尺寸算固定世界画框（中心 x=-245,y=-195；zoom=clamp(min(视口宽/2020,视口高/700),0.34,0.80)），`_process` 维持 local target=world - parent.global_position；屏蔽自由相机输入；退出恢复旧相机状态/current。三关所有站统一手动取景，不随陪练/球 stash/站点切换变化，不改游戏 camera.gd。
- **实测真实窗口（PowerShell 独立窗口，D 盘隔离 appdata；图片 `_tutorial_lab/shots/`）**：
  - `v4cam_22_station3_pc22_2388.png`（v0.4 最终代码：窗口/视口 2388×1080，逻辑 1381×625，zoom 0.683663，`vcam=/root/BaseMap2/Camera manual`，发球站 HUD/标题“电脑键鼠·辅助进攻”/球/人/半场清晰，面板 890×154 不挡球）。
  - `v4cam_Tutor03_Advanced_v4_slow24_2388.png`（2388×1080，24站3 慢动作 0.5x，提示“慢动作：看准来球，高点按 J。”、慢动作徽标“慢动作 0.5x ｜ F8 切换”在面板内不挡相机；总标题 24 进阶技巧）。
  - `v4cam_22_station3_1592x720.png`（与 2388×1080 同为 2.211:1；逻辑1381×625，zoom 0.6837）、`v4cam_22_station3_1920x1080.png`（16:9，逻辑1111×625，zoom 0.55）、`v4cam_Tutor02_BasicSkills_v4_1592x720.png`、`v4cam_Tutor03_Advanced_v4_1592x720.png`（较早代码，文字未含模式徽标，相机取景相同）。
  - 强制触屏模式 HUD 布局（仅文案/模拟，PC 构建无真实触控按钮）：`v4cam_Tutor01_BasicOps_v4_mbtn22s3_2388.png`（强制手机按键辅助，发球句一行：上键抛球→轮盘左键蓄力跳→右推追球→右滑摇杆。）；`v4cam_Tutor03_Advanced_v4_marrslow24_2388.png`（强制手机箭头滑动自由进攻，慢动作提示“慢动作：看准来球，高点向右滑。”、徽标“慢动作 0.5x ｜ 点此切换”，全在面板内）。截图开局较早帧左上带“Mod 已加载”绿字/底部原生欢迎语，约7秒后消失；不是 HUD 遮挡。
  - 证据日志：`_tutorial_lab/win_pc22_2388/game.out`、`win_slow24_2388`、`win_marrslow24_2388`、`win_mbtn22_2388`；旧修复前 `vcam=/root/BaseMap/Camera` 诊断在 `camdiag2`/`cam4_*`。
- **未测**：Android 真机上屏宽/挖孔/安全区/真实触控按钮是否遮 HUD 或面板（本机无设备）；超 2.21:1（如 20:9 更宽）自动取景只由公式+2.21:1实测外推；实体超宽/多显示器 DPI/macOS/Linux/真机全屏；相机退出恢复未逐自定义值人工审。

## 5. 进度/存档/迁移

- 新 ID `Tutor01_BasicOps_v4 / Tutor02_BasicSkills_v4 / Tutor03_Advanced_v4`；旧 `_v3`、0.2.0、0.1.x 关卡文件全部从包/仓库移除（`_btt_upload.py` RETIRED 已加 v3 六文件），不注册。列表恒 24（旧21+新3）。
- 旧星键全部留档 inert；预置 0.1.x 三键+0.2.0 三键+0.3.0 `_v3` 三键+旧“发球教程”后 `v040_legacy_save`：24 关/24 卡、无幽灵卡、存档原样不改、无 `_v4` 星自动生成。只有 v4 全站通过才写 `_v4:1`。
- 进度续玩：`user://BetterTutorial_progress.json`（mod 私有）：完成每站写已完成站数；重进同一关从下一站继续，HUD “继续上次进度。”；全站通过写星经原生 `LevelManager.game_over(true,1)` 并清空进度文件为 `{}`。`v040_resume` 预置 `{"Tutor01_BasicOps_v4":2}` → 直接进入站3 发球提示、meta 进度3/7、成功0/2、LevelSaving 无星；最终三关全过运行后三个进度文件均 `{}`。官方存档不写站点进度；删除该文件可从头（不删星）。
- 临时试训用 `LevelManager.load_defalut_level()` 不写 PlayerSaving；未做回放隔离（原生可能录成回放）。

## 6. 已补/保留/仍无法或未做（逐项，不静默省略）

- **本轮新增**：22 发球后真实回位并要求两次；23 跳传、背传、挑球、假动作（平快传）、配合三球；24 空摘第一触改对方来球+第二触分段，补扣脚本喂回明示；`_v4` ID；进度持久化；相机 P0；慢动作教学两站；双端多模式自动文案/徽标/规则按钮/慢动作标签点按/替代判定。
- **保留**：22 移动冲刺/蓄力跳/空中上冲/发球入界/接发二传/张臂普通拦网/三拍/规则；23 发球深区/J-U两条线/探头/二触攻/高球上冲；24 弹反/完美拦网 BPB 三态。
- **仍无法/未做（逐条原因与替代）**：
  - 23 **打手出界**：需要真实拦网手碰撞并判定打手后出界；本教学无稳定可控对手主动拦网合练布景与打手判定输出，未造；不把普通出界当打手。**看拦网变线**：需要可复现不同拦网站位/AI协同；无可靠布景接口本轮未做；J/U 两条线是主动选线，不等同。
  - 23 **冲刺扣、提前起跳、助跑、二触早攻**：真实冲刺/助跑后动态击球时序不稳定、无独立“提前起跳/助跑”可用事件判定，未上站；不造假判定。慢动作 Priority 清单中这些未落地故未加慢动作，只覆盖已落地的弹反+完美拦网；未来若加会复用 `_v4_slow_station_*` 脚手架。
  - 23 **张臂轻碰做球式假动作**未做（只有 HighPass 平快传假动作）；**挑球**只看 HighUnPass/真替代，不覆盖救球/二传/发球多场景；**背传**只验证二传反手 K/替代快传；**跳传/背传/挑球/假动作**均喂球非实战连链。
  - 23 **完整保护体系**：配合三球已有不抢/该接/保护后退+救球，但脚本轮次喂球；无多轮体力压力、鱼跃/保护跳、完整轮转自动分配。
  - 低球不硬扣/调整过网、落地再起、空中横移追球、下冲、保护跳/拦网跳/跳传起跳独立时机等未做专项站。
  - 24 真实拦网物理版补扣、同一颗连续物理空摘调整攻、弹反→连招、移动来球弹反等未做/分段定点；站内明示。
  - 独立跳过/金标章印持久化、多语言、配音立绘、Android 专项触控布局/真机适配、回放隔离未做；手机真实运行未测（见 §7）。
  - 手机按键自由模式的背传/挑球/假动作已给明确替代，非原技巧等价；箭头模式复杂两段拖拽仅由官方事件代码推导+矩阵文案验证，未真机手势确认；PC F2 自由出球实际鼠标方向完整通关未自动探针验证（PC 默认键鼠三关全过，F2 仅真实切换模式/徽标/提示动态读取验证；键位在 F2 仍可用）。

## 7. 实测记录与未验证边界

- **PC 默认键鼠（真实 0.72.10 隔离 appdata，真实 action/key 输入）**：`v040_list` 24 关/24 卡；`v040_final_basic` 7站全过、两次发球回位 x=419/420 returned=true、三拍落点、四题；`COMPLETE`+`Tutor01_BasicOps_v4:1`；`v040_final_skills` 10站全过（发球x=418；J/U落点；探头；二触攻；高球上冲；跳传py≈-51/-68；背传dx=-16；挑球type4 rise=1222；假动作type3 dx=53/vx=83；配合三球）`COMPLETE`+星；`v040_slow_native_final` 24 四站慢动作→正常考核全过+星；三关进度文件均 `{}`；无脚本错误。
- **BPB**：`v040_slow_bpb`（默认仅技能 R）、`v040_slow_bpb_allowjump`（allow_jump Jump）均四站全过 `COMPLETE`+星；配置未改；原生结果 `pb_result=true` 在慢0.5x与正常1.0x均实际触发；实测日志见 §2。
- **模式/键位**：`v040_env_dyn` 真实 PC F2 切换→`MouseNode.is_active_mode=true`，标题由“电脑键鼠·辅助进攻”→“电脑·自由出球（左键攻/右键传）”，再 F2 返回；InputMap SoftAtk1 改 Y 后提示实时变“Y 平扣：蓄力跳，高点按 Y。”；`v040_modes` 8 环境×205句：`TOTAL_BANNED=0`，PC 默认提示与旧文案一致；强制手机按钮辅助/自由、箭头辅助/自由/自动上冲、PC 自由、手柄标题/提示/LIVE 重绘正确。`v040_slow_modes` 见 §2。
- **未实机/未验证（如实）**：无 Android 真机/模拟器/APK，PC 构建真实 `MobileControl` 自我释放；手机模式全部端到端触控操作、真实按键轮盘/手势两段拖拽、替代按钮、真实手机 16:9/2.21:1 截图（含触控按钮遮挡 HUD/相机）、Android 安全区均**未实机验证**；手机行是源码事件映射+强制模式 HUD 文案/布局截图（无触控按钮实体）。PC F2 鼠标自由方向完整通关、手柄、真实暂停菜单点击/真实切后台、真人试玩/完成率/用时统计未做；旧档仅证明旧键 inert 不自动映射，不承诺读取旧 0.3 进度；未 Android 打包上架。

## 8. 文件（12 个）

```
BetterTutorial/
  config.json / BetterTutorial.gd / cover.png / README.md / CHANGELOG.md
  Level/Levels/Tutor01_BasicOps_v4.json
  Level/Levels/Tutor02_BasicSkills_v4.json
  Level/Levels/Tutor03_Advanced_v4.json
  Level/Scripts/Tutor01_BasicOps_v4.gd
  Level/Scripts/Tutor02_BasicSkills_v4.gd
  Level/Scripts/Tutor03_Advanced_v4.gd
  Level/Scripts/tutorial_core.gd
```
`tutorial_core.gd` 保留旧未路由函数作对照；v4 只路由 `_v4_*`、新相机、慢动作、适配器。0.3.0 备份 `mods/_archive/BetterTutorial_0.3.0_20261223/`。测试探针与运行器在 `D:/dsh-data/cybervolley-collection/_tutorial_lab/`（不属于发布包）。
