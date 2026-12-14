# Screen Organizer

A simple macOS menu bar app that automatically:
- **Compresses and moves** `.mov` screen recordings from `~/screenshots/` to `~/screen-recordings/`
- **Compresses** `.png` screenshots in place
- **Names screenshots by what they show**, after the timestamp: `Screenshot 2026-12-14 at 9.15.40 AM - Homelab Disk Usage_opt.jpg` (optional, on-device only)
- **Organizes files by date** into `YYYY-MM-DD` subfolders (optional)
- **Shows visual feedback** — menu bar icon changes to a gear when processing
- **Copies each capture to the clipboard** as one item that pastes as the file in Slack or Finder, as the path in a terminal or Claude, and as an image in image fields (optional)

## Install

```bash
brew install seethruhead/tap/screenorganizer
```

## Launch

```bash
open "/Applications/Screen Organizer.app"
```

Enable **Open at Login** from the menu bar icon to start automatically.

## Descriptive names

Names are made on the Mac and nothing is sent anywhere. The text in the screenshot is read with Vision, then Apple's on-device Foundation Model (macOS 26 with Apple Intelligence turned on) turns it into a 2 to 6 word title. Without Apple Intelligence the largest title-like line of text is used instead, and a screenshot with no usable text keeps its plain name. Naming runs alongside compression and gives up after 3 seconds, so the clipboard copy is not held up.

To rename any image or PDF by hand, right-click it in Finder and choose **Services** → **Rename with Screen Organizer**. A timestamp in the name is kept and the description goes after it; any other name gets the description appended.

To try the namer from a terminal without renaming anything:

```bash
"/Applications/Screen Organizer.app/Contents/MacOS/ScreenOrganizer" --describe ~/Desktop/*.png
```

## Configuration

Settings are managed from the menu bar icon, or by editing `~/.config/screenorganizer`:

```
screenshotsFolder=screenshots
screenRecordingsFolder=screen-recordings
videoQuality=medium
imageQuality=medium
organizeByDate=false
copyToClipboard=true
aiNaming=true
```

**Quality levels:** `low` (smallest files), `medium` (balanced), `high` (best quality)

## Menu Bar Options

- Open Screenshots / Recordings folder
- Organize by Date (toggle)
- Copy to Clipboard (toggle)
- Instant Screenshots (toggle)
- Name Screenshots with On-Device AI (toggle)
- Open at Login (toggle)
- Settings
- Quit

## Development

```bash
./build.sh         # build/Screen Organizer.app
./test.sh          # unit tests for naming
./make-samples.sh  # drop sample captures into ~/screenshots
```

## Dependencies

Installed automatically by Homebrew:
- [ffmpeg](https://ffmpeg.org/) — video compression
- [imagemagick](https://imagemagick.org/) — image compression
