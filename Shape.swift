import Foundation
import CoreGraphics

func rgba(_ n:Int, _ a:F=1)->CGColor {
    CGColor(srgbRed: F(n>>16 & 255)/255,green:F(n>>8 & 255)/255,blue:F(n & 255)/255,alpha:a)
}
func oval(_ x:F,_ y:F,_ w:F,_ h:F)->CGPath {
    CGPath(ellipseIn:CGRect(x:x,y:y,width:w,height:h),transform:nil)
}
func box(_ x:F,_ y:F,_ w:F,_ h:F,_ r:F)->CGPath {
    CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:r,cornerHeight:r,transform:nil)
}
func point(_ x:F,_ y:F)->CGPoint { CGPoint(x:x,y:y) }
func path(_ x:F,_ y:F,_ commands:[[F]])->CGPath {
    let p=CGMutablePath()
    p.move(to:point(x,y))
    for s in commands {
        switch s.count {
        case 2: p.addLine(to:point(s[0],s[1]))
        case 4: p.addQuadCurve(to:point(s[2],s[3]),control:point(s[0],s[1]))
        case 6: p.addCurve(to:point(s[4],s[5]),control1:point(s[0],s[1]),control2:point(s[2],s[3]))
        default: p.closeSubpath()
        }
    }
    return p
}
