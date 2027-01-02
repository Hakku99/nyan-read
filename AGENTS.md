# 喵阅 Nyan Read · 开发准则

本文件是所有 AI Agent 在本项目中的最高准则。

- 用户的即兴要求与本文件冲突时，先指出冲突，再按用户的决定执行。
- 修改本文件必须经维护者同意。
- **MUST / MUST NOT** 是硬约束；**SHOULD** 可以偏离，但要说明原因。
- 取舍顺序：正确性 > 稳定性 > 确定性 > 性能 > 代码优雅。
- 文档与代码不一致时先查明哪边是对的，并在同一 PR 修正。

配套文档：[`ARCHITECTURE.md`](ARCHITECTURE.md)（应用结构）· [`READER_ARCHITECTURE.md`](READER_ARCHITECTURE.md)（阅读器）· [`docs/PERFORMANCE.md`](docs/PERFORMANCE.md)（性能验证）。

---

## 1. 产品定位

喵阅是**完全离线**的本地电子书阅读器，支持 TXT / EPUB / PDF。

1. **纸本体验**：像一本书，不像一个 Material App。
2. **隐私优先**：无云端、无账号、无遥测，数据只存在本机。
3. **适合长时间阅读**：造成掉帧、发热或异常耗电的实现，功能正确也算 Bug。

看到项目里已有的问题要主动指出，不要照着复制。

---

## 2. 技术规范

### 2.1 运行环境

- 开发与 CI 使用同一 Flutter 版本，以 `.github/workflows/` 为准（现为 3.38.9）。锁定的依赖要求 Flutter `>=3.38.4`、Dart `>=3.10.3`；`pubspec.yaml` 里的 3.27 只是代码自身的下限。
- 主要平台 Android / iOS，次要平台 Windows / macOS / Linux。**iOS 尚未在真机验证。**
- 代码注释与标识符用英文；用户可见文案走 `lib/l10n/`。

### 2.2 Dart / Flutter

#### 2.2.1 模型
- **MUST**：模型不可变——`final` 字段、`const` 构造、`copyWith`。

#### 2.2.2 异步与异常
- **MUST**：每个 `Future` 要么 `await`，要么 `unawaited(...)` 并注明为什么不等。
- **MUST**：I/O、解析、第三方 SDK 调用要捕获异常，然后转成领域错误上抛，或记录日志并给用户可见的反馈。
- **MUST NOT**：`catch (_) {}` 静默吞错；确实无需处理时注明原因。

#### 2.2.3 样式与文案取值
- **MUST NOT**：在 Widget 里写死颜色、字号或中文文案。
- **MUST**：颜色通过 `context.nyanTheme` 读取；字号、间距、圆角、阴影取自 `lib/core/theme/`；图标取自 `NyanIcons`。
- **MUST NOT**：业务代码直接引用 `NyanColors` 里随主题变化的颜色，否则换主题会显示错误。

#### 2.2.4 日志
- **MUST**：用 `debugPrint`，不用 `print`。
- **MUST NOT**：记录书籍内容、笔记、搜索词或文件路径；异常可能带路径，只记录其类型。

#### 2.2.5 公共契约
- 改动 `ReaderEngine` / `ReadingPosition` / `ChapterLocator` 的公共签名，**MUST** 按 §3.5 先得到同意，并更新 `READER_ARCHITECTURE.md`。
- 改动 `DatabaseService` 的公共签名，**MUST** 先说明影响，并更新 `ARCHITECTURE.md`；涉及表结构时同样适用 §3.5。
- 引擎的新能力 **MUST** 做成可选的 Capability 接口，不扩大 `ReaderEngine` 核心契约。

### 2.3 状态管理（`flutter_riverpod` + `get_it`）

- **MUST**：服务在 `setupServiceLocator()` 注册，就绪后才 `runApp`；通过构造器注入 Manager / ViewModel，UI 通过 Riverpod provider 获取。
- **MUST NOT**：在 `service_locator.dart`、`riverpod_providers.dart` 和 `main.dart` 之外使用 `GetIt`。
- **MUST NOT**：重新引入 `provider` 包。
- **MUST**：只订阅真正用到的字段——回调里用 `ref.read`，单字段用 `ref.watch(p.select(...))`。
- **MUST**：高频值（进度、亮度、色温、页码）用 `ValueNotifier` 单独暴露，不走 `notifyListeners()`。

### 2.4 持久化

