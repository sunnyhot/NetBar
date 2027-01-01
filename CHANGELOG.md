# Changelog

## Unreleased

## v0.45.2 (2027-01-01)

### Fix — 彩色角色下状态栏文字颜色跟随系统菜单栏

- 修复角色使用自定义颜色或彩色内置角色时，状态栏文字不再走模板图着色，深色菜单栏上仍显示黑色文字的问题；现在按状态栏实际外观解析系统文字颜色，并在菜单栏外观变化时自动重绘

### Changed — 升级统一为应用内更新

- README 移除 Homebrew「自动跟随最新 Release」的升级引导，补充应用内升级说明：应用启动后自动检查更新，也可在「偏好设置 → 关于 → 软件更新」或应用菜单手动检查，并直接下载、校验后覆盖安装并自动重启，不再需要执行 `brew upgrade`
- Homebrew cask 同步标记 `auto_updates`，`brew upgrade` 不再重复安装；cask 版本继续随 Release 同步，仅用于新安装。Homebrew 仍保留为安装方式

## v0.45.1 (2026-11-10)

### UI — 收窄菜单栏详情弹框

- 详情弹框默认宽度由 500 pt 调整为 420 pt，减少横向占用，窗口高度保持不变。
- 最小宽度同步由 480 pt 下调为 400 pt，避免旧约束阻止弹框收窄；同步更新布局宽度回归测试。

## v0.45.0 (2026-09-03)

### Cleanup — 详情窗口头部与信号图卡片压缩

- 详情窗口「活跃」头部卡片移除常规状态的装饰性副标题(异常事件消息保留),三个指标改单行「图标+数值」,约 116→95pt
- 「实时信号」卡片标题与时间窗说明合并单行,图高 110→96pt,约 178→148pt
- 收紧卡片间外边距,两块合计高度约 -20%

### UX — 应用流量面板体验优化

- **修复重开详情窗口闪烁**:暂停采样时重置差量基线并把旧列表置灰保留(「重新采样中」),新速率就绪后无缝换新,不再出现「旧列表 → 空态 → 新列表」
- **nettop 失败可诊断可重试**:spawn 失败/重启耗尽上报双语错误卡片;修复重启耗尽后无法再次启动的 bug;修复重启计数被 spawn 成功清零导致瞬死循环永不耗尽的问题;重启尝试期间保留数据不闪空态
- **列表稳定**:显示速率 EMA 平滑(α=0.4)、raw 空闲 3s 宽限期内行保留置灰、超期硬归零移出;排序与行指标改用平滑值;归因与汇总保持 raw 准确性
- **冷启动提速**:基线样本落地后立即跟随采样,首个真实速率不再等待下个定时器周期;加载态改旋转进度指示并加高度占位
- 搜索框增加清除按钮;面板直挂「隐藏系统进程」开关(与偏好设置同步);超过 18 行时显示截断提示
- 归因卡片精简为一句「应用合计约为接口总流量的 N%」,细节移入悬停 tooltip
- 无障碍:应用行合并朗读,首字母徽标对读屏隐藏

## v0.44.1 (2026-09-03)

### Fix — 上下行两行速率铺满状态栏高度

- 修复 0.44.0 将行距固定为原默认值(-2.0 压缩)导致两行速率缩成一团、挤在菜单栏中间的问题:此前自定义过行距的用户(正值铺开布局)观感回退
- 多行(上下行)布局改为行高均分状态栏高度——上行贴上、下行贴下,任意字号自动适配,不再依赖行距偏好
- 单行模式(仅下载/仅上传/总速率)渲染不变

## v0.44.0 (2026-09-03)

### Cleanup — 菜单栏偏好设置精简

- **移除**菜单栏背景设置(透明背景开关、背景颜色、不透明度):默认即透明,背景位图填充与流量脉冲高亮渲染路径一并删除,移除不可达的原生标题(nativeTitle)分支与 `StatusBarPulseRenderPolicy`
- **移除**「行距」滑杆:两行布局行高固定为原默认值 -2.0,不再暴露偏好
- **移除**「轮换角色池」:角色轮换始终在全部内置角色中进行,并从均匀随机抽取改为洗牌循环——每个角色每轮恰好出现一次,不再短期内反复出现少数角色、漏掉其余
- **解耦**角色颜色与系统文字颜色:选择角色颜色不再自动关闭「系统文字颜色」,移除相关橙色提示;角色颜色预设色块 9 个精简为 5 个(白/黑/红/绿/蓝)
- 偏好设置「菜单栏」Tab 结构重组:折叠区从 4 个合并为 2 个(「显示与布局」「角色与动画」);角色位置/朝向/大小与动画控件并入「角色」区;「对齐」仅在手动宽度下显示;修复区块标题重复渲染与卡片嵌套

## v0.43.1 (2026-08-05)

### Cleanup — 移除详情窗口的系统资源与接口诊断面板

- **移除**详情窗口底部的「系统资源」(内存/CPU) 卡片:CPU 项此前硬编码为 `nil` 永远显示「--」,内存与网络监控主题无关
- **移除**「主网络接口」卡片及其「高级接口诊断」:实时速率与接口名已在窗口头部展示(重复),累计接收/发送为开机累计(非今日数据),包计数为极小众诊断需求
- 删除 `InterfaceAndSystemPanel`、`SystemResourceSummary` 类型、`SystemResourceReading.readSystemSummary()` 协议方法及 `ApplicationTrafficState.systemResources` 字段
- 动画速度不受影响:仍由独立的系统级 Mach API(`SystemResourceSnapshot`)驱动

## v0.43.0 (2026-08-05)

### Cleanup — 历史统计精简为仅今日

