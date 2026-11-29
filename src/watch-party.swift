import CoreAudio
import Foundation

let aggUID = "com.rithvik.watch-party"
let aggName = "Watch Party"
let sys = AudioObjectID(kAudioObjectSystemObject)
let excludeFile = NSString(string: "~/.config/watch-party/exclude.txt").expandingTildeInPath

func log(_ s: String) { print("[\(ISO8601DateFormatter().string(from: Date()))] \(s)"); fflush(stdout) }
func prop(_ sel: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
  AudioObjectPropertyAddress(mSelector: sel, mScope: scope, mElement: kAudioObjectPropertyElementMain)
}
func cfString(_ id: AudioObjectID, _ sel: AudioObjectPropertySelector) -> String {
  var a = prop(sel); var s: Unmanaged<CFString>?; var sz = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
  if AudioObjectGetPropertyData(id, &a, 0, nil, &sz, &s) == 0, let s = s { return s.takeRetainedValue() as String }
  return ""
}
func allDevices() -> [AudioObjectID] {
  var a = prop(kAudioHardwarePropertyDevices); var sz: UInt32 = 0
  AudioObjectGetPropertyDataSize(sys, &a, 0, nil, &sz)
  var ids = [AudioObjectID](repeating: 0, count: Int(sz) / 4)
  AudioObjectGetPropertyData(sys, &a, 0, nil, &sz, &ids)
  return ids
}
func hasOutput(_ id: AudioObjectID) -> Bool {
  var a = prop(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput); var sz: UInt32 = 0
  return AudioObjectGetPropertyDataSize(id, &a, 0, nil, &sz) == 0 && sz > 0
}
func isBluetooth(_ id: AudioObjectID) -> Bool {
  var a = prop(kAudioDevicePropertyTransportType); var t: UInt32 = 0; var sz = UInt32(4)
  AudioObjectGetPropertyData(id, &a, 0, nil, &sz, &t)
  return t == kAudioDeviceTransportTypeBluetooth || t == kAudioDeviceTransportTypeBluetoothLE
}
func excludes() -> [String] {
  ((try? String(contentsOfFile: excludeFile, encoding: .utf8)) ?? "").split(separator: "\n")
    .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty && !$0.hasPrefix("#") }
}
func defaultOutput() -> AudioObjectID {
  var a = prop(kAudioHardwarePropertyDefaultOutputDevice); var d = AudioObjectID(0); var sz = UInt32(4)
  AudioObjectGetPropertyData(sys, &a, 0, nil, &sz, &d); return d
}
func setDefault(_ id: AudioObjectID) {
  var a = prop(kAudioHardwarePropertyDefaultOutputDevice); var d = id
  AudioObjectSetPropertyData(sys, &a, 0, nil, UInt32(4), &d)
}
func aggID() -> AudioObjectID? { allDevices().first { cfString($0, kAudioDevicePropertyDeviceUID) == aggUID } }


let volSel = AudioObjectPropertySelector(0x766D7663) // 'vmvc' virtual main volume
func getVol(_ id: AudioObjectID) -> Float32? {
  var a = prop(volSel, scope: kAudioObjectPropertyScopeOutput); var v: Float32 = 0; var sz = UInt32(4)
  return AudioObjectGetPropertyData(id, &a, 0, nil, &sz, &v) == 0 ? v : nil
}
func setVol(_ id: AudioObjectID, _ v: Float32) {
  var a = prop(volSel, scope: kAudioObjectPropertyScopeOutput); var x = v
  AudioObjectSetPropertyData(id, &a, 0, nil, UInt32(4), &x)
}
let startVolume: Float32 = 0.75   // each pair starts here; fine-tune on the AirPods themselves

var currentKey = ""   // sorted UIDs the live aggregate was built from

func reconcile() {
  let ex = excludes()
  let bt = allDevices().filter { d in
    let name = cfString(d, kAudioObjectPropertyName).lowercased()
    return hasOutput(d) && isBluetooth(d) && cfString(d, kAudioDevicePropertyDeviceUID) != aggUID
      && !ex.contains { e in name.contains(e) }
  }
  let uids = bt.map { cfString($0, kAudioDevicePropertyDeviceUID) }.sorted()
  let key = uids.joined(separator: ",")
  let existing = aggID()

  if bt.count < 2 {
    if let e = existing {
      let wasDefault = defaultOutput() == e
      AudioHardwareDestroyAggregateDevice(e); currentKey = ""
      log("Fewer than 2 headphones — removed Watch Party")
      if wasDefault {
        let fallback = bt.first ?? allDevices().first { cfString($0, kAudioDevicePropertyDeviceUID) == "BuiltInSpeakerDevice" }
        if let f = fallback { setDefault(f) }
      }
    }
    return
  }
  if existing != nil && key == currentKey { return }   // already correct

  if let e = existing { AudioHardwareDestroyAggregateDevice(e); Thread.sleep(forTimeInterval: 0.5) }
  let subs: [[String: Any]] = uids.enumerated().map { i, u in
    [kAudioSubDeviceUIDKey as String: u, kAudioSubDeviceDriftCompensationKey as String: i == 0 ? 0 : 1]
  }
  let desc: [String: Any] = [
    kAudioAggregateDeviceNameKey as String: aggName,
    kAudioAggregateDeviceUIDKey as String: aggUID,
    kAudioAggregateDeviceSubDeviceListKey as String: subs,
    kAudioAggregateDeviceMasterSubDeviceKey as String: uids[0],
    kAudioAggregateDeviceIsStackedKey as String: 1,
  ]
  var newID = AudioObjectID(0)
  let st = AudioHardwareCreateAggregateDevice(desc as CFDictionary, &newID)
  if st != 0 { log("Create failed: \(st)"); return }
  currentKey = key
  for d in bt { let old = getVol(d); setVol(d, startVolume); log("vol \(cfString(d, kAudioObjectPropertyName)): \(old.map{String($0)} ?? "n/a") -> \(startVolume)") }
  setDefault(newID)
  log("Watch Party built for \(bt.count) devices: " + bt.map { cfString($0, kAudioObjectPropertyName) }.joined(separator: " | "))
}

// Event-driven: re-evaluate (debounced) whenever the audio device list changes.
var pending: DispatchWorkItem?
func schedule() {
  pending?.cancel()
  let w = DispatchWorkItem { reconcile() }
  pending = w
  DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: w)
}
var addr = prop(kAudioHardwarePropertyDevices)
AudioObjectAddPropertyListenerBlock(sys, &addr, DispatchQueue.main) { _, _ in schedule() }
log("watch-party daemon started")
reconcile()
dispatchMain()
