import Foundation

// Checks the meaning of the displayed Chinese names independently of the
// classifier. Mixed names use the final color word (e.g. 蓝紫色 = 紫).
func family(_ s: String) -> String? {
  if ["咖啡色","焦糖色","沙色","卡其色","浅卡其色","栗色","巧克力色"].contains(s) { return "棕色" }
  if s == "象牙白" { return "白色" }
  return s.reversed().first(where: { "黑白灰红橙黄绿蓝紫棕粉".contains($0) }).map { String($0)+"色" }
}
let examples = "22A7F3 1CBDFB 30C5D2 FF0000 0000FF 800080 800000 808000 FF4500 FF6347 F58220 FF8C00 FFD700 FFC107 00FF00 008000 4B0082 663399 8A2BE2 6554C0 FF00FF FF69B4 FFC0CB E91E63 DC143C A52A2A 8B4513 6F4E37 C3B091 F5F1E8 FFFFF0 F5F5DC FFEEEE F0F8FF 101010 202020 404040 A9A9A9 D3D3D3 EEEEEE 778899 6E8090 2F4F4F 9ACD32 00FFFF 008080 00B8B8 000010 001100 111018".split(separator: " ")
for hex in examples {
  let d = ColorNamer.describe(ColorValue(hex:String(hex))!)
  print(hex, d.conversationalName, d.basicName, d.nearestCommonName, d.tone)
}
var depthConflicts = 0
var checked = 0, conflicts = 0, unknown = Set<String>(), neutralVivid = 0
let levels = (0...32).map { Double(($0*255 + 16)/32)/255 }
for r in levels { for g in levels { for b in levels {
  let c = ColorValue(red:r, green:g, blue:b)
  let d = ColorNamer.describe(c)
  checked += 1
  let near = d.nearestCommonName
  let spoken = d.conversationalName
  if (spoken.contains("深") && ["浅","淡","亮"].contains(where: near.hasPrefix)) ||
     (spoken.contains("浅") && ["深","暗"].contains(where: near.hasPrefix)) {
    if depthConflicts < 6 { print("Depth mismatch", c.hex, spoken, near) }
    depthConflicts += 1
  }
  if let f = family(d.nearestCommonName) {
    if f != d.basicName { conflicts += 1 }
  } else { unknown.insert(d.nearestCommonName) }
  if max(r,g,b)-min(r,g,b) < 0.1 && d.tone.contains("鲜艳") { neutralVivid += 1 }
}}}
print("depth conflicts", depthConflicts)
print("grid",checked,"family differences",conflicts,"unmapped",unknown.sorted(),"low spread vivid",neutralVivid)
if CommandLine.arguments.contains("--check") && (depthConflicts != 0 || conflicts != 0 || !unknown.isEmpty || neutralVivid != 0) { exit(1) }
