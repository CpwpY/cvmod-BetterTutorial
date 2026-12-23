# 三关教学营 BetterTutorial v0.6.0（22 基础操作：真实 3v3 配合重做版）

> 作者 CPY｜Steam 0.72.10 实测｜离线只中文｜仍只 **3 张新卡**（22 基础操作 / 23 基础技巧 / 24 进阶技巧），总 24 关；旧两关/首页/旧 21 关不动。新 ID **`_v6`**，旧 0.1–0.5 星键全部留档 inert。

## 1. 用户反馈与 0.6.0 结论

用户安卓真机：**“基础操作的教学中，从发球之后，怎么还是只有我一个人？你看原版第1关，接一、接二、三触什么的都是我有队友、有对手进行配合的。”**  
0.5.0 只修了锁定视角/触控/轮班标签，**没有把 22 的球场从“单人+隐藏队友对手+脚本喂球”改成真实对局**；本轮 0.6.0 重做 22 的场上阵容与配合。

## 2. 原版第 1 关/相关教程实测核对（真实 0.72.10 隔离运行 + 源码）

| 原版关卡/脚本 | 实际场上人数/状态（fresh profile 实测） | 谁做什么、AI/脚本 |
|---|---|---|
| index0 `发球教程.gd`（发球教程） | team1：servicer `SecondAtker`(state Player) + `MainAtker`(state AI)；team2 **0 人**；双方 ground 缩到120；ball service | 只教发球人：移动、冲刺、上冲、蓄力跳、抛球、发球；脚本 `overlay.lock_camera` 锁发球人；不冻结 AI 但无对手可接；不是完整 3v3 对局 |
| index1 `进攻教程.gd`（进攻教程） | 初始 team1 SecondAtker(cur Player)+MainAtker(AI)，team2 0 人、can_score=false；脚本先让玩家买/拖 SubAtker，再 `static_team=team2`、`next_round()` 组织真实回合 | **真实队友/对手与换人**：等真实对手发球→真实队友接一传→玩家切到副攻做二传→切攻手进攻；用真实 `on_player_defend/dig/atk` 与 `ball.on_ball_falled` |
| index2 `初见`（首个正式闯关关） | team1：`SecondAtker`(cur,Player)+`MainAtker`(AI)；team2：`SecondAtker`(AI)+`MainAtker`(AI)；4 人全部 visible/physics on/ai_enabled=true；ground900；ball service | 真实发球后 AI 队友与 AI 对手真实移动/接发/组织/进攻/防守；不是定点幽灵喂球。fresh 档案是2v2，可扩充阵容 |
| index20 `新手教程.gd` | team1 SecondAtker(cur)+MainAtker(AI)；team2 两人 `state=Empty` 可见但冻结；ball.collision_mask=0 | 单人操作教学：`_hover_ball` 定点球让玩家做单个动作；`_freeze_enemy` 把对手设 Empty。这不是“真实对局配合”，0.5 误把它当全部依据 |
| `GameFlow/RoundManager/LevelManager` | `load_defalut_level` 载入默认3人队伍；`RoundManager.next_round/static_team` 控制真实发球/轮次；`Player.action_node.AI()` 给 state=AI 的球员真实跑位/击球 | 0.6 沿用这些官方接口：`static_team=team2 + next_round()` 驱动真实对手发球；state=AI+ai_enabled=true 的队友/对手由原生 AI 真实行动；玩家 cur 保持 state=Player |

**结论**：官方新手教程确有点位/冻结的单项练习，但真正“第1关/闯关对局”（`初见`）与 `进攻教程` 是真实队伍 AI 在场、有队友也有对手、通过真实发球/触球/切人轮班完成。用户要求 22 按这种真实对局做；并按用户明确口径配置满编 **玩家+2名真实队友+3名对手（3v3）**。

## 3. 为什么 0.5.0 “发球后还是只有我一个人”

