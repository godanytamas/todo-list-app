import Cocoa
import FlutterMacOS
import macos_window_utils

class MainFlutterWindow: NSWindow {
  /// A saját (Flutter) fejléc magassága; egyezik a
  /// `DesktopWindow.titleBarHeight` értékével.
  private let titleBarHeight: CGFloat = 52

  /// Az ablak gombjainak (bezárás, kis méret, nagyítás) bal margója.
  private let trafficLightsLeft: CGFloat = 20

  /// A natív menüből érkező parancsok (pl. Beállítások… ⌘,) a Flutter felé.
  private var appMenuChannel: FlutterMethodChannel?

  override func awakeFromNib() {
    // macos_window_utils: átlátszó fejléc a saját fejléchez.
    let windowFrame = self.frame
    let macOSWindowUtilsViewController = MacOSWindowUtilsViewController()
    self.contentViewController = macOSWindowUtilsViewController
    self.setFrame(windowFrame, display: true)

    MainFlutterWindowManipulator.start(mainFlutterWindow: self)

    let flutterViewController = macOSWindowUtilsViewController.flutterViewController
    RegisterGeneratedPlugins(registry: flutterViewController)

    appMenuChannel = FlutterMethodChannel(
      name: "plotlane/app_menu",
      binaryMessenger: flutterViewController.engine.binaryMessenger)

    // Az ablak gombjai a magasabb fejléc közepén. Eszköztár nélkül, mert
    // azzal a macOS jobban lekerekíti az ablak sarkait; a natív fejléc
    // magasságát ezért kézzel igazítjuk, és minden átméretezés után újra.
    for name in [
      NSWindow.didResizeNotification,
      NSWindow.didEndLiveResizeNotification,
      NSWindow.didExitFullScreenNotification,
      NSWindow.didBecomeKeyNotification,
      NSWindow.didResignKeyNotification,
    ] {
      NotificationCenter.default.addObserver(
        self, selector: #selector(windowLayoutChanged(_:)), name: name, object: self)
    }

    // A főmenü a nib betöltése után áll össze, ezért egy körrel később.
    DispatchQueue.main.async { [weak self] in
      self?.hookSettingsMenuItem()
      self?.layoutTrafficLights()
    }

    super.awakeFromNib()
  }

  @objc private func windowLayoutChanged(_ notification: Notification) {
    layoutTrafficLights()
  }

  /// A natív fejléc konténerét a saját fejléc magasságára nyújtja, és a
  /// gombokat függőlegesen középre teszi.
  private func layoutTrafficLights() {
    if styleMask.contains(.fullScreen) { return }
    guard
      let close = standardWindowButton(.closeButton),
      let miniaturize = standardWindowButton(.miniaturizeButton),
      let zoom = standardWindowButton(.zoomButton),
      let titleBarContainer = close.superview?.superview
    else { return }

    var containerFrame = titleBarContainer.frame
    containerFrame.size.height = titleBarHeight
    containerFrame.origin.y = frame.height - titleBarHeight
    titleBarContainer.frame = containerFrame

    let spacing = miniaturize.frame.origin.x - close.frame.origin.x
    for (index, button) in [close, miniaturize, zoom].enumerated() {
      let origin = NSPoint(
        x: trafficLightsLeft + CGFloat(index) * spacing,
        y: ((titleBarHeight - button.frame.height) / 2).rounded())
      button.setFrameOrigin(origin)
    }
  }

  /// Az alkalmazás menü ⌘, pontja („Preferences…”) a beállításokat nyitja.
  private func hookSettingsMenuItem() {
    guard
      let appMenu = NSApp.mainMenu?.items.first?.submenu,
      let item = appMenu.items.first(where: { $0.keyEquivalent == "," })
    else { return }
    let hungarian = Locale.preferredLanguages.first?.hasPrefix("hu") ?? false
    item.title = hungarian ? "Beállítások…" : "Settings…"
    item.keyEquivalentModifierMask = [.command]
    item.target = self
    item.action = #selector(openSettings(_:))
  }

  @objc private func openSettings(_ sender: Any?) {
    appMenuChannel?.invokeMethod("openSettings", arguments: nil)
  }
}
