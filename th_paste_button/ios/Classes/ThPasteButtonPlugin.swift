import Flutter
import UIKit

/// Apple's Paste button as a platform view, and whether the clipboard holds a web link.
/// The clipboard is read in one place alone: `PasteTarget.paste`, which the phone calls after a tap.
public class ThPasteButtonPlugin: NSObject, FlutterPlugin {
  static let name = "th_paste_button"

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(ThPasteButtonPlugin(), channel: channel)
    registrar.register(PasteButtonFactory(messenger: registrar.messenger()), withId: name)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "hasWebLink" else {
      result(FlutterMethodNotImplemented)
      return
    }
    whenInFront { Self.askForWebLink { result($0) } }
  }

  /// An app that is still opening may be refused its look at the clipboard.
  private func whenInFront(_ ask: @escaping () -> Void) {
    if UIApplication.shared.applicationState == .active {
      ask()
      return
    }
    let center = NotificationCenter.default
    var token: NSObjectProtocol?
    token = center.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { _ in
      if let token { center.removeObserver(token) }
      token = nil
      ask()
    }
  }

  /// The phone answers both questions without handing over what lies there, so it shows no notice.
  /// Before iOS 16 there is no Paste button, and nothing is asked.
  private static func askForWebLink(_ answer: @escaping (Bool) -> Void) {
    guard #available(iOS 16.0, *) else {
      answer(false)
      return
    }
    let clipboard = UIPasteboard.general
    if clipboard.hasURLs {
      answer(true)
      return
    }
    // A link that was copied as text.
    let webLink: PartialKeyPath<UIPasteboard.DetectedValues> = \.probableWebURL
    clipboard.detectPatterns(for: [webLink]) { found in
      let isLink = (try? found.get().contains(webLink)) ?? false
      DispatchQueue.main.async { answer(isLink) }
    }
  }
}

final class PasteButtonFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    PasteButtonView(frame: frame, viewId: viewId, colors: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

final class PasteButtonView: NSObject, FlutterPlatformView {
  private let box: UIView

  init(frame: CGRect, viewId: Int64, colors: [String: Any], messenger: FlutterBinaryMessenger) {
    if #available(iOS 16.0, *) {
      let channel = FlutterMethodChannel(
        name: "\(ThPasteButtonPlugin.name)/\(viewId)", binaryMessenger: messenger)
      box = PasteTarget(
        frame: frame, ground: Self.color(colors["ground"]), ink: Self.color(colors["ink"])
      ) { text in
        channel.invokeMethod("paste", arguments: text)
      }
    } else {
      box = UIView(frame: frame)
    }
    super.init()
  }

  func view() -> UIView { box }

  /// 0xAARRGGBB as Dart sends it.
  private static func color(_ value: Any?) -> UIColor? {
    guard let argb = (value as? NSNumber)?.uint32Value else { return nil }
    func part(_ shift: UInt32) -> CGFloat { CGFloat((argb >> shift) & 0xFF) / 255 }
    return UIColor(red: part(16), green: part(8), blue: part(0), alpha: part(24))
  }
}

/// Holds the button, fills its box with it, and takes what the phone hands over after a tap.
@available(iOS 16.0, *)
final class PasteTarget: UIView {
  private let onPaste: (String) -> Void

  init(frame: CGRect, ground: UIColor?, ink: UIColor?, onPaste: @escaping (String) -> Void) {
    self.onPaste = onPaste
    super.init(frame: frame)
    let kinds = UIPasteConfiguration(forAccepting: NSURL.self)
    kinds.addTypeIdentifiers(forAccepting: NSString.self)
    pasteConfiguration = kinds

    let look = UIPasteControl.Configuration()
    look.displayMode = .labelOnly
    look.cornerStyle = .capsule
    look.baseBackgroundColor = ground
    look.baseForegroundColor = ink
    let button = UIPasteControl(configuration: look)
    button.target = self
    button.frame = bounds
    button.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addSubview(button)
  }

  required init?(coder: NSCoder) { nil }

  /// A link before a text; an empty text where neither can be read, so that a tap always has an answer.
  override func paste(itemProviders: [NSItemProvider]) {
    guard let link = itemProviders.first(where: { $0.canLoadObject(ofClass: URL.self) }) else {
      handText(itemProviders)
      return
    }
    _ = link.loadObject(ofClass: URL.self) { url, _ in
      if let url { self.hand(url.absoluteString) } else { self.handText(itemProviders) }
    }
  }

  private func handText(_ providers: [NSItemProvider]) {
    guard let text = providers.first(where: { $0.canLoadObject(ofClass: String.self) }) else {
      hand(nil)
      return
    }
    _ = text.loadObject(ofClass: String.self) { words, _ in self.hand(words) }
  }

  private func hand(_ text: String?) {
    DispatchQueue.main.async { self.onPaste(text ?? "") }
  }
}
