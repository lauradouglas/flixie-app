// Preview-only icon studies. Does not write to native catalogs or runtime assets.
import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let out = root.appendingPathComponent("design/app-icons/2026-11-14-gradient-exploration")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
let source = try String(contentsOf: root.appendingPathComponent("assets/brand/app-icon.svg"), encoding: .utf8)
func groups(_ pattern: String, _ text: String) -> [String] {
    let expression = try! NSRegularExpression(pattern: pattern)
    return expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).map {
        String(text[Range($0.range(at: $0.numberOfRanges > 1 ? 1 : 0), in: text)!])
    }
}
let pathStrings = groups("<path[^>]+d=\"([^\"]+)\"", source)
let paths = pathStrings.map { d -> CGPath in
    let tokens = groups("[MLQZ]|-?[0-9]+(?:\\.[0-9]+)?", d)
    let path = CGMutablePath(); var i = 0
    func n() -> CGFloat { defer { i += 1 }; return CGFloat(Double(tokens[i])!) }
    while i < tokens.count {
        let command = tokens[i]; i += 1
        switch command {
        case "M": path.move(to: CGPoint(x:n(),y:n()))
        case "L": path.addLine(to: CGPoint(x:n(),y:n()))
        case "Q":
            let control = CGPoint(x:n(),y:n()); let end = CGPoint(x:n(),y:n())
            path.addQuadCurve(to:end,control:control)
        case "Z": path.closeSubpath()
        default: fatalError("Unsupported official path")
        }
    }
    return path
}
precondition(paths.count == 2)
func colour(_ hex: String) -> CGColor {
    let n = UInt32(hex.dropFirst(),radix:16)!
    return CGColor(srgbRed:Double((n>>16)&255)/255,green:Double((n>>8)&255)/255,blue:Double(n&255)/255,alpha:1)
}
let ink = "#151522"
struct Variant {
    let id:String; let title:String; let detail:String; let colours:[String]; let locations:[CGFloat]
}
let variants = [
    Variant(id:"a-vivid-purple",title:"A · Vivid purple",detail:"Bright, simple violet gradient",colours:["#BA94FF","#9552FF","#7534E8"],locations:[0,0.52,1]),
    Variant(id:"b-cinema-sweep",title:"B · Cinema sweep",detail:"A curve from the App Store artwork",colours:["#A468FF","#813DFA","#6828DA"],locations:[0,0.55,1]),
    Variant(id:"c-soft-lilac",title:"C · Soft lilac",detail:"A softer, lighter purple gradient",colours:["#D5C0FF","#B89AF8","#9667E4"],locations:[0,0.58,1])
]
let space = CGColorSpace(name:CGColorSpace.sRGB)!
func context(_ w:Int,_ h:Int) -> CGContext {
    let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:space,
                        bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
    ctx.translateBy(x:0,y:CGFloat(h));ctx.scaleBy(x:1,y:-1)
    ctx.setShouldAntialias(true)
    return ctx
}
func export(_ ctx:CGContext,_ name:String) {
    let target = out.appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(target as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(dest,ctx.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(dest))
}
func gradient(_ ctx:CGContext,_ colours:[String],_ locations:[CGFloat],_ start:CGPoint,_ end:CGPoint) {
    let grad = CGGradient(colorsSpace:space,colors:colours.map(colour) as CFArray,locations:locations)!
    ctx.drawLinearGradient(grad,start:start,end:end,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
}
func drawIcon(_ ctx:CGContext,_ variant:Variant,_ rect:CGRect,_ masked:Bool) {
    ctx.saveGState()
    ctx.translateBy(x:rect.minX,y:rect.minY);ctx.scaleBy(x:rect.width/100,y:rect.height/100)
    if masked { ctx.addPath(CGPath(roundedRect:CGRect(x:0,y:0,width:100,height:100),cornerWidth:22,cornerHeight:22,transform:nil));ctx.clip() }
    else { ctx.clip(to:CGRect(x:0,y:0,width:100,height:100)) }
    gradient(ctx,variant.colours,variant.locations,CGPoint(x:4,y:0),CGPoint(x:98,y:100))
    if variant.id == "b-cinema-sweep" {
        let sweep = CGMutablePath()
        sweep.move(to:CGPoint(x:-5,y:108));sweep.addCurve(to:CGPoint(x:108,y:-8),control1:CGPoint(x:51,y:60),control2:CGPoint(x:63,y:57))
        sweep.addLine(to:CGPoint(x:108,y:108));sweep.closeSubpath()
        ctx.saveGState();ctx.addPath(sweep);ctx.clip()
        gradient(ctx,["#C3A0FF","#A675FF","#8F4DFF"],[0,0.58,1],CGPoint(x:14,y:95),CGPoint(x:100,y:10));ctx.restoreGState()
    }
    ctx.translateBy(x:-1,y:0);ctx.setFillColor(colour(ink))
    for path in paths { ctx.addPath(path);ctx.fillPath() }
    ctx.restoreGState()
}
let fontURL = root.appendingPathComponent("assets/fonts/Manrope-VariableFont_wght.ttf")
let cgFont = CGFont(CGDataProvider(url:fontURL as CFURL)!)!
func text(_ ctx:CGContext,_ string:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ hex:String="#F7F5FC",_ weight:CGFloat=650) {
    let base=CTFontCreateWithGraphicsFont(cgFont,size,nil,nil)
    let descriptor=CTFontDescriptorCreateWithAttributes([kCTFontVariationAttribute:[NSNumber(value:0x77676874):NSNumber(value:Double(weight))]] as CFDictionary)
    let font=CTFontCreateCopyWithAttributes(base,size,nil,descriptor)
    let line=CTLineCreateWithAttributedString(NSAttributedString(string:string,attributes:[NSAttributedString.Key(kCTFontAttributeName as String):font,NSAttributedString.Key(kCTForegroundColorAttributeName as String):colour(hex)]))
    ctx.saveGState();ctx.translateBy(x:x,y:y+size);ctx.scaleBy(x:1,y:-1);ctx.textMatrix = .identity;ctx.textPosition = .zero
    CTLineDraw(line,ctx);ctx.restoreGState()
}

for variant in variants {
    let ctx=context(1024,1024);drawIcon(ctx,variant,CGRect(x:0,y:0,width:1024,height:1024),false);export(ctx,"\(variant.id).png")
    let stops=zip(variant.colours,variant.locations).map { "<stop offset=\"\(Int($0.1*100))%\" stop-color=\"\($0.0)\"/>" }.joined()
    let sweep = variant.id == "b-cinema-sweep" ? "<path d=\"M-5 108 C51 60 63 57 108 -8 L108 108Z\" fill=\"url(#sweep)\"/>" : ""
    let defs="<defs><linearGradient id=\"base\" x1=\"4%\" y1=\"0%\" x2=\"98%\" y2=\"100%\">\(stops)</linearGradient><linearGradient id=\"sweep\" x1=\"14%\" y1=\"95%\" x2=\"100%\" y2=\"10%\"><stop stop-color=\"#C3A0FF\"/><stop offset=\"58%\" stop-color=\"#A675FF\"/><stop offset=\"100%\" stop-color=\"#8F4DFF\"/></linearGradient></defs>"
    let f=pathStrings.map { "<path d=\"\($0)\"/>" }.joined()
    let svg="<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"1024\" height=\"1024\" viewBox=\"0 0 100 100\">\(defs)<rect width=\"100\" height=\"100\" fill=\"url(#base)\"/>\(sweep)<g fill=\"\(ink)\" transform=\"translate(-1 0)\">\(f)</g></svg>"
    try svg.write(to:out.appendingPathComponent("\(variant.id).svg"),atomically:true,encoding:.utf8)
}

let board=context(1536,1152)
board.setFillColor(colour("#10111B"));board.fill(CGRect(x:0,y:0,width:1536,height:1152))
text(board,"Flixie icon studies",80,52,44,"#F7F5FC",800)
text(board,"Purple gradients with the app’s #151522 colour for the F",80,116,24,"#BDBACE",550)
let xs:[CGFloat]=[84,568,1052]
for (i,variant) in variants.enumerated() {
    let x=xs[i]
    drawIcon(board,variant,CGRect(x:x+40,y:212,width:320,height:320),true)
    text(board,variant.title,x,578,28,"#F7F5FC",800)
    text(board,variant.detail,x,625,20,"#C5C1D7",500)
}
text(board,"Home-screen scale · 64 px icons",80,720,24,"#C5C1D7",650)
board.setFillColor(colour("#151522"));board.fill(CGRect(x:0,y:780,width:1536,height:156))
board.setFillColor(colour("#ECE9F5"));board.fill(CGRect(x:0,y:936,width:1536,height:160))
for (i,variant) in variants.enumerated() {
    let x=xs[i]+168
    drawIcon(board,variant,CGRect(x:x,y:804,width:64,height:64),true)
    text(board,"Flixie",x-1,880,18,"#F7F5FC",500)
    drawIcon(board,variant,CGRect(x:x,y:960,width:64,height:64),true)
    text(board,"Flixie",x-1,1035,18,"#151522",500)
}
text(board,"DARK",80,831,17,"#AAA6BE",650)
text(board,"LIGHT",80,988,17,"#5C586E",650)
text(board,"Concepts only · preview masks simulate rounded app icons",80,1114,16,"#AAA6BE",500)
export(board,"comparison.png")
let manifest:[String:Any]=["status":"Preview only; no runtime or store changes","foreground":ink,"source":"assets/brand/app-icon.svg","official_paths":pathStrings,"variants":variants.map { ["id":$0.id,"title":$0.title,"colours":$0.colours] },"rendering":"Native CoreGraphics from exact SVG paths; Manrope captions","reference":"Previously approved navy/purple App Store search artwork"]
try JSONSerialization.data(withJSONObject:manifest,options:[.prettyPrinted,.sortedKeys]).write(to:out.appendingPathComponent("manifest.json"))
print("Saved three SVG/PNG concepts and comparison.png to \(out.path)")
