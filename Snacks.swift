import Foundation
import CoreGraphics

struct Meal {
    let time:F
    let kind:Trick?
    let reduced:Bool
    let duration:F
    init(_ m:Motion){
        time=m.age;kind=m.feeding ? m.active:nil;reduced=m.reduced
        duration=m.trick.duration
    }
    var visible:Bool {kind != nil}
    var tube:Bool {kind == .treat}
    var start:F {tube ? 0.77:1.62}
    var finish:F {tube ? 3.26:3.92}
    var alpha:F { ease((time-0.10)/0.19)*ease((duration-time)/0.31) }
    var munch:F {ease((time-start)/0.24)*ease((finish-time)/0.23)}
    var lick:F {reduced ? 0.42*munch:munch*pow((1-cos((time-start)*4.4*F.pi))/2,1.65)}
    var done:F {ease((time-finish+0.14)/0.28)*ease((duration-time)/0.3)}
    var pleased:Bool {done>0.16 || (munch>0.75 && sin((time-start)*6.2)>0.16)}
    var headDrop:F {reduced ? 0 : (tube ? 3:15)*munch + lick*4 - 5*done}
    var eaten:F {unit((time-start)/(finish-start))}
    var canX:F {reduced ? 194:331-137*ease((time-0.81)/0.69)}
    var canY:F {
        if reduced {return 242}
        let drop=pow(unit((time-0.12)/0.41),2)
        let bounce=sin(.pi*unit((time-0.53)/0.29))
        return -35+276*drop-21*bounce-15*munch+lick*2
    }
}

