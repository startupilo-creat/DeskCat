import ImageIO
import CoreGraphics
import Foundation

func output(_ file:String, _ n:Int, _ h:Int, _ render:(CGContext)->Void){
    let ctx=CGContext(data:nil,width:n,height:h,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x:0,y:CGFloat(h));ctx.scaleBy(x:1,y:-1)
    render(ctx)
    let url=URL(fileURLWithPath:file) as CFURL
    let writer=CGImageDestinationCreateWithURL(url,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(writer,ctx.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(writer))
}

func sticker(_ cat:Look,size:Int=1024,trick:Trick?=nil)->CGImage? {
    guard let g=CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{return nil}
    let scale=F(size)/350
    g.translateBy(x:0,y:F(size));g.scaleBy(x:scale,y:-scale)
    var m=Motion();m.select(cat)
    if let t=trick {m.perform(t);m.step(t == .jump ? 0.44:0.86)}
    let p=Painter(g,m)
    p.group(-19,3){p.draw()}
    return g.makeImage()
}
func saveSticker(_ cat:Look,url:URL) throws {
    guard let image=sticker(cat),let data=CFDataCreateMutable(nil,0),let writer=CGImageDestinationCreateWithData(data,"public.png" as CFString,1,nil) else {throw PhotoError("无法创建预览图。")}
    CGImageDestinationAddImage(writer,image,nil)
    guard CGImageDestinationFinalize(writer) else {throw PhotoError("无法导出头像。")}
    try (data as Data).write(to:url,options:.atomic)
}