- `_prepare_session()` 把 **enemy 全部 `visible=false; state=AI; set_physics_process(false)` 停到 x≈3600+**，己方除 cur 外 `action_node.ai_enabled=false`。
- 每个 22 站旧函数开头都 `_bench_except(p)` / `_park_enemies()` / `_ball_stash()`：队友被搬到 -5200-、对手被搬到 3800+并隐藏；球被 `_hold_ball` 定点在玩家身旁；`_activate(p)` 只激活一个人。
- 旧 22-3 发球 `_setup_real_serve` 同样先 `_park_enemies`+禁队友 AI，发完球立刻清场重发，对手从未接发；22-4..6 是同一/轮班角色对幽灵球做动作。0.5 只把角色标签写清楚、把配合首球队友做成隐藏自动 dig，**没有恢复场上真实队友/对手**，所以用户观感仍是空场单人。0.6 全部推翻重做。

## 4. 0.6.0 22 关逐站：谁在场、谁做什么

**共同规则**：每站开始 `_real22_wait_serve/_real22_make_visible_roster` 恢复 6 人可见/物理开启/正常球衣颜色；站位：己方 `SecondAtker`(-1125 或 -480)、`SubAtker`(-650/-300)、`MainAtker`(-350/-140)，对手 `SecondAtker`(230)、`SubAtker`(450)、`MainAtker`(670)。没有 `_park_enemies/_bench_except/_ball_stash`。AI 关闭时球员只是可见站位的“待机”，不是隐藏/Empty；需要配合时全部为原生 AI。相机固定全景同时容纳6人与球。

| 站 | 玩家（cur）实际做什么 | 场上队友（2名真实AI） | 场上对手（3名真实AI） | 判定/实测日志 |
|---|---|---|---|---|
| 1 移动与冲刺 | `SecondAtker`：先向左再向右（触屏推左摇杆），随后真实 `dash` | `SubAtker@-650`、`MainAtker@-350` 可见在站位；移动段按官方待机站位 | 3 名对手在 230/450/670 可见列阵 | 位置/速度或真实 `on_player_dash`；`v060_mob_s1` 官方摇杆左/右+双击冲刺过站到站2；formation 截图6人全在 |
| 2 蓄力跳与空中上冲 | `SecondAtker`：蓄力≥0.75 松手真实跳，空中再真实上冲 | 同上可见站位待机 | 同上可见列阵 | 真实 `on_player_jump`/`on_player_dash dir.y<-0.05`；`v060_basic_final` 过 |
| 3 发球与回位（2次） | `SecondAtker` 真实发球(K抛/蓄力跳/追球/J)；击球后真实后退>55px | 发前在 -650/-350 可见；**玩家一击球立刻唤醒队友 AI**，真实补位/接应/垫传/进攻 | 发前在230/450/670可见列阵；击球立刻唤醒 → **真实接发、二传、扣回**（原生 AI，不冻结） | 每次发球后让整回合真实打完；发球有效=对手真实触球或落对方界内；须人类真实后退；`REAL_SERVE` 日志显示多次 attempt、真实 EV atk/dig 链（如 SecondAtker发→MainAtker垫→SubAtker攻，或对手接回后多拍）；截图 `v060_real22_serve_rally_a/b.png` 显示6人+球轨迹+HUD“看队友配合。” |
| 4 接发与二传（轮班） | **一传轮班**：cur=`SubAtker`，只做接发 K；**二传轮班**：自动切到不同球员 `SecondAtker`，只做第二触 K 传高 | 一传：AI队友先站位待机，人类碰到球后立刻开 AI 接应/二传/进攻（`teammates_followed=true`）；二传：AI `MainAtker` 真实接起对手发球（第一触），人类二传后 AI 队友完成第三触进攻 | **真实对手 AI 发球**（`static_team=team2; next_round()`）；球被接/攻后对手真实跑位、拦防、回球 | `v060_basic_final`：`REAL_RECV first_touch=true teammates_followed=true`；`REAL_SET second_touch=true teammate_third_touch=true`；手机官方处理器 `v060_mobile_real2` 同样两项 true |
| 5 张臂与普通拦网 | cur=`SubAtker` 在网前；按 S 真实张臂→蓄力跳；**真实拦网** | 两名队友在 -270/-570 一带真实补位；先待机、对手扣球出球2帧后唤醒 AI → 真实移动保护；`teammates_covered=true` | 对手 `MainAtker` 真实在网前跳起点扣（原生 `atk_rpc(Normal)`、真实 ball force/anim）；另两名对手可见并随后 AI 跟进 | 真实碰撞：`coll_log` 含 `SubAtker/t1/defend=true`，`REAL_BLOCK blocked=true is_block=true c_collisions=1`，随后队友真实 cover；`v060_mobile_real2` 与截图 `v060_real22_block_contact.png`（“✓ 普通拦网”，6人可见、拦网手腾空、队友防守） |
| 6 三拍过网 | cur=`SubAtker` 只做**第一拍**接发 K | 人类一传后立即开真实 AI：队友负责**第二拍传球 + 第三拍进攻**，真实球过网；`touches_by_team_mates=2 own_attacked=true crossed=true last=SecondAtker/atk2` | 3 名对手真实发球并对第三拍进攻真实移动防守/尝试回球 | 仅当人类真实第一触 + 队友≥2次真实后续触球（含真实进攻过网）才过；只有1次后续触/被挡回不过，自动重试；`v060_basic_final`、`v060_mobile_real2` 均由真实 AI 链条过站 |
| 7 规则四问 | cur=`SecondAtker` 答题（PC 1/2 或屏幕「对」「错」；手机点按钮） | 2名队友可见在待机站位（不隐藏） | 3名对手可见列阵（不隐藏） | 4题全对；`v060_basic_final` 过；手机按钮点按 `v060_mobile_real2` 过 |