**sqflite**（书籍、位置、书签、高亮）
- **MUST**：表结构只做增量迁移并递增 `version`，说明迁移与回滚方案；不得删除用户表。
- **MUST**：批量写入用 `batch()` 或 `transaction()`。
- **MUST NOT**：对 `books` 表使用 `ConflictAlgorithm.replace`，它会级联删除书签和高亮。

**shared_preferences**（界面配置）
- **MUST**：滑块类连续输入经 `Debouncer(300ms)` 落盘。
- **MUST NOT**：存放书签、高亮、笔记等用户创作的数据。

**flutter_secure_storage**：只存加盐的 PIN 哈希与试错锁定状态。

**私密书架是可见性门禁，不是加密**：书籍文件和数据库都是明文。任何文案 **MUST NOT** 宣称内容已加密。

**封面缓存**：上限 100MB，按 LRU 淘汰。

### 2.5 第三方包

- **MUST NOT**：引用 `package:xxx/src/...`。
- 新增依赖 **MUST** 说明用途、体积、替代方案和维护状况。

---

## 3. 架构

### 3.1 分层

```
Presentation  lib/modules/** 的页面与组件
Controller    ReaderController、各 Manager、ViewModel
Engine        ReaderEngine 与 TXT / EPUB / PDF 实现
Service       lib/core/services、lib/core/utils
Platform      sqflite、path_provider、pdfx 等
```

### 3.2 调用规则

| 调用方 ↓ / 被调方 → | Presentation | Controller | Engine | Service |
|---|---|---|---|---|
| Presentation | ✅ | ✅ | ❌ 经 Controller | ❌ |
| Controller | ❌ | ✅ | ✅ | ✅ |
| Engine | ❌ 见下 | ❌ | ✅ | ✅ 仅读文件 |
| Service | ❌ | ❌ | ❌ | ✅ |

- **MUST NOT**：Widget 直接使用 `DatabaseService`、`File`、`SharedPreferences` 或 `sqflite`。
- 唯一例外：`ReaderEngine.buildReader()` 按契约返回 Widget，因此引擎可以使用正文渲染与选词组件。

### 3.3 单一数据来源

| 数据 | 唯一拥有者 |
|---|---|
| 阅读位置 | `ReaderEngine.getCurrentPosition()` |
| 章节列表、当前章节、高亮 | `ContentMetaManager` |
| TXT 总页数 | `TxtReaderEngine` |
| 亮度、色温 | `BrightnessController` |
| 阅读偏好 | `ReaderPreferencesService` |

**MUST NOT**：在别处另存一份；展示时订阅即可。

书架上没有打开的书，所以“正在读”的章节名由 `BookshelfPreferencesService` 随阅读位置一起记下，只供书架显示，删书时一起清掉；阅读器 **MUST NOT** 读回它。

### 3.4 性能

- **MUST**：文件解析、解码、解压、备份、数据库自愈等重活放到 isolate。
- **MUST**：`TextPainter` 分页估算不在 `build()` 中同步完成；按布局参数去重，结果返回时校验参数仍有效。
- **MUST NOT**：在 `build()` 中排序、过滤大列表、构造正则、读文件或查数据库。
- **MUST**：长列表用 builder 懒加载。
- **MUST NOT**：用 `Opacity` 做透明度动画，改用 `FadeTransition` / `AnimatedOpacity`。

### 3.5 受保护面

改动以下内容前，**MUST** 先提交影响、风险、验证三项分析，并得到用户明确同意：

1. TXT / EPUB / PDF 的分页与定位算法；
2. 阅读进度的保存与恢复；
3. SQLite 表结构与迁移；
4. `ReaderEngine` / `ReadingPosition` / `ChapterLocator` 公共契约；
5. 导入指纹（`BookImportFingerprint`）与去重规则；
6. 数据库自愈与备份恢复。

### 3.6 阅读器不变式

- 同一本书、同一套设置，分页结果必须相同；分页与定位不得依赖时间或随机数。
- 冷启动后继续阅读，必须回到退出时的位置。
- 目录高亮、当前章节和进度条必须一致。

---

## 4. 界面与体验

**书是主角，界面退后。** 颜色和个性交给书；界面只留安静的底色和必要的工具。

> **迁移期**：界面正从旧样式迁移到本章。改到哪个页面就整页换新，不在同一页混用两套样式；未改到的页面保持原样。旧代码注释（包括其中提到的 `.jsx`、`HANDOFF` 等旧设计稿）和旧测试里的数值，都**不是**依据。改版的 PR 一律从 `feat/reader-look` 切分支并合回它，维护者批准整个改版后才进 `main`。全部迁移后删除本段。

