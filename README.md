# 三关教学营 BetterTutorial v0.1.1（可玩精简版 + BetterPerfectBlock 兼容）

> 作者：CPY｜中文名：**三关教学营**｜mod_name：`BetterTutorial`｜版本：**0.1.1**｜适用：实测 **Steam Windows 0.72.10**（Godot 4.6）｜本地离线、仅中文。  
> 本版是“先做出来”的**精简可玩版**：五张新关卡全部可进、可完成、可存星；把 v0.2 策划稿里的六站/多球小考压缩成每关 2–4 个可判定任务。**没有宣称实现完整策划稿**，未完成项见下方清单。

**0.1.1 兼容修复（2026-12-22）**：第 26 关不再假设只有跳跃键能开完美拦网。运行时读取 BetterPerfectBlock 的生效设置并给出对应提示：未安装/旧版或开了“跳跃也可开窗”时用跳跃键；安装 BetterPerfectBlock 0.1.0 默认（仅技能键开窗）时用**技能键 R**，**不需要改任何设置**；两种输入都由游戏/BPB 原生路径开窗，教程只认原生 `pb_result=true`，不限定按键。

## 1. 这是什么

在**保留原有 21 关**与首页“新手教程”完全不变的前提下，通过游戏原生 ModLoader 扫描 `Level/Levels/*.json` + `Level/Scripts/<同名>.gd`（`MapScript`）机制，**在闯关模式最后追加 5 张教学卡**：

| 关卡序号 | 内部 ID / 存档 key | 卡片显示名 | 本版实际内容 | 完成条件（每次完成记 1★） | 预计用时（首学，人工估算） |
|---:|---|---|---|---|---:|
| 22 | `Tutor01_BasicOps` | 基础操作 | 左右移动 → 方向+Shift 冲刺 → 蓄力跳（蓄力≥75%）→ **真实发球**（K 抛球→原地蓄力跳→D 追球→J/U 过网进对方场地） | 四步都完成，其中发球需至少 1 次真实有效落对方界内 | 约 2–4 分钟 |
| 23 | `Tutor02_BasicSkills` | 基础技巧 | **分段喂球式三拍接力**：接发/二传/攻手三人依次出手——K 垫高 → 自动轮到二传按 K 送高 → 自动轮到主攻蓄力跳按 J 平扣；每拍是真实输入与真实触球，球在拍间由脚本喂到下一人面前（不是连续物理对拉） | 三拍各成功 1 次 | 约 2–3 分钟 |
| 24 | `Tutor03_Control` | 进阶·控点 | **扣球两条线**：同一高球，用 J 平扣打进对方深区（x≥450）；再用 U 钉地板压前（实测落点 x=403，阈值 <600，比 J 更浅更近网） | J 深区成功 1 次 + U 压前成功 1 次 | 约 2–4 分钟 |
| 25 | `Tutor04_Adapt` | 进阶·应变 | 第二拍选择：队友要球时按 K 高传 → 前场空时按 O 吊球（真实过网落对方场地，实测 x≈155）→ 对**定点高速训练球**蓄力跳后按 J 触发原生弹反（`cur_atk_value=5000000`） | K、O、J 弹反各成功 1 次 | 约 3–5 分钟 |
| 26 | `Tutor05_Clutch` | 进阶·硬仗 | **完美拦网**：张臂已自动就绪（不用按 S）；起跳后在空中按当前环境的开窗方式——未装 BPB/旧版按跳跃键；装 **BetterPerfectBlock 0.1.0 默认按技能键 R**（不用改设置）；开了 BPB“跳跃也可开窗”时跳跃/技能都可用——让定点训练高球撞到拦网手（原生 0.25s、空窗 −0.3 体力、成功恢复与金边/音高；成功后的 0.6s dig 锁仍由原生规则生效）；**后场保护**：按住 A 跑到后场 x<-695，到位后按 K 把球垫起 | 完美拦网成功 1 次 + 到后场按 K 救球 1 次 | 约 3–5 分钟 |

