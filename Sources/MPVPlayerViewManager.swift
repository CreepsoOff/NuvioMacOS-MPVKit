import Foundation
import React

@objc(MPVPlayerViewManager)
class MPVPlayerViewManager: RCTViewManager {
    
    override func view() -> UIView! {
        return MPVPlayerView()
    }
    
    override static func requiresMainQueueSetup() -> Bool {
        return true
    }
    
    @objc func seek(_ node: NSNumber, time: NSNumber) {
        DispatchQueue.main.async {
            if let view = self.bridge.uiManager.view(forReactTag: node) as? MPVPlayerView {
                view.seek(to: Double(truncating: time))
            }
        }
    }
}
