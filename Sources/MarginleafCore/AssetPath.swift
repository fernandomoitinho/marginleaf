import Foundation

/// Which files a note is allowed to reach through a relative path.
public enum AssetPath {
    /// The file for `relative` inside `root`, or nil if it ends up outside, whether through
    /// `..` or through a symlink that points elsewhere.
    public static func file(_ relative: String, under root: URL) -> URL? {
        let candidate = root.appendingPathComponent(relative).standardizedFileURL
        let rootPath = root.standardizedFileURL.resolvingSymlinksInPath().path
        let realPath = candidate.resolvingSymlinksInPath().path
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        guard realPath == rootPath || realPath.hasPrefix(prefix) else { return nil }
        return candidate
    }
}