合计新关卡 5 张、首次通关最多新增 **5★**（每关 1★；原有 21 关和旧存档键不动）。每关的星用游戏原生 `LevelSaving.json` 按内部 ID 保存；重玩取最高星、不重复发奖、无额外配件/金币奖励。教程重点在可玩的动作教学，不含正式比分/成就/排行榜。

## 2. 怎么用

1. 本仓库根目录即 mod 根（`config.json`、`BetterTutorial.gd`、`Level/`、`README.md`、`cover.png`）。
2. 安装方式二选一：
   - 游戏内 **设置 → Mod / 模组市场** 安装或更新 **BetterTutorial / 三关教学营**（若已上架；见文末状态）；
   - 手动把整个目录放到游戏的 mod 目录（Windows：`%APPDATA%\Godot\app_userdata\Cyber Volleyball\mods\BetterTutorial\`），或把 `BetterTutorial.zip` 用游戏模组安装入口导入，然后重启游戏。
3. 进入 **闯关模式**：第一页共 26 张卡；原来 21 张位置与文字不变，最后一排新增：
   - **22 基础操作**、**23 基础技巧**、**24 进阶·控点**、**25 进阶·应变**、**26 进阶·硬仗**。
   - 悬停卡片有完整提示；`LevelSaving.json` 里对应 key 为上面表格的内部 ID。
4. 进入后屏幕上方（比分板下方）出现黑底金边的教练 HUD：标题、当前一句指令、进度/提示、反馈行。按提示操作即可；不需要打开对话/输入消息。
5. 目前**没有独立跳过按钮/设置页开关**；不想继续可用游戏原有菜单离开（未完成不会写入该关星）。完成后走游戏原有结算，再回标题/关卡列表即可看到 22–26 的星。

## 3. 操作键位（PC 键鼠默认）

| 动作 | 默认键 | 本 mod 用到的关卡 |
|---|---|---|
| 左右移动 | A / D（或方向键） | 22、26 后场移动 |
| 冲刺 | 按住方向 + Shift | 22 |
| 蓄力跳 | 按住 Space 蓄力，松手起跳 | 22、23、24、25、26 |
| K 高传/垫球（`DefendDig1`） | K | 22 抛球、23 接发/二传、25 高传、26 救球 |
| J 平扣（`SoftAtk1`） | J | 22 发球、23 第三拍、24 打深、25 弹反 |
| U 钉地板（`HeavyAtk1`） | U | 22 发球可选、24 压前 |
| O 吊球（`DropBall1`） | O | 25 二触吊球 |
| 技能（`Skill1`） | **R**（按游戏实际 InputMap） | **26 完美拦网（仅与 BetterPerfectBlock 0.1.0 默认同装时）** |

键位按游戏默认值配置；若自定义键位，请按“动作名”（高传/平扣/钉地板/吊球）对应自己的键。**Android/触屏未实测**：本版 HUD 只显示键盘键名；触屏可能仍可用原生轮盘按钮/手势发出同一动作，但 O 吊球/二次跳跃等未做专门按钮与真机验证。首次实测仅 Windows 键鼠路径。

## 4. 真实行为与教学简化（不夸大）

- **真实机制**：22 的发球经过完整原生物理并检查过网/界内落点（测试成功球 x=422）；23 的每拍都是真实 `on_player_dig`/`on_player_atk`；24 用真实攻球动画与真实落点（测试 J x=660、U x=403）；25 的 K/O 用真实 `DigType.Defend`/`DropBall`（O 实测落点 x=155）；26 的完美拦网走游戏原生 0.25s 窗口、碰撞判定、−0.3 体力、成功恢复、金边/音高与 0.6s 垫球锁；**开窗输入路径由运行时环境决定**：BT 单装时是 0.72.10 原生 `Jump` 按下；BT+BetterPerfectBlock 默认时，玩家按 `Skill1`（PC 默认键位 R）→ BPB 预拦截 → 发合成 `Jump` 按下/抬起 → 官方 `_request_perfect_block()` → 同一原生窗口；教程自身**没有**调用 `Skill`/`Jump` 的代按，也没有直接调用 `_request_perfect_block`，只监听原生 `on_perfect_block_window/on_perfect_block_result`。弹反走原生 `speed>1500 + shooter 对方 → cur_atk_value=5000000` 分支。  
- **BetterPerfectBlock 兼容**：`tutorial_core.gd` 在 26 关开始时从 `perfect_block_skill_prehook` 组的已生效控制器读取 `_applied/_skill_triggers/_allow_jump`，并从实际 `InputMap` 取 `Jump1/Skill1` 键名显示；不改 BPB 文件/配置、不要求玩家先改设置。默认 BPB（技能开、跳跃关）提示“按技能键 R 开窗（跳跃键只负责起跳）”；BPB 开启“跳跃也可开窗”时提示“跳跃键（空格）或技能键 R 都能开窗”。若玩家自行把 BPB 的两个开窗渠道都关掉（非默认），26 关会明确提示到设置恢复其中一项或暂时停用 BPB，而不是假装能开。完美拦网通过条件仍只认原生 `pb_result=true`，不检查、也不强制由哪个键触发。
- **为新手做的简化/定点喂球**：全流程用脚本把球保持在可打位置或放到固定训练点，并非每步都是完整飞行对抗；25 的弹反是**定点高速训练球**——球保持高速属性（初始 1719 px/s）但暂停自身物理处理，待玩家蓄力跳起按 J 命中才恢复，以便先学“用攻球动作而不是 K 接高速球”；**不是移动来球的时机考试**。策划稿中的移动来球弹反因球阻（实测 2600 px/s 初速飞 0.2s 就跌到 1260）与新手反应门槛，留待后续调参。26 的完美拦网同样是定点高球撞手，不是随机对手扣球；0.6s 锁不由教学脚本清除，只通过原生回合/逐球复位；当前没有单独的“锁内抢按 K”步骤。
- **压缩掉/未完成（v0.1.1 仍适用，如实清单）**：
  - 每站“5–6 球小考、过关/金标/章印/全站金标、金技徽章”未做；本版每个小考只需 1 次成功（22 的发球 1 次有效、其余每拍各 1 次）。
  - 24 只做**扣球两条线**，未做“发球定点”目标带；原发球只保留在 22 的过网入界。
  - 25 未做 L 快球、I 长传、背传/假动作，也未验证“真实飞行来球弹反”的时机教学。
  - 26 未做 0.3 体力/0.6s 锁的动态小考、短/长球冲刺纪律（金标冲刺计数）、关键分最后两球压力；保护站只练“跑到后场 + K”，没有多球续航。
  - 没有独立跳过按钮、步骤级断点存档（只在通关时写星）、设置页教程开关、回放隔离/标记、多语言、立绘/配音。
  - 首页“教程”按钮不改；五关只在闯关列表末尾；新手教程与旧两关保持原样。
- **旧档/战绩**：只读你用游戏正常方式进入关卡；进入后临时用默认二传/副攻/主攻试训（`LevelManager.load_defalut_level()`，不写入 `PlayerSaving.tres`）；结算只调用原生 `LevelManager.game_over(true,1)` 写本关 `LevelSaving` key，不改旧 key 的值。若你在游戏里**开启了回放录制**，教程过程可能被原生 ReplayRecorder 录成普通本地回放；本版未做回放隔离，请不要把这些教学录像当正式对局或导入玩家风格库。

## 5. 真实 0.72.10 实测记录（2026-12-22；含 v0.1.1 兼容回归）

环境：`D:/Steam/steamapps/common/Cyber Volleyball/game.exe` 文件版本 **v0.72.10**；隔离 `APPDATA`/`LOCALAPPDATA` 指向 `D:/dsh-data/cybervolley-collection/_tutorial_lab/<run>/AppData`（不写 C 盘用户目录、不动正式存档/mod 目录）；探针 mod 放在同一隔离目录。多数测试探针用 `InputEventAction` 驱动原生 Player.input，26 关 BPB 默认路径另用原始 `InputEventKey`（R 键）走硬件键输入；随后只读实际信号/球落点/存档。

**v0.1.1 BetterPerfectBlock 兼容回归（BetterPerfectBlock 0.1.0 同装；日志目录 `_tutorial_lab/v011_*`、`compat_bpb_*`）**

| 环境 | 26 关实测结果 |
|---|---|
| BT 0.1.1 单装（不装 BPB） | 提示 `mode=native`、跳跃/技能键标注正确；Jump 二次按下开窗，`pb_result=true`，后场保护 K 成功，`COMPLETE` + `{"Tutor05_Clutch":1}` |
| BT 0.1.1 + BPB 0.1.0 默认（技能开=true，跳跃回退=false） | BPB 日志 `active: ... skill_triggers=true allow_jump=false`；教程 `perfect-block hints: mode=skill_only jump=空格 skill=R`；HUD 实际提示“你装了完美拦网增强，默认用技能键开窗……人在空中时按技能键 R 开窗（不用改设置）”；测试用**原始 R 键 InputEventKey**（非仅InputEventAction）起跳后按 R，真实 BPB 拦截开原生窗口，`pb_window=true → pb_result=true`，`COMPLETE`，`{"Tutor05_Clutch":1}` |
| BT 0.1.1 + BPB 开启“跳跃也可开窗”（`user://BetterPerfectBlock.json` 仅写 `{"allow_jump_perfect_block":true}`） | BPB 日志 `allow_jump=true`；教程 `mode=both jump=空格 skill=R`；HUD 提示“按跳跃键（空格）或技能键 R 都能开窗”；Jump 二次按路径 `pb_result=true`，`COMPLETE`，`{"Tutor05_Clutch":1}` |
| BT 0.1.1 + BPB 两个开窗渠道都被手动关闭（非默认） | 教程 `mode=blocked`；HUD 明确提示“检测到完美拦网增强把‘技能键触发’和‘跳跃键也可开窗’都关了……请恢复其中一项或暂时停用该 mod”，不卡死、不误判通过 |
| BT 0.1.1 + BPB 0.1.0 默认同装，其余四关 | 22/23/24/25 全 `COMPLETE`、星数各自落盘（`{"Tutor01_BasicOps":1}`…`{"Tutor04_Adapt":1}`），无新增脚本错误；BPB 生效配置仍为默认，未被教程改写 |
| BT 0.1.1 单装全五关 | 22–26 全部 `COMPLETE` 并各自写星，无脚本错误；26 继续兼容原 Jump 路径 |
| 结论/边界 | 默认 BPB 不改设置即可顺畅通过 26 关（技能 R 路径）；未测试 BetterControls/其它改键 mod 与本版叠加、手柄/Android、BPB 设置中途切换后再进 26 关的动态刷新（运行时状态在进 26 关时读取一次）、BPB 未来版本字段变动。 |