- **移除**详情窗口的「最近 7 天」统计卡片,详情窗口只保留「今日统计」
- **移除**偏好设置中的「历史保留 N 天」步进器(7~30 天),历史开关文案改为「记录今日统计」
- 删除底层多日存储管线:`NetworkHistoryStore` 不再保留 `recentDays`/`retentionDays`,`rolloverIfNeeded` 跨天时直接重置今日(不再 push 到历史);`NetworkIntelligenceSettings.historyRetentionDays` 字段移除
- **保留**全时段动画播放计数(`animationPlaybackCountsByCharacter`),「最爱英雄」卡和角色播放次数仍按全时段累计,行为不变
- 旧版历史文件(`NetworkHistory.json` 中的 `recentDays`)在加载时被安全丢弃,今日数据与全局动画计数不受影响

### Performance — 优化菜单栏偏好设置滚动流畅度

- 预览动画的 Timer 改用 `.default` RunLoop 模式(原 `.common`),滚动偏好设置页时动画自动暂停,避免每帧在主线程重新执行 CoreGraphics 预览渲染;滚动停止后动画恢复

### Cleanup — 移除菜单栏预设

- **移除**菜单栏偏好设置中的「预设」(极简/上下行/总流量/应用关注/宠物模式) 下拉框
- 预设本质是一次性批量应用 6 个已有设置字段(显示模式/箭头/角色缩放等)的快捷方式,与下方详细控件完全冗余;且 `matching()` 反推逻辑因比对 `fontSize` 而在用户调字号后失效
- 删除 `MenuBarPreset` 枚举、UI 控件及 3 个测试;用户的现有设置全部保留,零迁移影响

### Cleanup — 移除「弹出位置」偏好 + 内存/CPU 排序与进程数

- **移除**「外观」中的「弹出位置」(左侧/右侧) 选项:详情窗口统一居中于菜单栏图标下方弹出，与系统 menu bar 行为一致
- 删除 `PopoverPosition` 枚举、偏好持久化、UI 控件及 `DetailsWindowLayout.HorizontalAlignment` 分支，回退到内联居中 clamp
- 已设过该偏好的用户会在升级后自动改为居中弹出

### Cleanup — 移除内存/CPU 排序模式、进程数显示及 per-app 资源读取管线

- **移除**应用列表的「内存占用 / CPU 占用」排序模式及其驱动的指标显示，应用列表统一按实时流量排序
- **移除**系统资源卡片的「进程 (Procs)」格
- 删除整条每进程资源读取管线:`ProcessResourceUsage`、`ApplicationResourceReading` 协议、`PSApplicationResourceReader`(`/bin/ps`)，以及 `ApplicationTrafficRate` 的 `residentMemory`/`cpuPercentage` 字段、`NetworkMonitor.resourceOnlyApplicationRates` 与 `groupApplications` 中的资源聚合
- 系统资源卡片仍显示系统级内存/CPU；动画速度不受影响，仍由系统级 Mach API(`SystemResourceReading`)驱动
- `SystemResourceSummary` 去掉 `processCount` 字段

- **移除**「外观」中的「弹出位置」(左侧/右侧) 选项:详情窗口统一居中于菜单栏图标下方弹出，与系统 menu bar 行为一致
- 删除 `PopoverPosition` 枚举、偏好持久化、UI 控件及 `DetailsWindowLayout.HorizontalAlignment` 分支，回退到内联居中 clamp
- 已设过该偏好的用户会在升级后自动改为居中弹出

## v0.42.1 (2026-08-04)

### Performance — 降低后台开销并提升交互流畅度

- 默认网络速度动画不再采集未使用的 CPU、内存与热状态指标；只有对应动画速度来源启用时才启动系统资源采样
- `nettop` 与进程资源读取改为并行执行，并减少应用流量刷新、历史配置和高流量检测造成的重复 SwiftUI 发布
- 网络采样与 RunCat 动画计时器接入 Common RunLoop 并配置容差，滚动详情、操作菜单时保持更新连续，同时允许系统合并唤醒
- 趋势图归一化数据移入展示模型统一计算，减少 SwiftUI 重绘期间的数组创建和重复遍历
- 偏好设置新增 `⌘1`～`⌘4` 页面快捷键；颜色预设支持键盘焦点和中英文 VoiceOver 标签
- 动画与材质遵循 macOS“减少动态效果”和“减少透明度”辅助功能设置，并新增采样策略、历史发布与图表数据回归测试

## v0.42.0 (2026-07-31)

### Cleanup — 精简无用功能与接线弹出位置

- **修复**「弹出位置」偏好:此前该设置在偏好设置中可选但完全不起作用,现真正控制详情窗口在菜单栏图标的左侧或右侧弹出,贴边时自动翻转到另一侧
- **精简角色颜色模式**:由 22 种收敛为 5 种(纯色 / 彩虹 / 霓虹 / 火焰 / 极光);已选用被移除模式的用户会平滑回退到纯色
- **移除「追踪眼睛」(Googly Eyes)角色**及其鼠标追踪、眨眼与热视线渲染等约 250 行输入监控代码
- **精简应用排序模式**:从 7 种收敛为 UI 实际暴露的 3 种(实时流量 / 内存占用 / CPU 占用),移除不可达的下载 / 上传 / 累计 / 名称排序
- **移除一次性 nettop 读取器**的死实例路径,保留并迁移其 CSV 解析为 `NettopLineParser`
- **移除 `NetworkIntelligenceCoordinator` 透传层和单 case 的 `NetworkAnomalyKind` 枚举**,高流量事件直接由 `StatusBarController` 转发到通知控制器
- 删除多处无引用的死代码:`refreshLoginItemStatus`、`CustomCharacterImageProcessor.clearCache`、`netBarPanelBackground`、`RunCatCharacter.resourceDir` 及若干无参 `title` 访问器
- 去重偏好设置中重复出现的角色颜色控件块
- 净删减约 1400 行代码,测试数 252 → 237

