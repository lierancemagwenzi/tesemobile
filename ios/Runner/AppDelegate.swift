import Flutter
import UIKit
import FirebaseCore
import FirebaseMessaging
import flutter_downloader

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterPluginRegistrant {

  private var recordingOverlay: UIView?

  // With the UIScene life cycle (required by the iOS 27 SDK) the app delegate has no window;
  // the FlutterSceneDelegate owns it. Use the active scene's window instead.
  private var sceneWindow: UIWindow? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap { $0.windows }
    return windows.first { $0.isKeyWindow } ?? windows.first
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    // The FlutterViewController in Main.storyboard calls register(with:) on this registrant
    // once its engine exists, so plugins and channels are set up there.
    pluginRegistrant = self
    FlutterDownloaderPlugin.setPluginRegistrantCallback(registerPlugins)

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(screenCaptureDidChange),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(appDidBecomeActive),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func register(with registry: FlutterPluginRegistry) {
    GeneratedPluginRegistrant.register(with: registry)
    guard let messenger = registry.registrar(forPlugin: "TeseCookies")?.messenger() else { return }
    FlutterMethodChannel(name: "com.tese/cookies", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        let storage = HTTPCookieStorage.shared
        let expiry = Date(timeIntervalSinceNow: 86400)

        func setCookie(name: String, value: String, domain: String) {
          if let cookie = HTTPCookie(properties: [
            .name: name, .value: value,
            .domain: domain, .path: "/",
            .secure: true, .expires: expiry,
          ]) { storage.setCookie(cookie) }
        }

        if call.method == "setCloudFrontCookies" {
          guard let args = call.arguments as? [String: String],
                let keyPairId = args["keyPairId"],
                let signature = args["signature"],
                let policy    = args["policy"],
                let domain    = args["domain"]
          else { result(FlutterMethodNotImplemented); return }
          setCookie(name: "CloudFront-Key-Pair-Id", value: keyPairId, domain: domain)
          setCookie(name: "CloudFront-Signature",   value: signature,  domain: domain)
          setCookie(name: "CloudFront-Policy",      value: policy,     domain: domain)
          result(nil)
        } else if call.method == "setPlaybackToken" {
          guard let args   = call.arguments as? [String: String],
                let token  = args["token"],
                let domain = args["domain"]
          else { result(FlutterMethodNotImplemented); return }
          setCookie(name: "x-playback-token", value: token, domain: domain)
          result(nil)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
  }

  @objc private func screenCaptureDidChange() {
    updateRecordingOverlay()
  }

  @objc private func appDidBecomeActive() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
      self.updateRecordingOverlay()
    }
  }

  // True for as long as iOS has ANY view controller modally presented over our root — including
  // system UI like UIImagePickerController's camera or VNDocumentCameraViewController's
  // document scanner. UIScreen.isCaptured turns out to read true for the entire time one of
  // these is on screen (not just transiently around dismissal, as originally assumed), so
  // without this check the recording-protection overlay was painting a black view directly on
  // top of the live camera preview — the app's own content isn't even visible at that point, so
  // there's nothing to protect, and doing so was breaking the camera UI itself.
  private func isPresentingOverRoot() -> Bool {
    return sceneWindow?.rootViewController?.presentedViewController != nil
  }

  // Confirmed (by fully disabling this and retesting) that this is NOT the cause of the
  // black-screen/freeze-after-camera bug — that's a separate, still-open issue. Restored to a
  // working state since the app shouldn't ship with screen-recording protection permanently
  // off. isPresentingOverRoot() is kept since it's a real correctness fix regardless (avoids
  // ever painting the overlay over a modally-presented system view controller).
  private func updateRecordingOverlay() {
    guard let window = sceneWindow else { return }
    if UIScreen.main.isCaptured && !isPresentingOverRoot() {
      if recordingOverlay == nil {
        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .black
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.addSubview(overlay)
        recordingOverlay = overlay
      }
    } else {
      recordingOverlay?.removeFromSuperview()
      recordingOverlay = nil
    }
  }
}
private func registerPlugins(registry: FlutterPluginRegistry) {
    if (!registry.hasPlugin("FlutterDownloaderPlugin")) {
       FlutterDownloaderPlugin.register(with: registry.registrar(forPlugin: "FlutterDownloaderPlugin")!)
    }
}