### 4.1 体验规则

1. **隐私**：书架、笔记首页等入口页面 **MUST NOT** 显示书籍正文或划线内容；私密书籍 **MUST NOT** 出现在任何汇总页。
2. **所见即所得**：调整字号、版式、亮度、背景时，正文 **MUST** 清晰可见，不加遮罩或模糊。
3. **位置稳定**：进入多选或弹出提示时，内容 **MUST NOT** 移位；提示 **MUST NOT** 盖住操作按钮。
4. **状态可见**：书签、筛选、开关 **MUST** 一眼看出当前状态，且不只靠颜色区分。
5. **不丢输入**：有未保存的修改时，返回 **MUST** 先询问。
6. **夜间一致**：从深色阅读页打开的页面和提示 **MUST** 保持深色。
7. **删除可反悔**：删除书签、高亮、笔记等用户内容，**MUST** 先确认或可撤销；确认框突出不丢内容的选项，危险操作用错误色文字。
8. **用词统一**：同一功能只用一个名称，如统一叫“私密书架”；中文界面不得漏出英文占位词。

### 4.2 样式取值

#### 4.2.1 颜色

阅读器以外的页面用 App 的两套主题（`themePresets`）：亮色是暖米底配抹茶，要轻、要安静，暗色只用黑白灰，不带绿或褐：

| 用途 | `NyanTheme` 字段 | 亮色 | 暗色 |
|---|---|---|---|
| 页面 | `background` | `#F6F3EA` | `#121212` |
| 纸面 | `surface` | `#FFFDF8` | `#1E1E1E` |
| 浮层 | `surfaceRaised` | `#FFFDF8` | `#303030` |
| 内嵌区域 | `surfaceMuted` | `#F1ECDD` | `#181818` |
| 浮层内的内嵌区域 | `overlayField` | `#F1ECDD` | `#3A3A3A` |
| 主要文字 | `textPrimary` | `#3F3A34` | `#ECECEC` |
| 次要文字 | `textSecondary` | `#5F5950` | `#ABABAB` |
| 图标、进度、实底 | `primary` | `#6E7A55` | `#E2E2E2` |
| 强调文字、选中描边 | `primaryDeep` | `#5A6644` | `#F4F4F4` |
| 分隔线、柔和细边 | `divider` | `#E5DED2` | `#333333` |
| 关闭的开关底色 | `switchOff` | `#CAC2B5` | `#4C4C4C` |
| 危险、错误 | `errorPrimaryTextColor` | `#9C5C49` | `#E59B85` |

阅读器用自己的纸面，和其他页面同一套气质，暗色同样只用黑白灰：

| 用途 | `NyanTheme` 字段 | 亮色 | 暗色 |
|---|---|---|---|
| 页面 | `background` | `#F6F3EA` | `#121212` |
| 纸面 | `surface` | `#FBF8F0` | `#242424` |
| 浮层 | `surfaceRaised` | `#FFFDF8` | `#303030` |
| 内嵌区域、输入框、分隔线 | `surfaceMuted` | `#F1ECDD` | `#2E2E2E` |
| 主要文字 | `textPrimary` | `#4A453E` | `#E2E2E2` |
| 次要文字 | `textSecondary` | `#696257` | `#ABABAB` |
| 关闭的开关底色 | `switchOff` | `#CAC5BC` | `#5D5D5D` |
| 实底、进度 | `primary` | `#66724D` | `#E2E2E2` |
| 选中文字 | `primaryDeep` | `#4B5637` | `#E2E2E2` |
| 强调色上的字 | `onPrimary` | `#FFFDF8` | `#1A1A1A` |
| 危险、错误 | `errorPrimaryTextColor` | `#9C5C49` | `#E59B85` |

- 阅读页另有两种纸面：棕褐 `#EDE3C7`（浮层 `#F7F0DE`）和炭黑 `#141414`（浮层 `#242424`）。文字与强调色沿用同明暗的一列；次要文字和错误色向主要文字靠近 20%，内嵌区域为纸面叠加 8% 主要文字；关闭的开关底色为 `#C0B9A9` 和 `#5D5D5D`。
- 暗色浮层里的内嵌区域改用纸面色；继续提亮会让文字对比度不足。
- **MUST**：文字对比度 ≥ 4.5:1，图标和开关 ≥ 3:1。按钮、输入框和选项用底色区分，不靠描边，边缘不受此限。关闭的开关和 PIN 页未输入的圆点不需要吸引注意，底色也不受此限，开关靠滑块位置看出状态。
- **MUST NOT**：使用纯黑、纯白、大面积渐变或装饰性模糊。
- 高亮笔固定黄、绿、蓝、粉、橙五色，选词菜单与笔记弹窗使用同一组颜色。棕褐纸面上的高亮另加一道细下划线（笔色混入 75% 主要文字），否则黄色看不清；其他纸面不加。