## v0.41.2 (2026-07-29)

### Cleanup — 收敛提醒命名与接口详情

- 将偏好设置中的“智能”改为更准确的“提醒与历史”，把“智能检测”收敛为持续高流量提醒
- 保留原有提醒阈值、通知授权和历史设置的数据结构，升级后不丢失用户配置
- 详情页默认只展示系统主网络接口；系统未标记主接口时，回退到当前活动接口或首个已识别接口
- 将完整接口列表、累计流量和收发包数移入默认收起的“高级接口诊断”，减少详情页视觉负担
- 补充中英文文案、展开控件无障碍提示、主接口选择测试和界面结构回归测试

## v0.41.1 (2026-07-29)

### Engineering — 并发、采样与 macOS 体验维护

- 清理严格并发诊断中的共享缓存、下载回调、Mach 页面大小和动画计时器警告
- 为应用流量采样增加 generation 校验，详情窗口关闭后丢弃仍在执行的旧采样结果
- 将状态栏设置、颜色策略、CoreGraphics 渲染以及更新 Release/UI/协调逻辑拆分到独立文件
- 补齐 Services、Edit、View、Window、Help 菜单，保存偏好窗口位置和尺寸，并完善状态栏及图标按钮的 VoiceOver 标签
- 同步项目地图、文件规模和当前 `0.41.1` 版本信息

## v0.41.0 (2026-07-27)

### Cleanup — 收敛智能告警与详情弹窗展示层

- 移除应用流量突增告警（应用维度的高流量提醒），异常检测只保留基于总流量的持续高流量提醒
- 移除网络掉线告警及掉线/恢复检测与冷却分支，避免在线状态抖动造成的误报与通知噪音
- 移除“智能状态栏模式 / 智能角色建议 / 异常标记 / Top 应用 / 应用历史排名”等智能设置项，状态栏不再随智能上下文自动变化
- 移除详情弹窗的 `NetworkSummaryPanel` 摘要面板和独立 `StatusBarPopoverContentView`、`StatusBarContextEvaluator` 等仅供智能模式使用的展示与评估层
- 移除已废弃的应用级 CPU/内存资源读取（`ApplicationResourceReader` 中的系统资源读取分支）、相关偏好与历史展示
- 移除独立的更新偏好视图，更新入口改由全局偏好统一管理；旧智能设置字段升级后会被安全忽略
- 精简 `NetworkIntelligenceModels`、`NetworkAnomalyDetector`、`NetworkHistoryStore`、`StatusBarStyle` 等模型与渲染分支，删除已废弃的 `NetworkHealthTests`
- 净删减约 3000 行代码及对应测试，保留基础网络监控、持续高流量提醒、历史统计、角色动画和自动更新

## v0.40.4 (2026-07-27)

### Cleanup — 精简详情弹窗状态卡片

- 移除重复展示本地接口状态的“网络可用”健康卡片，详情弹窗不再用大面积卡片重复说明系统接口可用
- 移除“网络状态正常”卡片及重复的智能设置入口，趋势图或首次引导现在直接承接顶部状态区
- 保留顶部最新异常提示、系统通知，以及菜单栏和智能角色使用的本地接口在线/离线反馈
- 清理仅供已删除卡片使用的原因、指标、建议、文案和测试，减少无效展示层与维护成本

## v0.40.3 (2026-07-27)

### Cleanup — 移除代理归因告警

- 移除基于单次采样和进程名关键词判断的代理/VPN 归因差异告警，避免旧应用样本与当前接口速率组合造成误报
- 移除对应偏好设置、异常事件、系统通知、健康原因映射和智能角色反馈
- 保留应用面板中的接口与应用流量覆盖率，以及代理/VPN、子进程和系统服务标签，继续作为只读归因说明
- 精简相关测试和项目文档，不保留已删除告警字段的兼容分支

## v0.40.2 (2026-07-27)

### Cleanup — 移除主动网络诊断

- 移除 DNS/HTTPS 主动探测、诊断调度、阈值评估和手动重测入口，不再产生额外公网请求
- 移除主动诊断偏好设置、同意说明、GitHub 参考目标及相关诊断输出
- 网络健康状态精简为本地接口“可用 / 离线”两态，保留异常提醒、智能菜单栏和角色反馈
- 删除旧主动诊断字段兼容测试，以及不再可达的“波动 / 较差”状态与展示分支

## v0.40.1 (2026-07-27)

### Cleanup — 精简智能与宠物功能

- 移除宠物状态、技能、提醒及其偏好设置和网络事件联动，减少常驻状态与维护成本
- 移除洞察事件流、洞察建议、聚合器及相关设置项，不再保留或展示异常事件卡片
- 保留网络异常检测、最新网络状态卡、系统通知、网络健康诊断与智能菜单栏反馈
- 旧版洞察设置字段升级后会被安全忽略，重新保存时不再写入

## v0.40.0 (2026-07-10)

### Feature — 网络健康层与智能菜单栏反馈

- 新增可解释的网络健康模型：`good`/`fluctuating`/`poor`/`offline` 四态，不显示伪精确的 0–100 分数
- 新增主动网络诊断（opt-in，默认关闭）：复用已用于更新的 GitHub 参考目标，测量 DNS 耗时、HTTPS 延迟和成功/失败次数；不上传任何流量、应用或浏览数据
- 详情弹窗趋势图下方新增健康摘要面板，首屏即可看到活动、健康状态、证据、主要原因和建议动作
- 主动诊断需明确同意后启用，同意页说明测量内容与隐私边界；可随时在偏好设置关闭
- 智能菜单栏与智能角色现由统一健康快照驱动：good 保留用户布局、fluctuating 琥珀强调、poor 珊瑚强调、offline 关键红并暂停角色动画
- 参考目标失败（本地路径仍可用）不会产生 offline；高流量/突增/代理归因只成通知，不自动降低健康状态
- 诊断调度自适应：弹窗可见 15s、后台 60s、降级验证 10s（最多 2 分钟）、低电量与锁屏暂停、唤醒即补测
- 新增 42 个网络健康单元测试（阈值边界、滞回、证据模式、调度、智能映射、设置向后兼容）

