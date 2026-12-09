<a href="https://2026gamejam.osgame.org/"><img src="https://atompie.osgame.org/api/v1/promotions/9/revisions/14/image?file_id=2963" alt="2026 开源游戏开发大赛" width="100%" /></a>

# 春字微斜

![Godot 4.6.3](https://img.shields.io/badge/Godot-4.6.3-478cbf) [![代码采用 MIT 许可](https://img.shields.io/badge/Code-MIT-23704b)](LICENSE) [![美术、音乐和剧情权利保留](https://img.shields.io/badge/Game_content-Rights_reserved-845841)](ASSET-LICENSE.md)

## 游戏介绍

温州的采录员闻溪看见搭档第三次经过同一扇雨窗。她在旧图上签字救回了他。几百年前，一个叫冬生的孩子却走不过自家门槛。玩家随闻溪和精卫来到永昌堡，在三个更次中分配灯油、搭建守城设施，决定先迎回人家还是先护送书箱。每一队是否进门，都会改变归人簿最后留下的文字。

作品回应赛题「守·望」。桥上守的是具体的人与物。石塘每进门一户，阿砚才从碗里挪走一颗石子；芦汊的箱子送到里巷，冬生写给娘的信才能拆开。历史背景取材于温州永昌堡，精卫契约、时间回溯与角色经历是虚构故事。[历史出处与年代说明](史料说明.md)

## 启动与操作

- **Windows 10 / 11 x64。** 完整解压试玩包，双击 `Watchfort.exe`。游戏支持离线运行，使用鼠标和键盘。[下载 Windows 试玩包 v0.8.27](https://github.com/youchenghao2006-lab/watchfort/releases/download/v0.8.27/Watchfort-Windows-x64.zip)
- **从源代码运行。** 使用 Godot 4.6.3 Standard 导入本目录的 `project.godot`，等待资源导入完毕，按 F5。也可以在工程目录依次运行 `godot --headless --import` 和 `godot --path .`。
- **读故事。** 点书案的录音机或左侧开卷纸签。点击或按空格先补齐当页文字，再次推进。读完一段后出现分支。Tab 切换焦点，回车确认。Esc 关闭折页或打开暂停页，可调整阅读速度、连读、配乐开关及音量。
- **试塔防。** 点桌面水路图，选「城图推演 → 迎人学布防」。依阿缨的荐旗选台，查看塔的费用、用途和射程，点击建造，再让队伍启程。黄幡标出护送队伍，点击「入堡」可重新找到他们。石塘的兵营能拦住墨影，守卒接稳且邻灯够得着时可按 L 借灯。首更教学按 F 可用船帮接应。
- **继续或退出。** 失守时可以先看最后四秒城图，再按更印重新布防。重进书案可以续读，独立推演可以随时返回。按 Esc 打开暂停菜单，选择「退出游戏」，窗口关闭按钮也能退出。进度存于 Windows 的 `%APPDATA%\Watchfort`。[完整操作说明](READ_ME.txt)

[全部版本与历代 Windows 下载](VERSIONS.md) · [安装包 SHA-256 校验值](SHA256SUMS)

## 开源许可与参赛版本

本仓库的原创程序和技术文档以 MIT 许可证开放，可在保留许可声明的前提下修改、分发和商用。美术、配乐和剧情随完整工程提供，供下载、构建与试玩；相应权利人保留这些游戏内容的其他使用权。部分台词和乐谱直接写在脚本中，复用时可按游戏内容说明中的例子区分。[代码许可证](LICENSE) · [游戏内容使用说明](ASSET-LICENSE.md)

「一张白纸」以闭源作品参加 2026 开源游戏开发大赛综合赛道，于 12 月 6 日提交了 `v0.8.27`。本 GitHub 工程是团队投稿后开放的源码版本，基于同一份游戏代码。赛事页面记录的 AtomGit 发行版仍是比赛的固定评审版本。[参赛作品](https://atompie.osgame.org/assets/1460) · [评审发行版](https://atomgit.com/kong_meng_/watchfort-osgj2026/releases/v0.8.27)

## 第三方组件、素材与赛前基础

| 内容 | 来源与使用范围 |
| --- | --- |
| 引擎与其内置字体 | Godot Engine 4.6.3 Standard，MIT。引擎自带组件及默认主题所用的 Open Sans 字体分别遵循随附声明。Open Sans 为 SIL OFL 1.1。[Godot 版本版权清单](https://github.com/godotengine/godot/blob/4.6.3-stable/COPYRIGHT.txt) · [随附引擎许可](LICENSES/GODOT_COPYRIGHT.txt) |
| 中文字体 | 正文使用霞鹜文楷，篇章题字使用马善政，两款原版字库均为 SIL OFL 1.1。[霞鹜文楷及作者](https://github.com/lxgw/LxgwWenKai) · [文楷许可](LICENSES/LXGWWenKai-OFL.txt) · [马善政及作者](https://github.com/google/fonts/tree/main/ofl/mashanzheng) · [马善政许可](LICENSES/MaShanZheng-OFL.txt) |
| 历史与民俗资料 | 参考赛事所供王靖岳、王身康《永昌堡十三进士与抗倭纪略》及「汤和信俗」素材。游戏用剧情、地图与插画改编，书中扫描页、版画和照片均未打入游戏。地点、时代和虚构情节的区别可逐项查对。[史料说明](史料说明.md) |
| 美术与配乐 | 发行视听文件中计有 96 幅 PNG／WebP 游戏美术和 2 首本作合成的配乐。两首合奏使用程序编写旋律、生成乐器音色与混音。无角色配音。文件级出处和制作过程见 [制作署名](CREDITS.txt)。 |

赛前及既有工具单列：Godot 和 Windows 导出模板、两份中文字体及构建工具沿用既有工作区。剧情、城图塔防、护送与时间回溯均有本届开发记录。按本版交付的独立视听与字体文件计，外部引入的两款中文字体占 2/100；其余为 96 幅游戏画面与 2 首配乐。此统计按文件件数计算，引擎内置资源、源代码、工具和参考文献另列。

## AIGC 使用声明

参赛创作者决定游戏方向，提出将主角设为现代《山海经》契约师、时空回溯、历史服饰考据、塔防教学、兵营连携、静态事件 CG 和仅保留配乐等具体要求，并对迭代的场景、交互和声音提出修改意见。OpenAI Codex 辅助编写及修改剧情、GDScript、生成音乐的 Python 脚本、测试和制作记录。OpenAI 内置图像工具辅助生成场景、人物、事件 CG、设施和部分界面器物；构图、图层、取景与 Godot 实时动画经过迭代。早期版本曾试制 Kokoro 合成对白与拟音，当前评审包仅含背景配乐。[分项来源、作者与许可](CREDITS.txt)