extension Painter {
    var meal:Meal { Meal(m) }
    func fish(_ x:F,_ y:F,_ scale:F,_ color:Int){
        group(x,y,0,scale,scale){
            fill(path(-18,0,[[-10,-12,6,-12,12,-2],[20,-9],[20,9],[12,2],[3,12,-12,10,-18,0],[]]),color)
            fill(oval(-10,-3.4,3.9,3.9),ink)
        }
    }
    func mouth(){
        let a=meal
        guard a.visible else{return}
        group(0,42,0,1,1) {
            c.setAlpha(a.alpha)
            if a.munch>0.05 {
                let length:F=4+10*a.lick
                let tongue=path(-6,-1,[[-6,length+4,7,length+4,6,-1],[]])
                paint(tongue,0xff8ba1,2.65)
            }
            let w:F=7+4*a.done
            let smile=path(-w,-1,[[-w*0.9,3,-w*0.3,3,0,-2],[w*0.3,3,w*0.9,3,w,-1]])
            stroke(smile,cat.chin<0x555555 ? milk:ink,3.3)
        }
    }
    func joyHeart(_ x:F,_ y:F,_ r:F,_ angle:F,_ alpha:F){
        if r<0.025 {return}
        group(x,y,angle,r,r) {
            c.setAlpha(alpha)
            let h=path(0,15,[[-3,12,-17,4,-17,-6],[-17,-16,-5,-18,0,-9],[6,-18,17,-16,17,-6],[17,4,3,12,0,15],[]])
            paint(h,0xff7688,2.8)
            stroke(path(-11,-6,[[-11,-10,-7,-10]]),0xffeee5,2.6)
        }
    }
    func treatPacket(){
        let a=meal
        let enter=ease((a.time-0.13)/0.58)
        let leave=ease((a.time-a.finish+0.1)/0.72)
        let retreat=a.reduced ? 0:max(1-enter,leave)
        let jiggle=a.reduced ? F(0):2.8*sin(a.time*8.3)
        let x:F=211+retreat*156+4*a.lick
        let y:F=209+retreat*63+2*a.lick
        // A foil sleeve tilts toward the mouth. The paste recedes with each lick.
        group(x,y,0.49+jiggle*0.013+retreat*0.44,1-a.eaten*0.16,1) {
            c.setAlpha(a.alpha)
            if a.alpha<1 {c.beginTransparencyLayer(auxiliaryInfo:nil)}
            defer {if a.alpha<1 {c.endTransparencyLayer()}}
            let paste:F=18-7*a.eaten+2*sin(a.time*12)
            stroke(path(4,0,[[0,0,-10,1,-paste,1]]),ink,13)
            stroke(path(4,0,[[0,0,-10,1,-paste,1]]),0xffb482,8.1)
            stroke(path(-4,-1,[[-paste+4,-1]]),0xffd7ad,2)
            let pack=path(0,-8,[[7,-8],[16,-16],[119,-16],[124,-11],[119,-5],[125,0],[119,5],[124,11],[119,16],[16,16],[7,8],[0,8],[]])
            paint(pack,0xff7559,3.7)
            fill(path(17,-14,[[30,-14],[22,14],[17,14],[11,9],[]]),0xffe0a8)
            fill(path(86,-14,[[100,-14],[92,14],[78,14],[]]),0xffd78f)
            fill(path(104,-14,[[109,-14],[101,14],[96,14],[]]),0xfff0da)
            stroke(path(113,-12,[[113,12]]),0xaf3b30,1.9)
            stroke(path(32,-11,[[78,-11]]),0xffae8a,2)
            fish(54,0,0.92,0xfffbec)
            // A small holding paw at the far end of the tube.
            let paw=path(99,6,[[95,0,101,-8,107,-4],[113,-10,122,-4,121,2],[131,1,132,14,122,19],[109,25,97,18,99,6],[]])
            paint(paw,0xffe0bc,3.1)
            stroke(path(108,-3,[[106,1,109,5]]),ink,2.1)
            stroke(path(120,1,[[117,3,119,7]]),ink,2.1)
        }
    }
    func canOfFish(){
        let a=meal
        let x=a.canX,y=a.canY
        let open=ease((a.time-0.58)/0.5)
        let landing=a.reduced ? F(0):sin(.pi*unit((a.time-0.53)/0.31))
        let tilt=a.reduced ? F(0):0.26*(1-ease((a.time-0.14)/0.41))-0.08*landing
        group(x,y,tilt) {
            c.setAlpha(a.alpha)
            if a.alpha<1 {c.beginTransparencyLayer(auxiliaryInfo:nil)}
            defer {if a.alpha<1 {c.endTransparencyLayer()}}
            let lid=path(-43,0,[[-43,13,43,13,43,0],[43,41],[43,59,-43,59,-43,41],[]])
            paint(lid,0x79d6cb,4)
            fill(path(-41,7,[[-25,16,27,16,41,7],[41,15],[24,23,-24,23,-41,15],[]]),0xb8f5da)
            fill(path(-41,32,[[-20,42,19,42,41,32],[41,41],[38,52,-38,52,-41,41],[]]),0x41adae)
            stroke(path(-39,42,[[-27,52,27,52,39,42]]),ink,7.6)
            stroke(path(-39,42,[[-27,52,27,52,39,42]]),0xe1e8ed,3.8)
            fish(0,29,1.0,0xfff8d3)
            fill(oval(23,18,5,5),milk);fill(oval(-29,27,4,4),milk)
            paint(oval(-43,-12,86,25),0xd1dbe7,3.2)
            fill(oval(-37,-7,74,16),0x786463)
            if a.eaten<0.99 {
                let food=1-ease((a.eaten-0.05)/0.98)
                group(0,5-food*6,0,0.88+0.12*food,0.15+food*0.85){
                    fill(oval(-35,-6,70,12),0xd86549)
                    for k in 0..<7 {
                        let dx=F(k-3)*9,dy=2-abs(3-F(k))*1.2
                        let py=dy+F((k*7)%5)
                        fill(oval(dx-7,-py-8,15,10),k%2==0 ? 0xffbc71:0xff906a)
                        stroke(path(dx-3,-py-4,[[dx+1,-py-5]]),0xffdda3,1.9)
                    }
                }
            }
            if open<0.999 {
                let o=1-open
                group(43*open,-18*sin(.pi*open),1.18*open,o,1){
                    paint(oval(-43,-11,86,22),0xe1e8ed,3.1)
                    stroke(oval(-31,-6,62,12),0x99abb7,1.5)
                    stroke(oval(-13,-5,19,9),ink,2.6)
                }
            }
            if a.time>1.12 {
                let k=ease((a.time-1.12)/0.34)
                for s:F in [-1,1] {
                    group(s*43,28,0,k,k){
                        let foot=cat.pattern == .solid ? cat.fur:cat.chin
                        paint(oval(-14,-14,28,28),foot,3.5)
                        stroke(path(-s*9,-4,[[-s*13,-4]]),ink,2.1)
                        stroke(path(-s*9,4,[[-s*13,4]]),ink,2.1)
                    }
                }
            }
        }
        if !a.reduced && a.time>0.52 && a.time<1.13 {
            let f=unit((a.time-0.52)/0.61)
            for s:F in [-1,1] {
                glint(x+s*51,235-60*f,12*sin(f * .pi))
            }
        }
    }
    func feed(){
        let a=meal
        guard a.visible else{return}
        if a.tube {treatPacket()} else {canOfFish()}
        if a.reduced {
            joyHeart(309,90,0.71,-0.12,a.alpha)
            return
        }
        for i in 0..<6 {
            let age=(a.time-a.start+0.24-F(i)*0.51)/1.32
            if age<=0 || age>=1 {continue}
            let s:F=i%2==0 ? -1:1
            let x=194+s*(128+18*sin(age*4+F(i)))
            let y=180-148*age
            let fade=ease(age*6)*ease((1-age)*4)
            joyHeart(x,y,(0.56+F(i%3)*0.14)*fade,s*0.26,fade)
        }
        if a.done>0.02 {
            glint(97,58,13*a.done);glint(303,82,18*a.done)
        }
    }
}
