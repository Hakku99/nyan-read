# Backlog · 遗留事项

> 2026-12-31 对照代码核对。已完成的条目直接删除，历史见 git。

## 测试

1. `brightness_orchestrator_test` 的 "smoothly" 用例依赖真实时钟的 20 ms 窗口，机器满载时偶发失败，单独重跑通过。
2. `txt_reader_pagination_invalidation_test` 有 3 条用例在 Windows 上跳过，而 CI 只在 Windows 上跑全套测试，
   所以它们从未在 CI 中运行。可在 Ubuntu 任务里补跑该文件。

## 需实机验证

3. **iOS 书源沙盒**：iOS 设备上导入 → 次日冷启动 → 书仍可打开
   （验证 `BookSandboxCopier` 拷贝进 Documents 的行为与 file_picker 临时目录假设）。上架 iOS 前必做。
4. 发布前的 Android 真机检查见 [`DEVICE_CHECKLIST.md`](DEVICE_CHECKLIST.md)。

## 商业化前置（上架收费前）

5. `is_pro_mode` 是明文 SharedPreferences 标志 → 改为商店内购收据校验（Play Billing / StoreKit 本地校验即可，不需要服务器）；
   同时移除 `FeatureManager.init` 的 `kDebugMode` 强制 Pro。
   Pro 重开时：改 `upgradeToProSubtitle` 文案（仍写着“解锁私密书架”，而私密书架已免费）、
   按真实付费功能重写 `NyanShelfProNudge` 的特性列表、打开 `FeatureManager.proSurfacesEnabled`。

## 清理

6. `tool/check_design_tokens.dart` 仍报 21 处写死的颜色，随 `AGENTS.md` §4 的页面迁移消除，清零后加入 CI。
7. `saf_probe_page.dart` 标注“Phase A 验证通过后移除”，验证已通过；真机检查完成后删除。
8. `MascotManager` 没有任何引用；`epub_reader.dart` 的类注释仍提到已删除的旧渲染器。

## 低优先（有触发条件才动）

- 书库文件夹的未做部分（归档、管理页、授权配额提示等），见 [`DESIGN_LIBRARY_FOLDERS.md`](DESIGN_LIBRARY_FOLDERS.md)。
- `getBooks` 书架查询可收窄列（不取 `last_position_payload`）。
- `SignatureBackfillService` 逐本开 isolate，可合并为单次批处理。
