# 三关教学营 BetterTutorial v0.2.0（总共 3 张新卡）

> 作者：CPY｜中文名：**三关教学营**｜mod_name：`BetterTutorial`｜版本：**0.2.0**｜适用：实测 **Steam Windows 0.72.10**（Godot 4.6）｜本地离线、仅中文。  
> **按用户纠正：新增关卡是 3 张，不是 5 张。** 0.1.x 曾误做 22–26 共五张卡；0.2.0 改为 **22 基础操作 / 23 基础技巧 / 24 进阶技巧**三张，原来 24/25/26 的内容整合进单张 **24 进阶技巧**的三章六站，只在六站全部通过后记第 3 关 1★。仍是可玩精简版，未宣称实现完整 v0.2 策划稿。

## 1. 新增什么

原有 **21 关**（含旧两关、首页“新手教程”）完全不动；在闯关模式末尾追加 **3 张卡**，总关卡 **21 + 3 = 24**：

| 列表序号 | 内部 ID / 存档 key | 卡片显示名 | 本版内容 | 完成与发星 | 估算用时 |
|---:|---|---|---|---|---:|
| 22 | `Tutor01_BasicOps` | 基础操作 | 左右移动 → 方向+Shift 冲刺 → 蓄力跳（≥75%）→ 真实发球（K 抛球→原地蓄力跳→D 追球→J/U 过网进对方界内） | 四步完成且至少 1 次真实有效发球；写 `Tutor01_BasicOps:1` | 2–4 分钟 |
| 23 | `Tutor02_BasicSkills` | 基础技巧 | 分段喂球三拍接力：K 接发垫高 → 自动轮到二传按 K 高传 → 自动轮到攻手蓄力跳按 J 平扣；非连续物理对拉 | 三拍各成功 1 次；写 `Tutor02_BasicSkills:1` | 2–3 分钟 |
| 24 | `Tutor03_Advanced` | 进阶技巧 | **一张卡 = 3 章 × 6 站**（见下表）：控点 / 应变 / 硬仗；HUD 显示 `进度 n/6` 与章印闪示 | **六站全部通过**才 `COMPLETE`，写 `Tutor03_Advanced:1`（只 1★，无 24/25/26 独立卡） | 8–15 分钟 |

### 24 进阶技巧：三章六站（全部是同一关内部步骤）

| 章 | 站 | 内容 | 本站通过条件 |
|---|---|---|---|
| **3-1 控点章** | 站1 发球定点 | 真实发球到对方深区目标带（x≥320、界内≤900） | 至少 1 次真实发球落在目标带；实测成功球 x=425（BT 单装）/ x=417（BPB 默认） |
| | 站2 扣球两条线 | A：高点 J 平扣打深（x≥450）→ B：高点 U 钉地板压前（x<600） | J 深区成功 1 次 **且** U 压前成功 1 次；实测 J x=660、U x=403 |
| **3-2 应变章** | 站3 二传与二触：传还是吊 | A：队友要球 → K 高传；B：对方前场空着 → O 吊球 | K 高传成功 1 次 **且** O 吊球真实过网落对方场地 1 次（实测 x=155） |
| | 站4 高速弹反 | 对**定点高速训练球**蓄力跳起，高点按 J 用攻球动作顶起；K 接球不算 | 原生弹反分支成功（`cur_atk_value==5000000`）1 次 |
| **3-3 硬仗章** | 站5 完美拦网 | 张臂已自动就绪（不用按 S）；起跳后空中按可用开窗键；兼容 BetterPerfectBlock 默认与跳跃回退 | 只认原生 `on_perfect_block_result(true)`（`pb_result=true`）1 次；不要求谁触发 |
| | 站6 保护与续航·关键分 | 第一球：按住 A 跑到后场（x<-690）后按 K 垫起；第二球：**关键分模拟 10:10**（仅教学标签，不改真实比分），连续再按 K 救起 | 两球都按 K 救起（第一球还需先跑到后场）；一站内连续守两球 |

