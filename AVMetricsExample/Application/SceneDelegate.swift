import AVFoundation
import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?
  
  func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
    guard let windowScene = (scene as? UIWindowScene) else {
      return
    }
    
    setupAudioSession()
    
    window = UIWindow(windowScene: windowScene)
    window?.rootViewController = PlayerViewController()
    window?.makeKeyAndVisible()
  }
  
  private func setupAudioSession() {
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(.playback, mode: .default)
      try session.setActive(true)
    } catch {
      fatalError(error.localizedDescription)
    }
  }
}
