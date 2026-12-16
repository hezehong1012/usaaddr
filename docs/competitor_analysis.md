# Boston ZIP 竞品分析（功能 / 样式 / 布局）

> 取数日期：2026-12-16。基于真实 Google SERP（gl=us）逐页抓取，三词交叉验证：
> `boston address zip` / `boston zip code` / `boston zip code map`。
> 取数限制：检索由日本 IP 发起，上线前需用美国住宅代理复核 SERP。

## 一、竞品四象限

| 类型 | 代表站点 | 数据完整度 | 可交互 | 主要弱点 |
|---|---|---|---|---|
| 数据表格型 | zip-codes.com、ciclt.net、postcodebase、17track | 中-高 | 无 | 纯表格、无解释、体验冷；17track 标题误写"Boston, New York" |
| 静态地图型 | gisgeography、Boston.gov 两个 PDF | 中（gisgeo 仅 12 个 ZIP） | 无 | 图片只能放大、无查询、PDF 移动端差 |
| 交互地图型 | zipmap.net、felt.com、proxi.co | 高（felt 67 个，覆盖整个大都市区） | 部分 | zipmap 设计陈旧广告多；felt 深度功能需注册登录 |
| 房产 lead 型 | manewlistings.com | 中 | 无 | 模板化 AI 文案，每段挂买房链接，Why 不纯 |

关键观察：**首页没有一个真正的"地址→ZIP 查询工具"**。Census Geocoder 是通用官方表单，非 Boston 专属体验。传统超级大站 unitedstateszipcodes.org 三词均未进首页。

## 二、功能设计对比

### 1. zip-codes.com（数据型标杆，主词第 6）
- 功能：50 个 ZIP 全表，字段含 Type（Standard/PO Box/Unique）、Population、% of Pop、Alias Names；可排序；提供付费边界数据下载。
- 优点：字段最全、类型标注清晰、有更新日期。
- 缺点：无查询框、无地图交互（地图另售）、页面信息密度高但冰冷，是全国模板化批量页。

### 2. ciclt.net（主词第 1，Capitol Impact 遗留网关）
- 功能：仅"ZIP / City / County"三列，约 50 行，含 02101–02107 等历史编码。
- 启示：裸表格薄页能排第一，证明该词 SERP 整体质量低、准入门槛低；但新站无老域名积累，复制此模式无机会。

### 3. gisgeography.com（被 AI Overview 引用，地图型）
- 功能：一张高清静态地图（含公路、ZIP 标注）+ 12 行 ZIP 表（人口、面积）+ 多张相关地图内链。
- 优点：地图视觉质量高，被 AIO 选为图源。
- 缺点：地图不可点查询、表格仅覆盖 12 个主要 ZIP、数据与其他源存在口径差异。

### 4. felt.com（现代 GIS 平台）
- 功能：67 个 ZIP 的可缩放矢量地图，数据含陆地/水域面积、坐标，支持导出 GeoPackage。
- 优点：视觉现代、数据结构规范（基于 OpenStreetMap）。
- 缺点：范围是整个大都市区（含 Quincy、Braintree 等周边城市），非 Boston 市域；编辑/筛选/导出需注册 Felt 账号。

### 5. manewlistings.com（房产 lead，稳定前 4）
- 功能：按片区列 ZIP + 每片区一段描述 + "Search homes"链接。
- 缺点：描述模板化、AI 味重，核心目的是房产导流。

## 三、样式与布局对比

- 数据型（zip-codes/ciclt）：表格居中、窄行距、弱配色、重信息密度；导航与广告占比大。
- 静态地图型（gisgeography）：大图优先、表格居下、缩略图内链网格；典型内容站布局。
- 交互地图型（felt）：全屏地图、绿色系矢量风格、留白充足、现代 GIS 审美；zipmap 则是老式 Google Maps 嵌入 + 密集广告。
- 房产型（manewlistings）：长页面、片区锚点导航、图文交替。

移动端共性问题：官方 PDF 与宽表格在移动端体验差；多数竞品未针对"手机快速查邮编"优化。

## 四、空位与差异化机会（我们的信息增量）

1. **地址 → ZIP 实时查询**：调用 Boston 官方 SAM `/geocode`，输入街道即返回 ZIP + 片区 + 匹配度，首页竞品无人提供。
2. **可交互市域地图**：点击/搜索片区高亮对应 ZIP，聚焦 Boston 市域（区别于 felt 的大都市区、无需登录）。
3. **ZIP 类型解释**：讲清 Standard / P.O. Box / Unique（如 02201=City Hall、02204=Mass Tax、02293=Fidelity），竞品只有标签没有解释。
4. **官方第一手数据可回溯**：SAM 地址计数 + USPS 类型 + Census 人口，每条数据标注来源 URL / 行号 / 检索日期。
5. **双向检索**：既支持地址查 ZIP，也支持 ZIP/片区反查，附垃圾日、议会区等 SAM 独有上下文。
6. 结构化数据：`PostalAddress` + `FAQPage` Schema，竞品普遍缺失。

## 五、设计启示

- 首屏即查询框，工具优先于内容；文字说明折叠为辅助，避免做成内容站。
- 视觉参考 felt 的现代矢量地图与留白，但数据范围收敛到 Boston 市域，并免登录。
- 移动端优先：大输入框、结果卡片化、避免宽表与 PDF。
- 收录页最小化：仅中心页 + 少量主题页可索引；片区/单 ZIP 细节作为 noindex 子辐射页，做信息熵增而非批量铺量。