- **只发一次星**：`_run_advanced()` 按 站1→站2→站3→站4→站5→站6 顺序执行；各章通过只闪章印/进度（不写盘），任一提前离开不写星；只有六站全部返回成功后调用原生 `LevelManager.game_over(true,1)`，`LevelSaving.json` 新增 `Tutor03_Advanced:1`（最多 1★）。没有 `Tutor03_Control/Tutor04_Adapt/Tutor05_Clutch` 独立关卡或星。
- 旧两关/首页教程不动；固定试训三人由 `LevelManager.load_defalut_level()` 临时加载（不写 `PlayerSaving.tres`）；不写正式比分/成就/排行。

## 2. BetterPerfectBlock 兼容（保留自 0.1.1）

- 进入 **24 进阶技巧**时读取 `perfect_block_skill_prehook` 组中已生效的 BetterPerfectBlock 状态（`_applied / _skill_triggers / _allow_jump`），并从实际 `InputMap` 取 `Jump1/Skill1` 对应键名（默认空格/R）：
  - **不装 BPB / 旧版 / 开了跳跃回退**：站5 提示用**跳跃键（默认空格）**二次按开窗；
  - **装 BetterPerfectBlock 0.1.0 默认（仅技能开窗）**：站5 明确提示“装了完美拦网增强，默认用技能键开窗……人在空中时按**技能键 R** 开窗（不用改设置），跳跃键只负责起跳”；提示/失败反馈自动用 R；
  - **BPB 同时开“跳跃也可开窗”**：提示跳跃键或技能键 R 都能用；
  - **玩家手动把 BPB 两路都关闭（非默认）**：站5 明确提示到设置恢复一项或暂时停用 BPB；无法通过该站（不误判、不代按）。
- 教程不修改 BPB 文件/配置，不要求玩家先改设置；不发送 Jump/Skill，不直调 `_request_perfect_block`。BPB 默认时是玩家真实按 R，由 BPB 预拦截并经官方路径请求窗口；BT 单装时仍是原生 Jump。判定只认原生 `pb_result=true`。BPB 设置只在进入本关时读取一次，中途改动请重进本关。

## 3. 安装与用法