| 实测项 | 结果与证据 |
|---|---|
| 关卡注册 | `BaseLevel.get_all_levels()` 21→**26**；原有 21 个名称全部保留；新增 5 个依次在 index 21–25（列表第 22–26 张）；`AllLevelControl` 节点找到 26 张卡，按钮文字分别为“22 基础操作 / 23 基础技巧 / 24 进阶·控点 / 25 进阶·应变 / 26 进阶·硬仗” |
| 22 基础操作 | 运动、冲刺、蓄力跳均判定；真实发球成功落点 x=422；`COMPLETE level=Tutor01_BasicOps`；`LevelSaving.json={"Tutor01_BasicOps":1}` |
| 23 基础技巧 | 第一拍 K `EV dig type=0 p=SecondAtker`；第二拍 K `EV dig type=0 p=SubAtker`；第三拍 `EV atk type=1 p=MainAtker`；`COMPLETE`；`{"Tutor02_BasicSkills":1}` |
| 24 进阶·控点 | 真实攻球落点：J `type=1 x=660` 通过；U `type=2 x=403` 通过（阈值 <600）；`COMPLETE`；`{"Tutor03_Control":1}` |
| 25 进阶·应变 | K `EV dig type=0`；O `EV dig type=3` 落点 x=155 过网；弹反 `EV atk type=1 p=MainAtker value=5000000`；`COMPLETE`；`{"Tutor04_Adapt":1}` |
| 26 进阶·硬仗 | 完美拦网 `EV pb_result=true p=SubAtker`（实际空中按二次跳/窗口成功；空窗失败曾出现 `pb_result=false` 与 −0.3 体力路径）；后场跑动后 K `EV dig type=0 p=MainAtker`；`COMPLETE`；`{"Tutor05_Clutch":1}` |
| 脚本/Script 错误 | 五关最终一轮 headless 退出均为 `errs=0`（忽略资源泄露/退出提示）；另用窗口渲染截取 1920×1200 的 HUD 图确认黑底金边教练框/中文文本/顶部比分不重叠（截图在项目档案索引） |

