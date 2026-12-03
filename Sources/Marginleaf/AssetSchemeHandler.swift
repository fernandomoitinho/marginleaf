import AppKit
import UniformTypeIdentifiers
import WebKit
import MarginleafCore

/// Serves images next to the open note to the preview, under `marginleaf://doc/...`.
///
/// The web view never gets file access. Only image files inside the note's own
/// folder (or below it) are handed over; neither `..` nor a symlink can lead out of it.
final class AssetSchemeHandler: NSObject, WKURLSchemeHandler {
    var root: URL?

    /// Maps `marginleaf://doc/some/path` to a file under `root`, or nil if it escapes.
    func fileURL(for url: URL) -> URL? {
        guard let root else { return nil }
        return AssetPath.file(String(url.path.dropFirst()), under: root) // url.path is already percent-decoded
    }

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url,
              let file = fileURL(for: url),
              let type = UTType(filenameExtension: file.pathExtension),
              type.conforms(to: .image),
              let data = try? Data(contentsOf: file)
        else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let response = URLResponse(
            url: url,
            mimeType: type.preferredMIMEType ?? "application/octet-stream",
            expectedContentLength: data.count,
            textEncodingName: nil
        )
        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