## v0.39.17 (2026-07-03)

### Enhancement — UI 视觉重构

- 将详情弹窗与偏好设置收敛为更克制的 macOS 原生网络仪表风格，减少大面积薄荷渐变和重卡片层级
- 新增共享信号色、上传、告警、危险和中性色 token，统一弹窗图表、状态 chip、应用流量、接口与系统资源面板
- 偏好设置改为更轻量的设置中心标题、分组选项和选中态，并新增源码边界回归测试锁定视觉体系

## v0.39.16 (2026-07-01)

### Fix — 菜单栏背景间距再收紧

- 将菜单栏背景胶囊左右内边距从 5pt 收到 3pt，减少开启背景时的横向占用
- 保持无背景状态、角色与速率文字间距、字体和行距不变，避免影响现有布局偏好
- 更新状态栏自动宽度回归测试，锁定背景态 3pt 紧凑内边距计算

## v0.39.15 (2026-06-29)

### Fix — 设置页面切换流畅度

- 为菜单栏实时预览新增签名缓存，避免偏好页小开关变化时重复执行状态栏 bitmap 渲染
- 移除内置角色选择网格的常驻 8fps 动画刷新，降低设置页打开后的主线程压力
- 状态栏角色动画配置改为按角色相关设置变化才重建，文字颜色、加粗、箭头等显示开关只触发必要重绘
- 新增设置页性能回归测试，锁定预览缓存、角色网格静态化和动画配置过滤行为

## v0.39.14 (2026-06-29)

### Enhancement — Living Signal UI 与弹窗流畅度

- 重新设计菜单弹窗与偏好设置视觉体系，加入 Living Signal 面板、实时信号图表、洞察卡片和更清晰的控制区层级
- 新增平衡模式状态栏信号策略，让菜单栏在异常、代理归因差异、上传高峰和总速率之间更稳定地切换重点信息
- 优化偏好设置 Tab 切换、菜单弹窗滚动和应用列表下滑性能，移除滚动热路径中的常驻动画、重材质和逐行异步图标加载
- 新增 UI 结构与滚动性能回归测试，锁定轻量 Tab、静态弹窗徽章和无常驻弹窗动画约束

## v0.39.13 (2026-06-24)

### Fix — 菜单栏背景宽度收紧

- 将菜单栏背景态左右内边距从 8pt 收到 5pt，减少开启胶囊背景时的横向占用
- 保持角色与速率文字之间的间距不变，避免影响当前动画角色布局
- 新增状态栏自动宽度回归测试，锁定背景态紧凑内边距计算

## v0.39.12 (2026-06-24)

### Fix — 轮换角色随机炫彩生效

- 修复轮换到“驯鹿与雪橇”这类黑色剪影角色时，随机炫彩仍显示为黑色的问题
- 将剪影角色切回模板染色路径，让动态颜色模式按渐变遮罩正常生效
- 新增菜单栏渲染回归测试，覆盖角色轮换与随机炫彩组合下的彩色像素输出

## v0.39.11 (2026-06-24)

### Enhancement — 角色轮换炫彩入口

- 在“动画与轮换”设置页新增角色颜色模式入口，开启角色轮换时也能直接切换彩虹、随机炫彩等动态颜色
- 将角色页与轮换页的颜色模式选择器改为共享组件，避免两个入口后续行为不一致
- 新增偏好入口回归测试，确保轮换页持续暴露共享的角色颜色模式设置

## v0.39.10 (2026-06-23)

### Fix — 菜单栏弹框与应用列表流畅度

- 应用列表图标解析改为后台异步执行，避免多行应用 badge 同时查询图标时阻塞主线程
- 详情弹框活动监控移除高频鼠标移动事件，并对自动关闭计时器刷新做节流，降低滑动和悬停时的主线程压力
- 新增图标异步解析和弹框活动刷新策略回归测试，防止后续改动重新引入卡顿

## v0.39.9 (2026-06-22)

### Enhancement — 菜单栏详情下滑流畅度与智能角色

- 详情窗口打开时延后接口刷新和应用级采样，避开首帧下滑动画，降低点击菜单栏后的卡顿感
- 详情页滚动内容改为懒构建，应用图标改为延后解析并复用缓存，保持视觉不变同时减少首屏主线程压力
- 智能菜单栏优化异常/应用样本的新鲜度判断、高流量阈值、自动宽度和总速率可见性
- 新增智能角色推荐开关，并扩展柴犬、兔子、企鹅、咖啡杯、小云朵、小盆栽 6 套可爱宠物/小物件角色
- 更新发布链路文档，补充本地打包、GitHub Release workflow 和 LaunchServices 调试坑点

## v0.39.8 (2026-06-22)

### Fix — 恢复 Release Bundle 签名

- GitHub Actions release 构建默认恢复完整 App bundle ad-hoc 签名，避免下载包被 Gatekeeper 判定为 damaged
- 保留 4K CodeDirectory page size，避免此前默认重签 page size 导致的启动失败风险

## v0.39.7 (2026-06-22)

### Fix — Release 构建兜底

- 取消 GitHub Actions 环境下自动启用 universal build，避免当前 release workflow 在构建阶段失败
- 保留显式 `NETBAR_BUILD_UNIVERSAL=1` 的本地/CI 架构校验入口，后续可在具备 runner 支持时重新开启

