# Camera Backgrounds

A macOS menu bar app that rotates the system camera background (the one in the green video menu) through a set of images on an interval, for every camera app at once.

## Requirements

- Apple silicon, macOS 15 or later. Only tested on macOS 27.
- Full Disk Access: System Settings → Privacy & Security → Full Disk Access → **+** → Camera Backgrounds. macOS only reads backgrounds from a protected folder, and the app copies your images there.
- **Background** turned on once per app in the green video menu.

## Caveats

The app calls a private function in Apple's `AVFCapture` framework, so any macOS update can break it.

Rotating overwrites a background you pick by hand in the video menu.

## Build

```bash
./build.sh
```

The app lands in `build/`. It signs with your Apple Development certificate; set `SIGN_IDENTITY` to use another one, or `SIGN_IDENTITY=-` for none. With no certificate, Full Disk Access has to be granted again after each build.

To change the icon, edit `make-icon.swift`, then:

```bash
swift make-icon.swift build/AppIcon.iconset && iconutil -c icns build/AppIcon.iconset -o AppIcon.icns
```
