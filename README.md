# FolderNotes

A small macOS menu bar app that shows your own description of a folder when you rest the mouse on it in Finder.

![Drag a folder in, type a description, then hover over it in Finder](docs/demo.gif)

## Use

1. Click the speech-bubble icon in the menu bar and choose **Edit Descriptions…**.
2. Drag a folder onto the drop zone (or click **Choose Folder…**), type a description, and press **Save** (⌘↩).
3. In Finder, rest the cursor on that folder for half a second. A card with the description appears next to it.

The editor lists every described folder, with search, edit, delete and reveal in Finder. The menu has **Pause Hover** and **Open at Login**.

## Build

Requires macOS 13+ and Xcode (or the Swift toolchain).

```sh
./build.sh
```

This builds a release binary, wraps it in `FolderNotes.app`, signs it, and installs it to `~/Applications`. On first launch, grant Accessibility access in System Settings → Privacy & Security → Accessibility.

The build signs with your Apple Development or Developer ID certificate if one is in the keychain. Without one it falls back to an ad-hoc signature, and macOS then drops the Accessibility grant on every rebuild.

## How it works

Finder has no hover hook for other apps, so FolderNotes polls the cursor position and asks the Accessibility API which Finder element is under it. Finder items expose their file URL (`AXURL`) in icon, list and column views; if that URL is a folder with a saved description, a floating panel shows it.

Descriptions are stored in `~/Library/Application Support/FolderNotes/notes.json`, with a bookmark per folder so notes follow folders that are renamed or moved.

## Limits

- Finder only (not Open/Save dialogs in other apps).
- Not suitable for the Mac App Store: sandboxed apps cannot use the Accessibility API this way.
- Notes are per Mac and do not sync.
