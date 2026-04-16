import AVFoundation
import OSLog

struct AVMetricEventLogger {
  private let logger = Logger(subsystem: "com.avmetrics-example", category: "AVMetrics")
  func log(_ event: PrettyLogRepresentable) {
    logger.debug("\(event.prettyLogDescription)")
  }
}

protocol PrettyLogRepresentable {
  var prettyLogDescription: String { get }
}

private extension AVMetricMediaResourceRequestEvent {
  var commonLogDescription: String {
    """
    url: \(url?.absoluteString ?? "-")
    hasNetworkTransactionMetrics: \(networkTransactionMetrics != nil)
    error: \(errorEvent?.error.localizedDescription ?? "-")
    """
  }
}

extension AVMetricErrorEvent: PrettyLogRepresentable {
  var prettyLogDescription: String {
    """
    ----- AVMetricErrorEvent -----
    error: \(error.localizedDescription)
    ------------------------------
    """
  }
}

extension AVMetricHLSPlaylistRequestEvent: PrettyLogRepresentable {
  var prettyLogDescription: String {
    """
    ----- AVMetricHLSPlaylistRequestEvent -----
    \(mediaResourceRequestEvent?.commonLogDescription ?? "mediaResourceRequestEvent: -")
    ------------------------------------------
    """
  }
}

extension AVMetricHLSMediaSegmentRequestEvent: PrettyLogRepresentable {
  var prettyLogDescription: String {
    """
    ----- AVMetricHLSMediaSegmentRequestEvent -----
    \(mediaResourceRequestEvent?.commonLogDescription ?? "mediaResourceRequestEvent: -")
    ----------------------------------------------
    """
  }
}