## v0.39.6 (2026-06-22)

### Fix — Release 安装包兼容性

- Release 构建改为 universal app，避免 Intel Mac 更新到 arm64-only 安装包后无法打开
- 自更新安装改为整包替换，保留 App bundle 签名结构并清理 quarantine 属性
- 更新安装前校验下载 App 是否支持当前 Mac 架构，避免安装不兼容版本
- 构建脚本保留 Developer ID 签名参数入口；当前无 Developer ID 时继续发布未公证包

## v0.39.5 (2026-06-17)

### Fix — Release 发布校验修正

- Release workflow 增加发布包签名策略校验，明确区分完整 app bundle 签名和 SwiftPM linker-signed 发布包
- 本地 `package-release.sh` 同步执行发布包校验，避免打包日志误导为已完成 strict bundle signing
- 保持 GitHub Actions 作为 release 资产上传方，避免手动创建 release 导致发布者显示不一致

## v0.39.4 (2026-06-17)

### Fix — 炫彩角色轮廓保真

- 全彩内置角色使用炫彩模式时保留原始明暗、阴影和暗部轮廓，避免小尺寸角色被渐变重染后糊成一团
- 角色选择网格为全彩角色预览增加轻微对比阴影，提升浅色卡片中的辨识度
- 新增全彩内置角色回归测试，覆盖带暗部细节的 RunCat 资源在炫彩渲染后的轮廓保留

## v0.39.3 (2026-06-16)

### Enhancement — 性能优化与后台开销收敛

- 新增统一采样策略，按详情窗口可见性、低电量和锁屏状态动态控制接口、应用流量和系统资源采样
- 应用级流量采样仅在详情窗口需要时运行，降低后台 `nettop` 和进程资源读取开销
- 历史统计改为批量延迟写盘，并在停止、退出和清空历史时强制落盘，减少频繁磁盘 I/O
- 状态栏 RunCat 动画复用主监控器的系统资源快照，避免重复 CPU/内存/热状态采样
- 状态栏渲染新增有界图片与文本布局缓存，减少重复 CoreGraphics 绘制和文字测量
- 详情窗口应用流量与趋势图改用 presentation model 预计算，减少 SwiftUI body 中的重复过滤和汇总

## v0.39.2 (2026-06-15)

### Fix — 启动稳定性补丁

- 延迟初始化系统通知中心，避免 App 启动早期被通知框架打断
- Release 构建保留 SwiftPM linker-signed 可执行文件，避免手动重签后的 app bundle 在新系统上启动即退出
- 自更新允许 SHA-256 校验通过的 SwiftPM linker-signed app 包继续安装
- 自更新安装时逐项复制 App bundle，避免整包复制带来的 LaunchServices 启动异常
- 继续包含 v0.39.1 的 RunCat 炫彩角色扩展与 3 套新增角色资源

## v0.39.1 (2026-06-15)

### Enhancement — RunCat 炫彩角色扩展

- 除寿司外，所有内置 RunCat 角色都支持角色颜色模式
- 彩色内置角色现在会真正应用纯色、渐变和动态炫彩渲染
- 新增水晶炫彩、星辉流彩、幻影炫彩 3 种高饱和动态颜色模式
- 新增棱镜狐、星辉幼龙、幻彩史莱姆 3 套内置动画角色
- 改进开发和测试环境下的 RunCat 资源加载 fallback

## v0.39.0 (2026-06-15)

### Enhancement — 产品全能增强

- 新增洞察事件流，用可读文案解释高流量、应用突增、断流/恢复和代理/VPN 归因差异
- 新增智能菜单栏模式，可按当前网络状态突出异常、上传、总流量或 Top 应用
- 历史统计扩展为最近 30 天本地估算账本，包含峰值和应用累计排行
- 新增诊断与健康摘要，便于排查更新、采样、通知权限和历史文件状态
- 宠物系统新增活跃等级和可配置的网络状态反馈

## v0.38.7 (2026-06-12)

### Enhancement — 更新校验与稳定性优化

- 自动更新会校验 `latest.json` 中声明的安装包 SHA-256，校验不通过时阻止解压和安装
- 修复省电模式重排定时器后可能在详情窗口隐藏时启动应用流量采样的问题
- 清理 macOS 13 目标下的 Swift 并发与 MainActor 编译警告
- Release 构建中 codesign 失败默认中止，避免静默生成未签名产物
- 新增更新包校验和省电采样调度回归测试

## v0.38.6 (2026-06-11)

### Enhancement — 最爱英雄里程碑特效

- 最爱英雄累计播放达到 5w、10w、50w、100w 时展示不同等级特效
- 今日统计的最爱英雄卡片会随里程碑切换图标、渐变描边、背景微光和呼吸光影
- 新增里程碑阈值测试，覆盖各等级边界与卡片绑定逻辑

## v0.38.5 (2026-06-11)

### Enhancement — 最爱英雄文案更新

- 今日统计卡片标题从“最爱角色”改为“最爱英雄”
- 英文标题同步从 “Favorite” 改为 “Favorite Hero”

## v0.38.4 (2026-06-10)

### Enhancement — 最爱角色累计统计

- “最爱角色”改为按历史累计播放次数统计，不再跟随今日统计重置
- 菜单栏角色设置中的播放次数改为展示累计播放次数
- 保留今日统计中的动画播放总数，继续按当天口径展示
- 兼容旧数据：首次加载时会把已有今日和最近记录合并为累计角色播放统计

## v0.38.3 (2026-06-10)

### Enhancement — 角色播放统计升级