> 说明：站1/2/7的待机站位按官方移动/讲解段“只玩家动、队伍在场列阵”处理；站3发球前与站5扣球前也是可见列阵待机，一旦需要配合（发球击出/扣球出球）原生 AI 立即真实行动。站4/6用官方 `static_team/next_round` 驱动对手发球；为让人类确实接到/传出教学那一拍，必要时让 AI 队友先站好位、玩家触球后再接管（明确标注“队友自动/队友真实”）。这是官方式教学辅助，不是隐藏队友或无实体自动助手。

## 5. 保留的 0.5/0.4 能力（回归）

- 官方锁定视角：manual 相机遵循 `GameCanvs.FirstPerson` 跟锁 `cur_player`/关闭回全景/离站交还 unit（0.5 实测见历史；本轮未改相机逻辑）。
- 真实 MobileControl 处理器：`v060_mob_s1` 摇杆左→右→双击冲刺过站1；`v060_mob_s7` 箭头左上长滑真实 dig 过站7；`v060_mobile_real2` 在手机按键文案下用官方 MoveButton gui_input、`mc.run_action("DefendDig"/"Defend")`、`mc.is_jumping` 跳/松，真实驱动站4一传 → 站4二传 → 站5拦网 → 站6三拍 → 站7按钮问答 → `COMPLETE` + `_v6:1`。仍是对官方控件方法直接 feed 事件，不是真实 Android 屏幕命中/多点触控。
- 23 仍在 10 站（脚本单触定点，0.5 已明确标注轮班/自动助手），24 仍在 4 站（补扣脚本喂回/空摘分段明示、弹反/完美拦网慢动作阶梯）；`v060_skills`、`v060_adv` 在 v6 代码上全过（24 慢0.5 `pb_result=true pf=5458` → 正常1.0 `pb_result=true pf=5790` → `COMPLETE`+星）。0.4 未落地高阶技巧补齐继续按用户指示暂缓，不冒充。
- 旧星/迁移：`v060_legacy` 预置 0.1.x+0.2+0.3 `_v3`+0.4 `_v4`+0.5 `_v5` 全部星键+旧发球教程 → 24关/24卡、三张 v6 卡、旧存档原样、无 `_v6` 星。`v060_resume` 预置 `{"Tutor01_BasicOps_v6":2}` → 直接站3发球、进度3/7、无星。
- 双端多模式：最新活动句 221 条（含新 real22 提示/meta/反馈），`v060_modes` 8 环境 `TOTAL_BANNED=0`；手机按键/箭头文案正常（例如站4“接发：点轮盘上方传球键。”、站5“点轮盘下键张臂。”、站7“点下方「对」或「错」”）。BPB 兼容逻辑未改。
- 短断言 HUD：新增仅“看队友配合。”等短状态/角色标签，无长解释。

