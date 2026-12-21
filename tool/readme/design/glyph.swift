import CoreText
import Foundation
let a=CommandLine.arguments
let d=CGDataProvider(url: URL(fileURLWithPath:a[1]) as CFURL)!
let f=CTFontCreateWithGraphicsFont(CGFont(d)!,24,nil,nil)
let asc=CTFontGetAscent(f), desc=CTFontGetDescent(f)
FileHandle.standardError.write("asc \(asc) desc \(desc)\n".data(using:.utf8)!)
var out=[String:String]()
func n(_ v:CGFloat)->String{ let r=(v*100).rounded()/100; return r==r.rounded() ? String(Int(r)) : String(describing: Double(r)) }
for h in a[2].split(separator:","){
 let cp=UInt32(h,radix:16)!
 var u=Array(String(UnicodeScalar(cp)!).utf16); var g=[CGGlyph](repeating:0,count:u.count)
 CTFontGetGlyphsForCharacters(f,&u,&g,u.count)
 guard let path=CTFontCreatePathForGlyph(f,g[0],nil) else{continue}
 let k=24/(asc+desc); var s=""
 func pt(_ q:CGPoint)->String{ n(q.x*k)+" "+n((asc-q.y)*k) }
 path.applyWithBlock{ e in let t=e.pointee
  switch t.type{ case .moveToPoint: s+="M"+pt(t.points[0]); case .addLineToPoint: s+="L"+pt(t.points[0]); case .addQuadCurveToPoint: s+="Q"+pt(t.points[0])+" "+pt(t.points[1]); case .addCurveToPoint: s+="C"+pt(t.points[0])+" "+pt(t.points[1])+" "+pt(t.points[2]); case .closeSubpath: s+="Z"; @unknown default: break } }
 out[String(h)]=s }
try! JSONSerialization.data(withJSONObject:out,options:.sortedKeys).write(to:URL(fileURLWithPath:a[3]))
