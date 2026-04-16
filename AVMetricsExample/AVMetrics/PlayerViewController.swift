import AVFoundation
import UIKit

final class PlayerViewController: UIViewController {
  private let playerView = PlayerView()
  
  private let source = URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8")!
  private var player: AVPlayer?
  
  private let logger = AVMetricEventLogger()

  private var metricsTask: Task<Void, Never>?
  
  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .secondarySystemBackground
    setupLayout()
    setupPlayer()
    collectMetrics()
  }
  
  private func setupLayout() {
    playerView.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(playerView)
    
    NSLayoutConstraint.activate([
      playerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      playerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      playerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      playerView.heightAnchor.constraint(equalTo: playerView.widthAnchor, multiplier: 9.0 / 16.0)
    ])
  }
  
  private func setupPlayer() {
    let playerItem = AVPlayerItem(url: source)
    let player = AVPlayer(playerItem: playerItem)
    playerView.player = player
    self.player = player
  }
  
  private func collectMetrics() {
    metricsTask?.cancel()
    
    guard let playerItem = player?.currentItem else {
      return
    }
    
    metricsTask = Task {
      await withTaskGroup { group in
        group.addTask {
          await self.metrics(for: playerItem, type: AVMetricHLSPlaylistRequestEvent.self)
        }
        group.addTask {
          await self.metrics(for: playerItem, type: AVMetricHLSMediaSegmentRequestEvent.self)
        }
        group.addTask {
          await self.metrics(for: playerItem, type: AVMetricErrorEvent.self)
        }
      }
    }
  }
  
  private func metrics<T>(for playerItem: AVPlayerItem, type: T.Type) async
  where T: AVMetricEvent & PrettyLogRepresentable {
    do {
      for try await event in playerItem.metrics(forType: type) {
        if Task.isCancelled { break }
        logger.log(event)
      }
    } catch {
      if error is CancellationError { return }
      assertionFailure(error.localizedDescription)
    }
  }
}
