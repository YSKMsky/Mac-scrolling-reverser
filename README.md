# Wheel Direction

讓 Mac 的滑鼠滾輪和觸控板各自決定上下滾動方向。預設反轉滑鼠滾輪，觸控板沿用 macOS 的「自然捲動」設定。

## 安裝

1. 到 [GitHub Releases](https://github.com/YSKMsky/Mac-scrolling-reverser/releases) 下載 `Wheel-Direction.zip`。
2. 解壓縮，把 `Wheel Direction.app` 拖到「應用程式」並開啟。支援 macOS 13 以上的 Apple Silicon 和 Intel Mac。
3. 點選單列的 ↑↓ →「授予輔助使用權限…」，在「系統設定 → 隱私權與安全性 → 輔助使用」開啟 Wheel Direction。若 macOS 要求重新開啟 App，依提示操作。

下載版使用 ad hoc 簽章。若 macOS 阻擋首次開啟，確認檔案來自上方的 GitHub 專案後，可到「系統設定 → 隱私權與安全性」按「強制打開」。[Apple 的開啟方式](https://support.apple.com/zh-tw/102445)

## 使用

- 在 ↑↓ 選單內分別切換「反轉滑鼠滾輪」和「反轉觸控板」。勾選代表相對於 macOS 的目前設定反轉垂直方向。只勾其中一項，兩種裝置的方向就會相反。
- 若想保留熟悉的觸控板手勢，讓觸控板沿用系統設定，只勾「反轉滑鼠滾輪」即可。
- 工具只處理垂直滾動事件，設定儲存在本機。裝置分類依滾動事件格式判斷。Magic Mouse 和部分輸出連續滾動的滑鼠或驅動程式會使用「反轉觸控板」這一項。

## 從原始碼建置

需要 Swift 6.2 以上及 macOS SDK。在專案根目錄執行：

```bash
swift test
bash scripts/build-app.sh
```

建置後，`dist/` 內會有 `Wheel Direction.app` 和 `Wheel-Direction.zip`。
