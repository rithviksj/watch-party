import CoreAudio
import Foundation
let sys = AudioObjectID(kAudioObjectSystemObject)
func prop(_ s: AudioObjectPropertySelector, _ sc: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress { .init(mSelector: s, mScope: sc, mElement: kAudioObjectPropertyElementMain) }
func name(_ id: AudioObjectID) -> String { var a = prop(kAudioObjectPropertyName); var s: Unmanaged<CFString>?; var z = UInt32(8); return AudioObjectGetPropertyData(id,&a,0,nil,&z,&s)==0 ? s!.takeRetainedValue() as String : "" }
var a = prop(kAudioHardwarePropertyDevices); var z: UInt32 = 0
AudioObjectGetPropertyDataSize(sys,&a,0,nil,&z); var ids = [AudioObjectID](repeating:0,count:Int(z)/4); AudioObjectGetPropertyData(sys,&a,0,nil,&z,&ids)
let vs = AudioObjectPropertySelector(0x766D7663)
let match = CommandLine.arguments[1].lowercased(); let arg = CommandLine.arguments[2]
for id in ids where name(id).lowercased().contains(match) {
  var va = prop(vs, kAudioObjectPropertyScopeOutput); var v: Float32 = 0; var sz = UInt32(4)
  guard AudioObjectGetPropertyData(id,&va,0,nil,&sz,&v)==0 else { continue }
  var n = arg.hasPrefix("+") || arg.hasPrefix("-") ? v + Float32(arg)! : Float32(arg)!
  n = max(0, min(1, n)); AudioObjectSetPropertyData(id,&va,0,nil,4,&n)
  print("\(name(id)): \(v) -> \(n)")
}
