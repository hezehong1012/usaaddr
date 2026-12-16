# 信息架构与收录策略

> 原则：工具优先、收录页最小化、子辐射页 noindex 做信息熵增、每条数据可回溯。
> 技术前提：SAM API 已确认 `Access-Control-Allow-Origin: *`，浏览器可直连；边界 GeoJSON 静态托管。

## 一、三层结构总览

| 层级 | URL | 收录 | 职责 | 关键词角色 |
|---|---|---|---|---|
| 中心页 | `/index.html` | index，进 sitemap | 查询主工具 + 交互地图 + 速览 + FAQ | 主词：boston zip code / boston address zip / lookup |
| 主题页 | `/boston/guide.html` | index，进 sitemap | ZIP 类型与地址填写知识（原创解释） | 长尾：类型 / ZIP+4 / 地址校验 / by neighborhood |
| 子辐射页 | `/zip/{zip}.html`（33） | **noindex, follow**，不进 sitemap | 单 ZIP 深度详情，内链传递 | 不追求收录，做信息熵增 |

**可索引页面仅 2 个**，符合"收录页越少越好"；两页形态不同（工具 vs 知识），非孪生页。

## 二、中心页 `/index.html`

首屏即查询，工具优先，内容折叠为辅助。模块顺序：
1. 查询框：输入街道地址 → 直连 SAM `/geocode`，返回 ZIP + 片区 + 匹配度，结果卡片化；
2. 交互地图：加载 `boston_zip_boundaries.geojson`，点击/悬停 ZIP 区域高亮并显示属性，支持搜索定位；
3. 片区 ↔ ZIP 速览：数据驱动的双向表（来自聚合映射），锚点跳转；
4. FAQ：`FAQPage` Schema，覆盖邮编用途、类型区别、02467 等高频问题；
5. 数据来源与更新时间：列出 SAM / USPS / Census 链接，满足 How/Why 与可回溯。

## 三、主题页 `/boston/guide.html`

原创知识页，承载 E-E-A-T 与知识型长尾：
- Standard / P.O. Box / Unique 三类 ZIP 的区别与真实案例（02201 City Hall、02204 Mass Tax、02293 Fidelity 等）；
- ZIP 与 ZCTA 的口径差异、ZIP+4 的作用；
- 标准美国地址填写规范、为何邮编要以 USPS 为准；
- 数据方法论：采集方式、来源、检索日期、抽检方法。

## 四、子辐射页 `/zip/{zip}.html`（noindex）

33 个单 ZIP 页，数据驱动但内容真实有差异：
- 边界小图、覆盖片区及地址数、人口/住房/面积、SAM 上下文（议会区、垃圾日等）；
- 统一 `<meta name="robots" content="noindex, follow">`，不进 sitemap；
- 与中心页、主题页双向内链，传递权重与停留。

片区视图不单独成页，在中心页用 hash 路由呈现，进一步压缩页面数。

## 五、技术架构

- 纯静态：原生 HTML/CSS/JS，无构建工具，Vercel 直接托管；
- 实时查询：浏览器直连 `api.sam.boston.gov`（CORS 已验证）；
- 静态数据：边界 GeoJSON + 聚合 JSON 放 `data/`，前端按需加载；
- 容错：API 失败给出明确提示与 USPS 官方兜底链接，不伪造结果。

## 六、搜索引擎配套

- `robots.txt`：允许抓取，仅提交 2 个可索引页；子辐射页靠 meta noindex；
- `sitemap.xml`：仅含中心页与主题页；
- 每个可索引页含 canonical、独立 title/meta/H1、`PostalAddress`/`FAQPage` Schema；
- 部署后提交 GSC 与 Bing Webmaster；后续用 IndexNow 加速 Bing。

## 七、数据文件与回溯映射

| 文件 | 内容 | 回溯方式 |
|---|---|---|
| `data/zip_verification.csv` | 64 候选 ZIP 的 SAM 地址计数 | 每行含 api_url、检索时间 |
| `data/zipcodes_type_population.csv` | 50 ZIP 类型/人口/别名 | 含快照路径、行号、字符偏移 |
| `data/zip_neighborhood_map.json` | ZIP→片区地址数 | 分页 URL 见 manifest |
| `data/neighborhood_zip_map.json` | 片区→ZIP 反向映射 | 同上 |
| `data/boston_zip_boundaries.geojson` | 33 边界+人口+面积 | 请求 URL 见 boundaries manifest |
| `data/source_snapshots/` | 原始 HTML 快照 | 永久留存可复核 |
