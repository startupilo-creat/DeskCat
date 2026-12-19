import Foundation
import CoreGraphics
import ImageIO

@main struct Demo {
    static func main() throws {
        var p=Motion()
        p.type();p.step(0.05);precondition(p.press(0)>0.99 && p.press(1)==0)
        p.type();p.step(0.05);precondition(p.press(1)>0.99 && p.desk>0.91)
        p.point(point(1,0.5));p.step(0.25);precondition(p.reaching>0.9)
        p.step(8);p.step(1);precondition(p.sleep>0.9 && p.desk<0.01)
        for action in Trick.allCases {
            p.perform(action);p.step(0.4);precondition(p.sleep<0.01 && p.active==action)
            p.step(action.duration);precondition(!p.performing)
        }
        print("motion checks OK")
        let dir=CommandLine.arguments[1]
        if CommandLine.arguments.contains("--icon") {
            for i in [16,32,64,128,256,512,1024] {
                output(dir+"/art-\(i).png",i,i){g in
                    let f=F(i)/320;g.scaleBy(x:f,y:f)
                    let painter=Painter(g,Motion())
                    painter.shade(box(17,17,286,286,66),[0xfff9c7,0xffdf82,0xffaf67])
                    painter.group(160,173,0,1.25,1.25){painter.head()}
                }
            }
            func chunk(_ code:String,_ data:Data)->Data {
                var size=UInt32(data.count+8).bigEndian
                return Data(code.utf8)+withUnsafeBytes(of:&size){ Data($0) }+data
            }
            var icons=Data()
            for (tag,size) in [("icp4",16),("icp5",32),("icp6",64),("ic07",128),("ic08",256),("ic09",512),("ic10",1024),("ic11",32),("ic12",64),("ic13",256),("ic14",512)] {
                let url=URL(fileURLWithPath:dir+"/art-"+String(size)+".png")
                icons.append(chunk(tag,try Data(contentsOf:url)))
            }
            try chunk("icns",icons).write(to:URL(fileURLWithPath:dir+"/Cat.icns"))
            return
        }
        if CommandLine.arguments.contains("--new") {
            var m=Motion()
            m.autoPlay=false
            for i in 0..<540 {
                // 0–3.5 s mouse, 3.5–7.5 s typing, two successive right-click actions.
                if i<105 {
                    let a=F(i)/104*F.pi*2
                    m.point(point(sin(a),cos(a*2.0)),click:i==32 || i==80)
                } else if i<209 {
                    if (i<142 && i%6==0) || (i>=142 && i%3==0) {m.type()}
                }
                if i==226 {m.perform(.treat)}
                if i==365 {m.perform(.can)}
                m.step(1.0/30)
                autoreleasepool {
                    output(dir+String(format:"/take%04d.png",i),960,792){g in
                        let p=Painter(g,m)
                        p.fill(box(0,0,960,792,0),0xfffdfa)
                        p.group(0,14.4,0,2.4,2.4){p.draw()}
                    }
                }
            }
            print("Rendered 540 frames")
            return
        }
        let examples=Look.cats
        let back=[0xf5f3f0,0xfff3e5,0xfceced,0xebf3ff,0xeff5ec,0xffefe6,0xf3effa,0xfdebf1]
        var source:Photo?,photoCat:Look?
        if CommandLine.arguments.count>2 {
            let photo=try Photo(url:URL(fileURLWithPath:CommandLine.arguments[2]))
            source=photo
            let marks=photo.detected() ?? photo.estimatedMarks() ?? Marks()
            let cat=try photo.portrait(marks)
            let db=try JSONEncoder().encode([cat])
            let decoded=try JSONDecoder().decode([Look].self,from:db)
            precondition(decoded.first?.map==cat.map)
            try saveSticker(cat,url:URL(fileURLWithPath:dir+"/sticker.png"))
            photoCat=decoded.first
            print("photo conversion, JSON persistence & PNG export OK")
        }
        var m=Motion(),demo=Motion()
        if let custom=photoCat {demo.select(custom)}
        let frames=photoCat == nil ? 480:600
        for i in 0..<frames {
            switch i {
            case 24:m.perform(.pat)
            case 75:m.perform(.jump)
            case 118:m.perform(.rub)
            case 172:m.perform(.proud)
            case 220:m.perform(.sly)
            case 273:m.perform(.giggle)
            case 363:m.select(examples[1])
            case 396:m.select(examples[3])
            case 515:demo.perform(.rub)
            default:break
            }
            if i>=328 && i<362 && i%4==0 {m.type()}
            if i>=363 && i<394 {
                let t=F(i-363)/30
                m.point(point(sin(t*6.283),cos(t*6.283)),click:i==372 || i==383)
            }
            if i==396 {m.desk=0;m.taps=[-20,-20];m.lastActivity=m.time-7.1;m.mouseAt = -20;m.look = .zero}
            if i>=570 && i%4==0 {demo.type()}
            if i>=480 {demo.step(1.0/24)}
            m.step(1.0/24)
            autoreleasepool {
                output(dir+String(format:"/frame%03d.png",i),800,640){g in
                    let p=Painter(g,m)
                    let idx=examples.firstIndex(where:{$0.id==m.cat.id}) ?? 0
                    p.fill(box(0,0,800,640,0),back[idx])
                    if i<426 {
                        p.group(50,39,0,1.75,1.75){p.draw()}
                    } else if i<480 {
                        for k in examples.indices {
                            var small=Motion();small.select(examples[k]);small.step(F(i-426)/24+F(k)*0.21)
                            if i-426>=k*4 && i-426<k*4+17 {small.perform(.jump);small.step(F(i-426-k*4)/24)}
                            let draw=Painter(g,small)
                            let x=F(k%4)*200, y=F(k/4)*320
                            draw.fill(box(x,y,200,320,0),back[k])
                            draw.group(x-45,y+43,0,0.75,0.75){draw.draw()}
                        }
                    }else if let pic=source {
                        p.fill(box(0,0,800,640,0),0xf7f3ec)
                        let height=min(365,342*F(pic.h)/F(pic.w)),w=height*F(pic.w)/F(pic.h)
                        let ox=198-w/2,oy=320-height/2
                        g.saveGState()
                        g.addPath(box(ox,oy,w,height,20));g.clip()
                        p.group(ox,oy+height,0,1,-1){g.draw(pic.image,in:CGRect(x:0,y:0,width:w,height:height))}
                        g.restoreGState()
                        p.stroke(path(388,320,[[419,320]]),0x786053,3.2)
                        p.stroke(path(408,309,[[419,320],[408,331]]),0x786053,3.2)
                        let avatar=Painter(g,demo)
                        avatar.group(426,170,0,0.94,0.94){avatar.draw()}
                    }
                }
            }
        }
    }
}
