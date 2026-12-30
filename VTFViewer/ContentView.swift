import SwiftUI
import UniformTypeIdentifiers
import WebKit

struct ContentView: View {
    @State private var importing = false
    @State private var fileData: Data?
    @State private var fileName = ""
    @State private var token = UUID()

    var body: some View {
        NavigationStack {
            Group {
                if let data = fileData {
                    VTFWebView(data: data, token: token).ignoresSafeArea(edges: .bottom)
                } else {
                    VStack(spacing: 22) {
                        Image(systemName: "doc.viewfinder").font(.system(size: 64, weight: .light)).foregroundStyle(.tint)
                        Text("VTF Viewer").font(.largeTitle.bold())
                        Text("Open and view Valve Texture Format files.").font(.subheadline).foregroundStyle(.secondary)
                        Button { importing = true } label: { Label("Open VTF", systemImage: "folder").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14) }
                            .buttonStyle(.borderedProminent).padding(.horizontal, 32)
                    }.padding()
                }
            }
            .navigationTitle(fileData == nil ? "VTF Viewer" : fileName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if fileData != nil { ToolbarItem(placement: .topBarLeading) { Button { fileData = nil; fileName = "" } label: { Label("Back", systemImage: "chevron.left") } } } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                do {
                    guard let url = try result.get().first else { return }
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let bytes = try Data(contentsOf: url)
                    guard bytes.count >= 4, Array(bytes.prefix(4)) == [0x56, 0x54, 0x46, 0x00] else { fileData = nil; fileName = "Invalid VTF"; return }
                    fileName = url.lastPathComponent; fileData = bytes; token = UUID()
                } catch { fileData = nil; fileName = "Import failed" }
            }
        }
    }
}

private struct VTFWebView: UIViewRepresentable {
    let data: Data
n    let token: UUID
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let web = WKWebView(frame: .zero)
        web.isOpaque = false; web.backgroundColor = .black; web.scrollView.backgroundColor = .black
        web.navigationDelegate = context.coordinator
        context.coordinator.pendingBase64 = data.base64EncodedString()
        context.coordinator.load(web)
        return web
    }
    func updateUIView(_ web: WKWebView, context: Context) {
        if context.coordinator.token != token {
            context.coordinator.token = token
            context.coordinator.pendingBase64 = data.base64EncodedString()
            context.coordinator.loaded = false
            context.coordinator.load(web)
        }
    }
    final class Coordinator: NSObject, WKNavigationDelegate {
        var token = UUID(); var pendingBase64 = ""; var loaded = false
        func load(_ web: WKWebView) {
            guard let url = Bundle.main.url(forResource: "vtf_viewer", withExtension: "html", subdirectory: "Assets") else { return }
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            loaded = true
            let payload = pendingBase64
            webView.evaluateJavaScript("loadVtfFromBase64('\\(payload)')")
        }
    }
}
