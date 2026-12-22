# 三关教学营 BetterTutorial v0.3.0（新三档重排）

> 作者：CPY｜中文名：三关教学营｜mod_name `BetterTutorial`｜版本 **0.3.0**｜实测 **Steam Windows 0.72.10 / Godot 4.6**｜本地离线、仅中文。  
> 三张新卡：**22 基础操作 / 23 基础技巧 / 24 进阶技巧**，追加在原 21 关之后（总 24 张）。各关 1★，最多新增 3★；旧两关/首页教程/旧 21 关不动。游戏内只显示短断言/动作指令；完整三档口径、论证与未做清单见 `mod_projects/三关教学关_策划稿.md`、`BetterTutorial_教学断言清单.md` 与 `赛博排球理论教程.md`。

## 1. 三张卡与站点（v0.3.0 实际可玩）

### 22 基础操作 `Tutor01_BasicOps_v3` —— 7 站，全过记 1★
1. 移动与冲刺：A/D 左右走；按住方向+Shift 冲刺。
2. 蓄力跳与空中上冲：按住空格蓄力、松手起跳；空中按住 W 再按 Shift 上冲。
3. 发球入界：真实发球，K 抛球→蓄力跳→D 追球→J，落对方界内。
4. 接发与二传：低球按 K 垫高；再按 K 把球传高。
5. 张臂与普通拦网：按 S 张臂；按住空格起跳，用身体把球挡回（不按二段跳/不开完美窗口）。
6. 三拍过网：分段喂球 K 垫高→K 传高→蓄力跳 J 平扣，第三拍真实过网落界内。
7. 规则四问：三触上限/压线界内/同人连触/发完回位；每题对按 1、错按 2，全对过站。

### 23 基础技巧 `Tutor02_BasicSkills_v3` —— 6 站，全过记 1★
1. 发球落点·深区：真实发球进深区（x>380 且≤900）。
2. 扣球两条线：高点 J 平扣打深（x≥450），再高点 U 钉地板压前（x<600）。
3. 探头：第一触直接蓄力跳按 J 扣过网（落界内）。
4. 二触攻：二传自己第二触跳起按 J 攻过网（落界内）。
5. 高球·上冲够高：球比普通跳点高，跳后按住 W+Shift 上冲，高点按 J 扣过网。
6. 不抢球：这球归队友，先按 S 张臂让开；队友按 K 把球垫高。

### 24 进阶技巧 `Tutor03_Advanced_v3` —— 4 站，全过记 1★
1. 补扣：第一板跳起按 J；被拦回后再跳按 J 补扣过网（第二板须落界内）。
2. 空摘调整攻：二传跳起空中按 K 空摘；再切攻手高球按 J 打调整攻过网。
3. 高速弹反：高速训练球前蓄力跳，高点按 J 触发弹反。
4. 完美拦网：张臂已自动就绪；蓄力跳后空中按可用方式开窗，球撞手成功。
   - 未装 BetterPerfectBlock / 旧版 / 开了跳跃回退：空中再按跳跃键。
   - 装 BetterPerfectBlock 0.1.0 默认（仅技能键开窗）：空中按**技能键 R**；**不用改 BPB 设置**。
   - BPB 同时开启两种开窗：跳跃键或技能键 R 均可。
   - 玩家手动把两种开窗都关闭（非默认）：HUD 提示去“设置→操作”恢复一项或暂时停用 BPB，本站不通过。

**本版未落地（策划有、游戏内没有假装做）**：22 的发球后真实回位动作、多轮计时小考；23 的挑球、跳传、背传、假动作、打手出界、看拦网变线、提前起跳、助跑、冲刺扣、二触早攻、完整一触分配/保护站位多球；24 的同一颗真实拦回球补扣、同一颗连续物理球空摘调整攻、弹反→二触攻等连招、移动来球弹反；全体的每站跳过按钮、断点存档、金标/章印持久化、多球小考、多语言、配音立绘、Android 专门适配、回放隔离。详见 README 末尾与策划稿。

## 2. 安装与使用

