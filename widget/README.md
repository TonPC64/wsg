# WSG macOS Desktop Widget (Optional)

A lightweight native **SwiftUI + WidgetKit** desktop widget styled in the **WSG** comic-book theme (Newsprint Cream `#F5ECD7`, Ink Black `#1A1A1A`, Hero Blue `#2B5B84`, Burst Yellow `#F2C14E`, Shield Green `#2E7D32`, Comic Red `#D63A2F`).

Displays:
- Comic-style **donut ring chart** (Available vs Used)
- Volume name, **status badge** (`SAFE` / `LOW` / `CRIT`), and live timestamp
- Tabular **Available / Used / Total** breakdown with percentages
- **WSG thresholds** (`MIN` / `TARGET`) loaded from `~/.config/wsg/config.json` (with fallback to `~/.config/workspace-storage-guard/config.json`)
- Interactive top-left **Refresh** button (`AppIntent`)

Supports **Small** and **Medium** macOS Desktop / Notification Center widget families.

## Embed into `WSG.app` (single app, recommended)

On macOS, embed the WidgetKit extension directly inside the main `WSG.app` bundle (this is also what the macOS release workflow does automatically):

```sh
chmod +x widget/build.sh
./widget/build.sh --embed /Applications/WSG.app
```

## Build standalone preview app (macOS 14+)

```sh
chmod +x widget/build.sh
./widget/build.sh ~/Applications
open "$HOME/Applications/WSG Widget.app"
```

After launching once so macOS registers the WidgetKit extension:
1. Right-click your macOS Desktop → **Edit Widgets…**
2. Search for **WSG Disk Guard**
3. Drag the **Small** or **Medium** widget onto your Desktop.

> **Note:** Built with ad-hoc signing (`codesign --sign -`). If macOS skips unsigned third-party extensions on your system, re-sign both bundles in Xcode with your personal Apple Development certificate.
