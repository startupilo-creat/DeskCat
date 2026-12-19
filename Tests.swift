import Foundation
import CoreGraphics
import ImageIO

// Run using test.sh. No UI, event counters, network, or user preferences involved.
@main struct Tests {
    static func main() throws {
        precondition(Look.cats.first?.id=="sesame" && Motion().cat.id=="sesame")
        precondition(Set(Look.cats.map{$0.id}).count==8)
        let folder=URL(fileURLWithPath:CommandLine.arguments[1])
        let f=folder.appendingPathComponent("test.png")
        let marks=Marks()
        var unique=Set<Data>()
        for cat in Look.cats {
            try saveSticker(cat,url:f)
            let photo=try Photo(url:f)
            precondition(photo.w==1024 && photo.h==1024)
            let new=try photo.portrait(marks)
            precondition(new.colors.count>=1 && new.colors.count<=5)
            unique.insert(try JSONEncoder().encode(new.colors))
            let stored=try JSONEncoder().encode([new])
            let decoded=try JSONDecoder().decode([Look].self,from:stored)[0]
            precondition(decoded.map==new.map)
            var m=Motion();m.select(decoded)
            precondition(m.texture != nil)
            for pose in Trick.allCases {
                m.perform(pose);m.step(0.4)
                precondition(m.active==pose)
                m.step(pose.duration);precondition(m.active==nil)
            }
            var bad=marks;bad.a=bad.b
            precondition((try? photo.portrait(bad))==nil)
            bad=marks;bad.nose=CGPoint(x:0,y:0)
            precondition((try? photo.portrait(bad))==nil)
        }
        precondition(unique.count>=5)
        try Data("not a valid image".utf8).write(to:f)
        precondition((try? Photo(url:f))==nil)
        var state=Motion()
        state.type();state.step(0.065);precondition(state.press(0)>0.9 && state.desk>0.85)
        state.point(point(1,-1),click:true);state.step(0.16);precondition(state.reaching>0.85)
        state.step(5);precondition(state.desk<0.01)
        state.step(4);precondition(state.sleep>0.9)
        state.pet();state.step(0.5);precondition(state.sleep<0.01)
        state.alwaysDesk=true;state.step(0.8);precondition(state.desk<0.01)
        state.step(1.1);precondition(state.desk>0.99)
        state.perform(.rub)
        state.type();precondition(!state.performing)
        state.reduced=true;state.step(30);precondition(!state.performing)
        var desk=Motion()
        for dx:F in [-4,-1,0,1,4] {
            for dy:F in [-4,-1,0,1,4] {
                desk.point(point(dx,dy),click:true)
                desk.step(0.42)
                let pose=DeskPose(desk)
                precondition(abs(pose.mouse.x-pose.right.x)<0.4)
                precondition(abs(pose.mouse.y-pose.right.y-24)<0.4)
                precondition(abs(pose.right.y-pose.left.y)<6)
                precondition(pose.mouse.x-16.3>239 && pose.right.x+20<288)
                desk.point(point(dx,dy),click:true);desk.step(0.04)
                precondition(DeskPose(desk).right.y>pose.right.y+2)
            }
        }
        desk.type();desk.step(0.5)
        precondition(DeskPose(desk).right.x<210 && desk.letters.count==2)
        for _ in 0..<240 {
            desk.type();desk.step(1.0/30)
            precondition(desk.letters.count<=18)
        }
        precondition(desk.letters.count>=14)
        precondition(Set(desk.letters.map{$0.side})==Set<F>([-1,1]))
        precondition(desk.letters.allSatisfy{(0..<26).contains($0.index)})
        desk.step(1.6);precondition(desk.letters.isEmpty)
        desk.lettersOn=false;desk.type();desk.step(0.2)
        precondition(desk.letters.isEmpty)
        desk.lettersOn=true;desk.reduced=true;desk.type();desk.step(0.2)
        precondition(desk.letters.isEmpty)
        for kind in [Trick.treat,Trick.can] {
            var feed=Motion()
            feed.alwaysDesk=true
            feed.type();feed.step(0.4);precondition(!feed.letters.isEmpty)
            feed.perform(kind)
            feed.type();feed.point(point(1,1),click:true);feed.step(0.6)
            precondition(feed.feeding && feed.desk<0.01 && feed.letters.isEmpty)
            precondition(feed.mouseAt<0 && feed.newestTap<0)
            feed.step(1.5)
            let mid=Meal(feed)
            precondition(mid.kind==kind && mid.munch>0.9 && mid.eaten>0 && mid.eaten<1)
            if kind == .can {precondition(mid.canX==194 && mid.canY<242)}
            feed.step(kind.duration-2.5)
            precondition(Meal(feed).eaten==1 && Meal(feed).pleased)
            feed.step(0.6)
            precondition(!feed.feeding && feed.desk>0.99)
            feed.type();precondition(!feed.letters.isEmpty)
        }
        print("PASS · 8 coats, 6 expressions, 2 feeding animations, \(unique.count) palettes, PNG import/export, bad image and geometry, persistence, keyboard/idle, 25 pointer positions, click, bursts, expiration, reduced motion, desk restoration")
    }
}
