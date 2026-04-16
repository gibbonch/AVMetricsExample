import AVFoundation
import Combine
import UIKit

final class PlayerView: UIView {
  override class var layerClass: AnyClass {
    AVPlayerLayer.self
  }

  var player: AVPlayer? {
    get { playerLayer.player }
    set {
      playerLayer.player = newValue
      bindPlayer()
    }
  }

  private var isPlaying = false {
    didSet { updatePlaybackButton() }
  }

  private var cancellables = Set<AnyCancellable>()
  private var isSeeking = false

  private lazy var playbackButton: UIButton = {
    let button = UIButton()
    button.setImage(UIImage(systemName: "play.fill"), for: .normal)
    button.tintColor = .white
    button.translatesAutoresizingMaskIntoConstraints = false
    button.addTarget(self, action: #selector(playbackButtonTapped), for: .touchUpInside)
    return button
  }()

  private lazy var seekSlider: UISlider = {
    let slider = UISlider()
    slider.minimumValue = 0
    slider.minimumTrackTintColor = .white
    slider.maximumTrackTintColor = .gray
    slider.thumbTintColor = .white
    slider.translatesAutoresizingMaskIntoConstraints = false
    slider.addTarget(self, action: #selector(seekSliderTouchDown), for: .touchDown)
    slider.addTarget(self, action: #selector(seekSliderValueChanged(_:)), for: .valueChanged)
    slider.addTarget(self, action: #selector(seekSliderTouchUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    return slider
  }()

  private var playerLayer: AVPlayerLayer {
    layer as! AVPlayerLayer
  }

  override init(frame: CGRect) {
    super.init(frame: frame)
    setupAppearance()
    setupLayout()
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  private func setupAppearance() {
    playerLayer.videoGravity = .resizeAspect
    backgroundColor = .black
  }

  private func setupLayout() {
    addSubview(playbackButton)
    addSubview(seekSlider)

    NSLayoutConstraint.activate([
      playbackButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
      playbackButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
      playbackButton.widthAnchor.constraint(equalToConstant: 32),
      playbackButton.heightAnchor.constraint(equalToConstant: 32),

      seekSlider.leadingAnchor.constraint(equalTo: playbackButton.trailingAnchor, constant: 12),
      seekSlider.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
      seekSlider.centerYAnchor.constraint(equalTo: playbackButton.centerYAnchor)
    ])
  }

  private func bindPlayer() {
    cancellables.removeAll()

    guard let player else {
      isPlaying = false
      seekSlider.value = 0
      seekSlider.maximumValue = 1
      return
    }

    player.publisher(for: \.timeControlStatus)
      .receive(on: DispatchQueue.main)
      .sink { [weak self] status in
        self?.isPlaying = (status == .playing)
      }
      .store(in: &cancellables)

    player.periodicTimePublisher(interval: CMTime(seconds: 0.2, preferredTimescale: 600))
      .receive(on: DispatchQueue.main)
      .sink { [weak self, weak player] currentTime in
        guard let self, let player else { return }

        if let duration = player.currentItem?.duration.seconds,
           duration.isFinite,
           duration > 0 {
          self.seekSlider.maximumValue = Float(duration)
        } else {
          self.seekSlider.maximumValue = 1
        }

        guard !self.isSeeking else { return }

        let seconds = currentTime.seconds
        if seconds.isFinite {
          self.seekSlider.value = Float(seconds)
        }
      }
      .store(in: &cancellables)

    player.publisher(for: \.currentItem)
      .receive(on: DispatchQueue.main)
      .sink { [weak self] item in
        guard let self else { return }

        let duration = item?.duration.seconds ?? 0
        if duration.isFinite, duration > 0 {
          self.seekSlider.maximumValue = Float(duration)
        } else {
          self.seekSlider.maximumValue = 1
        }
        self.seekSlider.value = 0
      }
      .store(in: &cancellables)
  }

  private func updatePlaybackButton() {
    playbackButton.setImage(
      UIImage(systemName: isPlaying ? "pause.fill" : "play.fill"),
      for: .normal
    )
  }

  @objc private func playbackButtonTapped() {
    if isPlaying {
      player?.pause()
    } else {
      player?.play()
    }
  }

  @objc private func seekSliderTouchDown() {
    isSeeking = true
  }

  @objc private func seekSliderValueChanged(_ sender: UISlider) {
    let time = CMTime(seconds: Double(sender.value), preferredTimescale: 600)
    player?.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
  }

  @objc private func seekSliderTouchUp(_ sender: UISlider) {
    let time = CMTime(seconds: Double(sender.value), preferredTimescale: 600)
    player?.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
      self?.isSeeking = false
    }
  }
}

// MARK: - AVPlayer

extension AVPlayer {
  func periodicTimePublisher(interval: CMTime = CMTime(seconds: 0.5, preferredTimescale: 600)) -> AnyPublisher<CMTime, Never> {
    var token: Any?
    let subject = PassthroughSubject<CMTime, Never>()

    token = addPeriodicTimeObserver(forInterval: interval, queue: .main) { time in
      subject.send(time)
    }

    return subject
      .handleEvents(receiveCancel: { [weak self] in
        if let t = token {
          self?.removeTimeObserver(t)
          token = nil
        }
      })
      .eraseToAnyPublisher()
  }
}
