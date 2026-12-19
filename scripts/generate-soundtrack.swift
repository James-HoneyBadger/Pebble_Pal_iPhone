import Foundation

enum Voice { case piano, harp, flute, bass, pad, brush }
struct Song {
    let filename: String, bpm: Double, key: Int
    let chords: [[Int]], melody: [[Int]], alternate: [[Int]], rhythm: [Double]
    let lead: Voice
}
let songs: [Song] = [
    Song(filename:"Willow-Morning",bpm:82,key:62,
         chords:[[0,4,7,11],[5,9,12,16],[2,5,9,12],[7,11,14,17],[9,12,16,19],[5,9,12,14],[2,5,9,12],[7,11,14,16]],
         melody:[[4,7,9,7],[5,4,2,0],[2,5,7,9],[11,9,7,4],[9,12,11,7],[5,7,9,5],[4,2,5,7],[9,7,4,2]],
         alternate:[[12,9,7,4],[9,7,5,2],[5,9,12,14],[11,14,12,9],[16,14,12,9],[12,9,7,5],[9,5,4,2],[7,4,2,0]],rhythm:[0.30,1.15,2.05,3.05],lead:.piano),
    Song(filename:"Tides-and-Treasures",bpm:91,key:65,
         chords:[[0,4,7,9],[2,5,9,12],[5,9,12,16],[7,10,14,17],[9,12,16,19],[4,7,11,14],[5,9,12,14],[7,11,14,17]],
         melody:[[7,9,12,9],[5,7,9,5],[4,7,9,12],[10,9,7,5],[9,12,14,16],[12,11,7,4],[9,5,7,9],[11,7,5,2]],
         alternate:[[12,14,16,12],[9,12,14,9],[16,14,12,9],[14,10,7,5],[16,19,16,12],[14,11,9,7],[12,9,5,7],[11,9,7,4]],rhythm:[0.48,1.24,2.52,3.25],lead:.harp),
    Song(filename:"Quiet-Constellations",bpm:68,key:60,
         chords:[[0,3,7,10],[-2,2,5,9],[3,7,10,14],[5,8,12,15],[-4,0,3,7],[3,7,10,14],[5,8,12,15],[-5,-1,2,5]],
         melody:[[7,10,12,10],[9,5,7,2],[10,14,12,7],[8,12,15,12],[7,3,0,3],[10,14,15,10],[12,8,5,8],[7,5,2,0]],
         alternate:[[15,12,10,7],[14,9,5,2],[19,17,14,10],[15,12,8,5],[12,10,7,3],[15,14,10,7],[17,15,12,8],[14,10,7,3]],rhythm:[0.15,1.35,2.20,3.15],lead:.flute)
]
let rate=32_000
let tau=2*Double.pi
func f(_ midi:Int)->Double { 440*pow(2,Double(midi-69)/12) }
func render(_ song:Song, to url:URL) throws {
    let bars=48, beat=60/song.bpm, duration=Double(bars*4)*beat+3.0
    let frames=Int(duration*Double(rate))
    var left=[Float](repeating:0,count:frames), right=left
    var seed:UInt64=0x7f8342
    func random()->Double { seed=seed &* 6364136223846793005 &+ 1;return Double((seed>>33)&0x7fffffff)/2147483647 }
    func note(_ start:Double,_ length:Double,_ midi:Int,_ velocity:Double,_ pan:Double,_ voice:Voice) {
        let begin=max(0,Int(start*Double(rate))), count=min(frames-begin,Int((length+0.38)*Double(rate)))
        if count<=0 { return }
        let pitch=f(midi), phase=tau*pitch/Double(rate), lg=sqrt((1-pan)*0.5)*velocity,rg=sqrt((1+pan)*0.5)*velocity
        var noise=0.0
        for i in 0..<count {
            let t=Double(i)/Double(rate), release=max(0,t-length)
            let attack:Double = voice == .pad ? 0.19 : voice == .flute ? 0.08 : 0.008
            let env=min(1,t/attack)*exp(-release*(voice == .pad ? 9:16))
            let x=Double(i)*phase
            let w:Double
            switch voice {
            case .piano:
                w = exp(-t*2.0)*(sin(x)+0.35*exp(-t*3)*sin(x*2.001)+0.16*exp(-t*5)*sin(x*3.004)+0.09*exp(-t*8)*sin(x*4.012))
            case .harp:
                w = exp(-t*3.2)*(sin(x)+0.38*sin(2.001*x)+0.12*exp(-t*4)*sin(3.005*x))
            case .flute:
                w = (sin(x+0.20*sin(t*tau*4.8))+0.17*sin(2*x)+0.06*sin(3*x))*(0.92+0.08*sin(t*tau*4.8))
            case .bass:
                w = (sin(x)+0.23*sin(2*x)+0.12*sin(3*x))*exp(-t*1.8)
            case .pad:
                w = 0.48*sin(x)+0.27*sin(x*1.0018)+0.20*sin(x*0.9982)+0.12*sin(2*x)
            case .brush:
                noise=0.46*noise+0.54*(random()*2-1)
                w=noise*exp(-t*22)
            }
            let val=env*w
            left[begin+i]+=Float(val*lg);right[begin+i]+=Float(val*rg)
        }
    }
    for bar in 0..<bars {
        let section=bar/8, phrase=bar%8
        let chord=song.chords[phrase]
        let time=Double(bar*4)*beat
        let fuller=(section>=1 && section<=4)
        let volume=section==0 || section==5 ? 0.72 : 1.0
        // Chord voicings change by section: sparse intro, lyrical A, contrasting B,
        // development with countermelody, reprise, and a quiet closing cadence.
        note(time,beat*3.7,song.key+chord[0]-24,0.11*volume,-0.12,.bass)
        if fuller {note(time+2.05*beat,beat*1.6,song.key+chord[0]-12,0.075,0.08,.bass)}
        for n in 0..<chord.count {
            let p = chord[n]+song.key-12
            if section==2 || section==3 {
                note(time+Double(n)*beat*0.46,beat*2.2,p,0.043*volume,Double(n-1)*0.23,.pad)
                note(time+Double(n)*beat*0.75,beat*0.85,p+12,0.055*volume,0.36,.harp)
            } else {
                note(time+Double(n)*beat*0.42,beat*1.7,p,0.075*volume,-0.25,.piano)
                if fuller {note(time+2.1*beat+Double(n)*beat*0.27,beat*0.75,p,0.045,0.32,.harp)}
            }
        }
        let phraseNotes=(section==2 || section==3) ? song.alternate[phrase] : song.melody[phrase]
        if section != 0 || phrase >= 4 {
            for n in 0..<4 {
                if section==5 && (n==1 || n==3) {continue}
                let start=song.rhythm[n]*beat
                let length=beat*(section==5 ? 1.3 : n==3 ? 0.82 : 0.70)
                note(time+start,length,song.key+phraseNotes[n]+(section==3 && n==2 ? 12:0),0.14*volume,0.12,song.lead)
                if section==3 && n%2==0 {
                    note(time+start+0.21*beat,beat*1.05,song.key+phraseNotes[n]-12,0.045,-0.46,.flute)
                }
            }
        }
        if fuller && song.lead != .flute {
            note(time+1.93*beat,0.17,50,0.046,-0.45,.brush)
            note(time+3.4*beat,0.13,50,0.032,0.43,.brush)
        }
    }
    // Room reflections and a soft stereo tail are part of the offline master.
    let d1=Int(0.087*Double(rate)),d2=Int(0.143*Double(rate)),d3=Int(0.229*Double(rate))
    for i in stride(from:frames-1,through:d3,by:-1) {
        left[i]+=0.12*right[i-d1]+0.065*left[i-d3]
        right[i]+=0.11*left[i-d2]+0.06*right[i-d3]
    }
    let peak=max(left.map{abs($0)}.max() ?? 1,right.map{abs($0)}.max() ?? 1)
    let gain:Float=0.84/max(peak,0.001)
    var data=Data()
    func tag(_ v:String){data.append(contentsOf:v.utf8)}
    func u16(_ v:UInt16){var x=v.littleEndian;withUnsafeBytes(of:&x){data.append(contentsOf:$0)}}
    func u32(_ v:UInt32){var x=v.littleEndian;withUnsafeBytes(of:&x){data.append(contentsOf:$0)}}
    tag("RIFF");u32(UInt32(36+frames*4));tag("WAVE");tag("fmt ");u32(16);u16(1);u16(2);u32(UInt32(rate));u32(UInt32(rate*4));u16(4);u16(16);tag("data");u32(UInt32(frames*4))
    data.reserveCapacity(44+frames*4)
    for i in 0..<frames {
        let time=Double(i)/Double(rate)
        let fade=Float(min(1,time/0.9,max(0,(duration-time)/2.7)))
        for a in [left[i],right[i]] {
            let sample=Int16(max(-32767,min(32767,Int(a*gain*fade*32767))))
            u16(UInt16(bitPattern:sample))
        }
    }
    try data.write(to:url,options:.atomic)
    print(song.filename,"duration",duration,"seconds, stereo",rate,"Hz")
}
let dir=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
for song in songs {try render(song,to:dir.appendingPathComponent(song.filename+".wav"))}
