# CrySirror Windows x64 验收记录

本页汇总 `CrySirror` 核心（开发构建 `0.2.0`）在 Windows x64 上的阶段性实测观察，供玩家与开发者参考。正式的逐发行版兼容性记录见 `compatibility/entries/`。

## 实测作品一览

| 作品 | 逻辑引擎 | 当前进展 | 实测说明 |
| --- | --- | --- | --- |
| 近月少女的礼仪 | QLIE | 多线通关（待核对盘版） | 日文版已跑完瑞穗、尤希尔部分正篇路线及多篇后日谈；其余正篇推进至中段或片尾。已修复早期冷启动分支存档丢失选项的问题；日文样本对应盘版待最终核对。 |
| 近月少女的礼仪 2 | QLIE | 可推进至中后段 | Full Voice 简中汉化版（配合 Luau 补丁）可正常显示对白与分支选项，Est 线推进至后段，Rumi 线已进入演唱会分支；尚未跑完全路线结局。 |
| 近月少女的礼仪 2.1 | QLIE | 日文版可通关 | 日文盘版已跑完 Est、Parma、Before 三条路线并返回标题；简中汉化资源支持通过 Luau 补丁导入。 |
| 近月少女的礼仪 2.2 | QLIE | 日文版可通关 / 简中可运行 | 日文盘版已通关 4 条后日谈与愚人节追加剧情；简中版可进入露米奈后日谈并推进对白，但部分台词仍会显示原始样式标签。 |
| 少女理论及其周边 | QLIE | 可推进至角色线 | 简中汉化版配合 Luau 补丁可推进至里想奈线，分支存档恢复后可继续正常选择。 |
| 少女理论及其之后的周边 | QLIE | 可读取存档推进 | 重新应用修订后的 Luau 补丁后，可正常读取 Bluette ANOTHER 快速存档并推进中文对白。 |
| D.C.4 Plus Harmony | ADV32 / CIRCUS | 开场可运行 | 可进入标题、开场 3D 场景及后续走廊/教室对白；默认 GPU 后端偶发设备丢失，切换低功耗优先的 Vulkan 后可稳定推进。 |
| H2O -FOOTPRINTS IN THE SAND- | BGI | 冒烟测试通过 | 已进入开场并正常显示剧情对白（仅验证至开头；完整通关记录见独立 `ethornell-rs` 核心）。 |
| Rewrite+ | Siglus | 冒烟测试通过 | 已进入日文剧情，正常显示对白与游戏内地图界面（仅验证至该片段）。 |
| とける風花とシロうさぎ | KiriKiri | 冒烟测试通过 | 通过 CrySirror 的 KiriKiri 路径已进入并推进实际对白（仅验证至开头片段）。 |
| Custom Order Maid 3D 2 | COM3D2 | 存档逻辑通过 | 原生存档槽读写往返及书签迁移测试通过（本项仅覆盖存档逻辑）。 |
| Alice In Cradle（试玩版） | Unity | 启动受阻 | 进入 `InputSystem` 初始化时因缺少托管枚举器方法停止（VNDB 无对应条目）。 |

## 暂缺样本说明

- **《装甲恶鬼村正》 / 《邪念篇》**：当前本地测试样本缺少 N2System 所需的 NPA 归档材料，暂未完成启动验证。
- **《LimeLight Lemonade Jam》**：已备妥测试样本，但留存日志尚不足以判定 CrySirror 运行状态；现有记录 [`entries/v56650/r136283/kirikiroid2-web/windows-x86_64-desktop.json`](entries/v56650/r136283/kirikiroid2-web/windows-x86_64-desktop.json) 对应的是另一核心。

---

相关链接：[ShinkiEMU 集成 PR #70](https://github.com/Project-Shinkirou/ShinkiEMU/pull/70) · [CrySirror 适配源码](https://github.com/Project-Shinkirou/CrySirror/tree/codex/shinkiemu-all-engines)
