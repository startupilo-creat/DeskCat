import Foundation
import CoreGraphics
import CoreText

/// A purely decorative letter. The event source provides only the change in key count.
struct Letter {
    let born:F
    let life:F
    let side:F
    let index:Int
    let shade:Int
    let lane:F
    let scale:F
    let phase:F
    let rotation:F
    static let palette=[0xff9c80,0xfeda62,0x9bd6ff,0xfffced,0x90e1cd,0xffafcb]
    static let paths:[CGPath] = {
        let font=CTFontCreateWithName("AvenirNext-Heavy" as CFString,32,nil)
        return (0..<26).map {i in
            var code=UniChar(65+i),glyph=CGGlyph()
            CTFontGetGlyphsForCharacters(font,&code,&glyph,1)
            guard let shape=CTFontCreatePathForGlyph(font,glyph,nil) else {return oval(-6,-6,12,12)}
            let rect=shape.boundingBoxOfPath
            var t=CGAffineTransform(a:1,b:0,c:0,d:-1,tx:-rect.midX,ty:rect.midY)
            return shape.copy(using:&t) ?? shape
        }
    }()
    func draw(_ p:Painter){
        let t=(p.m.time-born)/life
        guard t>0,t<1 else{return}
        let progress=1-pow(1-t,1.12)
        let spread=ease(t*5.9)
        let x=194+side*(72+spread*(57+lane*33)+6*sin(t*5.6+phase))
        let y=239-progress*211
        let size=scale*(0.6+0.4*ease(t*9)+0.18*sin(t*10)*exp(-t*3))
        let angle=rotation+0.24*sin(t*5+phase)
        let alpha=ease(t/0.085)*ease((1-t)/0.24)
        p.group(x,y,angle,size,size) {
            p.c.setAlpha(alpha)
            let letter=Self.paths[index]
            p.stroke(letter,0xfffef7,5.8,0.87)
            p.stroke(letter,ink,3.5)
            p.fill(letter,Self.palette[shade])
        }
    }
}
extension Motion {
    mutating func emit(_ hand:Int,delay:F=0) {
        if letters.count>=18{letters.removeFirst()}
        burst=(burst+1)%120
        let lane:F=((burst+1)/2)%2 == 0 ? 0:1
        let g=Int.random(in:0..<26)
        let i=letters.last?.index==g ? (g+7)%26:g
        let item=Letter(born:time+delay,life:F.random(in:1.36...1.43),
                        side:hand==0 ? -1:1,index:i,shade:Int.random(in:0..<Letter.palette.count),
                        lane:lane,scale:F.random(in:0.79...1.10),phase:F.random(in:0...6.28),
                        rotation:F.random(in:-0.32...0.32))
        letters.append(item)
    }
}

/// The two paws stay below the cheeks. Mouse travel is limited in local coordinates,
/// even if a screen edge or the gap between two displays is crossed.
struct DeskPose {
    let mouse:CGPoint
    let left:CGPoint
    let right:CGPoint
    let amount:F
    let reach:F
    init(_ m:Motion){
        amount=ease(m.desk)
        let r=ease(m.reaching)
        reach=r
        let dx=min(1,max(-1,m.look.x))
        let dy=min(1,max(-1,m.look.y))
        mouse=point(260.8+4.4*dx,248+4*dy)
        let a=m.press(0),b=m.press(1)
        left=point(144+4.0*a+dx*2,222+11*a+dy*1.3)
        let rightKey=point(207-3*b,222+11*b)
        right=point(rightKey.x+(mouse.x-rightKey.x)*r,
                    rightKey.y+(mouse.y-24-rightKey.y)*r-7*sin(.pi*r)+3.2*r*m.click)
    }
}
extension Painter {
    func compactKeyboard(){
        let front=path(116,228,[[110,228,108,235],[99,258],[96,272,108,272],[230,272],[240,272,238,260],[231,235],[229,228,224,228],[]])
        shade(front,[0x8ca6c1,0x445977,0x22364d],3.5)
        let top=path(116,227,[[110,227,108,234],[99,258],[97,266,107,266],[230,266],[241,266,237,257],[230,234],[228,227,223,227],[]])
        shade(top,[0x9caec7,0xc6d2e1,0xa5b9ce],2.7)
        for row in 0..<4 {
            let y=231+F(row)*8.1
            let start:F=112-F(row)*2.45
            let stride=(338-2*start)/11
            for col in 0..<11 {
                let space=row==3 && col==2
                if row==3 && (3...7).contains(col){continue}
                let x=start+F(col)*stride
                let wide=(space ? 6:1)*stride-1.5
                let hot=(col==3 && row==0 && m.press(0)>0.37) || (col==9 && row==0 && m.press(1)>0.37)
                let special=space || (col==0 && row==0) || (col==10 && row==2)
                let blue=col==0 || col==10 || row==3
                let colr=hot ? 0xffdf60:special ? 0xff926d:blue ? 0xc5d2e2:0xfffefd
                fill(box(x,y+0.6,wide,7.2,1.8),special ? 0xc5543c:0x4a6183)
                fill(box(x,y+(hot ? 2:0),wide,5.4,1.7),colr)
            }
        }
        fill(box(208,267,14,2.9,1.4),ice)
    }
    func workPaws(_ d:DeskPose,_ foot:Int){
        group(0,28*(1-d.amount)){
            c.setAlpha(d.amount)
            if d.amount<0.999 {c.beginTransparencyLayer(auxiliaryInfo:nil)}
            defer {if d.amount<0.999 {c.endTransparencyLayer()}}
            compactKeyboard()
            group(d.mouse.x,d.mouse.y,0.025){
                let mouse=box(-14.5,-22,29,44,14)
                paint(mouse,0xfffdf9,3.6)
                stroke(path(-11,1,[[11,1]]),0xc7c4c4,1.5)
                stroke(path(0,-15,[[0,1]]),ink,2.1)
                paint(box(-2.8,-5,5.6,11,2.8),m.click>0.15 ? 0xff9868:0xc9cbce,2.1)
            }
            for side in 0...1 {
                let paw=side==0 ? d.left:d.right
                let press=side==0 ? m.press(0):max(m.press(1),m.click*d.reach)
                let sign:F=side==0 ? -1:1
                group(paw.x,paw.y,sign*0.085,1+press*0.045,1-press*0.11) {
                    paint(oval(-17.6,-15.5,35.2,31),foot,3.8)
                    for k:F in [-1,1]{
                        let x=k*5.5
                        stroke(path(x,14,[[x-sign*1.6,9.7]]),foot<0x505050 ? 0xa5a0b1:ink,2.45)
                    }
                }
                if !m.reduced && press>0.12 {glint(paw.x+sign*24,paw.y-7,press*8)}
            }
        }
    }
}
