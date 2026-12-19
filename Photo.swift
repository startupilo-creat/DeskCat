import Foundation
import ImageIO
import CoreGraphics
import Vision

struct Marks {
    // Image coordinates are normalised with a top-left origin.
    var a=CGPoint(x:0.32,y:0.46)
    var b=CGPoint(x:0.68,y:0.46)
    var nose=CGPoint(x:0.5,y:0.65)
    subscript(_ n:Int)->CGPoint {
        get {n==0 ? a : (n==1 ? b:nose)}
        set { if n==0 {a=newValue} else if n==1 {b=newValue} else {nose=newValue} }
    }
}
struct PhotoError:LocalizedError {
    let reason:String
    init(_ s:String){reason=s}
    var errorDescription:String? {reason}
}
struct RGB {
    var r:F,g:F,b:F
    init(_ r:F,_ g:F,_ b:F){self.r=r;self.g=g;self.b=b}
    var y:F {0.299*r+0.587*g+0.114*b}
    var value:Int {
        func byte(_ v:F)->Int {Int(min(255,max(0,v)).rounded())}
        return byte(r)<<16 | byte(g)<<8 | byte(b)
    }
    func delta(_ q:RGB)->F {
        let l=y-q.y,h=r-b-q.r+q.b,j=r+b-2*g-q.r-q.b+2*q.g
        return l*l+0.85*h*h+0.25*j*j
    }
    static func + (l:RGB,r:RGB)->RGB {RGB(l.r+r.r,l.g+r.g,l.b+r.b)}
    static func / (l:RGB,r:F)->RGB {RGB(l.r/r,l.g/r,l.b/r)}
    var cartoon:Int {
        if y<47 {return mix(0x272534,value,0.3)}
        if y>196 && abs(r-b)<36 {return mix(value,0xfffefa,0.71)}
        if r-b>27 && r>g+9 {
            return mix(value,y<107 ? 0x955e41:0xffbd79,y<107 ? 0.35:0.53)
        }
        return mix(value,0xf8f5fd,0.16)
    }
}
struct Photo {
    let image:CGImage
    let w:Int,h:Int
    let pixels:[UInt8]
    init(url:URL)throws {
        guard let s=CGImageSourceCreateWithURL(url as CFURL,nil) else {throw PhotoError("无法读取照片，请换一张 JPG、PNG 或 HEIC。")}
        let opts:[CFString:Any]=[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceThumbnailMaxPixelSize:1280,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceShouldCacheImmediately:true]
        guard let source=CGImageSourceCreateThumbnailAtIndex(s,0,opts as CFDictionary),min(source.width,source.height)>=48 else {throw PhotoError("图片过小或格式不支持，请换一张清晰的正脸照片。")}
        image=source; w=source.width; h=source.height
        let width=source.width,height=source.height
        guard let ctx=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue),let ptr=ctx.data else {throw PhotoError("无法载入图片。")}
        let rect=CGRect(x:0,y:0,width:width,height:height)
        ctx.setFillColor(rgba(0xfffefe));ctx.fill(rect);ctx.draw(source,in:rect)
        pixels=Array(UnsafeBufferPointer(start:ptr.assumingMemoryBound(to:UInt8.self),count:width*height*4))
    }
    func at(_ x:F,_ y:F)->RGB {
        let i=(min(h-1,max(Int(y),0))*w+min(w-1,max(Int(x),0)))*4
        return RGB(F(pixels[i]),F(pixels[i+1]),F(pixels[i+2]))
    }
    func spot(_ p:CGPoint,_ radius:F)->RGB {
        var v=RGB(0,0,0)
        for i in -1...1 {for j in -1...1 { v=v+at(p.x+F(i)*radius,p.y+F(j)*radius) }}
        return v/9
    }
    func detected()->Marks? {
        if #available(macOS 14,*) {
            let query=VNDetectAnimalBodyPoseRequest()
            do {
                try VNImageRequestHandler(cgImage:image,options:[:]).perform([query])
                var best:Marks?,bestSpan:F=0
                for animal in query.results ?? [] {
                    func found(_ name:VNAnimalBodyPoseObservation.JointName)->CGPoint? {
                        guard let a=try? animal.recognizedPoint(name),a.confidence>0.18 else{return nil}
                        return CGPoint(x:a.location.x,y:1-a.location.y)
                    }
                    guard let p=found(.leftEye),let q=found(.rightEye),let n=found(.nose) else {continue}
                    let pair=[p,q].sorted{$0.x<$1.x}
                    let marks=Marks(a:pair[0],b:pair[1],nose:n)
                    if abs(p.x-q.x)>bestSpan,(try? axes(marks)) != nil {
                        bestSpan=abs(p.x-q.x);best=marks
                    }
                }
                return best
            } catch {return nil}
        }
        return nil
    }
    func pixel(_ p:CGPoint)->CGPoint {point(p.x*F(w),p.y*F(h))}
    struct Axes {
        var center:CGPoint
        var x:F,y:F,l:F,depth:F,offset:F
        func pos(_ u:F,_ v:F)->CGPoint {
            let dx=u+offset*max(0,v/depth),dy=v
            return point(center.x+dx*x-dy*y,center.y+dx*y+dy*x)
        }
    }
    func axes(_ marks:Marks)throws->Axes {
        let a=pixel(marks.a),b=pixel(marks.b),n=pixel(marks.nose)
        let x=b.x-a.x,y=b.y-a.y,l=hypot(x,y),p=point((a.x+b.x)/2,(a.y+b.y)/2)
        guard x>10,abs(y)<x,l>F(min(w,h))*0.045 else{throw PhotoError("请把 1、2 分别对准画面左眼和右眼。")}
        let d=((n.y-p.y)*x-(n.x-p.x)*y)/(l*l)
        let off=((n.x-p.x)*x+(n.y-p.y)*y)/(l*l)
        guard d>0.12,d<1.28,abs(off)<0.52 else {throw PhotoError("请把 3 放在鼻尖，尽量选择正面的照片。")}
        return Axes(center:p,x:x,y:y,l:l,depth:d,offset:off)
    }
    func iris(_ eye:CGPoint,_ span:F)->Int {
        var data=[RGB]()
        for n in 0..<24 {
            let a=F(n)*F.pi/12
            for r:F in [0.075,0.104,0.132,0.163] {
                let q=at(eye.x+cos(a)*span*r,eye.y+sin(a)*span*r*0.86)
                if q.y>54 && q.y<224 && max(q.r,q.g,q.b)-min(q.r,q.g,q.b)>14 {data.append(q)}
            }
        }
        guard data.count>2 else {return 0xfffc9b}
        let p=data.reduce(RGB(0,0,0),+)/F(data.count)
        if p.b>p.r+7 {return p.g>p.b+5 ? 0xa2f1db:0x9fe4ff}
        if p.g>p.r+3 {return 0xcaf58c}
        if p.r>p.g+36 {return 0xffd375}
        return 0xfff697
    }
    func portrait(_ marks:Marks)throws->Look {
        let a=try axes(marks)
        let nx=FurMap.nx,ny=FurMap.ny
        var grid=[RGB](),inside=[Bool]()
        for j in 0..<ny {
            for i in 0..<nx {
                let u=F(i)/F(nx-1)*2-1,v=F(j)/F(ny-1)*2-1
                let k=max(1,sqrt(u*u+v*v))
                var dx=u/k*0.95,dy=v/k*(v<0 ? 0.65:min(a.depth*1.35,0.95))
                // Exclude eyes and nose pigment from the coat sample.
                let ex=(abs(dx)-0.5)/0.21,ey=dy/0.155
                if ex*ex+ey*ey<1 {dy=dy<0 ? -0.165 : 0.165}
                if abs(dx)<0.14 && abs(dy-a.depth)<0.1 {dx=dx<0 ? -0.15:0.15}
                grid.append(spot(a.pos(dx,dy),max(1,a.l*0.022)))
                inside.append(k<=1)
            }
        }
        // Quantize the aligned face, fitting a separate palette to each photo.
        let samples=grid.indices.filter{inside[$0]}
        var centers=[grid[samples.min{grid[$0].y<grid[$1].y}!]]
        func nearest(_ p:RGB)->Int {centers.indices.min{p.delta(centers[$0])<p.delta(centers[$1])}!}
        for _ in 0..<4 {
            var far:F=0,pick=grid[0]
            for i in samples {
                let p=grid[i],dd=p.delta(centers[nearest(p)])
                if dd>far {far=dd;pick=p}
            }
            if far<1500 {break}
            centers.append(pick)
        }
        for _ in 0..<9 {
            var colors=Array(repeating:RGB(0,0,0),count:centers.count)
            var weights=Array(repeating:F(0),count:centers.count)
            for i in samples {let p=grid[i],k=nearest(p);colors[k]=colors[k]+p;weights[k]+=1}
            for k in centers.indices where weights[k]>0 {centers[k]=colors[k]/weights[k]}
        }
        var labels=grid.map{nearest($0)}
        for step in 0..<5 {
            var out=labels
            let r=step<2 ? 2:1
            for j in 0..<ny {for i in 0..<nx {
                var n=[Int](repeating:0,count:centers.count)
                for y in max(0,j-r)...min(ny-1,j+r) {for x in max(0,i-r)...min(nx-1,i+r) {n[labels[y*nx+x]]+=1}}
                let k=j*nx+i
                n[labels[k]]+=1
                out[k]=n.indices.max{n[$0]<n[$1]}!
            }}
            labels=out
        }
        let palette=centers.map{$0.cartoon}
        let fur=palette[labels[(ny/5)*nx+nx/2]]
        // The area directly under the nose can be in deep shadow. Use both cheeks.
        let c1=spot(a.pos(-0.33,a.depth*0.79),a.l*0.07)
        let c2=spot(a.pos(0.33,a.depth*0.79),a.l*0.07)
        let jaw=(c1+c2)/2
        let chin=mix(jaw.cartoon,0xfffaf2,jaw.y<60 ? 0.05:0.63)
        for j in 0..<ny {
            for i in 0..<nx {
                let x=abs(F(i)/F(nx-1)-0.5),v=F(j)/F(ny-1)
                if v>0.76 && x<0.13 { labels[j*nx+i]=labels[j*nx+(i<nx/2 ? nx/3:2*nx/3)] }
            }
        }
        let left=iris(pixel(marks.a),a.l),right=iris(pixel(marks.b),a.l)
        return Look(id:UUID().uuidString,name:"我家小猫",pattern:.photo,fur:fur,chin:chin,eyes:left,otherEye:right,ear:nil,patch:mix(fur,0x372433,0.32),map:Data(labels.map{UInt8($0)}),colors:palette)
    }
}

