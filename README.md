# VTF Viewer iOS — Android 10 source port

The `android10-ios-port` branch is a clean iOS implementation based on the supplied Android 10 project. It does not reuse the previous iOS implementation.

## Android 10 behavior

- Select a VTF file using the system document picker.
- Pass the file bytes to the bundled `vtf-js` decoder.
- Resolve the decoded image provider and display image 0 (frame 0, face 0, slice 0, mip 0), matching the Android viewer's initial selection.
- Display decode and import errors instead of silently failing.

## iOS adaptation

- SwiftUI replaces the Android Activities and layouts.
- `fileImporter` replaces Android's content picker and reads security-scoped file URLs.
- WKWebView hosts the original JavaScript decoding approach.
- The Android 10 decoder bundle is retained as a resource and must be present at `VTFViewer/Assets/vtf.bundle.js`.

## Status

The native import and WebKit lifecycle have been implemented. The repository still needs the exact decoder resource committed and an iOS build verification. No GitHub Actions run has been started.
