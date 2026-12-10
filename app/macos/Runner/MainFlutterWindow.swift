import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    // Open large enough for the dense chart screen: 1440x900 points, shrunk to the screen, centred.
    let screen = (self.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
    let size = NSSize(width: min(1440, screen.width), height: min(900, screen.height))
    self.setFrame(NSRect(x: screen.midX - size.width / 2, y: screen.midY - size.height / 2, width: size.width, height: size.height), display: true)
    self.minSize = NSSize(width: 1000, height: 680)

    RegisterGeneratedPlugins(registry: flutterViewController)
    registerBookmarks(flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}

/// Security-scoped bookmarks for the database file or folder the user picked (lib/data/db_location.dart): the App
/// Sandbox grants access to a picked item for one run only, and a bookmark restores that grant at the next start.
/// "create" (path) returns the bookmark as base64; "resolve" (base64) starts access and returns the path, or nil.
private func registerBookmarks(_ messenger: FlutterBinaryMessenger) {
  let channel = FlutterMethodChannel(name: "phalit/bookmarks", binaryMessenger: messenger)
  channel.setMethodCallHandler { call, result in
    guard let arg = call.arguments as? String else { return result(FlutterMethodNotImplemented) }
    switch call.method {
    case "create":
      do {
        let data = try URL(fileURLWithPath: arg).bookmarkData(
          options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        result(data.base64EncodedString())
      } catch {
        result(FlutterError(code: "bookmark", message: error.localizedDescription, details: nil))
      }
    case "resolve":
      var stale = false
      guard let data = Data(base64Encoded: arg),
            let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil,
                               bookmarkDataIsStale: &stale),
            url.startAccessingSecurityScopedResource()  // held for the life of the app
      else { return result(nil) }
      result(url.path)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