enum FurMap {
    static let nx=54,ny=39
    // Smooth region boundaries before rasterizing once per change of coat.
    static func image(for cat:Look)->CGImage? {
        guard cat.pattern == .photo,let mask=cat.map,mask.count==nx*ny,cat.colors.count<=6,let mx=mask.max(),mx<cat.colors.count else{return nil}
        let factor=6,w=nx*factor,h=ny*factor
        let labels=[UInt8](mask)
        var bytes=[UInt8](repeating:255,count:w*h*4)
        var weights=[F](repeating:0,count:cat.colors.count)
        let palette=cat.colors
        func spline(_ x:F)->F {
            let t=abs(x)
            if t>=2 {return 0}
            if t>1 {let k=2-t;return k*k*k/6}
            return 2/3-t*t+0.5*t*t*t
        }
        for y in 0..<h {
            let v=(F(y)+0.5)/F(factor)-0.5
            let j=Int(floor(v))
            for x in 0..<w {
                let u=(F(x)+0.5)/F(factor)-0.5
                let i=Int(floor(u))
                for k in weights.indices {weights[k]=0}
                for row in (j-1)...(j+2){
                    let sy=min(ny-1,max(0,row))*nx,fy=spline(F(row)-v)
                    for col in (i-1)...(i+2) {
                        let k=Int(labels[sy+min(nx-1,max(0,col))])
                        weights[k]+=fy*spline(F(col)-u)
                    }
                }
                let best=weights.indices.max{weights[$0]<weights[$1]}!
                var col=palette[best]
                if weights[best]<0.62 {
                    let top=weights[best];weights[best]=0
                    let second=weights.indices.max{weights[$0]<weights[$1]}!
                    col=mix(palette[second],col,0.5+3*(top-weights[second]))
                }
                let n=(y*w+x)*4
                bytes[n]=UInt8((col>>16)&255);bytes[n+1]=UInt8((col>>8)&255);bytes[n+2]=UInt8(col&255)
            }
        }
        let provider=CGDataProvider(data:Data(bytes) as CFData)!
        return CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedLast.rawValue),provider:provider,decode:nil,shouldInterpolate:true,intent:.defaultIntent)
    }
}