- RunCat 动画播放次数改为按角色分别累计，同时保留今日总播放次数
- 今日统计新增“最爱角色”，展示当天播放次数最高的角色和次数
- 菜单栏角色设置中为内置角色和自定义角色显示今日播放次数
- 删除过的自定义角色在历史统计中会显示为“已删除角色”，避免误归到默认角色

## v0.38.2 (2026-06-10)

### Enhancement — 今日统计与接口明细优化

- 今日统计新增 RunCat 动画播放次数，按角色完整循环次数累计并持久化
- 接口明细自动隐藏当前没有上下行流量的网络接口，降低空闲接口干扰
- 当前无活动接口时展示更准确的空状态文案

## v0.38.1 (2026-06-08)

### Bug Fix — 更新检查 504 兜底

- 修复 Swift URLSession 访问 GitHub Release 下载端点可能持续返回 HTTP 504，导致无法发现新版本的问题
- 更新检查遇到 GitHub Release 资产 5xx 或网络瞬断时，会退回 GitHub Releases API 获取最新版本信息
- 更新请求改用临时 URLSession 并禁用缓存，避免旧的错误响应影响后续手动检查

## v0.38.0 (2026-06-08)

### Enhancement — 网络智能提醒与历史统计

- 新增异常检测：高流量、应用突增、断流/恢复、代理/VPN 归因差异
- 新增首次通知引导和可控的 macOS 系统通知
- 新增今日估算、最近 7 天汇总、实时 Top 和今日应用 Top
- 新增菜单栏内置预设：极简、上下行、总流量、应用关注、宠物模式
- 宠物会在网络异常时给出轻量解释，并根据今日网络活动调整状态

## v0.37.1 (2026-06-08)

### Bug Fix — Dock 隐藏与角色帧顺序稳定性

- 修复切换到“仅菜单栏”后 Dock 图标可能无法立即隐藏的问题
- 将 Dock 设置改为明确的“显示 Dock 图标 / 仅菜单栏”模式选择，避免开关语义混淆
- 修复自定义角色帧序列并发处理后顺序不稳定的问题，避免动画帧和测试随线程调度随机乱序
- 新增 Dock activation policy 发布时序回归测试

## v0.37.0 (2026-06-03)

### Enhancement — 应用流量归因与监控视图升级

详情弹框的应用流量展示进一步对齐常见 macOS 监控软件：既显示当前活跃应用，也解释为什么应用汇总和接口总流量可能不一致。

- 新增应用级归因卡片，展示接口总速率、应用汇总速率和归因覆盖率
- 自动标记代理/VPN、子进程和系统服务，帮助识别流量被代理进程或 Helper 进程承接的情况
- 实时流量列表继续隐藏没有上下行速率的应用，避免 `0 B/s` 进程干扰判断
- 趋势图支持 90 秒、5 分钟、15 分钟窗口切换，历史缓存扩展到 15 分钟
- 菜单栏新增内容模式：上下行、仅下载、仅上传、总流量，可在偏好设置中切换
- 新增归因、历史窗口和菜单栏内容模式的回归测试

## v0.36.7 (2026-06-03)

### Bug Fix — 应用实时流量不再空列表

修复详情弹框中系统总流量有数据，但应用实时流量列表长期显示“暂无应用流量”的问题。

- 应用流量采样改为通过 macOS `script` 给 `nettop` 分配伪终端，避免 `nettop` 写普通 pipe 时长时间缓冲不输出
- 读取层改为后台 POSIX 流式读取，应用行会在 `nettop` 输出后立即进入解析
- 解析层兼容 `script` 输出中的 CRLF 和终端退格控制字符，避免产生 `^D` 等假应用
- 详情弹框可见时应用流量改为 1 秒采样，实时模式更接近常见监控软件的刷新节奏
- 新增回归测试，验证终端背书的 `nettop` 输出能在短时间内读到应用 CSV

## v0.36.6 (2026-06-03)

### Bug Fix — 实时流量应用列表口径

修正详情弹框中实时流量模式的应用列表展示口径，避免没有实时上下行的应用干扰判断。

- 实时流量模式只显示当前存在下载或上传速率的应用
- `0 B/s` 的资源进程不再出现在实时流量列表中
- 应用级汇总改为按当前可见应用计算，和列表口径保持一致
- 内存占用、CPU 占用模式继续显示无网络流量但有资源数据的应用

### Enhancement — 升级弹窗展示真实更新内容

升级弹窗和 GitHub Release 现在会展示本版本的实际更新内容，而不是泛泛的版本占位文案。

- Release workflow 从 `CHANGELOG.md` 自动抽取当前 tag 对应的更新内容
- `latest.json.notes` 写入真实更新内容，App 检查更新时会直接展示
- GitHub Release 正文同步使用同一份更新内容
- 如果 changelog 缺少对应版本内容，Release workflow 会失败，避免发布空更新说明

## v0.36.5 (2026-06-03)

### Bug Fix — 应用流量弹框永久读取中

彻底修复详情弹框中应用流量区域可能一直显示“正在读取应用流量”的问题。

- `ps` 资源读取改为边运行边读取 stdout，避免进程输出较多时 pipe 塞满导致采样任务卡死
- 给 `ps` 读取增加超时保护，异常情况下不再阻塞后续应用流量刷新
- 应用流量空结果完成后立即退出 loading 状态，后续后台重试不会让弹框重新卡在“获取数据中”
- 关闭弹框或暂停采样时同步清理应用流量 refreshing 状态

## v0.36.4 (2026-06-02)

### UI — 应用指标切换精简

精简详情弹框中的应用指标下拉菜单，只保留用户常用的三种展示方式。

- 下拉菜单仅显示 `实时流量`、`内存占用`、`CPU 占用`
- 切换到哪个指标，应用级汇总和每一行应用数据就只显示对应指标
- 旧版本保存的下载、上传、累计流量、应用名称排序会自动回退到 `实时流量`

