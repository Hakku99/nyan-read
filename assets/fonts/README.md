# assets/fonts — 本地字体资产

本目录存放喵阅 UI 与阅读正文使用的中文字体。App 只打包 `subset/` 下的 5 个子集文件（见 `pubspec.yaml`），它们**已纳入 Git**，克隆后无需手动下载。

## 1. 字体清单

| 打包文件（`subset/`） | 用途 | 来源 | 许可证 |
|---|---|---|---|
| `NotoSansSC-Regular.ttf`  | UI 正文（w400）      | Google Fonts / Noto CJK | SIL OFL 1.1 |
| `NotoSansSC-Medium.ttf`   | UI 标签/按钮（w500） | Google Fonts / Noto CJK | SIL OFL 1.1 |
| `NotoSansSC-SemiBold.ttf` | UI 标题（w600）      | Google Fonts / Noto CJK | SIL OFL 1.1 |
| `SourceHanSerifSC-Regular.otf`  | 阅读 serif 正文（w400） | Adobe / 思源宋体 | SIL OFL 1.1 |
| `SourceHanSerifSC-SemiBold.otf` | 阅读 serif 强调（w600） | Adobe / 思源宋体 | SIL OFL 1.1 |

子集覆盖 U+4E00–U+9FA5 全部汉字（简繁都在内）与常用标点，每个约 7–8 MB。更生僻的字回落到系统字体。

## 2. 重新生成子集

Source Han Serif 的完整字体（每个约 24 MB）不入 Git。需要重新生成时，从 <https://github.com/adobe-fonts/source-han-serif/tree/release/OTF/SimplifiedChinese> 下载**原始文件**（用 Raw / Download 按钮；直接保存网页会得到 HTML），放到本目录后运行：

```bash
pip install fonttools brotli zopfli
python scripts/subset_fonts.py
```

脚本会先检查文件头，不是真正的字体就会报错退出。`test/font_assets_test.dart` 也会检查打包的字体。

## 3. 为什么不走 `google_fonts` 在线加载？

产品原则 §1.1 第 2 条：**离线优先，无网络请求**。
`google_fonts` 包会在首次使用时发起 HTTPS 请求下载字体到缓存目录，违反隐私不透传原则。已在 Phase 0 中从 `pubspec.yaml` 移除该依赖。
