import Cocoa
import FlutterMacOS

/// Folders the user picked for the synced backup. The sandbox only grants a
/// picked folder for the current run, so the app keeps a security-scoped
/// bookmark and opens it again at each use.
private var accessedFolders: [String: URL] = [:]

private func registerBookmarkChannel(_ controller: FlutterViewController) {
  let channel = FlutterMethodChannel(
    name: "solaris_record/bookmark",
    binaryMessenger: controller.engine.binaryMessenger
  )
  channel.setMethodCallHandler { call, result in
    let args = call.arguments as? [String: Any]
    func fail(_ message: String) {
      result(FlutterError(code: "bookmark", message: message, details: nil))
    }
    switch call.method {
    case "create":
      guard let path = args?["path"] as? String else { return fail("path missing") }
      do {
        let data = try URL(fileURLWithPath: path).bookmarkData(
          options: .withSecurityScope,
          includingResourceValuesForKeys: nil,
          relativeTo: nil
        )
        result(data.base64EncodedString())
      } catch {
        fail(error.localizedDescription)
      }
    case "start":
      guard let encoded = args?["bookmark"] as? String,
        let data = Data(base64Encoded: encoded)
      else { return fail("bookmark missing") }
      do {
        var stale = false
        let url = try URL(
          resolvingBookmarkData: data,
          options: .withSecurityScope,
          relativeTo: nil,
          bookmarkDataIsStale: &stale
        )
        guard url.startAccessingSecurityScopedResource() else {
          return fail("access denied")
        }
        accessedFolders[url.path] = url
        var reply: [String: Any] = ["path": url.path]
        if stale,
          let fresh = try? url.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
          )
        {
          reply["bookmark"] = fresh.base64EncodedString()
        }
        result(reply)
      } catch {
        fail(error.localizedDescription)
      }
    case "stop":
      guard let path = args?["path"] as? String else { return fail("path missing") }
      accessedFolders.removeValue(forKey: path)?.stopAccessingSecurityScopedResource()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // Open large enough for the expanded (rail + two-column) layouts, capped
    // to the screen so it also fits laptop displays.
    let visible = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1440, height: 900)
    let size = NSSize(
      width: min(1360, visible.width * 0.92),
      height: min(860, visible.height * 0.92)
    )
    self.minSize = NSSize(width: 900, height: 620)
    self.setContentSize(size)
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)
    registerBookmarkChannel(flutterViewController)

    super.awakeFromNib()
  }
}
