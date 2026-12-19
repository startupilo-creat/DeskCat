import Foundation
import CoreGraphics

typealias F = CGFloat
func unit(_ a:F) -> F { min(1,max(a,0)) }
func ease(_ x:F) -> F { let a=unit(x); return a*a*(3-2*a) }
func mix(_ a:Int,_ b:Int,_ f:F)->Int {
    var n=0
    for s in [0,8,16] {
        let x = F((a>>s)&255),y = F((b>>s)&255)
        n |= Int((x+(y-x)*unit(f)).rounded())<<s
    }
    return n
}

enum Pattern: Int,Codable,CaseIterable {
    case hood, tabby, calico, points, tuxedo, solid, photo
    var name:String {["双色","虎斑","三花","重点色","奶牛","纯色","照片花纹"][rawValue]}
}
struct Look:Codable,Identifiable {
    var id:String
    var name:String
    var pattern:Pattern
    var fur:Int
    var chin:Int=0xfffefd
    var eyes:Int=0xfffea0
    var otherEye:Int?=nil
    var ear:Int?=nil
    var patch:Int=0x463f48
    var fluffy:Bool=false
    var map:Data?=nil
    var colors:[Int]=[]
    static let cats:[Look]=[
        Look(id:"sesame",name:"黑猫 · 芝麻",pattern:.solid,fur:0x393745,chin:0x393745,eyes:0xffed85),
        Look(id:"cloud",name:"英短蓝白 · 糯米",pattern:.hood,fur:0xdedede),
        Look(id:"bun",name:"橘白虎斑 · 饭团",pattern:.tabby,fur:0xffbf78,eyes:0xffe684,patch:0xee8949),
        Look(id:"blossom",name:"三花 · 桃酥",pattern:.calico,fur:0xf5b575,eyes:0xcaefaf,patch:0x484250),
        Look(id:"sky",name:"布偶 · 泡芙",pattern:.tuxedo,fur:0xbba598,eyes:0x9beaff,ear:0x846759,fluffy:true),
        Look(id:"milk",name:"奶牛 · 豆花",pattern:.tuxedo,fur:0x3b3941,eyes:0xc9ffab),
        Look(id:"cocoa",name:"暹罗 · 摩卡",pattern:.points,fur:0xf8e6d4,chin:0xfff5e9,eyes:0x89d9ff,ear:0x634c48,patch:0x927264),
        Look(id:"snow",name:"白猫 · 雪饼",pattern:.solid,fur:0xfffdf8,chin:0xfffdf8,eyes:0x9ae7ff,otherEye:0xffdf86,fluffy:true)
    ]
}
enum Trick:Int,CaseIterable {
    case pat,jump,rub,proud,sly,giggle,treat,can
    var name:String {["摸摸头","跳","搓手","神气","坏","木嘿嘿嘿","喂猫条","投放罐头"][rawValue]}
    var food:Bool {self == .treat || self == .can}
    var duration:F { [1.95,1.7,2.25,2,2.1,2.1,4.35,4.95][rawValue] }
}
struct Motion {
    var cat=Look.cats[0]
    var texture:CGImage?
    var time:F=0,lastActivity:F=0
    var taps:[F]=[-20,-20],side=0
    var mouseAt:F = -20,clickAt:F = -20,actionAt:F = -20
    var aim=CGPoint.zero,look=CGPoint.zero
    var reaching:F=0,sleep:F=0,desk:F=0
    var reduced=false,alwaysDesk=false,autoPlay=true
    var letters:[Letter]=[]
    var lettersOn=true
    var lastEmission:F = -10
    var burst=0
    var feeding:Bool {performing && trick.food}
    var trick:Trick = .pat
    var nextPlay:F=21,playIndex=0
    var newestTap:F { max(taps[0],taps[1]) }
    var age:F {time-actionAt}
    var performing:Bool {age<trick.duration}
    var active:Trick? {performing ? trick:nil}
    var energy:F { ease(age/0.16)*ease((trick.duration-age)/0.22) }
    mutating func select(_ value:Look) {
        cat=value;texture=FurMap.image(for:value)
        letters.removeAll()
        actionAt = -20
    }
    mutating func type(){
        guard !feeding else{return}
        // Keep two staggered streams, capped independently of key repeat speed.
        if lettersOn && !reduced && time-lastEmission>0.156 {
            emit(side)
            emit(1-side,delay:0.048)
            lastEmission=time
        }
        taps[side]=time;side=1-side
        actionAt = -20
        lastActivity=time;nextPlay=time+21
    }
    mutating func point(_ pos:CGPoint,click:Bool=false){
        if performing {return}
        mouseAt=time;aim=CGPoint(x:min(1,max(-1,pos.x)),y:min(1,max(-1,pos.y)))
        if click {clickAt=time}
        lastActivity=time;nextPlay=time+21
    }
    mutating func perform(_ action:Trick){
        trick=action;actionAt=time;lastActivity=time
        letters.removeAll(keepingCapacity:true)
        lastEmission = -10
        mouseAt = -20;taps=[-20,-20]
        nextPlay=time+24
    }
    mutating func pet(){perform(.pat)}
    mutating func step(_ dt:F){
        time+=dt
        if !lettersOn || reduced {letters.removeAll(keepingCapacity:true)}
        else if !letters.isEmpty {
            let now=time
            letters.removeAll {now-$0.born >= $0.life}
        }
        if autoPlay && !reduced && !performing && time>nextPlay {
            let actions:[Trick]=[.proud,.rub,.jump,.sly,.giggle]
            perform(actions[playIndex%actions.count]);playIndex+=1
        }
        let track=mouseAt>newestTap && time-mouseAt<0.85 && !performing
        let f=1-exp(-dt*17)
        reaching+=((track ? 1:0)-reaching)*f
        look.x+=((track ? aim.x:0)-look.x)*f
        look.y+=((track ? aim.y:0)-look.y)*f
        let resting=time-lastActivity>7 && !performing
        sleep+=((resting ? 1:0)-sleep)*(1-exp(-dt*(resting ? 2:14)))
        let show = !performing && (alwaysDesk || time-max(mouseAt,newestTap)<2.8)
        desk+=((show ? 1:0)-desk)*(1-exp(-dt*(show ? 34:12)))
    }
    func press(_ side:Int)->F {
        let t=time-taps[side]
        return ease(t/0.046)*(1-ease((t-0.075)/0.16))
    }
    var click:F {1-ease((time-clickAt-0.04)/0.18)}
    var busy:Bool { performing || !letters.isEmpty || time-lastActivity<2.4 || (desk>0.01 && desk<0.99) || (sleep>0.01 && sleep<0.99) }
}
