import XCTest
@testable import MarginleafCore

final class AssetPathTests: XCTestCase {
    private var base: URL!
    private var root: URL!

    override func setUpWithError() throws {
        let fm = FileManager.default
        base = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        root = base.appendingPathComponent("notes", isDirectory: true)
        try fm.createDirectory(at: root.appendingPathComponent("img"), withIntermediateDirectories: true)
        try fm.createDirectory(at: base.appendingPathComponent("private"), withIntermediateDirectories: true)
        try Data([1]).write(to: root.appendingPathComponent("img/a.png"))
        try Data([2]).write(to: base.appendingPathComponent("private/secret.png"))
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: base)
    }

    private func link(_ name: String, to destination: URL) throws {
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent(name),
                                                   withDestinationURL: destination)
    }

    func testFileInsideTheFolder() {
        XCTAssertNotNil(AssetPath.file("img/a.png", under: root))
    }

    func testDotDotCannotClimbOut() {
        XCTAssertNil(AssetPath.file("../private/secret.png", under: root))
    }

    func testSymlinkedFileOutsideIsRefused() throws {
        try link("shortcut.png", to: base.appendingPathComponent("private/secret.png"))
        XCTAssertNil(AssetPath.file("shortcut.png", under: root))
    }

    func testSymlinkedFolderOutsideIsRefused() throws {
        try link("elsewhere", to: base.appendingPathComponent("private"))
        XCTAssertNil(AssetPath.file("elsewhere/secret.png", under: root))
    }

    func testSymlinkStayingInsideIsAllowed() throws {
        try link("alias.png", to: root.appendingPathComponent("img/a.png"))
        XCTAssertNotNil(AssetPath.file("alias.png", under: root))
    }

    func testNoteFolderThatIsItselfASymlink() throws {
        let alias = base.appendingPathComponent("alias-folder")
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: root)
        XCTAssertNotNil(AssetPath.file("img/a.png", under: alias))
    }
}