## 6. 实测证据与未验证边界

- **PC 全流程** `v060_basic_final`：22 从站1到站7全过；站3多次真实发球+回位并打完真实回合；站4 `REAL_RECV first_touch=true teammates_followed=true`、`REAL_SET second_touch=true teammate_third_touch=true attempts=13`；站5真实拦网碰撞；站6 `REAL_THREE ... own_attacked=true crossed=true`；站7答完；`COMPLETE level=Tutor01_BasicOps_v6`、`{"Tutor01_BasicOps_v6":1}`；0脚本错误。
- **官方 MobileControl 处理器** `v060_mobile_real2`（按键模式+手机文案，预置进度3）：站4一传/二传、站5拦网、站6三拍、站7按钮问答全部过，`COMPLETE`+`_v6:1`；`v060_mob_s1`/`v060_mob_s7` 摇杆/双击/箭头手势过站。
- **23/24 回归**：`v060_skills`、`v060_adv` `COMPLETE`+各 `_v6:1`；`v060_legacy/resume/modes` 通过；最终运行无 SCRIPT/Parse ERROR。
- **截图**（`_tutorial_lab/shots/`，实际保存1920×1200；D盘隔离窗口）：`v060_real22_station1_full_3v3.png`（6人列阵：己方3+对手3）；`v060_real22_serve_rally_a/b.png`（发球后真实回合：6人可见、球轨迹、队友/对手在网前跑动、HUD“看队友配合。”）；`v060_real22_block_swing/block_contact.png`（对手跳扣、玩家腾空拦网、队友防守、✓普通拦网）。图像来自真实窗口渲染，非强制手机布局模拟。
- **未真机验收**：本机无 Android 真机/模拟器/APK；Windows版真实 MobileControl 自毁，测试用 `extends MobileControl` 子类绕过自毁守卫并直接消费真实 ScreenTouch/ScreenDrag/官方方法；**不是真机触摸屏命中验收**，需用户用 0.6.0 在安卓复测。真实 AI 回合有随机性：自动化探针站4二传经历多次真实发球才接到/传出（`attempts=13`），站3部分发球因探针时序/真实拦防需重试，但都是真实对手/队友反应，无假判定；人类可自行移动/尝试，失败重试由真实下一回合继续。未测：全部 23/24 改真实3v3（仍脚本单触教学）、用户要求的未落地高阶技巧补齐（按指示先修22真实配合，暂缓）、手柄实机/真实 Android 多点/性能/安全区；未声称这些完成。
- 官方第1关口径核对限制：fresh profile 下 `初见` 是2v2，`发球教程` 开局无对手；用户要求的满编 3v3 已按用户明确口径配置（玩家+2真实队友+3真实对手）。真实排位/剧情段位队伍数可能随存档不同，本轮未修改官方原关卡/玩家存档。

## 7. 文件（12）

```
BetterTutorial/config.json (0.6.0) / BetterTutorial.gd / cover.png / README.md / CHANGELOG.md
Level/Levels/Tutor01_BasicOps_v6.json / Tutor02_BasicSkills_v6.json / Tutor03_Advanced_v6.json
Level/Scripts/Tutor01_BasicOps_v6.gd / Tutor02_BasicSkills_v6.gd / Tutor03_Advanced_v6.gd / tutorial_core.gd
```
备份：`_archive/BetterTutorial_0.3.0_20261223/`、`_archive/BetterTutorial_0.4.0_20261223/`、`_archive/BetterTutorial_0.5.0_20261223/`；0.6.0 最终 zip/上架/镜像见 `CHANGELOG.md` 与 `_tutorial_lab/upload_060.log`。