## v0.36.3 (2026-06-02)

### Bug Fix — 应用资源数据与流量汇总

修复详情弹框中选择“内存占用”或“CPU 占用”时，应用列表无法显示资源数据的问题。

- 将 `ps` 读取到的进程内存/CPU 数据合并进应用列表，即使 `nettop` 暂时没有应用流量行也能展示
- 避免同一 PID 同时出现在 `nettop` 和 `ps` 时重复计入应用级流量汇总
- 应用流量采样时间改用 `NetworkMonitor.now`，让速率计算和测试注入保持一致

## v0.34.6 (2026-05-23)

### Enhancement — 规范版本号显示格式

统一 About 页面和设置页的版本号为语义化 `v{major.minor.patch}` 格式，从 Info.plist 动态读取。

- 修改 About 页 fallback 版本号从硬编码 `0.33.0` 改为 `0.0.0`
- 给 AppUpdater 的 `currentVersionText` 添加 `v` 前缀显示

### 涉及子 issue

- [LUC-224](mention://issue/837789ec-8957-47bc-bf90-e623afb8c02b) 规范 About/设置页版本号为动态语义化显示

## v0.34.5 (2026-05-22)

### Bug Fix — CI 测试修复

修复 CI 中两个预已存在的测试失败，使 release workflow 能正常通过。

- 修正 `testDetailsWindowAutoDismissInterval` 期望值 10→30（匹配实际 autoDismissInterval）
- 修正 `testNetworkTotalsExcludeVirtualProxyInterfaces` 为 async 测试（refresh() 内部是 Task.detached 异步执行）

### 涉及子 issue

- [LUC-192](mention://issue/7cfdc145-9449-401b-bf0d-85bda02f9f17) 角色眼睛状态Bug：鼠标点击任意区域后眼睛闭合，松开后未恢复睁开

## v0.34.3 (2026-05-22)

### Bug Fix — 角色眼睛点击后不恢复睁开

修复角色眼睛在鼠标点击任意区域后闭合，松开后无法恢复睁开状态的 bug。

- 拆分 Down/Up monitor installer，使 mouseUp 事件被正确监听
- 移除 toggleDetailsWindow 中多余的 triggerGooglyEyesBlink() 调用

### 涉及子 issue

- [LUC-193] 修复 googly eyes mouseUp 事件监听缺失


## v0.34.2 (2026-05-21)

### Bug Fix — 开机自启动 Dock 图标问题

修复"开机自启动 + Dock 不显示"配置下，Dock 图标残留和点击弹出不可操作窗口的两个 bug。

- 修复 `applicationShouldHandleReopen`：只在 `showsDockIcon == true` 时才弹出窗口
- 延迟重申 activation policy：确保开机自启动场景下 Dock 图标正确隐藏

### 涉及子 issue

- [LUC-191] 修复开机自启动后 Dock 图标残留 + 点击弹出不可关闭窗口


## v0.34.1 (2026-05-21)

### Bug Fix — Googly Eyes Click Interaction

Fixes the googly eyes character interaction so the eye open/close state correctly tracks the mouse button state.

- **mouseDown/mouseUp tracking** — Replace the hardcoded 160ms blink-reset timer with proper mouseDown → close eyes, mouseUp → open eyes event handling
- **Remove blinkResetTask** — Eliminate the `blinkResetTask` timer that caused eyes to automatically reopen regardless of mouse button state
- **Dual-callback GooglyEyesClickMonitor** — Refactor `GooglyEyesClickMonitor` to support separate `onMouseDown` and `onMouseUp` callbacks with 4 event monitors (globalDown + localDown + globalUp + localUp)
- **New `endGooglyEyesBlink()` method** — Clean eye-opening method called on mouseUp, replacing timer-based reset
- **Test updates** — Update tests to verify mouseDown/mouseUp event separation and 4-monitor installation/removal

## v0.34.0 (2026-05-21)

### UI — Preferences Window Refactor

Settings page restructuring: split the monolithic PreferencesWindowController into modular files and redesign the UI.

- **File splitting** — Split `PreferencesWindowController.swift` (1277 lines) into 11 focused files under `Sources/NetBar/Preferences/`
- **UI redesign** — Redesigned preferences views with collapsible sections and improved layout
- **Animation interaction** — Improved menu bar animation preferences with conditional animations
- **Character grid** — New `CharacterGridCard` and `ColorSwatch` components for character selection

## v0.33.1 (2026-05-21)

### Bug Fixes — Popover Speed Display & Interaction

Fixes for three user-reported issues with the network speed popover.

- **App-level speed summary row** — Add a summary row in the application traffic list showing aggregated app-level download/upload speeds, so users can compare against the interface-level total in the header
- **Interface-level explanation text** — Add subtle explanation text below the header speed cards clarifying that the total speed is measured at the interface level and may differ from app-level totals
- **Auto-dismiss logic fix** — Popover no longer auto-dismisses while the user is actively interacting with it; auto-close timer now only activates after the user leaves the window
- **Right-aligned speed values** — Fix inconsistent alignment of speed values in the application traffic list using fixed-width trailing alignment


## v0.33.0 (2026-05-20)

### Performance — Cache & Power Optimization

Targeted caching and power-management optimizations to reduce CPU, energy, and IPC overhead.

- **Display name cache** — Cache `NSRunningApplication` display name lookups by PID, eliminating repeated system IPC calls on every 5-second nettop sampling cycle
- **System process classification cache** — Cache `isLikelySystemProcess()` results by application ID, avoiding repeated string normalization and set lookups on every SwiftUI layout pass
- **App icon cache** — Cache resolved application icons by PID, preventing repeated disk I/O and IPC from SwiftUI view body evaluations when the popover is visible
- **Screen lock full stop** — Stop all network monitoring timers and nettop processes when the screen is locked; resume automatically on wake for zero CPU/energy footprint during lock


## v0.32.0 (2026-05-19)

### Battery Optimization — Adaptive Power Management

Comprehensive battery optimization: adaptive sampling, animation frame rate scaling, system state awareness, and on-demand nettop.

- **[LUC-121] Adaptive sampling interval** — NetworkMonitor dynamically adjusts sampling frequency: idle → 3s, low traffic → 2s, high traffic → 1s; power-save mode doubles all intervals
- **[LUC-123] Adaptive animation frame rate** — RunCat animation scales FPS based on network activity: idle → static/0.5fps, active → full FPS; GooglyEyes mouse dedup + distance-based frequency switching
- **[LUC-126] System state awareness** — Low Power Mode detection + screen lock monitoring; auto-pauses animation and reduces sampling when screen is locked or battery is low
- **[LUC-128] Render coalesce optimization** — StatusBarController render coalesce strategy improved to reduce unnecessary redraws
- **[LUC-129] nettop on-demand sampling** — Application traffic sampling pauses/resumes on demand; nettop process stops when not needed
- **[LUC-131] nettop visibility integration** — nettop process auto-starts when traffic detail window opens and stops when it closes, via `isApplicationTrafficVisible` property
- **[LUC-133] GooglyEyes smart refresh** — Mouse position dedup (< 1pt threshold) + distance-based frequency scaling (near → 15fps, far → 3fps)
- **[LUC-134] PetController write reduction** — Dirty flag + batch save reduces UserDefaults write frequency for pet state

Expected improvement: ~70% CPU wake reduction during idle; zero extra power consumption when screen locked or low power mode.

## v0.31.0 (2026-05-19)

### Performance — Long-running Energy Optimization

Fixes high energy consumption and device overheating during extended use.

- **[LUC-108] StreamingNettopReader incremental parsing** — Replaced full-string O(n) parse with incremental line-by-line parsing, eliminating CPU/memory growth over time
- **[LUC-109] Render throttling + FPS cap** — Capped status bar rendering at 10fps; added render coalescing to merge rapid state changes into single draw calls
- **[LUC-110] Rendered image cache** — Added LRU cache (12 entries) for rendered status bar images, reusing bitmap output for repeated animation frames
- **[LUC-112] Gradient tint cache** — Added caching for `tintImageGradient()` results, avoiding repeated NSBitmapImageRep + gradient + alpha mask creation per frame
- **[LUC-113] Combine deduplication + debounce** — Added `removeDuplicates()` on snapshot stream; debounced settings/custom character changes at 100ms to suppress redundant re-renders
- **[LUC-114] GooglyEyes throttle 30fps→15fps** — Reduced GooglyEyes timer from 30fps to 15fps; added automatic pause when app moves to background

## v0.30.2 (2026-05-19)

### Bug Fixes

- **[LUC-105] Fix startup crash in Dictionary.merge** — Updated `NetworkMonitor` to use `uniquingKeysWith` to handle duplicate keys safely without throwing assertion failures.
- **[LUC-106] Optimize ApplicationTrafficReader.parse()** — Added deduplication using `id` in `StreamingNettopReader` to ensure robust dictionary initialization.

## v0.30.1 (2026-05-18)

### Bug Fixes

- **[LUC-104] Fix auto-update download validation** — Fixed validation to properly skip older builds from GitHub releases.

## v0.30.0 (2026-05-19)

### Performance — Comprehensive Optimization Round

- **[LUC-99] Async network refresh + primary interface cache** — Moved `getifaddrs()` + `SCDynamicStore` reads off main thread to `Task.detached`; cached primary interface name to avoid redundant system calls every second
- **[LUC-100] Persistent nettop process** — Replaced per-sample `fork+exec` of `/usr/bin/nettop` (every 5 seconds) with a single persistent process, eliminating ~720 process spawns per hour
- **[LUC-101] Formatters cache + ring buffer** — Cached `NumberFormatter` instances; replaced `Array.removeFirst()` O(n) with O(1) ring buffer for 90-second network history
- **[LUC-103] Async custom character image processing** — Offloaded image resize/color processing to background queue with persistent disk cache
- **[LUC-95] NSCache for character/tint images** — Added in-memory image cache for animation frame reads and tint bitmap operations, eliminating repeated disk I/O and per-frame bitmap creation at 24 FPS
- **[LUC-97] Dynamic color pipeline decoupling** — Reduced dynamic color update rate from 20 Hz to 4 Hz; decoupled color and position pipelines to prevent redundant full re-renders

## v0.29.4 (2026-05-18)

## v0.29.4 (2026-05-18)

### Performance

- **Settings menu bar tab optimization** — Eliminated lag in the Preferences → Menu Bar tab:
  - Isolated 8 FPS animation timer into dedicated sub-views (`AnimatedPreviewSection`, `AnimatedCharacterCatalog`) to prevent full `MenuBarPreferencesView` re-render on every frame tick
  - Added `NSCache` for character preview icons, eliminating repeated disk I/O per frame (previously 27 × disk reads per tick)
  - Replaced per-character `String.split` + `map` + `contains` in rotation pool with `Set<String>` lookup (O(n) → O(1) per check)

- Related issues: LUC-91, LUC-92, LUC-93

## v0.29.3 (2026-05-18)

- Fix: restore Pet system, RunCat resources, and tests from v0.28.9
- Fix: add entitlements and Gatekeeper workaround docs

## v0.29.2 (2026-05-18)

- Fix: ensure appearance mode immediately applies to all UI surfaces

## v0.29.1 (2026-05-17)

- Fix: optimize appearance mode switching to eliminate lag

## v0.29.0 (2026-05-17)

- Initial tracked release
