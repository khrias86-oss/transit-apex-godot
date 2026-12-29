// Godot가 녹화한 AVI(MJPEG + PCM)를 맥 기본 기능만으로 MP4로 바꾼다. 검은 준비 구간은 잘라 낸다.
// 쓰는 법: avi2mp4 raw.avi log.txt out.mp4 [초당 비트 수]
import AVFoundation
import Foundation
import ImageIO

let args = CommandLine.arguments
let data = try Data(contentsOf: URL(fileURLWithPath: args[1]), options: .mappedIfSafe)
let log = (try? String(contentsOfFile: args[2], encoding: .utf8)) ?? ""
let bitrate = args.count > 4 ? Int(args[4])! : 9_000_000
let FPS = 30

func u32(_ i: Int) -> Int { Int(data[i]) | Int(data[i + 1]) << 8 | Int(data[i + 2]) << 16 | Int(data[i + 3]) << 24 }
func u16(_ i: Int) -> Int { Int(data[i]) | Int(data[i + 1]) << 8 }
func tag(_ i: Int) -> String { String(bytes: data[i..<i + 4], encoding: .ascii) ?? "" }

// 머리글에서 소리 형식을 읽고 movi를 찾는다
var pos = 12, rate = 44100, bits = 32, chans = 2, seenAudio = false
let limit = min(data.count, 20000)
var movi = 0
var i = 12
while i < limit - 8 {
    if tag(i) == "auds" { seenAudio = true }
    if tag(i) == "strf" && seenAudio && u32(i + 4) <= 64 { chans = u16(i + 10); rate = u32(i + 12); bits = u16(i + 22) }
    if tag(i) == "movi" { movi = i + 4; break }
    i += 1
}
var frames: [Range<Int>] = [], sounds: [Range<Int>] = []
pos = movi
while pos < data.count - 8 {
    let t = tag(pos)
    if t == "00db" || t == "00dc" || t == "01wb" {
        let n = u32(pos + 4)
        if pos + 8 + n > data.count { break }
        if t == "01wb" { sounds.append(pos + 8..<pos + 8 + n) } else { frames.append(pos + 8..<pos + 8 + n) }
        pos += 8 + n
    } else if t == "idx1" { break } else { pos += 1 }
}
print("그림 \(frames.count)장, 소리 \(sounds.count)토막, \(rate)Hz \(bits)비트 \(chans)채널")

// CUT a b: a부터 b까지는 버린다
var cuts: [(Int, Int)] = []
for line in log.split(separator: "\n") where line.hasPrefix("CUT ") {
    let p = line.split(separator: " ")
    if p.count == 3, let a = Int(p[1]), let b = Int(p[2]) { cuts.append((a, b)) }
}
var parts: [(Int, Int)] = []
for (k, c) in cuts.enumerated() { parts.append((c.1, k + 1 < cuts.count ? cuts[k + 1].0 : frames.count)) }
if parts.isEmpty { parts = [(0, frames.count)] }

func picture(_ r: Range<Int>) -> CGImage? {
    guard let src = CGImageSourceCreateWithData(data.subdata(in: r) as CFData, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(src, 0, nil)
}
let first = picture(frames[0])!
let W = first.width, H = first.height
let out = URL(fileURLWithPath: args[3])
try? FileManager.default.removeItem(at: out)
let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let vin = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: bitrate, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel]])
let ada = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: vin, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
let ain = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 192000])
writer.add(vin); writer.add(ain)
writer.startWriting(); writer.startSession(atSourceTime: .zero)

// 소리: 구간마다 모아 앞뒤 0.5초를 부드럽게
let per = rate / FPS
var pcm: [Int16] = []
for (a, b) in parts {
    let n = (b - a) * per
    for f in a..<b where f < sounds.count {
        let r = sounds[f], step = bits / 8 * chans
        for s in 0..<min(per, r.count / step) {
            let g = min(1.0, min(Double((f - a) * per + s), Double(n - (f - a) * per - s)) / Double(rate / 2))
            for c in 0..<2 {
                let o = r.lowerBound + s * step + min(c, chans - 1) * bits / 8
                let v = bits == 32 ? Double(Int32(truncatingIfNeeded: u32(o)) >> 16) : Double(Int16(truncatingIfNeeded: u16(o)))
                pcm.append(Int16(max(-32767, min(32767, v * g))))
            }
        }
    }
}
var asbd = AudioStreamBasicDescription(mSampleRate: Double(rate), mFormatID: kAudioFormatLinearPCM, mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 16, mReserved: 0)
var fmt: CMAudioFormatDescription?
CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &fmt)
let group = DispatchGroup()
group.enter()
var at = 0
let total = pcm.count / 2
ain.requestMediaDataWhenReady(on: DispatchQueue(label: "a")) {
    while ain.isReadyForMoreMediaData {
        if at >= total { ain.markAsFinished(); group.leave(); return }
        let n = min(4096, total - at)
        var block: CMBlockBuffer?
        CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: n * 4, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: n * 4, flags: 0, blockBufferOut: &block)
        pcm.withUnsafeBufferPointer { p in _ = CMBlockBufferReplaceDataBytes(with: p.baseAddress! + at * 2, blockBuffer: block!, offsetIntoDestination: 0, dataLength: n * 4) }
        var sb: CMSampleBuffer?
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block!, formatDescription: fmt!, sampleCount: n, presentationTimeStamp: CMTime(value: CMTimeValue(at), timescale: CMTimeScale(rate)), packetDescriptions: nil, sampleBufferOut: &sb)
        ain.append(sb!)
        at += n
    }
}
group.enter()
let order = parts.flatMap { Array($0.0..<min($0.1, frames.count)) }
var k = 0
vin.requestMediaDataWhenReady(on: DispatchQueue(label: "v")) {
    while vin.isReadyForMoreMediaData {
        if k >= order.count { vin.markAsFinished(); group.leave(); return }
        autoreleasepool {
            if let img = picture(frames[order[k]]) {
                var pb: CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil, ada.pixelBufferPool!, &pb)
                CVPixelBufferLockBaseAddress(pb!, [])
                let ctx = CGContext(data: CVPixelBufferGetBaseAddress(pb!), width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb!), space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
                ctx.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
                CVPixelBufferUnlockBaseAddress(pb!, [])
                ada.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(k), timescale: CMTimeScale(FPS)))
            }
        }
        k += 1
    }
}
group.notify(queue: .main) {
    writer.finishWriting {
        print("끝 \(order.count / FPS)초 \(W)x\(H) 상태 \(writer.status.rawValue) \(String(describing: writer.error))")
        exit(writer.status == .completed ? 0 : 1)
    }
}
RunLoop.main.run()
