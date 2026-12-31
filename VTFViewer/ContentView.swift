import SwiftUI
import UniformTypeIdentifiers
import WebKit

struct ContentView: View {
    @State private var importing = false
    @State private var fileData: Data?
    @State private var fileName = ""
    @State private var importError: String?
    @State private var token = UUID()

    var body: some View {
        NavigationStack {
            Group {
                if let data = fileData {
                    VTFWebView(data: data, token: token)
                        .ignoresSafeArea(edges: .bottom)
                } else {
                    VStack(spacing: 22) {
                        Image(systemName: "doc.viewfinder")
                            .font(.system(size: 64, weight: .light))
                            .foregroundStyle(.tint)
                        Text("VTF Viewer").font(.largeTitle.bold())
                        Text("Open a Valve Texture Format file.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button { importing = true } label: {
                            Label("Open VTF", systemImage: "folder")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.horizontal, 32)
                    }
                    .padding()
                }
            }
            .navigationTitle(fileData == nil ? "VTF Viewer" : fileName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if fileData != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            fileData = nil
                            fileName = ""
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                        }
                    }
                }
            }
            .sheet(isPresented: $importing) {
                VTFDocumentPicker { result in
                    importing = false
                    switch result {
                    case .success(let url):
                        do {
                            try openVTF(url)
                        } catch {
                            fileData = nil
                            importError = error.localizedDescription
                        }
                    case .failure(let error):
                        if !(error is CancellationError) {
                            importError = error.localizedDescription
                        }
                    }
                }
                .ignoresSafeArea()
            }
            .onOpenURL { url in
                do {
                    try openVTF(url)
                } catch {
                    fileData = nil
                    importError = error.localizedDescription
                }
            }
            .alert("Unable to open file", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "Unknown import error")
            }
        }
    }

    private func openVTF(_ url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let bytes = try Data(contentsOf: url, options: [.mappedIfSafe])
        guard bytes.count >= 4,
              Array(bytes.prefix(4)) == [0x56, 0x54, 0x46, 0x00] else {
            throw ImportFailure.invalidVTF
        }
        fileName = url.lastPathComponent
        fileData = bytes
        token = UUID()
        importError = nil
    }
}

private struct VTFDocumentPicker: UIViewControllerRepresentable {
    let completion: (Result<URL, Error>) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let vtfType = UTType("com.ihatenumber3.vtf") ?? .data
        let picker = UIDocumentPickerViewController(
            forOpeningContentTypes: [vtfType],
            asCopy: true
        )
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(
        _ controller: UIDocumentPickerViewController,
        context: Context
    ) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let completion: (Result<URL, Error>) -> Void

        init(completion: @escaping (Result<URL, Error>) -> Void) {
            self.completion = completion
        }

        func documentPicker(
            _ controller: UIDocumentPickerViewController,
            didPickDocumentsAt urls: [URL]
        ) {
            guard let url = urls.first else {
                completion(.failure(ImportFailure.noSelection))
                return
            }
            completion(.success(url))
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            completion(.failure(CancellationError()))
        }
    }
}

private enum ImportFailure: LocalizedError {
    case invalidVTF
    case noSelection
    var errorDescription: String? {
        switch self {
        case .invalidVTF:
            return "The selected file does not have a valid VTF signature."
        case .noSelection:
            return "No file was selected."
        }
    }
}

private struct VTFWebView: UIViewRepresentable {
    let data: Data
    let token: UUID

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.navigationDelegate = context.coordinator
        context.coordinator.pendingBase64 = data.base64EncodedString()
        context.coordinator.token = token
        context.coordinator.loadViewer(in: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard context.coordinator.token != token else { return }
        context.coordinator.token = token
        context.coordinator.pendingBase64 = data.base64EncodedString()
        if context.coordinator.isPageLoaded {
            context.coordinator.renderPendingFile(in: webView)
        } else {
            context.coordinator.loadViewer(in: webView)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var token = UUID()
        var pendingBase64 = ""
        var isPageLoaded = false

        func loadViewer(in webView: WKWebView) {
            guard let htmlURL = Bundle.main.url(
                forResource: "vtf_viewer",
                withExtension: "html",
                subdirectory: "Assets"
            ) else { return }
            isPageLoaded = false
            webView.loadFileURL(
                htmlURL,
                allowingReadAccessTo: htmlURL.deletingLastPathComponent()
            )
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isPageLoaded = true
            renderPendingFile(in: webView)
        }

        func renderPendingFile(in webView: WKWebView) {
            guard isPageLoaded, !pendingBase64.isEmpty,
                  let encoded = try? JSONSerialization.data(
                    withJSONObject: pendingBase64,
                    options: [.fragmentsAllowed]
                  ),
                  let jsString = String(data: encoded, encoding: .utf8) else { return }
            webView.evaluateJavaScript("loadVtfFromBase64(\(jsString))")
        }
    }
}