// Local estimate for frontal portraits when system landmark recognition is unavailable.
// Scores paired dark pupils at different scales. Never classifies the image or breed.
extension Photo {
    func estimatedMarks()->Marks? {
        let scale=F(max(w,h))/300
        let width=Int(F(w)/scale),height=Int(F(h)/scale)
        guard min(width,height)>65 else{return nil}
        let row=width+1
        var sum=[F](repeating:0,count:row*(height+1))
        for y in 0..<height {
            var run:F=0
            for x in 0..<width {
                run+=at(F(x)*scale,F(y)*scale).y
                sum[(y+1)*row+x+1]=run+sum[y*row+x+1]
            }
        }
        func mean(_ x:Int,_ y:Int,_ dx:Int,_ dy:Int)->F {
            let l=max(0,x-dx),r=min(width,x+dx+1)
            let t=max(0,y-dy),b=min(height,y+dy+1)
            let k=sum[b*row+r]-sum[b*row+l]-sum[t*row+r]+sum[t*row+l]
            return k/F(max(1,(r-l)*(b-t)))
        }
        var best:F=64,answer:Marks?
        for rad in [3,5,8,11,15] {
            struct P {var x:Int,y:Int;var q:F}
            var picks=[P]()
            let t=rad*2
            guard width>t*4 && height>t*3 else{continue}
            for y in stride(from:t,to:height-t,by:max(1,rad/3)){
                for x in stride(from:t,to:width-t,by:max(1,rad/3)){
                    let mid=mean(x,y,max(1,rad/2),rad)
                    if mid>105 {continue}
                    let l=mean(x-t,y,rad/2,rad),r=mean(x+t,y,rad/2,rad)
                    let vertical=mean(x,y,2*rad,2*rad)-mid
                    let edge=0.65*min(l,r)+0.35*max(l,r)-mid
                    let q=0.68*edge+0.32*vertical-0.22*mid
                    if q>20 {picks.append(P(x:x,y:y,q:q))}
                }
            }
            var peaks=[P]()
            for p in picks.sorted(by:{$0.q>$1.q}){
                if peaks.allSatisfy({ abs($0.x-p.x)+abs($0.y-p.y)>rad*3 }) {peaks.append(p)}
                if peaks.count>=26 {break}
            }
            for p in peaks {for q in peaks where q.x > p.x {
                let dx=F(q.x-p.x),dy=F(q.y-p.y),span=hypot(dx,dy)
                guard abs(dy)<0.45*dx,span>F(rad*8),span<F(rad*26),span>F(width)*0.12,span<F(width)*0.75 else {continue}
                let cx=F(p.x+q.x)*0.5,cy=F(p.y+q.y)*0.5
                let cPenalty=abs(cx/F(width)-0.5)+abs(cy/F(height)-0.43)
                let shape=abs(span/F(rad)-14)
                let strength=0.55*max(p.q,q.q)+1.45*min(p.q,q.q)
                let pairWeight=abs(span/F(width)-0.36)*100
                let rating=strength-cPenalty*97-abs(dy/dx)*49-shape*1.3-pairWeight
                guard rating+24>best else{continue}
                var target=point(cx-0.53*dy,cy+0.53*dx)
                var noseScore:F=14
                for i in -7...7 { for j in 7...19 {
                    let u=F(i)*0.05,v=F(j)*0.05
                    let x=cx+u*dx-v*dy,y=cy+u*dy+v*dx
                    if y>=F(height-3) || x<2 || x>=F(width-2) {continue}
                    let s=spot(point(x*scale,y*scale),scale*span*0.037)
                    let red=s.r-s.g-0.48*(s.g-s.b)
                    let contrast=mean(Int(x),Int(y),2*rad,2*rad)-s.y
                    let score=red+contrast*0.46-abs(u)*38-abs(v-0.55)*42
                    if score>noseScore {noseScore=score;target=point(x,y)}
                }}
                let m=Marks(a:point(F(p.x)/F(width),F(p.y)/F(height)),b:point(F(q.x)/F(width),F(q.y)/F(height)),nose:point(unit(target.x/F(width)),unit(target.y/F(height))))
                let score=rating+min(24,noseScore*0.25)
                if score>best,(try? axes(m)) != nil {best=score;answer=m}
            }}
        }
        return answer
    }
}