**未验证/边界**：真实人手 5–8 人试玩与完成率/时长统计未做；Android 真机、手柄、自定义键位、其他语言、macOS/Linux、联机/房间/训练模式与旧版本 0.72.6 未测；未做真实完整对局中的转场迁移验证（例如教程中途用菜单离开后回首页的清理，仅按代码守卫与退出树逻辑检查，未逐路径点 UI）。v0.1.1 为 **Windows 键鼠、离线、0.72.10 的可玩精简版 + BPB 兼容补丁**。

## 6. 文件结构

```
BetterTutorial/
  config.json                 ModLoader 配置（mod_name/display_name/version/aux_script）
  BetterTutorial.gd           aux_script：仅把五张新卡的按钮文字/提示改为中文名，不改旧卡
  cover.png                   980×980 封面
  README.md / CHANGELOG.md
  Level/Levels/
    Tutor01_BasicOps.json     22 基础操作（index 21）
    Tutor02_BasicSkills.json  23 基础技巧（index 22）
    Tutor03_Control.json      24 进阶·控点（index 23）
    Tutor04_Adapt.json        25 进阶·应变（index 24）
    Tutor05_Clutch.json       26 进阶·硬仗（index 25）
  Level/Scripts/
    Tutor01_BasicOps.gd ... Tutor05_Clutch.gd   五张关卡各自的 MapScript 薄包装（加载同目录 tutorial_core.gd）
    tutorial_core.gd          教练 HUD、输入信号采集、试训阵容/球路、5 关任务与小考、通关存星
```

不为服务器/联机提供任何改动；不改游戏安装目录或 C 盘用户文件。卸载/禁用后五张新卡与 HUD 不再生效；已写入的 `LevelSaving.json` 中五把 key 会留着（游戏忽略不存在关卡的多余 key，重装同名 mod 会恢复显示星数）。

## 7. 后续路线（非本版已实现）

- 0.1.1 已补：BetterPerfectBlock 默认技能开窗的运行时提示与回归；仍不修改 BPB，只适配其已生效配置。
- 按 v0.2 策划稿补回：多球小考/金标/站点断点保存、24 发球定点、26 关键分及 0.6s 动态步骤、可跳过/重来 UI、回放隔离、四语与 Android 触控专门适配。
- 弹反的真实移动来球时机（当前定点高速训练球只是第一步）、L 快球/I 长传/背传等进阶选修。
- 多人/联机不计划纳入：这是纯本地离线教学 mod。
