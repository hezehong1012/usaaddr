# UsaAddr — US Address & ZIP Lookup

面向美国市场的地址 / 邮编查询工具站，部署于 Vercel。首个落地城市：**Boston, MA**，后续按城市扩展为矩阵。

## 定位

- 页面类型：**工具型**（街道地址 → ZIP 实时查询、片区边界交互、ZIP 类型说明），不做纯静态表格页。
- 核心原则：直接满足用户需求，相对现有排名页提供信息增量（Information Gain），规避 scaled content abuse。
- 每个城市页必须包含至少一个独家资产：可交互工具、官方第一手数据或原创整理。

## 目录结构

```
usaaddr/
├── index.html          # 中心页：查询工具 + 地图 + 51 行数据表（可索引）
├── sources.html        # 数据来源与方法论、字段级溯源、勘误渠道（可索引）
├── privacy.html        # 隐私政策：无 cookie / 无分析 / 第三方请求清单（noindex, follow）
├── boston/             # 主题页 guide.html：ZIP 类型与地址规范（可索引）
├── zip/                # 子辐射页：33 个 ZIP 详情（noindex, follow）
├── assets/
│   ├── css/            # 样式
│   └── js/             # 查询逻辑、地图交互
├── data/               # ZIP 列表 / GeoJSON / 采集与构建脚本
├── docs/               # 竞品分析、立项与信息架构文档
└── README.md
```

收录策略：sitemap 只放 `/`、`/boston/guide`、`/sources` 三个可索引页；`/zip/*` 与 `/privacy` 为 `noindex, follow`，仅用于承接内部链接与信任信号，不占用收录配额。

新增城市时在根目录按城市 slug 建同级目录（如 `chicago/`），共享 `assets/` 与 `data/`。

## 数据源（官方优先）

| 数据 | 来源 |
|---|---|
| 地址 ↔ ZIP 双向查询 | Boston SAM Geocoder API（api.sam.boston.gov） |
| ZIP 基础库 / ZIP+4 | USPS 官方数据 |
| 边界 / 人口统计 | U.S. Census Bureau、ACS |

页面需披露数据来源与更新时间，禁止镜像第三方付费邮编库。

> 快照脱敏：`data/source_snapshots/zip-codes_ma-boston.html` 是第三方页面的原始存档，其中内嵌的 Mapbox 公开客户端 token（`pk.` 开头）已在存档中替换为 `pk.REDACTED_THIRD_PARTY_PUBLIC_TOKEN`，以通过 GitHub Push Protection；表格数据与行号未改动，证据效力不受影响。

## SEO 约定

- 结构化数据：`WebApplication` / `Organization` / `FAQPage` / `WebPage` Schema；
- 信任信号：`/sources` 提供字段级溯源 + 已知局限 + 公开勘误（GitHub Issues），`/privacy` 声明无 cookie、无分析、无广告；
- 每个城市页独立设计切入角度与布局，禁止仅替换关键词的孪生页面；
- 标题 / H1 / meta 按城市单独撰写，先做 KGR 与 SERP 空位核验再立项；
- 分批发布，不一次性铺量。

## 收录通道

- Google：GSC「网址前缀」资源 `https://usaaddr.vercel.app/`，HTML 文件验证（`google69e135a5e3b76ec1.html`，需永久保留）；sitemap 已提交。
- Bing：BWT 站点已添加（从 GSC 导入），sitemap 已提交；IndexNow key 文件 `2111b1707d361d5c2ee8d4be5190231b.txt` 放在站点根目录，推送端点 `https://api.indexnow.org/indexnow`。
- IndexNow 推送只针对**新增或实质修改**的 URL，重复推送不会加速收录。

## 工作约定

- 本项目所有操作仅限 `usaaddr/` 目录内；
- 代码改动完成后提交并推送到 GitHub（默认 master 分支）；
- 整站批量改动前先记录 Bing 曝光基线，改后 7 天内不再动全站文案。
