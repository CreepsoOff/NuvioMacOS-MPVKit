import Foundation
import UIKit

import React

#if canImport(Libmpv)
import Libmpv
#elseif canImport(libmpv)
import libmpv
#elseif canImport(MPV)
import MPV
#endif

class MPVPlayerView: UIView {
    private var mpv: OpaquePointer?
    private var metalLayer: CAMetalLayer!
    private let queue = DispatchQueue(label: "mpv-player-queue", qos: .userInitiated)
    
    // React Native Events
    @objc var onLoad: RCTDirectEventBlock?
    @objc var onProgress: RCTDirectEventBlock?
    @objc var onEnd: RCTDirectEventBlock?
    @objc var onError: RCTDirectEventBlock?
    
    // Props
    private var _source: NSDictionary?
    @objc var source: NSDictionary? {
        get { return _source }
        set {
            _source = newValue
            if let uri = newValue?["uri"] as? String {
                loadURL(uri)
            }
        }
    }
    
    @objc var paused: Bool = false {
        didSet {
            setFlag("pause", paused)
        }
    }
    
    @objc var volume: NSNumber = 1.0 {
        didSet {
            setDouble("volume", Double(truncating: volume) * 100.0)
        }
    }

    @objc var rate: NSNumber = 1.0 {
        didSet {
            setDouble("speed", Double(truncating: rate))
        }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayer()
        setupMPV()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayer()
        setupMPV()
    }
    
    deinit {
        if mpv != nil {
            mpv_terminate_destroy(mpv)
            mpv = nil
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        metalLayer.frame = self.bounds
    }
    
    private func setupLayer() {
        metalLayer = CAMetalLayer()
        metalLayer.frame = self.bounds
        metalLayer.contentsScale = UIScreen.main.nativeScale
        metalLayer.framebufferOnly = true
        metalLayer.backgroundColor = UIColor.black.cgColor
        self.layer.addSublayer(metalLayer)
    }
    
    private func setupMPV() {
        mpv = mpv_create()
        guard let mpv = mpv else {
            print("[MPVPlayerView] Failed to create mpv instance")
            return
        }
        
        // Basic Options
        checkError(mpv_set_option_string(mpv, "config", "yes"))
        checkError(mpv_set_option_string(mpv, "input-default-bindings", "yes"))
        checkError(mpv_set_option_string(mpv, "input-vo-keyboard", "yes"))
        
        // Video Output (Metal via MoltenVK)
        // Ensure "wid" is set to the Metal layer
        // We need to pass the layer pointer as Int64
        let layerPtr = Unmanaged.passUnretained(metalLayer).toOpaque()
        var wid = Int64(Int(bitPattern: layerPtr))
        checkError(mpv_set_option(mpv, "wid", MPV_FORMAT_INT64, &wid))
        
        // Preferred rendering options for iOS/Metal
        checkError(mpv_set_option_string(mpv, "vo", "gpu-next"))
        checkError(mpv_set_option_string(mpv, "gpu-api", "vulkan")) // MoltenVK
        checkError(mpv_set_option_string(mpv, "hwdec", "videotoolbox")) // Hardware decoding
        
        checkError(mpv_initialize(mpv))
        
        // Observe properties
        mpv_observe_property(mpv, 0, "time-pos", MPV_FORMAT_DOUBLE)
        mpv_observe_property(mpv, 0, "duration", MPV_FORMAT_DOUBLE)
        mpv_observe_property(mpv, 0, "pause", MPV_FORMAT_FLAG)
        mpv_observe_property(mpv, 0, "eof-reached", MPV_FORMAT_FLAG)
        
        // Wakeup callback
        mpv_set_wakeup_callback(mpv, { (ctx) in
            // Identify self via ctx (optional if we capture self in closure safely)
            // But wakeup callback is C boolean, so we need a bridge.
            // Simplified: we trigger reading events in our queue
            guard let ctx = ctx else { return }
            let player = Unmanaged<MPVPlayerView>.fromOpaque(ctx).takeUnretainedValue()
            player.readEvents()
        }, Unmanaged.passUnretained(self).toOpaque())
    }
    
    private func loadURL(_ urlString: String) {
        guard mpv != nil else { return }
        let cmd: [String] = ["loadfile", urlString]
        command(cmd)
    }
    
    func readEvents() {
        queue.async { [weak self] in
            guard let self = self, let mpv = self.mpv else { return }
            
            while true {
                let event = mpv_wait_event(mpv, 0)
                guard let eventPtr = event else { break }
                
                if eventPtr.pointee.event_id == MPV_EVENT_NONE {
                    break
                }
                
                switch eventPtr.pointee.event_id {
                case MPV_EVENT_PROPERTY_CHANGE:
                    let prop = UnsafePointer<mpv_event_property>(OpaquePointer(eventPtr.pointee.data)).pointee
                    let name = String(cString: prop.name)
                    
                    if name == "time-pos" {
                        if prop.format == MPV_FORMAT_DOUBLE {
                            let time = UnsafePointer<Double>(OpaquePointer(prop.data)).pointee
                            DispatchQueue.main.async {
                                self.onProgress?(["currentTime": time])
                            }
                        }
                    } else if name == "duration" {
                         if prop.format == MPV_FORMAT_DOUBLE {
                            let duration = UnsafePointer<Double>(OpaquePointer(prop.data)).pointee
                            DispatchQueue.main.async {
                                self.onLoad?(["duration": duration]) // Minimal onLoad
                            }
                        }
                    } else if name == "eof-reached" {
                         if prop.format == MPV_FORMAT_FLAG {
                             let eof = UnsafePointer<Int>(OpaquePointer(prop.data)).pointee
                             if eof == 1 {
                                 DispatchQueue.main.async {
                                     self.onEnd?([:])
                                 }
                             }
                         }
                    }
                case MPV_EVENT_SHUTDOWN:
                    // handle shutdown
                    break
                default:
                    break
                }
            }
        }
    }
    
    // MARK: - API
    
    func seek(to time: Double) {
        setDouble("time-pos", time)
    }
    
    // MARK: - Helpers
    
    private func command(_ args: [String]) {
        guard let mpv = mpv else { return }
        
        // mpv_command expects `const char* const*` (immutable C strings).
        // We allocate with strdup (mutable) but pass them as immutable pointers.
        var allocated: [UnsafeMutablePointer<CChar>?] = args.map { strdup($0) }
        allocated.append(nil)

        var cArgs: [UnsafePointer<CChar>?] = allocated.map { ptr in
            guard let ptr else { return nil }
            return UnsafePointer(ptr)
        }

        // Call into libmpv
        mpv_command(mpv, &cArgs)

        // Clean up memory allocated by strdup (skip the nil terminator)
        for ptr in allocated where ptr != nil {
            free(ptr)
        }
    }
    
    private func setFlag(_ name: String, _ value: Bool) {
        guard let mpv = mpv else { return }
        var v: Int32 = value ? 1 : 0
        mpv_set_property(mpv, name, MPV_FORMAT_FLAG, &v)
    }
    
    private func setDouble(_ name: String, _ value: Double) {
        guard let mpv = mpv else { return }
        var v = value
        mpv_set_property(mpv, name, MPV_FORMAT_DOUBLE, &v)
    }
    
    private func checkError(_ status: CInt) {
        if status < 0 {
            print("[MPVPlayerView] Error: \(status)")
        }
    }
}
