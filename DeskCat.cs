// DeskCat for Windows. Build using build-windows.ps1. Uses WPF and the Windows desktop framework.
using System;
using System.IO;
using System.Diagnostics;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using System.Globalization;
using Forms = System.Windows.Forms;
using Path = System.IO.Path;
[assembly: System.Reflection.AssemblyVersion("0.4.0.0")]
[assembly: System.Reflection.AssemblyProduct("DeskCat")]

namespace DeskCat {
sealed class Pet : FrameworkElement {
    [StructLayout(LayoutKind.Sequential)] struct InputInfo { public uint size, stamp; }
    [StructLayout(LayoutKind.Sequential)] struct Pos { public int x,y; }
    [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref InputInfo info);
    [DllImport("user32.dll")] static extern bool GetCursorPos(out Pos p);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int button);
    static readonly string[] names={"黑猫 · 芝麻","英短蓝白 · 糯米","橘白虎斑 · 饭团","三花 · 桃酥","布偶 · 泡芙","奶牛 · 豆花","暹罗 · 摩卡","白猫 · 雪饼","我家小猫"};
    static readonly int[] furs={0x393745,0xdedede,0xffbf78,0xf5b575,0xbba598,0x3b3941,0xf8e6d4,0xfffdf8,0xc2b29e};
    static readonly int[] irises={0xffed85,0xfffea0,0xffe684,0xcaefaf,0x9beaff,0xc9ffab,0x89d9ff,0x9ae7ff,0xffed85};
    static readonly string[] actions={"摸摸头","跳","搓手","神气","坏","木嘿嘿嘿","喂猫条","投放罐头"};
    static readonly double[] duration={1.95,1.7,2.25,2,2.1,2.1,4.35,4.95};
    const int black=0x0c0b0f, white=0xfffefd;
    readonly string userDir=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"DeskCat","Profile");
    readonly Stopwatch watch=Stopwatch.StartNew();
    readonly DispatcherTimer timer=new DispatcherTimer{Interval=TimeSpan.FromMilliseconds(33)};
    readonly Random rng=new Random();
    readonly Window host;
    Forms.NotifyIcon tray;
    int cat=0, act=-1, side=0, zoom=1;
    bool quiet=false, paused=false, floating=true, deskAlways=false, pressed, through;
    bool lowMotion {get{return !SystemParameters.ClientAreaAnimation;}}
    double now, start, last=0, tapped=-10, moved=-10, click=-10, emitted=-10, gx,gy, next=22, idleRender;
    double age {get{return now-start;}}
    bool eating {get{return act==6||act==7;}}
    uint stamp;
    Pos old;
    static readonly int[] colors={0xff9c80,0xfeda62,0x9bd6ff,0xfffced,0x90e1cd,0xffafcb};
    class Particle {public double t,s,phase,lane; public char ch; public int color;}
    readonly List<Particle> letters=new List<Particle>();
    BitmapSource custom;
    int customChin=white;
    DrawingContext g;
    public Pet(Window window,bool testing){
        host=window; Width=400; Height=330; AllowDrop=true;
        if(testing)return;
        Restore();
        SizePet();
        host.Content=new Viewbox{Child=this};
        host.Loaded+=delegate{Place();};
        MouseLeftButtonDown+=(s,e)=>{ if(e.ClickCount>=2)Play(0);else if(e.LeftButton==MouseButtonState.Pressed)host.DragMove();};
        MouseRightButtonUp+=delegate{Menu();};
        DragOver+=(s,e)=>{e.Effects=e.Data.GetDataPresent(DataFormats.FileDrop)?DragDropEffects.Copy:DragDropEffects.None;e.Handled=true;};
        Drop+=(s,e)=>{var files=e.Data.GetData(DataFormats.FileDrop) as string[];if(files!=null&&files.Length>0)Import(files[0]);};
        tray=new Forms.NotifyIcon{Icon=System.Drawing.Icon.ExtractAssociatedIcon(System.Reflection.Assembly.GetExecutingAssembly().Location),Text="同桌猫 · DeskCat",Visible=true};
        tray.MouseClick+=delegate{Dispatcher.BeginInvoke(new Action(Menu));};
        host.Closed+=delegate{timer.Stop();tray.Visible=false;tray.Dispose();};
        ResetInput();timer.Tick+=Tick;timer.Start();
    }
    void SizePet(){host.Width=new double[]{160,236,320}[zoom];host.Height=host.Width*.825;}
    void Place(){var r=SystemParameters.WorkArea;host.Left=r.Right-host.Width-10;host.Top=r.Bottom-host.Height-8;}
    void ResetInput(){
        var info=new InputInfo{size=8};GetLastInputInfo(ref info);stamp=info.stamp;GetCursorPos(out old);
    }
    void Play(int a){
        if(!host.IsVisible)host.Show();now=watch.Elapsed.TotalSeconds;start=last=now;act=a;next=now+24;
        letters.Clear();tapped=moved=click=-10;gx=gy=0;InvalidateVisual();
    }
    void Tick(object sender,EventArgs args){
        if(!host.IsVisible)return;
        now=watch.Elapsed.TotalSeconds;
        if(act>=0&&age>=duration[act])act=-1;
        if(!paused){
            var info=new InputInfo{size=8};Pos p;
            // Only the last input timestamp, pointer position and two mouse buttons.
            // No key identities, keyboard hooks or text ever enter the application.
            if(GetLastInputInfo(ref info)&&GetCursorPos(out p)){
                bool down=GetAsyncKeyState(1)<0||GetAsyncKeyState(2)<0;
                bool pointer=p.x!=old.x||p.y!=old.y||down!=pressed;
                if(!eating && (pointer||info.stamp!=stamp)){
                    last=now;next=now+22;
                    if(pointer){
                        if(act<0){
                            var r=Forms.Screen.FromPoint(new System.Drawing.Point(p.x,p.y)).Bounds;
                            gx=2.0*(p.x-r.Left)/Math.Max(1,r.Width)-1;gy=2.0*(p.y-r.Top)/Math.Max(1,r.Height)-1;
                            moved=now;if(down&&!pressed)click=now;
                        }
                    }else{
                        act=-1;Tapped();
                    }
                }
                stamp=info.stamp;old=p;pressed=down;
            }
        }
        if(!quiet&&!lowMotion&&now>=next&&act<0)Play(1+rng.Next(5));
        letters.RemoveAll(v=>now-v.t>1.42);
        if(act<0&&now-last>3.3&&now-idleRender<.095)return;
        idleRender=now;InvalidateVisual();
    }
    void Tapped(){
        tapped=now;side=1-side;
        if(floating&&!lowMotion&&now-emitted>.16){
            emitted=now;
            for(int i=0;i<2;i++){
                letters.Add(new Particle{t=now+.045*i,s=i==0?-1:1,phase=rng.NextDouble()*6.28,lane=((int)(now*5)%2)*27,ch=(char)(65+rng.Next(26)),color=colors[rng.Next(colors.Length)]});
            }
            while(letters.Count>18)letters.RemoveAt(0);
        }
    }
    void Save(){
        try{Directory.CreateDirectory(userDir);
            File.WriteAllLines(Path.Combine(userDir,"settings.txt"),new string[]{cat.ToString(),floating?"1":"0",quiet?"1":"0",deskAlways?"1":"0",zoom.ToString()});
        }catch(IOException){}catch(UnauthorizedAccessException){}
    }
    void Restore(){
        try{
            string photo=Path.Combine(userDir,"coat.png");
            if(File.Exists(photo))SetCustom(ReadBitmap(photo));
            string file=Path.Combine(userDir,"settings.txt");
            if(!File.Exists(file))return;
            var data=File.ReadAllLines(file);int n;
            if(data.Length>=5){
                if(int.TryParse(data[0],out n)&&n>=0&&n<(custom==null?8:9))cat=n;
                floating=data[1]=="1";quiet=data[2]=="1";deskAlways=data[3]=="1";
                if(int.TryParse(data[4],out n)&&n>=0&&n<=2)zoom=n;
            }
        }catch(Exception){cat=0;}
    }
    static MenuItem Item(string title,Action action,bool check=false){
        var item=new MenuItem{Header=title,IsChecked=check};item.Click+=delegate{action();};return item;
    }
    void Menu(){
        var m=new ContextMenu{Placement=System.Windows.Controls.Primitives.PlacementMode.MousePoint};
        m.Items.Add(Item("喂猫条",()=>Play(6)));m.Items.Add(Item("投放罐头",()=>Play(7)));m.Items.Add(new Separator());
        m.Items.Add(Item("用照片生成我家猫…",()=>{var f=new Microsoft.Win32.OpenFileDialog{Filter="猫咪正脸照片|*.png;*.jpg;*.jpeg;*.bmp"};if(f.ShowDialog()==true)Import(f.FileName);}));
        m.Items.Add(Item("导出透明 PNG…",Export));
        if(custom!=null)m.Items.Add(Item("删除自定义猫…",()=>{
            if(MessageBox.Show("只移除保存的卡通花纹，保留原始照片。","删除自定义猫",MessageBoxButton.OKCancel)==MessageBoxResult.OK){
                try{File.Delete(Path.Combine(userDir,"coat.png"));custom=null;if(cat==8)cat=0;Save();}catch(Exception e){MessageBox.Show(e.Message);}
            }
        }));
        var cats=new MenuItem{Header="换一只猫"};
        for(int i=0;i<(custom!=null?9:8);i++){int k=i;cats.Items.Add(Item(names[k],()=>{cat=k;Save();Play(0);},k==cat));}m.Items.Add(cats);
        var tricks=new MenuItem{Header="表情动作"};
        for(int i=0;i<6;i++){int k=i;tricks.Items.Add(Item(actions[i],()=>Play(k)));}m.Items.Add(tricks);
        m.Items.Add(new Separator());
        m.Items.Add(Item("打字飘字",()=>{floating=!floating;letters.Clear();Save();},floating));
        m.Items.Add(Item("常驻键盘",()=>{deskAlways=!deskAlways;Save();},deskAlways));
        m.Items.Add(Item("空闲时表演",()=>{quiet=!quiet;Save();},!quiet));
        m.Items.Add(Item(paused?"恢复键鼠跟随":"暂停键鼠跟随",()=>{paused=!paused;ResetInput();}));
        m.Items.Add(Item("鼠标穿透",()=>{through=!through;host.IsHitTestVisible=!through;SetThrough(host,through);},through));
        var sizes=new MenuItem{Header="大小"};
        for(int i=0;i<3;i++){int k=i;sizes.Items.Add(Item(new string[]{"小号","中号","大号"}[i],()=>{zoom=k;SizePet();Place();Save();},k==zoom));}m.Items.Add(sizes);
        m.Items.Add(Item("回到右下角",()=>{host.Show();Place();}));
        m.Items.Add(Item(host.IsVisible?"隐藏小猫":"显示小猫",()=>{if(host.IsVisible)host.Hide();else{ResetInput();host.Show();}}));
        m.Items.Add(Item("退出同桌猫",()=>host.Close()));
        m.IsOpen=true;
    }
    [DllImport("user32.dll",EntryPoint="GetWindowLongW")] static extern int GetStyle(IntPtr hwnd,int index);
    [DllImport("user32.dll",EntryPoint="SetWindowLongW")] static extern int SetStyle(IntPtr hwnd,int index,int value);
    static void SetThrough(Window w,bool value){
        var h=new WindowInteropHelper(w).Handle;int style=GetStyle(h,-20);SetStyle(h,-20,value?(style|32):(style&~32));
    }
    static BitmapSource ReadBitmap(string path){
        using(var f=File.OpenRead(path)){
            var b=new BitmapImage();b.BeginInit();b.CacheOption=BitmapCacheOption.OnLoad;b.StreamSource=f;
            b.DecodePixelWidth=240;b.EndInit();b.Freeze();return b;
        }
    }
    static void WritePNG(string path,BitmapSource b){
        var enc=new PngBitmapEncoder();enc.Frames.Add(BitmapFrame.Create(b));using(var f=File.Create(path)){enc.Save(f);}
    }
    // Convert only a centred face crop to a low-resolution, 5-colour coat.
    static BitmapSource Coat(BitmapSource source){
        var img=new FormatConvertedBitmap(source,PixelFormats.Bgra32,null,0);
        int w=img.PixelWidth,h=img.PixelHeight,N=40,H=28;
        if(w<2||h<2||h>4000)throw new ArgumentException("请使用清晰的正脸照片。");
        byte[] src=new byte[w*h*4],dst=new byte[N*H*4];img.CopyPixels(src,w*4,0);
        int[,] samples=new int[N*H,3];double span=Math.Min(w*.89,h*1.32);
        for(int i=0;i<N*H;i++){
            int x=(int)(w*.5+((i%N+.5)/N-.5)*span),y=(int)(h*.5+((i/N+.5)/H-.5)*span*.70);
            int count=0;
            for(int v=Math.Max(0,y-2);v<=Math.Min(h-1,y+2);v++)for(int u=Math.Max(0,x-2);u<=Math.Min(w-1,x+2);u++){
                count++;for(int c=0;c<3;c++)samples[i,c]+=src[(v*w+u)*4+c];
            }
            for(int c=0;c<3;c++)samples[i,c]=samples[i,c]/Math.Max(1,count);
        }
        int[,] means=new int[5,3];for(int k=0;k<5;k++)for(int c=0;c<3;c++)means[k,c]=25+50*k;
        for(int t=0;t<8;t++){
            int[,] sums=new int[5,4];
            for(int i=0;i<N*H;i++){
                int best=0,min=int.MaxValue;
                for(int k=0;k<5;k++){
                    int d=0;for(int c=0;c<3;c++){int diff=samples[i,c]-means[k,c];d+=diff*diff;}
                    if(d<min){min=d;best=k;}
                }
                sums[best,3]++;for(int c=0;c<3;c++){
                    sums[best,c]+=samples[i,c];dst[i*4+c]=(byte)Math.Min(255,11+means[best,c]*95/100);
                }dst[i*4+3]=255;
            }
            for(int k=0;k<5;k++)if(sums[k,3]>0)for(int c=0;c<3;c++)means[k,c]=sums[k,c]/sums[k,3];
        }
        return BitmapSource.Create(N,H,96,96,PixelFormats.Bgra32,null,dst,N*4);
    }
    void SetCustom(BitmapSource coat){
        custom=new FormatConvertedBitmap(coat,PixelFormats.Bgra32,null,0);custom.Freeze();
        var px=new byte[4];custom.CopyPixels(new Int32Rect(custom.PixelWidth/2,custom.PixelHeight/6,1,1),px,4,0);
        furs[8]=px[2]*65536+px[1]*256+px[0];
        custom.CopyPixels(new Int32Rect(custom.PixelWidth/2,custom.PixelHeight*9/10,1,1),px,4,0);
        customChin=px[2]*65536+px[1]*256+px[0];
    }
    void Import(string path){
        try{
            if(custom!=null&&MessageBox.Show("将替换上次保存的照片花纹，是否继续？","我家小猫",MessageBoxButton.OKCancel)!=MessageBoxResult.OK)return;
            var pattern=Coat(ReadBitmap(path));Directory.CreateDirectory(userDir);
            WritePNG(Path.Combine(userDir,"coat.png"),pattern);SetCustom(pattern);cat=8;Save();Play(2);
        }catch(Exception e){MessageBox.Show("无法读取图片，请选一张正脸居中的 JPG 或 PNG。\n"+e.Message);}
    }
    void Export(){
        var d=new Microsoft.Win32.SaveFileDialog{FileName=names[cat]+".png",Filter="透明 PNG|*.png"};
        if(d.ShowDialog()!=true)return;
        try{var sample=new Pet(null,true);sample.cat=cat;sample.custom=custom;sample.customChin=customChin;WritePNG(d.FileName,sample.Frame());}
        catch(Exception e){MessageBox.Show(e.Message);}
    }
    BitmapSource Frame(){
        var v=new DrawingVisual();
        using(var dc=v.RenderOpen()){dc.PushTransform(new TranslateTransform(-18,-2));Draw(dc);dc.Pop();}
        var b=new RenderTargetBitmap(1024,1024,288,288,PixelFormats.Pbgra32);b.Render(v);return b;
    }

    static double Ease(double x){x=Math.Min(1,Math.Max(0,x));return x*x*(3-2*x);}
    static readonly Dictionary<int,Brush> brushes=new Dictionary<int,Brush>();
    static readonly Dictionary<string,Geometry> paths=new Dictionary<string,Geometry>();
    static Brush B(int c){
        if(c<0)return null;Brush b;if(brushes.TryGetValue(c,out b))return b;
        b=new SolidColorBrush(Color.FromRgb((byte)(c>>16),(byte)(c>>8),(byte)c));b.Freeze();brushes[c]=b;return b;
    }
    static Pen P(double w,int c=black){if(w<=0)return null;var p=new Pen(B(c),w){StartLineCap=PenLineCap.Round,EndLineCap=PenLineCap.Round,LineJoin=PenLineJoin.Round};p.Freeze();return p;}
    static Geometry G(string d){Geometry z;if(!paths.TryGetValue(d,out z)){z=Geometry.Parse(d);z.Freeze();paths[d]=z;}return z;}
    void Shape(string d,int c,double w=0,int edge=black){g.DrawGeometry(B(c),P(w,edge),G(d));}
    void Oval(double x,double y,double a,double b,int c,double w=0){g.DrawEllipse(B(c),P(w),new Point(x,y),a,b);}
    void Box(double x,double y,double w,double h,double r,int c,double stroke=0){g.DrawRoundedRectangle(B(c),P(stroke),new Rect(x,y,w,h),r,r);}
    void Move(double x,double y,double deg=0,double sx=1,double sy=1){
        var mat=Matrix.Identity;mat.Scale(sx,sy);mat.Rotate(deg);mat.Translate(x,y);g.PushTransform(new MatrixTransform(mat));
    }
    void Pop(){g.Pop();}
    void Star(double x,double y,double s){if(s<=0)return;Move(x,y,0,s,s);Shape("M 0,-1 Q .08,-.1 .76,0 Q .08,.1 0,1 Q -.08,.1 -.76,0 Q -.08,-.1 0,-1Z",0xffd455);Pop();}
    int fur{get{return furs[cat];}}
    int chin{get{return cat==0||cat==7?fur:cat==8?customChin:white;}}
    bool happy{get{return eating&&age>(act==6?.84:1.42)&&(age>duration[act]-.95||Math.Sin(age*6.3)>.04);}}
    bool evil{get{return act==4||act==5;}}
    bool asleep{get{return act<0&&now-last>7;}}
    void Eye(int s,bool desk){
        Move(s*45+gx*5,gy*5,evil?-s*15:0);
        if(happy||act==3||asleep||(!lowMotion&&now%4.5>4.33)){
            string arc=happy?"M-28,7 Q0,-23 28,7":"M-35,-9 C-35,34 35,35 35,-9";
            if(fur<0x676767)Shape(arc,-1,9,white);Shape(arc,-1,5.5);Pop();return;
        }
        var eye=evil?G("M-38,-11 Q-39,-15 -32,-15 L32,-15 Q40,-15 39,-8 C37,29 -39,32 -38,-11 Z"):(Geometry)new EllipseGeometry(new Point(),38,38);
        g.DrawGeometry(B(cat==7&&s==1?0xffdf86:irises[cat]),P(4.6),eye);g.PushClip(eye);
        double x=evil?-6*s:gx*4,y=evil?-11:gy*5-(desk?4:1);
        Oval(x,y,desk?33:31,desk?33:31,0x070707);
        if(evil)Oval(0,-8,5,4,white);
        else if(desk||eating||act==1||act==2){Oval(x,y-13,19,17,white);Oval(x+6,y+10,4.5,4.5,white);}
        Pop();Pop();
    }
    void Head(bool desk){
        foreach(int s in new int[]{-1,1}){
            Move(0,0,0,s,1);
            Shape(evil?"M44,-61 C80,-60 114,-86 94,-37 L70,-20Z":"M25,-53 C25,-86 46,-113 74,-48 L76,-32Z",cat==3&&s<0?0x484250:cat==6?0x634c48:fur,4.4);
            if(!evil)Shape("M36,-58 Q44,-92 63,-50Z",0xffc8d5);
            Pop();
        }
        var face=G("M0,-66 C70,-66 100,-26 100,12 C100,48 69,69 0,69 C-69,69 -100,48 -100,12 C-100,-26 -70,-66 0,-66Z");
        g.DrawGeometry(B(fur),null,face);g.PushClip(face);
        if(cat==1||cat==2)Shape("M-110,14 Q0,20 110,14 V82 H-110Z",white);
        if(cat==2)Shape("M-15,-71 Q0,-5 15,-71Z M-48,-68 Q-24,-15 -25,-68Z M48,-68 Q24,-15 25,-68Z M-102,-15 L-72,0 -104,7Z M102,-15 L72,0 104,7Z",0xe58a42);
        if(cat==3){Oval(0,31,106,70,white);Oval(-62,-24,49,47,0x484250);Oval(63,-29,45,43,fur);}
        if(cat==4||cat==5)Shape("M-111,24 C-50,40 -28,25 -14,-6 Q0,-70 14,-6 C28,25 50,40 111,24 V86 H-111Z",white);
        if(cat==6)Oval(0,3,86,49,0x927264);
        if(cat==8&&custom!=null)g.DrawImage(custom,new Rect(-101,-68,202,138));
        foreach(int s in new int[]{-1,1}){
            var blush=new RadialGradientBrush(Color.FromArgb(94,255,165,185),Colors.Transparent);
            g.DrawEllipse(blush,null,new Point(s*68,35),31,20);
        }
        Pop();Shape("M-30,-63 Q0,-69 30,-63 M-76,-43 C-111,-4 -111,48 -50,63 M76,-43 C111,-4 111,48 50,63",-1,4.4);
        Eye(-1,desk);Eye(1,desk);
        if(act==5||eating){
            if(eating&&age>(act==6?.7:1.45)&&age<duration[act]-.9)Oval(0,45,6,4+8*Math.Abs(Math.Sin(age*7)),0xff869a,2.5);
            Shape("M-12,41 Q-8,50 0,41 Q8,50 12,41",-1,3.4,chin<0x676767?white:black);
        }
    }
    void Paw(double x,double y){
        Oval(x,y,17.6,15.4,chin,3.8);Move(x,y);Shape("M-6,14 L-6,9 M6,14 L6,9",-1,2.3,chin<0x505050?0xa5a0b1:black);Pop();
    }
    void Desk(){
        Shape("M115,228 H224 Q230,228 231,235 L239,261 Q241,272 230,272 H108 Q96,272 99,259 L108,234 Q109,228 115,228Z",0x526786,3.6);
        for(int r=0;r<4;r++)for(int i=0;i<11;i++){
            if(r==3&&i>=3&&i<8)continue;
            double x=112-r*2.45,step=(338-2*x)/11;
            Box(x+i*step,231+r*8.2,(r==3&&i==2?6:1)*step-1.4,6.2,1.7,(r==3&&i==2)||(r==0&&i==0)||(r==2&&i==10)?0xff9270:i==0||i==10||r==3?0xc5d2e2:white);
        }
        double mx=261+gx*4,my=248+gy*4,reach=Ease((moved-tapped)*17+0.1)*Ease((moved+.86-now)*8);
        Box(mx-14.5,my-22,29,44,14,white,3.6);Box(mx-2.6,my-7,5.2,11,2,now-click<.18?0xff9270:0xc9cbce,1.8);
        double tap=Ease((.18-now+tapped)*8);
        Paw(144,222+(side==0?11*tap:0));Paw(207+(mx-207)*reach,222+(side==1?11*tap:0)+(my-246+(now-click<.15?4:0))*reach);
    }
    void Snack(){
        double end=duration[act]-age;
        g.PushOpacity(Ease(end*4));
        if(act==6){
            double slide=1-Ease(age/.64)*Ease((end-.17)/.65);
            Move(211+154*slide,207+64*slide+3*Math.Sin(age*10),29+slide*21);
            Box(-18,-5,36,10,5,0xffb482,2.6);Box(1,-15,118,30,5,0xff7054,3.6);Box(14,-13,10,26,2,0xffd48e);Box(88,-13,11,26,1,0xffd48e);
            Shape("M39,0 Q48,-16 68,-1 L77,-9 V9 L68,1 Q48,16 39,0Z",white);Oval(47,0,2,2,black);
            Oval(110,8,14,12,0xffe0bc,3);Pop();
        }else{
            double x=331-137*Ease((age-.75)/.65);
            double y=-35+276*Math.Pow(Math.Min(1,age/.5),2)-20*Math.Sin(Math.PI*Math.Min(1,Math.Max(0,(age-.5)/.3)))-18*Ease((age-1.38)*5)*Ease((end-.8)*5);
            Move(x,y);Box(-43,0,86,49,10,0x79d6cb,4);Oval(0,0,43,12,0xd1dbe7,3);
            if(age>.81){Oval(0,0,37,8,0x765b51);if(end>1)Oval(0,1,34,10*Ease((end-1)/2.3),0xff9856);}
            else Oval(-9,0,9,4,0xc9d3d9,2);
            Shape("M-19,28 Q-9,10 11,27 L22,19 V37 L11,29 Q-9,46 -19,28Z",0xfff8d3);Oval(-10,27,2,2,black);
            if(age>1.17){Paw(-44,28);Paw(44,28);}Pop();
        }
        for(int i=0;i<6;i++){
            double t=(age-i*.48-.55)/1.25;if(t<=0||t>=1)continue;
            double a=.82*Math.Sin(t*Math.PI);Move(194+(i%2==0?-1:1)*(131+16*Math.Sin(t*6)),185-t*135,12,a,a);
            Shape("M0,15 C-40,-10 -11,-23 0,-10 C11,-23 40,-10 0,15Z",0xff7286,2.5);Pop();
        }Pop();
    }
    protected override void OnRender(DrawingContext dc){Draw(dc);}
    void Draw(DrawingContext dc){
        g=dc;Move(0,6);
        foreach(var v in letters){
            double t=(now-v.t)/1.42;if(t<=0||t>=1)continue;
            double x=194+v.s*(70+Ease(t*6)*(61+v.lane)+7*Math.Sin(v.phase+t*6));
            Move(x,236-212*t,15*Math.Sin(v.phase+t*6));g.PushOpacity(Ease(t*10)*Ease((1-t)*4));
            var glyph=new FormattedText(v.ch.ToString(),CultureInfo.InvariantCulture,FlowDirection.LeftToRight,new Typeface("Arial Black"),29,B(v.color),1.0);
            var outline=glyph.BuildGeometry(new Point(-11,-18));g.DrawGeometry(null,P(5,white),outline);g.DrawGeometry(B(v.color),P(1.8),outline);Pop();Pop();
        }
        bool desk=act<0&&(deskAlways||now-Math.Max(moved,tapped)<2.8);
        double jump=act==1?Math.Max(0,Math.Sin(age*Math.PI/.425))*48:0;
        if(!desk){g.PushOpacity(.15);Oval(194,294,59,8,black);Pop();}
        Move(194,desk?160:151-jump,act==1?-jump*.26:0,1.08,1.08);
        if(!desk){
            Shape("M-43,115 Q-75,130 -82,108",-1,21);Shape("M-43,115 Q-75,130 -82,108",-1,13,fur);
            Box(-55,32,110,98,33,chin,4.4);Oval(-20,122,14,11,chin,3.7);Oval(20,122,14,11,chin,3.7);
        }
        double bob=lowMotion?0:Math.Sin(now*2.7)*2;
        if(asleep)bob+=10;
        if(act==0)bob+=7+5*Math.Sin(age*11);
        if(act==7)bob+=16*Ease((age-1.4)*4)*Ease((3.97-age)*4);
        if(eating)bob+=Math.Abs(Math.Sin(age*7))*4;
        if(act==5)bob+=Math.Sin(age*25)*3;
        Move(gx*6,bob,(act==2?-10:act==3?-12:gx*2)+(asleep?9:0));Head(desk);Pop();
        if(act==2){Paw(-10,83+7*Math.Sin(age*19));Paw(11,83-7*Math.Sin(age*19));}
        if(act==1){Paw(-57,72);Paw(57,72);}
        Pop();
        if(desk)Desk();
        if(eating)Snack();
        if(act==0){Move(190,69+6*Math.Sin(age*11));Shape("M-88,-59 L-32,-16 C-6,-21 24,-14 20,9 C16,28 -23,28 -31,9 L-99,-24Z",0xeab772,4.4);Pop();}
        if(act>=2&&act<=5){Star(335,95,20+7*Math.Sin(age*12));Star(57,194,14+5*Math.Sin(age*11));}
        if(asleep){Move(320,88+13*Math.Sin(now));Shape("M-9,-9 L9,-9 -9,9 9,9",-1,5);Pop();}
        Pop();
    }
    public static void Test(){
        var p=new Pet(null,true);
        if(p.cat!=0||names[0]!="黑猫 · 芝麻")throw new Exception("default");
        var png=p.Frame();p.SetCustom(Coat(png));
        for(int i=0;i<9;i++){
            p.cat=i;for(int a=-1;a<8;a++){p.act=a;p.now=1.7;p.Frame();}
        }
        p.act=-1;p.Tapped();p.now+=.12;p.Frame();p.moved=p.now+.3;p.Frame();
    }
}
static class Program {
    [STAThread] static int Main(string[] args){
        if(args.Length>0&&args[0]=="--self-test"){
            try{Pet.Test();return 0;}catch(Exception e){File.WriteAllText("DeskCat-test-error.txt",e.ToString());return 1;}
        }
        bool first;
        using(var mutex=new System.Threading.Mutex(true,@"Local\DeskCat_Startupilot_Single",out first)){
            if(!first)return 0;
            var app=new Application{ShutdownMode=ShutdownMode.OnMainWindowClose};
            var w=new Window{Title="同桌猫",WindowStyle=WindowStyle.None,ResizeMode=ResizeMode.NoResize,AllowsTransparency=true,Background=Brushes.Transparent,ShowInTaskbar=false,ShowActivated=false,Topmost=true};
            new Pet(w,false);return app.Run(w);
        }
    }
}
}

