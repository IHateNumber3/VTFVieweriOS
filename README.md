# VTF Viewer iOS — Android 10 source port

The `android10-ios-port` branch is a clean iOS implementation based on the supplied Android 10 project. It does not reuse the previous iOS implementation.

## Android 10 behavior

- Open a VTF file from the iOS Files picker.
- Accept a VTF handed to the app through the iOS document-opening flow.
- Validate the four-byte `VTF\0` signature before attempting decode.
- Decode using the exact `vtf-js` bundle from Android 10.
- Display image 0 (frame 0, face 0, slice 0, mip 0), matching Android's initial view.
- Show import and decoder errors in the interface.

## iOS adaptation

SwiftUI replaces Android Activities and layouts. The document picker and security-scoped URLs replace Android content-URI handling. WKWebView runs the same JavaScript decoder and HTML rendering pipeline.

## Build

The branch's GitHub Actions workflow is manual-only. It compiles the SwiftUI application for arm64 iOS 16+, stages the HTML and decoder resources, registers `.vtf` as an openable document type, and packages an unsigned IPA.

No Actions run has been started yet.