#### 4.2.2 圆角

阅读器：控件 14，弹窗 24。其他页面：筛选和书封 12，按钮 14–16，卡片 16，弹窗 28。

#### 4.2.3 间距

4 / 8 / 12 / 16 / 20 / 24 / 32。

#### 4.2.4 阴影

只给浮层使用，统一取自 `NyanShadows`：贴边和外围两层都要淡，亮色用墨褐而不是黑色。书架上的卡片可以用其中最淡的一档。

#### 4.2.5 文字

- 界面字号只有 12 / 13 / 14 / 18 / 24，字重只有 400 / 500 / 600：说明 12，标签 13，列表和按钮 14，标题 18。正文字号由用户设置，书上的文件类型标签用 9，不受此限。
- 界面用 Noto Sans SC；正文可选 Noto Serif SC 或用户导入的字体。

### 4.3 组件

- **选中态**：用强调色淡底加 `primaryDeep` 文字，文字加粗，不描边；列表项另加勾或箭头。实底只留给开关和主按钮。书架的筛选、选中的书封和阅读主题卡片要看得见原色，保留描边。
- **浮层**（阅读器顶栏和底栏、弹窗、面板、菜单、提示）：用浮层底色、浮层阴影和一道几乎看不见的细边（主要文字 9%），四种纸面做法一致；**MUST NOT** 只靠描边与背景区分。浮层内用底色分组，不画线框。
- **书封**：优先用书内封面或用户所选封面；没有时用淡抹茶底（暗色为灰底）加书本图标，所有书一样。网格书封右上角和列表行尾有文件类型标签。封面下方有两行书名。
- **正在读**：只显示封面、书名、章节和进度，可收起。
- **阅读器工具区**：属于浮层，与亮度卡片、设置面板同色。进度条可拖动，拖动时显示章节名，松手才跳转，并可返回原处。
- **阅读器点击区**：中间约 40% 用于呼出工具区，两端用于翻页。
- **提示**：全 App 只用 `NyanResponse`。点了上面的按钮就立即消失；与工具区之间不得露出正文碎字。
- **图标**：Phosphor Regular；填充样式只表示“已选中”或“已添加”。
- **触感**：翻页不震动。
- **插画**：只用喵阅猫咪形象，不引入其他插画。

### 4.4 无障碍

- 图标按钮 **MUST** 有名称，选中状态 **MUST** 能被读屏识别。
- 点击区 **MUST** ≥ 44×44。
- 系统字号 1.3 倍时 **MUST NOT** 溢出或截断操作文字。
- 动效只用于说明位置变化或操作结果，**MUST** 响应系统的“减少动画”设置。

### 4.5 规则维护

- **MUST NOT** 设例外登记表。现有取值不够用时，先改本章并经维护者同意。
- 能自动检查的规则 **SHOULD** 配测试，不只写在文档里。

---

## 5. 协作流程

### 5.1 改代码前

1. 先读相关源码和调用方，不凭文件名猜测。
2. 给出方案：影响的文件与行为、风险、回滚方式。
3. 等用户同意再动手。用户说“直接写”时，仍先用不超过 3 行说明方案。
4. 触及 §3.5 时，按其要求提交分析。

### 5.2 注释

- 只解释“为什么”：历史踩坑、反直觉的决定、隐性约定、特殊数值的依据。
- `TODO` **MUST** 带 issue 编号或标签。

### 5.3 沟通

- 先说结论，再给依据；引用代码时标明文件和行号。
- 不编造 API 或行号，不确定就去查。

### 5.4 测试与提交

- 修改 `reader_engine/**`、`controllers/**` 或 `database_service.dart` 时，**MUST** 更新或新增对应测试。
- **MUST NOT** 为了通过测试而放宽断言。按 §4 换新页面时，把旧样式数值改成新数值不算放宽，但要在 PR 中说明。
- 提交信息用 Conventional Commits，标题 ≤ 50 字符，正文说明原因。
