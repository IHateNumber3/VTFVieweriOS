# VTF Viewer iOS — Android 10 port

Work is being done on the `android10-ios-port` branch. The implementation is being rebuilt from the supplied Android 10 source, not adapted from the existing iOS implementation.

## Android 10 behavior carried over

- Open a VTF file from the platform file picker.
- Validate the VTF signature before decoding.
- Decode with the same bundled `vtf-js` engine used by Android 10.
- Render the first image using the Android source's initial selection: frame 0, face 0, slice 0, mip 0.

## iOS implementation

The new SwiftUI front end uses the iOS document picker and security-scoped file access. A WKWebView hosts the HTML viewer. The decoder bundle must be copied byte-for-byte from the supplied Android 10 archive to `VTFViewer/Assets/vtf.bundle.js` and included as an app resource.

The current commit is a port scaffold, not a verified build. GitHub Actions have not been run.
