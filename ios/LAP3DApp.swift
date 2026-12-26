import SwiftUI
import WebKit
import CoreLocation
import UIKit

@main
struct LAP3DApp: App {
    var body: some Scene {
        WindowGroup { LAPWebView().ignoresSafeArea(.container, edges: .bottom) }
    }
}

// Native foreground location source. The existing web navigation engine remains
// responsible for route guidance, filtering and rendering real position fixes.
struct LAPWebView: UIViewRepresentable {
    private static let url = URL(string: "https://bgw4trzjvw-cloud.github.io/mapa-lap-3d/?v=44")!
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(context.coordinator, name: "lapLocation")
        let web = WKWebView(frame: .zero, configuration: configuration)
        context.coordinator.web = web
        web.navigationDelegate = context.coordinator
        web.load(URLRequest(url: Self.url))
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        coordinator.stop()
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "lapLocation")
        uiView.navigationDelegate = nil
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate, CLLocationManagerDelegate {
        weak var web: WKWebView?
        private let manager = CLLocationManager()
        private var requested = false
        private let allowedHost = "bgw4trzjvw-cloud.github.io"
        override init() {
            super.init()
            manager.delegate = self
            manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
            manager.activityType = .automotiveNavigation
            manager.distanceFilter = kCLDistanceFilterNone
            manager.pausesLocationUpdatesAutomatically = true
            NotificationCenter.default.addObserver(self, selector: #selector(suspend), name: UIApplication.didEnterBackgroundNotification, object: nil)
            NotificationCenter.default.addObserver(self, selector: #selector(resume), name: UIApplication.didBecomeActiveNotification, object: nil)
        }
        deinit { NotificationCenter.default.removeObserver(self) }
        private func authorizedURL(_ url: URL?) -> Bool {
            guard let url else { return false }
            return url.scheme == "https" && url.host == allowedHost &&
                (url.path == "/mapa-lap-3d" || url.path.hasPrefix("/mapa-lap-3d/"))
        }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "lapLocation", message.frameInfo.isMainFrame,
                  authorizedURL(message.frameInfo.request.url), authorizedURL(web?.url),
                  let action = message.body as? String else { return }
            if action == "start" {
                requested = true
                if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
                resume()
            } else if action == "stop" { stop() }
        }
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if authorizedURL(navigationAction.request.url) { decisionHandler(.allow); return }
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url, ["https", "http"].contains(url.scheme ?? "") {
                UIApplication.shared.open(url)
            }
            decisionHandler(.cancel)
        }
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { stop() }
        func stop() { requested = false; manager.stopUpdatingLocation() }
        @objc private func suspend() { manager.stopUpdatingLocation() }
        @objc private func resume() {
            guard requested, UIApplication.shared.applicationState == .active else { return }
            switch manager.authorizationStatus {
            case .authorizedAlways, .authorizedWhenInUse:
                manager.startUpdatingLocation()
            case .denied, .restricted:
                publishError("Autorize a localização precisa do LAP nos Ajustes.")
            case .notDetermined: break
            @unknown default: break
            }
        }
        func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { resume() }
        func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
            guard requested, UIApplication.shared.applicationState == .active,
                  let loc = locations.last, loc.horizontalAccuracy >= 0,
                  authorizedURL(web?.url) else { return }
            let speed: Any = loc.speed >= 0 ? loc.speed as Any : NSNull()
            let payload: [String: Any] = [
                "timestamp": loc.timestamp.timeIntervalSince1970 * 1000,
                "coords": ["latitude": loc.coordinate.latitude, "longitude": loc.coordinate.longitude,
                           "accuracy": loc.horizontalAccuracy, "speed": speed]
            ]
            publish(function: "lapNativePosition", payload: payload)
        }
        func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
            guard requested else { return }
            publishError("Sinal de localização indisponível. Aguardando nova leitura.")
        }
        private func publishError(_ message: String) { publish(function: "lapNativeError", payload: message) }
        private func publish(function: String, payload: Any) {
            guard authorizedURL(web?.url),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.fragmentsAllowed]),
                  let json = String(data: data, encoding: .utf8) else { return }
            web?.evaluateJavaScript("window.\(function)?.(\(json));", completionHandler: nil)
        }
    }
}
