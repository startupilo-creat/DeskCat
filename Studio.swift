import SwiftUI
import AppKit
import UniformTypeIdentifiers

@MainActor
func alertCat(_ text:String) {
    let alert=NSAlert();alert.messageText="同桌猫";alert.informativeText=text
    alert.addButton(withTitle:"知道了");alert.runModal()
}
@MainActor
func exportCat(_ look:Look) {
    let save=NSSavePanel()
    save.allowedContentTypes=[.png];save.canCreateDirectories=true
    save.nameFieldStringValue=look.name.replacingOccurrences(of:"/",with:"-")+".png"
    NSApp.activate(ignoringOtherApps:true)
    if save.runModal() == .OK,let url=save.url {
        do {try saveSticker(look,url:url)}catch{alertCat(error.localizedDescription)}
    }
}
private struct PhotoGrid:View {
    let photo:Photo
    @Binding var marks:Marks
    var changed:()->Void
    var body:some View {
        GeometryReader { geo in
            let scale=min(geo.size.width/F(photo.w),geo.size.height/F(photo.h))
            let w=F(photo.w)*scale,h=F(photo.h)*scale
            ZStack(alignment:.topLeading) {
                Image(decorative:photo.image,scale:1).resizable().frame(width:w,height:h)
                ForEach(0..<3,id:\.self){ i in
                    let p=marks[i]
                    ZStack {
                        Circle().stroke(.black.opacity(0.65),lineWidth:4).frame(width:18,height:18)
                        Circle().stroke(.white,lineWidth:2.4).frame(width:18,height:18)
                        Circle().fill(.white).frame(width:3,height:3)
                        Text(String(i+1)).font(.system(size:12,weight:.bold,design:.rounded))
                            .foregroundColor(.white).frame(width:19,height:19)
                            .background(Color(red:0.83,green:0.29,blue:0.11),in:Circle()).offset(y:p.y<0.2 ? 22:-22)
                    }
                    .frame(width:38,height:48).contentShape(Rectangle())
                    .position(x:w*p.x,y:h*p.y)
                    .gesture(DragGesture(minimumDistance:0,coordinateSpace:.named("photo"))
                        .onChanged{ t in
                            marks[i]=CGPoint(x:unit(t.location.x/w),y:unit(t.location.y/h))
                        }.onEnded{_ in changed()})
                    .accessibilityLabel(["画面左眼","画面右眼","鼻尖"][i])
                }
            }.frame(width:w,height:h).coordinateSpace(name:"photo")
                .frame(width:geo.size.width,height:geo.size.height)
        }
    }
}
private struct ColorDot: View {
    var title:String
    @Binding var code:Int
    var body:some View {
        ColorPicker(title,selection:Binding(get:{Color(cgColor:rgba(code))},set:{ color in
            if let ac=NSColor(color).usingColorSpace(.sRGB){
                code=RGB(ac.redComponent*255,ac.greenComponent*255,ac.blueComponent*255).value
            }
        }),supportsOpacity:false).fixedSize()
    }
}

struct Studio:View {
    let file:URL
    let onSave:(Look)->Void
    let onCancel:()->Void
    @LocalState private var photo:Photo?
    @LocalState private var marks=Marks()
    @LocalState private var base:Look?
    @LocalState private var result:Look?
    @LocalState private var name="我家小猫"
    @LocalState private var hint="正在本机分析照片…"
    @LocalState private var error=""
    @LocalState private var pose=0
    @LocalState private var token=UUID()
    
