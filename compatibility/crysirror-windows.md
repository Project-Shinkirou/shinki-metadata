# CrySirror Windows x64 验收记录

开发构建使用核心报告的版本 0.2.0。目录中的逐发行版记录注明了实际运行阶段。摘录覆盖此前实测过的作品，兼容性目录的条目按具体发行版建档。

| 作品 | 实际验收进度 |
| --- | --- |
| 近月少女的礼仪 | 日语样本跑完瑞穗和尤希尔部分正篇路线，以及多个后日谈。较早的构建从分支存档冷启动时丢失选项，动画时钟修复后，同一存档可恢复两项选择。正篇其余路线分别推进到中段或片尾，日文安装样本的盘版细分还待确认。 |
| 近月少女的礼仪 2 | Full Voice 简中汉化能显示对白和分支选项。Est 线推进到后段，Rumi 线进入演唱会分支。 |
| 近月少女的礼仪 2.1 | 日语样本跑完三条路线。简中汉化资源另行通过 Luau 导入。 |
| 近月少女的礼仪 2.2 | 日语样本完成四条后日谈与愚人节追加剧情。简中版进入露米奈后日谈，部分对白显示样式标签。 |
| 少女理论及其周边 | 中文剧情推进到里想奈线；分支存档恢复后可继续选择。 |
| 少女理论及其之后的周边 | 调整汉化资源后恢复 Bluette ANOTHER 的快速存档并推进中文对白。 |
| D.C.4 Plus Harmony | 进入开场 3D 场景和后续教室对白。更换为低功耗优先的 Vulkan 后继续运行。 |
| H2O -FOOTPRINTS IN THE SAND- | CrySirror 已显示实际剧情对白，验收止于开场阶段。已有独立的 Ethornell 通关记录。 |
| Rewrite+ | CrySirror 已进入日语剧情，显示对白和游戏内地图界面。验收止于该剧情片段。 |
| とける風花とシロうさぎ | CrySirror 的 KiriKiri 路径已进入并推进实际对白。验收止于该剧情片段。 |
| Alice In Cradle 试玩版 | Unity 进入 InputSystem 初始化时停止，运行时缺少托管枚举器方法。VNDB 无对应条目。 |
| Custom Order Maid 3D 2 | 原生存档槽往返及书签迁移测试通过。该项验收覆盖存档逻辑。 |

《装甲恶鬼村正》和《邪念篇》的本地样本缺少 N2System 所需的 NPA 输入材料。《LimeLight Lemonade Jam》已准备测试样本，留存的结果尚不足以确定 CrySirror 的运行状态。现有 [kirikiroid2-web 兼容性记录](entries/v56650/r136283/kirikiroid2-web/windows-x86_64-desktop.json) 是另一核心的结果。

[ShinkiEMU 集成 PR](https://github.com/Project-Shinkirou/ShinkiEMU/pull/70) · [CrySirror 适配源码](https://github.com/Project-Shinkirou/CrySirror/tree/codex/shinkiemu-all-engines)
