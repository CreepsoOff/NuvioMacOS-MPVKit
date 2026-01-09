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
    private final class WakeupContext {
        weak var player: MPVPlayerView?
        init(player: MPVPlayerView) {
            self.player = player
        }
    }

    private var mpv: OpaquePointer?
    private var metalLayer: CAMetalLayer!
    private let queue = DispatchQueue(label: "mpv-player-queue", qos: .userInitiated)
    private var lastSourceHeaders: [String: String] = [:]
    private var wakeupContextPtr: UnsafeMutableRawPointer?
    private var isShuttingDown = false
    
    // React Native Events
    @objc var onLoad: RCTDirectEventBlock?
    @objc var onProgress: RCTDirectEventBlock?
    @objc var onEnd: RCTDirectEventBlock?
    @objc var onError: RCTDirectEventBlock?
    @objc var onAudioTracks: RCTDirectEventBlock?
    @objc var onTextTracks: RCTDirectEventBlock?
    
    // Props
    private var _source: NSDictionary?
    @objc var source: NSDictionary? {
        get { return _source }
        set {
            _source = newValue
            guard let uri = newValue?["uri"] as? String else { return }
            
            // Apply per-source HTTP headers (if any) before loadfile
            let headers = normalizeHeaders(newValue?["headers"])
            applyHttpHeaders(headers)
            
            loadURL(uri)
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

    /// Currently selected MPV audio track id.
    /// - Note: MPV uses the `aid` property. Values like "auto" and "no" are also supported.
    @objc var audioTrack: NSNumber = -1 {
        didSet {
            setAudioTrack(audioTrack.intValue)
        }
    }

    /// Currently selected MPV subtitle track id.
    /// - Note: MPV uses the `sid` property. Use -1 to disable subtitles.
    @objc var textTrack: NSNumber = -1 {
        didSet {
            setTextTrack(textTrack.intValue)
        }
    }

    // Subtitle styling (applies to MPV's built-in subtitle renderer / libass)
    @objc var subtitleFontSize: NSNumber = 0 {
        didSet { applySubtitleStyle() }
    }

    @objc var subtitleTextColor: NSString = "" {
        didSet { applySubtitleStyle() }
    }

    @objc var subtitleBackgroundColor: NSString = "" {
        didSet { applySubtitleStyle() }
    }

    /// Maps to mpv's sub-margin-y (pixels). Higher pushes subtitles up.
    @objc var subtitleBottomOffset: NSNumber = 0 {
        didSet { applySubtitleStyle() }
    }

    // Aspect / scaling
    @objc var resizeMode: NSString = "contain" {
        didSet { applyResizeMode() }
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
        shutdown()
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

        // Apply initial subtitle style (if any)
        applySubtitleStyle()
        applyResizeMode()
        
        // Observe properties
        mpv_observe_property(mpv, 0, "time-pos", MPV_FORMAT_DOUBLE)
        mpv_observe_property(mpv, 0, "duration", MPV_FORMAT_DOUBLE)
        mpv_observe_property(mpv, 0, "pause", MPV_FORMAT_FLAG)
        mpv_observe_property(mpv, 0, "eof-reached", MPV_FORMAT_FLAG)
        
        // Wakeup callback
        // Use an indirection context so that callbacks won't crash after view dealloc.
        let ctx = WakeupContext(player: self)
        let ctxPtr = Unmanaged.passRetained(ctx).toOpaque()
        wakeupContextPtr = ctxPtr

        mpv_set_wakeup_callback(mpv, { rawCtx in
            guard let rawCtx else { return }
            let ctx = Unmanaged<WakeupContext>.fromOpaque(rawCtx).takeUnretainedValue()
            guard let player = ctx.player, !player.isShuttingDown else { return }
            player.readEvents()
        }, ctxPtr)
    }
    
    private func loadURL(_ urlString: String) {
        guard mpv != nil else { return }
        let cmd: [String] = ["loadfile", urlString]
        command(cmd)
    }
    
    func readEvents() {
        if isShuttingDown { return }
        queue.async { [weak self] in
            guard let self = self, let mpv = self.mpv else { return }
            
            while true {
                let event = mpv_wait_event(mpv, 0)
                guard let eventPtr = event else { break }
                
                if eventPtr.pointee.event_id == MPV_EVENT_NONE {
                    break
                }
                
                switch eventPtr.pointee.event_id {
                case MPV_EVENT_FILE_LOADED:
                    // Track list is typically available after file load.
                    DispatchQueue.main.async {
                        self.emitTracks()
                    }
                case MPV_EVENT_END_FILE:
                    // Surface playback/stream errors to JS
                    let endFile = UnsafePointer<mpv_event_end_file>(OpaquePointer(eventPtr.pointee.data)).pointee
                    if endFile.reason == MPV_END_FILE_REASON_ERROR {
                        let code = Int(endFile.error)
                        let message = String(cString: mpv_error_string(endFile.error))
                        DispatchQueue.main.async {
                            self.onError?(["error": ["code": code, "message": message]])
                        }
                    } else if endFile.reason == MPV_END_FILE_REASON_EOF {
                        DispatchQueue.main.async {
                            self.onEnd?([:])
                        }
                    }
                case MPV_EVENT_LOG_MESSAGE:
                    // Useful for network/decoder errors that may not map cleanly
                    let log = UnsafePointer<mpv_event_log_message>(OpaquePointer(eventPtr.pointee.data)).pointee
                    let level = String(cString: log.level)
                    if level == "error" || level == "fatal" {
                        let prefix = String(cString: log.prefix)
                        let text = String(cString: log.text).trimmingCharacters(in: .whitespacesAndNewlines)
                        let msg = prefix.isEmpty ? text : "[\(prefix)] \(text)"
                        DispatchQueue.main.async {
                            self.onError?(["error": ["message": msg]])
                        }
                    }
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

    private func shutdown() {
        // Make shutdown idempotent and non-blocking for the main thread.
        if isShuttingDown { return }
        isShuttingDown = true

        guard let mpv = mpv else {
            if let ctxPtr = wakeupContextPtr {
                Unmanaged<WakeupContext>.fromOpaque(ctxPtr).release()
                wakeupContextPtr = nil
            }
            return
        }

        // Stop further wakeups immediately.
        mpv_set_wakeup_callback(mpv, nil, nil)

        // Release the retained callback context.
        if let ctxPtr = wakeupContextPtr {
            Unmanaged<WakeupContext>.fromOpaque(ctxPtr).release()
            wakeupContextPtr = nil
        }

        // Ensure our event reader won't touch mpv anymore.
        self.mpv = nil

        // Destroy mpv on our serial queue to avoid blocking UI thread during view teardown.
        queue.async {
            mpv_terminate_destroy(mpv)
        }
    }
    
    // MARK: - API
    
    func seek(to time: Double) {
        setDouble("time-pos", time)
    }

    func setAudioTrack(_ trackId: Int) {
        // mpv property: aid
        // - "auto" chooses the default
        // - "no" disables audio
        if trackId == -1 {
            setString("aid", "auto")
        } else if trackId == 0 {
            setString("aid", "auto")
        } else {
            setString("aid", "\(trackId)")
        }
    }

    func setTextTrack(_ trackId: Int) {
        // mpv property: sid
        // - "no" disables subtitles
        if trackId == -1 {
            setString("sid", "no")
        } else if trackId == 0 {
            setString("sid", "auto")
        } else {
            setString("sid", "\(trackId)")
        }
    }

    func getTracksPayload() -> [String: Any] {
        let tracks = extractTracks()
        return ["audioTracks": tracks.audioTracks, "textTracks": tracks.textTracks]
    }
    
    // MARK: - Helpers

    private func emitTracks() {
        let tracks = extractTracks()
        if let onAudioTracks {
            onAudioTracks(["audioTracks": tracks.audioTracks])
        }
        if let onTextTracks {
            onTextTracks(["textTracks": tracks.textTracks])
        }
    }

    private func extractTracks() -> (audioTracks: [[String: Any]], textTracks: [[String: Any]]) {
        guard let mpv else { return ([], []) }
        guard let list = getTrackList(mpv: mpv) else { return ([], []) }

        var audio: [[String: Any]] = []
        var text: [[String: Any]] = []

        for item in list {
            let type = (item["type"] as? String) ?? ""
            let idInt: Int? = {
                if let v = item["id"] as? Int { return v }
                if let v = item["id"] as? Int64 { return Int(v) }
                if let v = item["id"] as? Double { return Int(v) }
                return nil
            }()
            guard let id = idInt else { continue }

            let language = (item["lang"] as? String) ?? (item["language"] as? String)
            let title = (item["title"] as? String) ?? (item["name"] as? String)
            let name: String = {
                if let title, !title.isEmpty { return title }
                if let language, !language.isEmpty { return language }
                return "\(type)-\(id)"
            }()

            let payload: [String: Any] = ["id": id, "name": name, "language": language ?? ""]

            if type == "audio" {
                audio.append(payload)
            } else if type == "sub" {
                text.append(payload)
            }
        }

        return (audio, text)
    }

    private func getTrackList(mpv: OpaquePointer) -> [[String: Any]]? {
        var node = mpv_node()
        let status = mpv_get_property(mpv, "track-list", MPV_FORMAT_NODE, &node)
        guard status >= 0 else { return nil }
        defer { mpv_free_node_contents(&node) }

        guard let any = mpvNodeToAny(node) else { return nil }
        guard let array = any as? [Any] else { return nil }

        var result: [[String: Any]] = []
        result.reserveCapacity(array.count)
        for entry in array {
            if let dict = entry as? [String: Any] {
                result.append(dict)
            }
        }
        return result
    }

    private func mpvNodeToAny(_ node: mpv_node) -> Any? {
        switch node.format {
        case MPV_FORMAT_STRING:
            if let cstr = node.u.string {
                return String(cString: cstr)
            }
            return nil
        case MPV_FORMAT_FLAG:
            return node.u.flag != 0
        case MPV_FORMAT_INT64:
            return Int64(node.u.int64)
        case MPV_FORMAT_DOUBLE:
            return Double(node.u.double_)
        case MPV_FORMAT_NODE_ARRAY:
            guard let listPtr = node.u.list else { return [] }
            let list = listPtr.pointee
            let num = Int(list.num)
            guard num > 0, let valuesPtr = list.values else { return [] }
            let values = UnsafeBufferPointer(start: valuesPtr, count: num)
            return values.compactMap { mpvNodeToAny($0) }
        case MPV_FORMAT_NODE_MAP:
            guard let listPtr = node.u.list else { return [:] }
            let list = listPtr.pointee
            let num = Int(list.num)
            guard num > 0, let valuesPtr = list.values, let keysPtr = list.keys else { return [:] }

            let values = UnsafeBufferPointer(start: valuesPtr, count: num)
            let keys = UnsafeBufferPointer(start: keysPtr, count: num)

            var dict: [String: Any] = [:]
            dict.reserveCapacity(num)
            for i in 0..<num {
                guard let kPtr = keys[i] else { continue }
                let key = String(cString: kPtr)
                if let v = mpvNodeToAny(values[i]) {
                    dict[key] = v
                }
            }
            return dict
        default:
            return nil
        }
    }
    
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
    
    private func setString(_ name: String, _ value: String) {
        guard let mpv = mpv else { return }
        mpv_set_property_string(mpv, name, value)
    }

    private func setOptionString(_ name: String, _ value: String) {
        // We intentionally use the "set" command so it works for both options/properties.
        // Equivalent to: mpv command: set <name> <value>
        command(["set", name, value])
    }

    private func normalizeHeaders(_ raw: Any?) -> [String: String] {
        if let dict = raw as? [String: String] { return dict }
        if let dict = raw as? NSDictionary {
            var result: [String: String] = [:]
            for (k, v) in dict {
                if let key = k as? String {
                    result[key] = String(describing: v)
                }
            }
            return result
        }
        return [:]
    }

    private func applyHttpHeaders(_ headers: [String: String]) {
        // Avoid reapplying the same headers repeatedly
        if headers == lastSourceHeaders { return }
        lastSourceHeaders = headers
        
        // mpv option/property: http-header-fields (string list)
        // Format: "Key: value,Key2: value2"
        // Note: commas in values are rare for auth tokens; if you have them, we can escape.
        let fields = headers
            .sorted { $0.key.lowercased() < $1.key.lowercased() }
            .map { "\($0.key): \($0.value)" }
            .joined(separator: ",")
        
        if fields.isEmpty {
            // Clear any previous per-source headers
            setOptionString("http-header-fields", "")
        } else {
            setOptionString("http-header-fields", fields)
        }
    }

    private func applySubtitleStyle() {
        guard mpv != nil else { return }

        // Font size
        let size = subtitleFontSize.doubleValue
        if size > 0 {
            // React Native fontSize is in points.
            // mpv/libass sizing doesn't match RN 1:1; a full *UIScreen.scale* is too large on 3× devices.
            // Use a gentler conversion that keeps 2× roughly equivalent and 3× slightly larger.
            let scale = Double(UIScreen.main.scale)
            let effectiveSize = size * (scale / 2.0)
            setOptionString("sub-font-size", "\(effectiveSize)")
        }

        // Text color
        let textColor = (subtitleTextColor as String).trimmingCharacters(in: .whitespacesAndNewlines)
        if let mpvColor = normalizeColorForMpv(textColor) {
            setOptionString("sub-color", mpvColor)
        }

        // Background color (optional)
        let bgColor = (subtitleBackgroundColor as String).trimmingCharacters(in: .whitespacesAndNewlines)
        if let mpvBg = normalizeColorForMpv(bgColor) {
            setOptionString("sub-back-color", mpvBg)
        }

        // Bottom offset -> margin y (pixels)
        let marginY = subtitleBottomOffset.intValue
        if marginY > 0 {
            setOptionString("sub-margin-y", "\(marginY)")
        }
    }

    private func applyResizeMode() {
        guard mpv != nil else { return }
        let mode = (resizeMode as String).lowercased()

        switch mode {
        case "cover":
            // Keep aspect but zoom/crop to fill
            setOptionString("keepaspect", "yes")
            setOptionString("panscan", "1.0")
        case "stretch":
            // Allow stretching (ignore aspect)
            setOptionString("keepaspect", "no")
            setOptionString("panscan", "0.0")
        default:
            // "contain" (default): keep aspect, no crop
            setOptionString("keepaspect", "yes")
            setOptionString("panscan", "0.0")
        }
    }

    private func normalizeColorForMpv(_ input: String) -> String? {
        // Accept:
        // - "#RRGGBB" / "#AARRGGBB"
        // - "rgba(r,g,b,a)"
        // and return "#RRGGBB" or "#AARRGGBB"
        guard !input.isEmpty else { return nil }

        if input.hasPrefix("#") {
            let hex = String(input.dropFirst())
            if hex.count == 6 || hex.count == 8 {
                return "#" + hex.uppercased()
            }
            return nil
        }

        if input.lowercased().hasPrefix("rgba("), input.hasSuffix(")") {
            let inside = input.dropFirst(5).dropLast(1)
            let parts = inside.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 4,
                  let r = Int(parts[0]), let g = Int(parts[1]), let b = Int(parts[2]),
                  let a = Double(parts[3])
            else { return nil }

            let rr = max(0, min(255, r))
            let gg = max(0, min(255, g))
            let bb = max(0, min(255, b))
            let aa = max(0.0, min(1.0, a))
            let alpha = Int(round(aa * 255.0))

            // #AARRGGBB
            return String(format: "#%02X%02X%02X%02X", alpha, rr, gg, bb)
        }

        return nil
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