    @LocalState private var processing=true
    @LocalState private var resetToken=UUID()
    private var current:Look? {
        guard var l=result else{return nil}
        let s=String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(24))
        l.name=s.isEmpty ? "我家小猫":s
        return l
    }
    func load(_ url:URL) {
        let key=UUID();resetToken=key;token=key
        processing=true;photo=nil;result=nil;base=nil;error="";hint="正在本机分析照片…"
        DispatchQueue.global(qos:.userInitiated).async {
            let read=Result { ()throws -> (Photo,Marks?) in
                let src=try Photo(url:url)
                return (src,src.detected() ?? src.estimatedMarks())
            }
            DispatchQueue.main.async {
                guard key==resetToken else{return}
                switch read {
                case .failure(let e): processing=false;error=e.localizedDescription
                case .success(let pair):
                    photo=pair.0
                    let original=pair.1 ?? Marks()
                    marks=original
                    hint=pair.1 == nil ? "请把 1 和 2 拖到画面左、右眼中心，3 拖到鼻尖。":"已估计双眼和鼻尖。拖动 1、2 对准双眼，3 对准鼻尖。"
                    render(pair.0,original)
                }
            }
        }
    }
    func render(_ p:Photo,_ positions:Marks) {
        let id=UUID();token=id;processing=true;error=""
        DispatchQueue.global(qos:.userInitiated).async {
            let job=Result{try p.portrait(positions)}
            DispatchQueue.main.async {
                guard id==token else{return}
                processing=false
                switch job {
                case .success(let cat):
                    base=cat;result=cat
                case .failure(let e):
                    error=e.localizedDescription;result=nil
                }
            }
        }
    }
    func pick(){
        let panel=NSOpenPanel()
        panel.allowedContentTypes=[.image];panel.canChooseDirectories=false
        if panel.runModal() == .OK, let url=panel.url {load(url)}
    }
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack {
                Text("把我家猫带到桌面").font(.system(size:22,weight:.semibold))
                Spacer()
                Button("换张照片…"){pick()}
            }
            HStack(spacing:16) {
                ZStack {
                    Color.primary.opacity(0.055)
                    if let p=photo {
                        PhotoGrid(photo:p,marks:$marks){render(p,marks)}
                    } else if processing {ProgressView()}
                    else {Button("选择照片"){pick()}}
                }
                .frame(width:342,height:266).clipShape(RoundedRectangle(cornerRadius:14))
                ZStack {
                    Color(red:0.99,green:0.96,blue:0.91)
                    if let cat=current {
                        StudioPet(cat:cat,pose:pose).padding(4)
                    }
                    if processing {ProgressView().controlSize(.small)}
                }.frame(width:342,height:266).clipShape(RoundedRectangle(cornerRadius:14))
            }
            HStack {
                Text(error.isEmpty ? hint:error).font(.system(size:12))
                    .foregroundColor(error.isEmpty ? Color.secondary:.red).frame(maxWidth:415,alignment:.leading)
                Spacer()
                Picker("预览",selection:$pose) {
                    Text("坐好").tag(0);Text("搓手").tag(1);Text("坏笑").tag(2)
                }.labelsHidden().pickerStyle(.segmented).frame(width:195)
            }
            Divider()
            if let cat=Binding($result) {
                HStack(spacing:20){
                    TextField("名字",text:$name).textFieldStyle(.roundedBorder).frame(width:160)
                    Picker("花纹",selection:cat.pattern) {
                        ForEach([Pattern.photo,.hood,.tabby,.tuxedo,.solid,.calico,.points],id:\.rawValue) { p in
                            Text(p.name).tag(p)
                        }
                    }.frame(width:156)
                    Toggle("长毛",isOn:cat.fluffy)
                    Spacer()
                    Button("恢复取色"){result=base}
                }
                HStack(spacing:14){
                    ColorDot(title:"眼圈",code:Binding(get:{cat.wrappedValue.eyes},set:{v in
                        var x=cat.wrappedValue;x.eyes=v;x.otherEye=v;cat.wrappedValue=x
                    }))
                    ColorDot(title:"下巴",code:cat.chin)
                    if cat.wrappedValue.pattern == .photo {
                        Text("毛色")
                        ForEach(0..<cat.wrappedValue.colors.count,id:\.self) { k in
                            ColorDot(title:"",code:Binding(get:{
                                let p=cat.wrappedValue.colors
                                return p.indices.contains(k) ? p[k]:0
                            },set:{v in
                                var pet=cat.wrappedValue
                                if pet.colors.indices.contains(k) {
                                    if pet.colors[k]==pet.fur {pet.fur=v}
                                    pet.colors[k]=v;cat.wrappedValue=pet
                                }
                            })).labelsHidden()
                        }
                    }else{
                        ColorDot(title:"主色",code:cat.fur)
                        if [Pattern.tabby,.calico,.points].contains(cat.wrappedValue.pattern){
                            ColorDot(title:"花斑",code:cat.patch)
                        }
                    }
                    Spacer()
                }
            }else {
                Text("选择一张能看清双眼和鼻尖的小猫正脸照片。").foregroundColor(.secondary).frame(height:64)
            }
            Spacer(minLength:0)
            Divider()
            HStack {
                Label("本机处理，只保存卡通花色和名字",systemImage:"lock").foregroundColor(.secondary).font(.caption)
                Spacer()
                Button("取消"){onCancel()}.keyboardShortcut(.cancelAction)
                Button("导出 PNG…"){if let cat=current {exportCat(cat)}}.disabled(processing || current==nil)
                Button("保存并设为桌宠"){if let cat=current {onSave(cat)}}.keyboardShortcut(.defaultAction).disabled(processing || current==nil)
            }
        }.padding(24).frame(width:748,height:542)
        .onAppear{load(file)}
    }
}
struct StudioPet:View {
    let cat:Look
    let pose:Int
    var body:some View {
        if let rendered=sticker(cat,size:540,trick:pose==0 ? nil:pose==1 ? .rub:.giggle) {
            Image(decorative:rendered,scale:1).resizable().scaledToFit()
        }
    }
}

private typealias LocalState<Value> = SwiftUI.State<Value>