1. 本仓库根目录即 mod 根（`config.json`、`BetterTutorial.gd`、`Level/`、`README.md`、`CHANGELOG.md`、`cover.png`）。从 0.1.x 升级直接用同一仓库/同一 mod 更新到 **0.2.0**，无需卸载重装。
2. 安装：游戏内 **设置 → Mod / 模组市场** 刷新安装/更新 **BetterTutorial / 三关教学营**；或把 `BetterTutorial.zip` 用游戏模组入口导入；手动则把整个 `BetterTutorial` 目录放到 Windows `%APPDATA%\Godot\app_userdata\Cyber Volleyball\mods\BetterTutorial\` 后重启。**不需要改 BetterPerfectBlock 默认设置。**
3. 进入 **闯关模式**第一页：共 **24 张卡**，原 21 张顺序/文字/存档不动，末尾三张是 **22 基础操作、23 基础技巧、24 进阶技巧**；悬停有中文提示。旧的 24 控点 / 25 应变 / 26 硬仗卡不再存在。
4. 进入后顶部比分下方出现黑底金边教练 HUD：标题、当前指令、`进度 n/6 ｜ 章/站`、反馈行。按提示操作；完成后走游戏原有结算，回标题/列表看到对应星。

### 操作键位（PC 默认）

| 动作 | 默认键 | 用到的关卡/站 |
|---|---|---|
| 左右移动 | A / D（或方向键） | 22、24 站1追球、站6后场跑动 |
| 冲刺 | 按住方向 + Shift | 22 |
| 蓄力跳 | 按住 Space 蓄力，松手起跳 | 22、23、24 站2–5 |
| K 高传/垫球（`DefendDig1`） | K | 22 抛球、23 接发/二传、24 站3 高传、站6 两球救球 |
| J 平扣（`SoftAtk1`） | J | 22 发球、23 第三拍、24 站2 J 打深、站4 弹反 |
| U 钉地板（`HeavyAtk1`） | U | 22 发球可选、24 站2 U 压前 |
| O 吊球（`DropBall1`） | O | 24 站3 二触吊球 |
| 技能（`Skill1`） | **R**（按实际 InputMap） | 仅与 BPB 默认同装的 24 站5 完美拦网 |

键名按游戏实际 `InputMap` 读取；自定义键位请对应动作名。**Android/触屏、手柄、自定义键位未实测**；HUD 以 PC 键鼠键名显示。

## 4. 旧版存档迁移/清理说明（0.1.x → 0.2.0）

- 0.1.x 的旧关卡 JSON/包装脚本已从包内及仓库移除；`BaseLevel.get_all_levels()` 不再返回 `Tutor03_Control / Tutor04_Adapt / Tutor05_Clutch`，列表不会多出幽灵关卡。
- 旧存档若已有 `Tutor03_Control / Tutor04_Adapt / Tutor05_Clutch` 三个星键：**不删除、不改写、也不自动合并**成新第 3 关星（新关卡必须本版本六站全过才写 `Tutor03_Advanced:1`）；它们只是未注册残留键，被关卡列表/新关判定忽略，不阻塞旧档或新关。测试中预置这三键 + 旧关星后仍是 **24 关/24 卡**，旧键原样保留；新三章通过后只新增/保留 `Tutor03_Advanced`，旧键仍 inert。若你想清理旧星键，可在完全退出游戏后由自己备份并手动编辑存档（本 mod 不自动改玩家已有星）；留着不影响使用。
- 旧 21 关（含发球/进攻教程等）与新三关的星并存，互不覆盖；新关每关仍只 1★。

## 5. 真实行为、简化与未完成（不夸大）

- **真实运行机制**：站1 真实发球物理/过网/落点判定；站2 真实攻球动画与落点；站3 K/O 真实 `DigType` 动作（O 真实过网落点）；站4 原生弹反分支（高速训练球保持 velocity≈1719 px/s 属性并暂停自身物理处理，命中才恢复；走 `speed>1500 + shooter 对方 → cur_atk_value=5000000`）；站5 原生完美拦网窗口/碰撞/结果（0.25s、空窗 −0.3 体力、成功恢复/金边音高、0.6s dig 锁沿用官方；BPB 默认下开窗由 BPB 走官方路径）；站6 真实 K 救球。
- **喂球/模拟部分**：站2、站3、站4、站5、站6 的球由脚本摆好/喂到可打位置，站3 各拍间不是连续物理传递；站4 是定点高速训练球（不是移动来球时机考）；站6 的第二球是脚本喂球的“关键分模拟”，没有真实比分/关键分系统，也没有完整多球体能/冷却压力与多轮续航。“续航”在本版只表示连续两球救起。
- **压缩掉/未做**：无 5–6 球多轮小考、金标/章印持久化/金技徽章（章印只在 HUD 闪示，不单独存档）；无每章独立进度/断点；无跳过按钮、设置页教程开关；无 L/I 快球/长传/背传/假动作、无移动来球弹反；无发球多目标组合/对手 AI 随机回球；无多语言、立绘/配音、Android 专门适配；无回放隔离/标记（若开启回放录制，教程可能被原生 ReplayRecorder 录成普通本地回放，请勿当正式对局/导入玩家库）。正式全量目标仍见 `D:/dsh-data/bot-workspace/mod_projects/三关教学关_策划稿.md`（不是本版全已实现）。

## 6. v0.2.0 实机回归（2026-12-22/23，真实 Steam 0.72.10，D 盘隔离）

环境：`D:/Steam/steamapps/common/Cyber Volleyball/game.exe` v0.72.10；`APPDATA/LOCALAPPDATA` 指向 `_tutorial_lab/<run>/AppData`，不写 C 盘、不动真实存档/mod。探针 mod 仅放同一隔离目录；输入用 `InputEventAction` 驱动真实 Player.input，站5 BPB 默认另用原始 R 键 `InputEventKey`。BPB 0.1.0 整目录复制进隔离 mods 与 BT 同装。

| 实测 | 结果/证据 |
|---|---|
| 关卡注册/列表 | `BaseLevel.get_all_levels()` **24**；原 21 张全保留；index21–23 = `Tutor01_BasicOps / Tutor02_BasicSkills / Tutor03_Advanced`；`AllLevelControl` 找到 24 卡，最后三张文字 **“22 基础操作 / 23 基础技巧 / 24 进阶技巧”**；无旧 24/25/26 卡 |
| 22 基础操作 | 真实输入全通：`COMPLETE level=Tutor01_BasicOps`；`{"Tutor01_BasicOps":1}`；errs=0（`v020_basic`） |
| 23 基础技巧 | 真实三拍输入全通：`COMPLETE level=Tutor02_BasicSkills`；`{"Tutor02_BasicSkills":1}`；errs=0（`v020_skills`） |
| 24 进阶技巧 · BT 单装 Jump | `mode=native`；站1 `SERVE_TARGET x=425` → 站2 J x=660 / U x=403 → 站3 K高传/O x=155 → 站4 `value=5000000` → 站5 Jump 二次按 `pb_result=true` → 站6 跑到 x≈-711 后两球 K；六站后 `COMPLETE level=Tutor03_Advanced`，`{"Tutor03_Advanced":1}`，errs=0（`final020_adv_native`） |
| 24 进阶技巧 · BT+BPB 0.1.0 默认 | BPB `active: ... skill_triggers=true allow_jump=false`；教程 `mode=skill_only jump=空格 skill=R`；HUD meta 实际为“进度 5/6 ｜ 3-3 硬仗章｜站5 完美拦网：起跳，空中按**技能键 R**”，初始提示沿用“按技能键 R 开窗（不用改设置）”；原始 R 键触发 BPB → `pb_result=true`；六站全通 `COMPLETE level=Tutor03_Advanced`，`{"Tutor03_Advanced":1}`，errs=0（`final020_adv_bpb`）；BPB 配置未被改写 |
| 24 进阶技巧 · BT+BPB `allow_jump_perfect_block=true` | `mode=both jump=空格 skill=R`；Jump 二次按路径通过站5，其余五站通过，`COMPLETE` + `{"Tutor03_Advanced":1}`（`final020_adv_bpb_allowjump`） |
| 旧存档/幽灵卡 | 预置 `Tutor03_Control/Tutor04_Adapt/Tutor05_Clutch/发球教程` 星键后，仍 `levels=24`、`cards_visible=24`、仅 3 张新卡；旧键原样留在存档未写入幽灵关卡（`v020_legacy_save`） |
| 脚本错误 | 以上最终轮退出无 `SCRIPT ERROR / 信号重复连接 / Invalid`；仅忽略引擎退出资源泄露/未初始化提示（隔离环境正常噪声） |

**未验证/边界**：真人 5–8 人试玩、完成率/时长统计未做（用时为估算）；未在同一局连续切换安装 BPB、未测 BPB 设置进入关卡后中途变化（需重进）；仅 BPB 0.1.0 标准目录同装，未叠加 BetterControls/其他改键 mod；手柄/Android/自定义键位/其他语言/macOS/Linux/联机未测；未对“中途离开/退出”逐路径点 UI（仅代码守卫与阶段顺序检查，只有 `_finish(true)` 写星）。

## 7. 文件结构（12 文件）

```
BetterTutorial/
  config.json                       ModLoader 配置（0.2.0）
  BetterTutorial.gd                 aux_script：仅给 22–24 三张新卡写中文按钮名/提示
  cover.png                         980×980 封面（v0.2.0）
  README.md / CHANGELOG.md
  Level/Levels/
    Tutor01_BasicOps.json           22 基础操作（index 21）
    Tutor02_BasicSkills.json        23 基础技巧（index 22）
    Tutor03_Advanced.json           24 进阶技巧（index 23；三章六站单卡）
  Level/Scripts/
    Tutor01_BasicOps.gd             薄包装：加载同目录 tutorial_core.gd
    Tutor02_BasicSkills.gd
    Tutor03_Advanced.gd
    tutorial_core.gd                HUD、信号采集、试训/球路、三关流程、六站与 BPB 兼容
```

除 `Level/Scripts/tutorial_core.gd` 内保留了旧 0.1.x 站点的内部函数作参考外（未注册、未路由，不产生旧卡/旧星），交付包/仓库不包含旧 `Tutor03_Control / Tutor04_Adapt / Tutor05_Clutch` 的 JSON 或包装脚本。

## 8. 后续路线（非本版已实现）

- 补全策划稿的完整多球小考/金标/章印持久化、每章断点续玩与跳过/重来、对手 AI 与多轮续航、移动来球弹反、L/I 快球/长传/背传、四语、回放隔离、Android 触控专门适配与真人试玩调参。