- 同一 mod 仓库/名称升级到 **0.3.0**：在游戏内 **设置→模组市场** 刷新并更新 **BetterTutorial / 三关教学营**（或手动导入 `BetterTutorial.zip`；手动安装目录为 Windows `%APPDATA%\Godot\app_userdata\Cyber Volleyball\mods\BetterTutorial\`，重启游戏）。
- 进入 **闯关模式**第一页：共 24 张卡；原 21 张不变，末尾三张 **22 基础操作、23 基础技巧、24 进阶技巧**；悬停有简短中文提示。
- 上方比分板下方黑底金边 HUD：标题、一句短指令、`进度 n/N ｜ 站名/子步`、短反馈。按提示做，成功即下一站；全部站点通过才通关并写本关 1★。
- 键位按游戏实际 InputMap（PC 默认）：A/D 移动、Space 蓄力跳、Shift 冲刺、W 上、S 张臂、K 高传/垫球、J 平扣、U 钉地板、R 技能（仅 BPB 默认完美拦网站）、数字键 1/2 仅规则题作答。Android/手柄/自定义键位未实测。
- 无独立跳过按钮；完成前可用游戏菜单离开，不写该关星。失败只重来当前球/当前站。

## 3. 存档 ID 与旧版迁移（重要）

- 0.3.0 使用**全新关卡 ID**：`Tutor01_BasicOps_v3`、`Tutor02_BasicSkills_v3`、`Tutor03_Advanced_v3`；旧 `Tutor01_BasicOps / Tutor02_BasicSkills / Tutor03_Advanced`（0.2.0）及 `Tutor03_Control / Tutor04_Adapt / Tutor05_Clutch`（0.1.x）的 JSON/包装脚本已从包与仓库移除，不再注册。
- **旧 0.1.x/0.2.0 星键一律留档 inert**：不删除、不改写、不合并、不用于完成新关。旧星不会让 0.3.0 的新三关自动显示完成；新关必须在 0.3.0 把本站全部通过后写 `_v3` 键 1★。
- 旧星键是否存在都不出现幽灵卡：关卡列表由注册文件生成，恒为 24 张（旧 21 + 新 3）。测试预置全部旧键（含 0.1.x 三键与 0.2.0 三键）后仍 24 关/24 卡，旧键原样保留。若想清掉旧星键可自行备份后编辑存档，本 mod 不自动改玩家已有星。

## 4. 键位与机制事实（简要）

| 动作 | 默认键/动作名 | 说明 |
|---|---|---|
| 移动 | A/D（Left1/Right1） | 站内会检查左右位移 |
| 冲刺 | 按住方向+Shift（Dash1） | 地面横向冲刺；空中 W+Shift 为上冲（方向向上） |
| 蓄力跳 | 按住 Space（Jump1），松手起跳 | 本作跳跃只在落地时触发；无独立“第二次跳跃键”，空中上冲即 Jump 后 W+Shift，课堂以此教“二段跳”类移动 |
| 张臂 | S（Defend1） | 开启/关闭防御姿态；普通拦网站需张臂后起跳身体拦球 |
| 高传/垫球 | K（DefendDig1） | 接发地面垫高、基础二传、空摘、配合站 K |
| 平扣/钉地板 | J（SoftAtk1）/ U（HeavyAtk1） | 真实攻球动作；J 更深、U 更近网陡 |
| 技能 | R（Skill1，按实际 InputMap 读取） | 仅装 BPB 默认时用于完美拦网开窗；平时本教程不要求放角色技能 |
| 规则作答 | 数字键 1=对，2=错 | 仅站7；键盘/小键盘数字非 PC 触屏 |

- 所有球路由教学脚本喂球/定点/分段模拟：接发、二传、探头、二触攻、高球、补扣、空摘调整攻均不是完整对抗回合；24 补扣第一板后由脚本重喂“被拦回球”，空摘调整攻为两段喂球；弹反/完美拦网为定点训练球；22 三拍是分段喂球但第三拍真实过网落界内。均不是正式比赛或 AI 对抗。
- 完美拦网仍走官方 0.25s 窗口、−0.3 体力、成功恢复、金边/音高、0.6s 垫球锁；弹反仍为原生 `cur_atk_value=5000000`。

## 5. BetterPerfectBlock 兼容（保留 0.1.1 起）

- 进入 24 进阶技巧时读取 `perfect_block_skill_prehook` 组中**已生效**控制器 `_applied/_skill_triggers/_allow_jump`；从实际 `InputMap` 取 `Jump1/Skill1` 键名。分类提示见 §1 站4；默认 BPB 不改设置即可按 **R** 通过。
- 教程不改 BPB 文件/配置，不代玩家发送 Jump/Skill 输入，不直调 `_request_perfect_block`；完美拦网成功只认原生 `on_perfect_block_result(true)`，不限定哪个键。
- BPB 设置只在进入本关时读取一次；中途改设置请重进 24。仅实测 BPB 0.1.0 标准目录同装；未测其它改键/宏 mod 叠加。未装 BPB 的 native Jump 路径、BPB 开 `allow_jump_perfect_block=true` 的 Jump 路径均实测通过。

## 6. 真实 0.72.10 隔离回归（2026-12-23，D 盘 appdata）

真实 `D:/Steam/steamapps/common/Cyber Volleyball/game.exe` v0.72.10；`APPDATA/LOCALAPPDATA` 指向 `D:/dsh-data/cybervolley-collection/_tutorial_lab/<run>/AppData`，不改 C 盘真实存档/mod。探针放隔离 appdata；输入用 `InputEventAction`，BPB 默认完美拦网用原始 `R` 键 `InputEventKey`。日志见 `_tutorial_lab/v030_*`。

| 测试 | 结果 |
|---|---|
| 关卡注册/旧档 | `v030_list`：levels=24、cards_visible=24；L[21..23] = `Tutor01_BasicOps_v3 / Tutor02_BasicSkills_v3 / Tutor03_Advanced_v3`，卡面 **22 基础操作 / 23 基础技巧 / 24 进阶技巧**；旧 21 全在。`v030_legacy_save` 预置 0.1.x 三键 + 0.2.0 三键 + 旧关星：仍 24 关/24 卡，旧键原样未变。 |
| 22 基础操作 | `v030_basic5`：7 站全过；站2上冲事件、站3发球 x=414、站4接发/K二传、站5 S+普通拦网、站6三拍过网 x≈670、站7四题全对；`COMPLETE level=Tutor01_BasicOps_v3`、`{"Tutor01_BasicOps_v3":1}`、无脚本错误。 |
| 23 基础技巧 | `v030_skills1`：6 站全过；发球深区 x=421、J x=651/U x=359、探头 x≈668、二触攻 x≈588、高球上冲 x≈622、不抢球 S+队友 K；`COMPLETE level=Tutor02_BasicSkills_v3`、`{"Tutor02_BasicSkills_v3":1}`、无脚本错误。 |
| 24 进阶技巧（未装 BPB） | `v030_adv3`：4 站全过；补扣第二板 x≈659、空摘 py=-68+调整攻 x≈664、弹反 value=5000000、完美拦网原生 Jump `pb_result=true`；`COMPLETE level=Tutor03_Advanced_v3`、`{"Tutor03_Advanced_v3":1}`、无脚本错误。 |
| 24 进阶技巧（BT+BPB 0.1.0 默认） | `v030_adv_bpb`：BPB `skill_triggers=true allow_jump=false`；HUD 实际提示“蓄力跳；空中按技能键 R 开完美拦网（不用改设置）”；原始 R 键走 BPB → `pb_result=true`；四站全过 `COMPLETE` + `{"Tutor03_Advanced_v3":1}`、无脚本错误；BPB 配置未改。 |
| 24 进阶技巧（BPB 开跳跃回退） | `v030_adv_bpb_allowjump`：`allow_jump=true` → 提示“蓄力跳；空中按跳跃键或技能键 R 开完美拦网。”，Jump 路径 `pb_result=true`，四站全过、写 `Tutor03_Advanced_v3:1`。 |
| 旧内容 | 新 ID 不改 `Scene/Level/Levels` 内置 21 个资源、旧两关脚本、首页教程、home.gd；不写入 `PlayerSaving.tres`。 |

**未验证/限制**：真人试玩、时长/完成率统计未做（单关估算 22约4–6分钟、23约4–6分钟、24约3–5分钟，非实测人时）；Android/触屏数字键作答与手柄/自定义键位未测；BPB 两路都关的阻断只按代码提示（默认不受影响）；未叠加 BetterControls/其他改键 mod；未逐路径点菜单退出 UI（中途离开不写星由 `_finish(true)` 唯一入口与代码守卫保证）；不保证所有玩家都能在第一次时机成功——失败可重试本站球，不扣星。

## 7. 文件结构（12 文件）

```
BetterTutorial/
  config.json
  BetterTutorial.gd                         仅把三张新卡按钮/提示写成中文名
  cover.png                                 980×980 v0.3.0
  README.md / CHANGELOG.md
  Level/Levels/Tutor01_BasicOps_v3.json
  Level/Levels/Tutor02_BasicSkills_v3.json
  Level/Levels/Tutor03_Advanced_v3.json
  Level/Scripts/Tutor01_BasicOps_v3.gd
  Level/Scripts/Tutor02_BasicSkills_v3.gd
  Level/Scripts/Tutor03_Advanced_v3.gd
  Level/Scripts/tutorial_core.gd            HUD/信号采集/三关站点与 BPB 兼容；文件内保留旧 0.1–0.2 内部函数但未路由、不会显示旧文案或注册旧卡
```

不提供联机/正式排位改动；不改游戏安装目录。卸载/禁用后新卡不再出现；旧 `_v3` 星键留在 `LevelSaving.json`，重装同名 mod 恢复显示。
