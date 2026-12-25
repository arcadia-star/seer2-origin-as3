# 2026-12-25 面板更新归档

基于 `main` 的独立 feat 分支，共收录七份 SWF。保持各 SWF 原始字节，不重新打包或编译。

| 文件 | 建议部署路径 | 来源 |
| --- | --- | --- |
| PetBagPanel.swf | module/app/PetBagPanel.swf | 此前交付的旧背包 V2 修正版 |
| PetDeityPanel.swf | module/app/PetDeityPanel.swf | 此前交付的神化 V3 修正版 |
| PetEvilPanel.swf | module/app/PetEvilPanel.swf | 此前交付的魔化 V3 修正版 |
| NewPetStoragePanel.swf | module/app/NewPetStoragePanel.swf | 本次用户提供的 app.7z |
| UI.swf | res/ui/UI.swf（参照仓库 TestMain） | 本次用户提供的 app.7z |
| FightResultPanel.swf | module/app/FightResultPanel.swf | 此前交付的战斗结算面板，见 panels/FightResultPanel |
| Seer2CoreDLL.swf | dll/Seer2CoreDLL.swf | 此前交付的道具提示 DLL，见 panels/Seer2CoreDLL |

`SHA256SUMS.txt` 从仓库根目录执行 `sha256sum -c patches/panel-updates/SHA256SUMS.txt`。本次 app.7z 仅含两个文件；其余五份为此前交付版本，未与群文件中的副本逐字节比对。原始 SWF 与独立模块的反编译源码放在非构建目录，避免同包同名类冲突。UI 的主要修改是 SWF 图形、显示列表等资源，不以导出的 AS3 声明代替原始 UI.swf。仓库编译入口仍为根目录 build.sh。核心 DLL 中的道具提示改动已最小移植到当前 main 的四份 AS3 源码，原 DLL 成品仅用于归档和核验。缺少 AIR SDK 时不能声称已通过完整构建。

未进行实服联调；部署前备份，并核对版本兼容性。
