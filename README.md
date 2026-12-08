# Wheel Direction

反轉 Mac 滑鼠滾輪的上下方向，觸控板沿用 macOS 的「自然捲動」設定。

## 安裝

1. 到 [GitHub Releases](https://github.com/YSKMsky/Mac-scrolling-reverser/releases) 下載 `Wheel-Direction.zip`。
2. 解壓縮，把 `Wheel Direction.app` 拖到「應用程式」並開啟。支援 macOS 13 以上的 Apple Silicon 和 Intel Mac。
3. 點選單列的 ↑↓ →「授予輔助使用權限…」，在「系統設定 → 隱私權與安全性」找到「輔助使用」或「Device Control and Data Access」，再開啟 Wheel Direction。若更新後 macOS 要求重新授權或重新開啟 App，依提示操作。

更新後，若系統設定的權限開關已打開，↑↓ 選單仍顯示「需要輔助使用權限」，請在權限清單中移除舊的 Wheel Direction 項目，再按「＋」從「應用程式」重新加入目前安裝的版本。

下載版使用 ad hoc 簽章。若 macOS 阻擋首次開啟，確認檔案來自上方的 GitHub 專案後，可到「系統設定 → 隱私權與安全性」按「強制打開」。[Apple 的開啟方式](https://support.apple.com/zh-tw/102445)

## 使用

- 在 ↑↓ 選單切換「反轉滑鼠滾輪」。App 會記住上次的選擇，更新時也會保留原有的滑鼠開關設定。
- App 預設在登入 macOS 後啟動。可從 ↑↓ 選單關閉「登入時啟動」。若選單顯示「允許登入時啟動…」，點選後依系統設定提示操作。
- App 只反轉一般滾輪的垂直捲動。觸控板、Magic Mouse 及其他送出連續捲動事件的裝置沿用系統方向。

## 從原始碼建置

需要 Swift 6.2 以上及 macOS SDK。在專案根目錄執行：

```bash
swift test
bash scripts/build-app.sh
```

建置後，`dist/` 內會有 `Wheel Direction.app` 和 `Wheel-Direction.zip`。
