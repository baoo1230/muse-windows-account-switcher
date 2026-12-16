# Muse Windows Account Switcher

**English** | [繁體中文](#繁體中文)

Switch between multiple accounts in the **official Muse Windows desktop app**
(`Facebook.Muse` from the Microsoft Store) — keeping device pairing, Quick chat,
and dictation, which web/PWA wrappers don't have.

The official app has no built-in account switcher (only Log out). This tool
fills the gap: each account gets a snapshot of the app's data folder, and
switching swaps the folder and relaunches the official app. No re-login.

## How it works

The official app keeps sign-in (`auth`), device pairing, approvals, and
WebView2 data in one folder:

```
%LOCALAPPDATA%\Packages\Facebook.Muse_8xx8rvfyw5nnt\LocalState
```

Switching accounts:

1. Fully close the official app (closing the window only minimizes to tray,
   so the switcher asks before force-quitting).
2. Move `LocalState` into the current account's snapshot folder.
3. Move the target account's snapshot back to `LocalState`
   (or leave it absent for a fresh sign-in).
4. Relaunch the official app via its AppUserModelID.

The tool **only moves folders**. It never reads, copies, or transmits
passwords, cookies, or tokens. Snapshots stay on your PC under
`%LOCALAPPDATA%\MuseOfficialSwitcher\profiles\`.

## Usage

1. Download the zip from Releases, extract it, run `MuseOfficialSwitcher.bat`.
   (SmartScreen may warn because the script is unsigned:
   "More info" → "Run anyway". The source is one readable PowerShell file.)
2. On first run it assumes the official app is signed in as "Account 1".
   Use **Rename current** if you'd like a different label.
3. **Before your first switch, click "Back up current"** (closes the official
   app, backs up, reopens it).
4. **+ Add account**, give it a name, click its button. The official app
   reopens fresh — sign in with the second account and pair the PC there.
5. After that, click an account button to switch. Sign-in and pairing persist
   per account.
6. Optional desktop shortcut per account:
   target `MuseOfficialSwitcher.bat -SwitchTo Work`, and assign a hotkey in
   the shortcut properties.

The UI is bilingual (English / 繁體中文), auto-detected from Windows display
language, toggleable with the EN/中文 button.

## Safety

- Never deletes anything. If a snapshot already exists where it shouldn't,
  it aborts instead of overwriting.
- If a switch fails midway, it rolls back to the previous account.
- Validates state before closing the official app.
- Only force-quits `Muse.Root.exe`, `Muse.ChromeHost.exe`, and WebView2
  processes belonging to the official app — nothing else.
- Send or save any half-typed message in the official app before switching;
  force-quitting can lose unsent input.

## Requirements

- Windows 10 2004+ / Windows 11
- Official Muse app installed from the Microsoft Store and signed in once

## Disclaimer

Unofficial tool, not affiliated with Meta. It moves the official app's local
data folders; use at your own risk and keep the backup from step 3.
If a future official app update changes its data layout, switching may stop
working — check for a newer release of this tool.

## License

MIT

---

# 繁體中文

[English](#muse-windows-account-switcher) | **繁體中文**

切換**官方 Muse Windows 桌面版**（Microsoft Store 的 `Facebook.Muse`）
登入的帳號，電腦配對、Quick chat、全域語音輸入全部保留——
這些是網頁版/PWA 殼沒有的。

官方版沒有內建帳號切換（只有登出）。這個工具補上這一塊：
每個帳號保存一份官方版資料夾快照，切換時換資料夾、重開官方版，不用重新登入。

## 原理

官方版的登入（auth）、電腦配對、權限核准、WebView2 資料都在同一個資料夾：

```
%LOCALAPPDATA%\Packages\Facebook.Muse_8xx8rvfyw5nnt\LocalState
```

切換流程：

1. 完全關閉官方版（關視窗只會縮到系統匣，所以切換器會先問你要不要強制結束）。
2. 把 `LocalState` 搬進目前帳號的快照資料夾。
3. 把目標帳號的快照搬回 `LocalState`（新帳號則留空，官方版以全新狀態開啟）。
4. 用 AppUserModelID 重新啟動官方版。

本工具**只搬資料夾**，不讀取、不複製、不傳送任何密碼、Cookie 或 Token。
快照只存在你的電腦：`%LOCALAPPDATA%\MuseOfficialSwitcher\profiles\`。

## 使用方式

1. 從 Releases 下載 zip，解壓縮，執行 `MuseOfficialSwitcher.bat`。
   （程式未簽章，SmartScreen 可能警告：點「更多資訊」→「仍要執行」。
   原始碼就是一個可直接閱讀的 PowerShell 檔案。）
2. 首次開啟假設官方版目前登入的是「帳號 1」，可用「改名目前帳號」改標籤。
3. **第一次切換前，先按「備份目前帳號」**（會關閉官方版，備份完自動重開）。
4. 按「＋新增帳號」取名，點它的按鈕。官方版會以全新狀態重開，
   登入第二個帳號並在該帳號完成電腦配對。
5. 之後點帳號按鈕即切換，每個帳號的登入與配對各自保留。
6. 可選：每個帳號建一個桌面捷徑，目標填
   `MuseOfficialSwitcher.bat -SwitchTo Work`，還能在捷徑內容設定快速鍵。

介面中英雙語，依 Windows 顯示語言自動判斷，可用 EN/中文 按鈕切換。

## 安全性

- 不刪除任何資料。快照位置不對時直接中止，不覆蓋。
- 切換中途失敗會自動回滾到原帳號。
- 關閉官方版之前先驗證狀態。
- 只強制結束官方版自己的程序（`Muse.Root.exe`、`Muse.ChromeHost.exe`
  及其 WebView2 子程序），不碰其他程式。
- 切換前先把官方版裡打到一半的訊息送出或存好，強制結束可能遺失未送出的輸入。

## 系統需求

- Windows 10 2004 以上 / Windows 11
- 已從 Microsoft Store 安裝官方 Muse 桌面版並登入過一次

## 免責聲明

非官方工具，與 Meta 無關。本工具搬移官方版的本機資料夾，
使用風險自負，請保留第 3 步的備份。
若官方版未來更新改變資料結構，切換可能失效，請留意本工具的新版本。

## 授權

MIT
