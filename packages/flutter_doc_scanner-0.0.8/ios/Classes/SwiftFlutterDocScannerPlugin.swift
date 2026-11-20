import Flutter
import UIKit
import Vision
import VisionKit

@available(iOS 13.0, *)
public class SwiftFlutterDocScannerPlugin: NSObject, FlutterPlugin, VNDocumentCameraViewControllerDelegate {
   var resultChannel: FlutterResult?
   var presentingController: VNDocumentCameraViewController?
   var currentMethod: String?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "flutter_doc_scanner", binaryMessenger: registrar.messenger())
    let instance = SwiftFlutterDocScannerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  // UIApplication.shared.keyWindow is deprecated and unreliable on modern iOS (multi-scene
  // apps, and VisionKit's document camera running as a separate extension process) — it can
  // return a stale/wrong controller right at the moment the scanner tries to present/dismiss,
  // which silently breaks the handoff back to Flutter and leaves the app's view black. Walking
  // the active UIWindowScene's key window is the currently-correct way to find it.
  private func topViewController() -> UIViewController? {
    let keyWindow = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    return keyWindow?.rootViewController
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getScanDocuments", "getScannedDocumentAsImages":
      guard let presentedVC = topViewController() else {
        result(FlutterError(code: "NO_ROOT_VC", message: "Could not find a view controller to present the scanner on", details: nil))
        return
      }
      self.resultChannel = result
      self.currentMethod = call.method
      self.presentingController = VNDocumentCameraViewController()
      self.presentingController!.delegate = self
      presentedVC.present(self.presentingController!, animated: true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

    func getDocumentsDirectory() -> URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let documentsDirectory = paths[0]
        return documentsDirectory
    }

    public func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        let tempDirPath = self.getDocumentsDirectory()
        let currentDateTime = Date()
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd-HHmmss"
        let formattedDate = df.string(from: currentDateTime)
        var filenames: [String] = []
        for i in 0 ..< scan.pageCount {
            let page = scan.imageOfPage(at: i)
            let url = tempDirPath.appendingPathComponent(formattedDate + "-\(i).png")
            try? page.pngData()?.write(to: url)
            filenames.append(url.path)
        }
        let method = currentMethod
        let channel = resultChannel
        // Dismiss first, then hand back the result on the dismiss completion — calling the
        // result callback before the presenting controller has actually finished dismissing is
        // part of what leaves Flutter's view stuck mid-transition.
        presentingController?.dismiss(animated: true) {
            if method == "getScanDocuments" {
                channel?(filenames.first)
            } else {
                channel?(filenames)
            }
        }
        resultChannel = nil
        currentMethod = nil
    }

    public func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        let channel = resultChannel
        presentingController?.dismiss(animated: true) {
            channel?(nil)
        }
        resultChannel = nil
        currentMethod = nil
    }

    public func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        let channel = resultChannel
        presentingController?.dismiss(animated: true) {
            channel?(FlutterError(code: "SCAN_ERROR", message: "Failed to scan documents", details: error.localizedDescription))
        }
        resultChannel = nil
        currentMethod = nil
    }
}
