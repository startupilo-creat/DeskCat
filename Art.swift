import Foundation
import CoreGraphics

let ink=0x0c0b0f, milk=0xfffefd, coral=0xff957d, ice=0xffee85
let enamel=[0xfffef6,0xfffcf3,0xe7e4ef,0xbbb9ca]
struct Painter {
    let c:CGContext
    let m:Motion
    init(_ context:CGContext,_ motion:Motion) {
        c=context;m=motion;c.setLineCap(.round);c.setLineJoin(.round)
    }
    var cat:Look {m.cat}
    var wave:F {m.reduced ? 0:sin(m.time*2.7)}
    var mood:Trick? {m.active}
    var glow:F {m.energy}
    var evil:Bool {mood == .sly || mood == .giggle}
    var gloss:Bool {m.feeding || m.desk>0.3 || mood == .rub || mood == .jump || mood == .giggle || m.reaching>0.45}
    var line:F {4.4}
    func group(_ x:F=0,_ y:F=0,_ rot:F=0,_ sx:F=1,_ sy:F=1,_ work:()->Void){
        c.saveGState(); c.translateBy(x:x,y:y); c.rotate(by:rot); c.scaleBy(x:sx,y:sy)
        work(); c.restoreGState()
    }
    func stroke(_ p:CGPath,_ color:Int,_ width:F,_ alpha:F=1){
        c.addPath(p); c.setStrokeColor(rgba(color,alpha)); c.setLineWidth(width); c.strokePath()
    }
    func fill(_ p:CGPath,_ color:Int,_ alpha:F=1){
        c.addPath(p); c.setFillColor(rgba(color,alpha)); c.fillPath()
    }
    func shade(_ p:CGPath,_ colors:[Int],_ width:F=0,_ edge:Int=ink,_ slant:F=0) {
        let r=p.boundingBoxOfPath
        let g=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,colors:colors.map{rgba($0)} as CFArray,locations:nil)!
        c.saveGState(); c.addPath(p); c.clip()
        c.drawLinearGradient(g,start:point(r.midX-slant,r.minY),end:point(r.midX+slant,r.maxY),options:[.drawsAfterEndLocation,.drawsBeforeStartLocation])
        c.restoreGState()
        if width>0 { stroke(p,edge,width) }
    }
    func star(_ x:F,_ y:F,_ size:F,_ color:Int,_ angle:F=0){
        group(x,y,angle,size,size) {
            let p=path(0,-1,[[0.14,-0.21,0.16,-0.19,0.87,0],[0.16,0.16,0.12,0.23,0,1],[-0.11,0.24,-0.2,0.15,-0.87,0],[-0.18,-0.17,-0.13,-0.24,0,-1],[]])
            fill(p,color)
        }
    }
    func tint(_ x:F,_ y:F,_ w:F,_ h:F,_ color:Int,_ alpha:F){
        group(x,y,0,w,h) {
            let g=CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,colors:[rgba(color,alpha),rgba(color,0)] as CFArray,locations:nil)!
            c.drawRadialGradient(g,startCenter:.zero,startRadius:0,endCenter:.zero,endRadius:1,options:[])
        }
    }
    func paint(_ p:CGPath,_ color:Int,_ w:F=4.4){
        fill(p,color);stroke(p,ink,w)
    }
    func fur(){
        let lower=cat.chin
        switch cat.pattern {
        case .photo:
            if let image=m.texture {
                group(0,0,0,1,-1){ c.draw(image,in:CGRect(x:-104,y:-74,width:208,height:148)) }
                fill(path(-99,31,[[-58,58,-44,48,-19,40],[1,33,14,36,31,42],[59,51,77,42,102,27],[104,78],[-101,78],[]]),lower,0.84)
            }
        case .hood,.tabby:
            fill(path(-112,14,[[-44,20,28,10,112,15],[112,90],[-112,90],[]]),lower)
            if cat.pattern == .tabby {
                for s:F in [-1,1] {
                    group(0,0,0,s,1){
                        fill(path(18,-72,[[21,-40,31,-36,37,-71],[]]),cat.patch)
                        fill(path(101,-12,[[77,-4,82,0,103,1],[]]),cat.patch)
                    }
                }
                fill(path(-9,-76,[[-8,-30,7,-30,10,-76],[]]),cat.patch)
            }
        case .tuxedo:
            fill(path(-105,22,[[-70,34,-34,28,-22,12],[-8,-8,-6,-40,0,-41],[10,-41,13,-1,30,16],[56,38,93,18,110,21],[100,85],[-101,85],[]]),lower)
            if !cat.fluffy {fill(oval(34,-55,14,11),lower)}
        case .points:
            fill(path(0,-41,[[23,-43,25,-25,49,-28],[95,-38,92,26,63,31],[41,37,24,53,1,53],[-21,53,-36,39,-58,33],[-98,24,-85,-41,-53,-29],[-32,-26,-25,-39,0,-41],[]]),cat.patch)
        case .calico:
            fill(box(-105,-80,210,160,0),lower)
            fill(path(-114,-49,[[-81,-80,-20,-87,-7,-51],[4,-24,-33,17,-51,22],[-91,36,-107,3,-110,-2],[]]),cat.patch)
            fill(path(12,-73,[[8,-29,39,-30,32,-8],[29,26,76,26,109,13],[108,-70],[]]),cat.fur)
            fill(oval(14,-55,13,12),cat.patch)
        case .solid:break
        }
    }
    func eye(_ s:F) {
        let iris=s>0 ? (cat.otherEye ?? cat.eyes):cat.eyes
        let blink=m.reduced ? 0:max(0,1-abs(m.time.truncatingRemainder(dividingBy:4.6)-3.4)/0.125)
        let closing=max(blink,m.sleep)
        group(45*s+m.look.x*6,1+m.look.y*6){
            if meal.visible && meal.pleased {
                let smile=path(-27,7,[[-15,-17,15,-17,27,7]])
                if cat.fur<0x606060 {stroke(smile,0xffe8d1,9)}
                stroke(smile,ink,6)
                return
            }
            if mood == .proud || closing>0.84 {
                let p=path(-38,-12,[[-39,30,29,46,38,-11]])
                if cat.fur<0x606060 {stroke(p,0xf3eae9,7)}
                stroke(p,ink,4.4)
                return
            }
            group(0,0,0,1,max(0.06,1-closing)){
                let outline:CGPath
                if evil {
                    let giggle=mood == .giggle
                    let h:F=giggle ? 21:35
                    let angler:F=giggle ? 0.03:0.0
                    c.rotate(by:-s*(0.26+angler))
                    outline=path(-39,-10,[[-38,-16,-30,-15], [32,-15],[40,-15,39,-7],[39,h,-38,h,-39,-10],[]])
                } else {outline=oval(-38,-38,76,76)}
                fill(outline,iris)
                c.saveGState();c.addPath(outline);c.clip()
                let px:F=evil ? (-s*8):m.look.x*5
                let py:F=evil ? -11: -1+m.look.y*5-(gloss ? 4:0)
                let r:F=evil ? 33:(gloss ? 33.7 : 31.0)
                let pupil=oval(px-r,py-r,2*r,2*r)
                if mood == .rub {shade(pupil,[0x050505,0x090709,0x22131a])}
                else {fill(pupil,0x070707)}
                if gloss {
                    if evil {fill(oval(px-4,-10,10,8),0xffffff)}
                    else {
                        fill(oval(px-20,py-29,40,35),0xffffff)
                        fill(oval(px+1,py+9,9,9),0xffffff)
                    }
                }
                c.restoreGState()
                stroke(outline,ink,4.7)
            }
        }
    }
    func head(){
        let dark=cat.chin<0x686868
        for s:F in [-1,1]{
            group(0,0,0,s,1) {
                let base=cat.pattern == .calico && s<0 ? cat.patch:(cat.ear ?? cat.fur)
                if evil {
                    let e=path(48,-66,[[81,-64,103,-81,100,-53],[100,-32,87,-26],[43,-39],[]])
                    fill(e,base)
                    stroke(path(52,-65,[[81,-64,103,-81,100,-53],[100,-32,87,-26]]),ink,line)
                } else {
                    let t=m.reduced ? 0:max(0,1-abs((m.time+1.1*s+2).truncatingRemainder(dividingBy:5)-2.2)/0.2)
                    group(54,-52,s*0.15*t) {
                        let ear=path(-29,-7,[[-28,-38,-4,-65,19,4],[19,14,-30,14,-29,-7],[]])
                        fill(ear,base)
                        fill(path(-16,-9,[[-15,-27,-5,-40,9,-2],[]]),0xffc8d5)
                        stroke(path(-28,-12,[[-24,-42,-2,-59,19,4]]),ink,line)
                    }
                }
            }
        }
        let face=path(0,-66,[[70,-66,100,-26,100,12],[100,48,69,69,0,69],[-69,69,-100,48,-100,12],[-100,-26,-70,-66,0,-66],[]])
        fill(face,cat.fur)
        c.saveGState();c.addPath(face);c.clip()
        fur()
        let blush:F=(gloss || mood == .pat) ? 0.42:0.16
        tint(-66,35,38,22,0xffadc6,blush);tint(66,35,38,22,0xffadc6,blush)
        c.restoreGState()
        for s:F in [-1,1]{
            group(0,0,0,s,1){
                if cat.fluffy {
                    let tuft=path(81,-36,[[95,-19,99,3],[110,12],[100,15],[110,25],[95,27],[89,52,51,62]])
                    fill(tuft,cat.chin);stroke(tuft,ink,line)
                } else {
                    stroke(path(evil ? 85:77,evil ? -35:-43,[[91,-28,100,-11,100,12],[100,38,83,55,52,63]]),ink,line)
                }
            }
        }
        stroke(evil ? path(-43,-59,[[-15,-70,13,-70,43,-59]]):path(-29,-63,[[-10,-68,12,-67,30,-63]]),ink,line)
        eye(-1);eye(1)
        if m.feeding {mouth()}
        if mood == .giggle {
            let grin=path(-23,34,[[-21,45,-6,44,1,35],[8,46,23,42,24,34]])
            stroke(grin,dark ? milk:ink,4.5)
        }
        if mood == .sly {
            paint(path(-8,42,[[-37,40,-38,58,-13,53],[0,50,2,46],[]]),0xffb2c7,3.5)
            stroke(path(-13,42,[[11,46,34,39]]),ink,3.8)
        }
        if !evil {
            stroke(path(-22,64,[[0,68,23,63]]),dark ? 0x79737d:0xcfcfd2,3.6,0.68)
        }
    }
    func glint(_ x:F,_ y:F,_ rad:F){
        group(x,y,0,1,1.25){
            star(0,0,rad,0xffb747)
            star(0,0,rad*0.72,0xffed63)
        }
    }
    func effects(){
        guard m.performing && !m.reduced else {return}
        if mood == .pat {
            let tap=sin(m.age*11)
            group(181+tap*16,-9+glow*(76+tap*9),0.2) {
                let p=path(-83,-46,[[-39,-18],[-21,-8,-10,-10],[12,-16,36,-1,24,16],[20,31,-13,31,-26,14],[-39,8,-61,-3,-97,-14]])
                fill(p,0xeab772);stroke(p,ink,4.5)
            }
        }
        if mood == .rub || mood == .proud || evil {
            let size=glow*(20+6*sin(m.age*10))
            glint(331,96,size)
            if !evil {glint(54,211,glow*38-size)}
        }
    }
    func draw(){
        let pose=DeskPose(m)
        let d=pose.amount
        for item in m.letters {item.draw(self)}
        let reduced=m.reduced
        let rub=mood == .rub
        let jump=mood == .jump
        let proud=mood == .proud
        let u=m.age.truncatingRemainder(dividingBy:0.85)/0.85
        let flight:F=jump && !reduced ? max(0,1-pow((u-0.52)/0.4,2)):0
        let squash:F=jump && !reduced ? max(0,1-abs(u-0.095)/0.09)*glow:0
        let tilt:F = reduced ? 0 : (rub ? -0.174*glow : (jump ? -0.26*flight:0))
        let giggle:F=(!reduced && mood == .giggle) ? sin(m.age*24)*glow : 0
        let sway:F=reduced ? 0:wave*2
        let x:F=194+giggle*3
        let y:F=151-46*flight+10*squash+9*d
        let foot=cat.pattern == .solid ? cat.fur:cat.chin
        let spread:F=1.08+0.05*squash
        fill(oval(x-64+flight*21,285-25*d,128-42*flight,19-6*flight),0x23203d,(0.16-0.04*flight)*(1-d))
        group(x,y,tilt,spread,1.08-0.08*squash){
            // Fold the body under the head as the paws reach the desk.
            if d<0.999 {
            group(0,-22*d,0,1-d*0.28,1-d*0.43) {
            c.setAlpha(1-d*d)
            // Short tail and haunches behind the head.
            let tail=path(-40,117,[[-65,127,-74,117,-81,109+sway*3]])
            stroke(tail,ink,21);stroke(tail,cat.fur,13)
            let body=path(-49,47,[[-62,75,-64,110,-46,124],[-35,132,-23,129,-17,127],[12,123,30,130,42,122],[59,111,59,77,49,45],[]])
            fill(body,foot)
            stroke(path(-52,61,[[-65,82,-64,110,-46,124],[-37,130,-22,128,-16,127],[12,123,30,130,42,122],[57,111,60,82,52,63]]),ink,line)
            for s:F in [-1,1] {
                group(0,0,0,s,1){
                    let toe=path(20,114,[[24,142,45,135,46,115]])
                    fill(toe,foot);stroke(toe,ink,line)
                }
            }
            }
            }
            let ang:F=reduced ? 0 : wave*0.018+m.look.x*0.04+m.sleep*0.13+(m.press(0)-m.press(1))*0.037
            let roll:F=reduced ? 0 : proud ? -0.17*glow : (mood == .pat ? 0.095*sin(m.age*10)*glow:0)
            let down:F=sway+m.sleep*10+giggle*2+max(m.press(0),m.press(1))*2.4+meal.headDrop
            let patY:F=(mood == .pat && !reduced) ? 10*glow+5*sin(m.age*11)*glow:0
            group(m.look.x*6,down+patY-(proud ? 6*glow:0),ang+roll,evil ? 1.03:1,evil ? 0.91:1) {head()}
            if d<0.99 && !(mood == .can && m.age>0.97) {
                group(){
                    c.setAlpha(1-d)
                    for s:F in [-1,1]{
                        group(0,0,0,s,1){
                            if rub || jump {
                                if rub {
                                    let shift:F=reduced ? 0:8*sin(m.age*19)*s
                                    paint(oval(-1,76+shift,25,28),foot,5)
                                    fill(oval(4,82+shift,10,12),0xd9d5d5,0.6)
                                } else {
                                    let z=path(45,74,[[63,53,89,47,84,71],[82,82,66,85,57,86]])
                                    fill(z,foot);stroke(z,ink,line)
                                }
                            } else if !evil && !proud {
                                let z=path(2,122,[[3,135,20,139,22,113]])
                                fill(z,foot);stroke(z,ink,4)
                            }
                        }
                    }
                }
            }
        }
        if d>0.001 {workPaws(pose,foot)}
        if m.feeding {feed()}
        if m.sleep>0.55{
            for i in 0...1{
                let u:F=reduced ? 0.5:(m.time*0.49+F(i)*0.5).truncatingRemainder(dividingBy:1)
                group(312+35*u,135-74*u,0.28-0.42*u,1+u,1+u){
                    let z=path(-6,-6,[[6,-6],[-6,6],[6,6]])
                    stroke(z,milk,6,sin(u * .pi));stroke(z,ink,3.5,sin(u * .pi))
                }
            }
        }
        effects()
    }
}
