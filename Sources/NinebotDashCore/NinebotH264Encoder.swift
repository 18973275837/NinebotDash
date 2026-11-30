import AVFoundation
import CoreMedia
import CoreVideo
import Foundation
import VideoToolbox

public struct EncodedH264Frame {
    public let annexB: Data
    public let isKeyframe: Bool
    public let pts: CMTime
}

public enum NinebotEncoderError: LocalizedError {
    case createFailed(OSStatus)
    case propertyFailed(String, OSStatus)
    case prepareFailed(OSStatus)
    case encodeFailed(OSStatus)
    case outputFailed(OSStatus)
    case copyFailed(OSStatus)
    case missingBuffer
    case missingParameterSets
    case frameDropped
    case invalidated

    public var errorDescription: String? {
        switch self {
        case .createFailed(let s): return "无法创建 H.264 编码器 (\(s))"
        case .propertyFailed(let k, let s): return "编码参数 \(k) 设置失败 (\(s))"
        case .prepareFailed(let s): return "编码器初始化失败 (\(s))"
        case .encodeFailed(let s): return "提交编码帧失败 (\(s))"
        case .outputFailed(let s): return "H.264 压缩输出错误 (\(s))"
        case .copyFailed(let s): return "读取编码块失败 (\(s))"
        case .missingBuffer: return "编码回调未返回有效数据"
        case .missingParameterSets: return "关键帧缺少 SPS/PPS"
        case .frameDropped: return "编码器主动丢帧"
        case .invalidated: return "编码器已关闭"
        }
    }
}

private final class EncoderCallbackBox {
    var onOutput: ((Result<EncodedH264Frame, Error>) -> Void)?
}

private let vtCompressionCallback: VTCompressionOutputCallback = { refcon, _, status, infoFlags, sampleBuffer in
    guard let refcon else { return }
    let box = Unmanaged<EncoderCallbackBox>.fromOpaque(refcon).takeUnretainedValue()

    guard status == noErr else {
        box.onOutput?(.failure(NinebotEncoderError.outputFailed(status)))
        return
    }
    if infoFlags.contains(.frameDropped) || sampleBuffer == nil {
        box.onOutput?(.failure(NinebotEncoderError.frameDropped))
        return
    }
    guard let sampleBuffer, CMSampleBufferDataIsReady(sampleBuffer) else {
        box.onOutput?(.failure(NinebotEncoderError.missingBuffer))
        return
    }

    do {
        var notSync = false
        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[CFString: Any]],
           let first = attachments.first {
            notSync = (first[kCMSampleAttachmentKey_NotSync] as? Bool) ?? false
        }
        let isKeyframe = !notSync

        guard let blockBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else {
            throw NinebotEncoderError.missingBuffer
        }
        let length = CMBlockBufferGetDataLength(blockBuffer)
        var avcc = Data(count: length)
        let copyStatus = avcc.withUnsafeMutableBytes { raw -> OSStatus in
            guard let base = raw.baseAddress else { return kCMBlockBufferBadCustomBlockSourceErr }
            return CMBlockBufferCopyDataBytes(blockBuffer, atOffset: 0, dataLength: length, destination: base)
        }
        guard copyStatus == kCMBlockBufferNoErr else {
            throw NinebotEncoderError.copyFailed(copyStatus)
        }

        var annexB = try AnnexBConverter.avccToAnnexB(avcc)

        if isKeyframe, let format = CMSampleBufferGetFormatDescription(sampleBuffer) {
            var spsPps = Data()
            var paramCount = 0
            var nalHeaderLen: Int32 = 0
            for idx in 0..<2 {
                var ptr: UnsafePointer<UInt8>?
                var size = 0
                let st = CMVideoFormatDescriptionGetH264ParameterSetAtIndex(
                    format,
                    parameterSetIndex: idx,
                    parameterSetPointerOut: &ptr,
                    parameterSetSizeOut: &size,
                    parameterSetCountOut: &paramCount,
                    nalUnitHeaderLengthOut: &nalHeaderLen
                )
                if st == noErr, let ptr, size > 0 {
                    spsPps.append(contentsOf: [0x00, 0x00, 0x00, 0x01])
                    spsPps.append(ptr, count: size)
                }
            }
            if !AnnexBConverter.containsNALType(7, in: annexB) || !AnnexBConverter.containsNALType(8, in: annexB) {
                annexB = spsPps + annexB
            }
        }

        if isKeyframe {
            guard AnnexBConverter.containsNALType(7, in: annexB),
                  AnnexBConverter.containsNALType(8, in: annexB) else {
                throw NinebotEncoderError.missingParameterSets
            }
        }

        let frame = EncodedH264Frame(
            annexB: annexB,
            isKeyframe: isKeyframe,
            pts: CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        )
        box.onOutput?(.success(frame))
    } catch {
        box.onOutput?(.failure(error))
    }
}

/// Hardware H.264 Baseline encoder configured specifically for the Ninebot 5-inch TFT decoder.
public final class NinebotH264Encoder {
    private var session: VTCompressionSession?
    private let callbackBox = EncoderCallbackBox()
    private let fps: Int

    public init(
        width: Int = 848,
        height: Int = 480,
        fps: Int = 30,
        bitrate: Int = 1_500_000,
        profileLevel: CFString = kVTProfileLevel_H264_Baseline_AutoLevel,
        onOutput: @escaping (Result<EncodedH264Frame, Error>) -> Void
    ) throws {
        self.fps = fps
        self.callbackBox.onOutput = onOutput

        let imageAttrs: [CFString: Any] = [
            kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey: width,
            kCVPixelBufferHeightKey: height,
            kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary
        ]

        var created: VTCompressionSession?
        let status = VTCompressionSessionCreate(
            allocator: kCFAllocatorDefault,
            width: Int32(width),
            height: Int32(height),
            codecType: kCMVideoCodecType_H264,
            encoderSpecification: nil,
            imageBufferAttributes: imageAttrs as CFDictionary,
            compressedDataAllocator: nil,
            outputCallback: vtCompressionCallback,
            refcon: Unmanaged.passUnretained(callbackBox).toOpaque(),
            compressionSessionOut: &created
        )
        guard status == noErr, let created else {
            throw NinebotEncoderError.createFailed(status)
        }
        self.session = created

        do {
            try setProp(kVTCompressionPropertyKey_RealTime, value: kCFBooleanTrue)
            try setProp(kVTCompressionPropertyKey_AllowFrameReordering, value: kCFBooleanFalse)
            try setProp(kVTCompressionPropertyKey_ProfileLevel, value: profileLevel)
            try setProp(kVTCompressionPropertyKey_AverageBitRate, value: bitrate as CFNumber)
            try setProp(kVTCompressionPropertyKey_ExpectedFrameRate, value: fps as CFNumber)
            let isSevenInchProfile = (profileLevel == kVTProfileLevel_H264_Baseline_3_1)
            try setProp(
                kVTCompressionPropertyKey_MaxKeyFrameInterval,
                value: (isSevenInchProfile ? max(10, fps) : max(15, fps * 2)) as CFNumber
            )
            try setProp(
                kVTCompressionPropertyKey_MaxKeyFrameIntervalDuration,
                value: (isSevenInchProfile ? 1.0 : 2.0) as CFNumber
            )
            // Keep 1.5x peak headroom so even heavy Live2D IDRs stay comfortably inside our 48 KB UDP
            // send buffer and Ninebot's embedded Wi-Fi RX FIFO without building up 1-3s decode lag.
            let peakBytesPerSec = max(1, (bitrate * 3) / 2 / 8)
            try setProp(kVTCompressionPropertyKey_DataRateLimits, value: [peakBytesPerSec, 1] as CFArray)
            try? setProp(kVTCompressionPropertyKey_MaxFrameDelayCount, value: 0 as CFNumber)
            // 848x480 hardware encoding takes <1.5ms on Apple Silicon; prioritize crisp HUD typography.
            try? setProp(kVTCompressionPropertyKey_PrioritizeEncodingSpeedOverQuality, value: kCFBooleanFalse)

            let prep = VTCompressionSessionPrepareToEncodeFrames(created)
            guard prep == noErr else { throw NinebotEncoderError.prepareFailed(prep) }
        } catch {
            invalidate()
            throw error
        }
    }

    deinit {
        invalidate()
    }

    /// Updates target bitrate and matched 1.5x peak limit live without recreating the compression session.
    @discardableResult
    public func updateBitrate(_ newBitrate: Int) -> Bool {
        guard let session else { return false }
        let clamped = max(450_000, min(4_000_000, newBitrate))
        let avgSt = VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AverageBitRate, value: clamped as CFNumber)
        let peakBytesPerSec = max(1, (clamped * 3) / 2 / 8)
        _ = VTSessionSetProperty(session, key: kVTCompressionPropertyKey_DataRateLimits, value: [peakBytesPerSec, 1] as CFArray)
        return avgSt == noErr
    }

    public func encode(
        _ pixelBuffer: CVPixelBuffer,
        pts: CMTime,
        forceKeyframe: Bool,
        frameDurationSec: Double? = nil
    ) throws {
        guard let session else { throw NinebotEncoderError.invalidated }
        var flags = VTEncodeInfoFlags()
        let props: CFDictionary? = forceKeyframe
            ? [kVTEncodeFrameOptionKey_ForceKeyFrame: true] as CFDictionary
            : nil
        let nominalDuration = 1.0 / Double(max(1, fps))
        let resolvedDurationSec = min(max(frameDurationSec ?? nominalDuration, nominalDuration), 0.55)
        let frameDuration = CMTime(seconds: resolvedDurationSec, preferredTimescale: 1_000_000)
        let st = VTCompressionSessionEncodeFrame(
            session,
            imageBuffer: pixelBuffer,
            presentationTimeStamp: pts,
            duration: frameDuration,
            frameProperties: props,
            sourceFrameRefcon: nil,
            infoFlagsOut: &flags
        )
        guard st == noErr else { throw NinebotEncoderError.encodeFailed(st) }
    }

    public func flush() {
        guard let session else { return }
        VTCompressionSessionCompleteFrames(session, untilPresentationTimeStamp: .invalid)
    }

    public func invalidate() {
        guard let session else { return }
        VTCompressionSessionInvalidate(session)
        self.session = nil
        callbackBox.onOutput = nil
    }

    private func setProp(_ key: CFString, value: CFTypeRef) throws {
        guard let session else { throw NinebotEncoderError.invalidated }
        let st = VTSessionSetProperty(session, key: key, value: value)
        guard st == noErr else { throw NinebotEncoderError.propertyFailed(key as String, st) }
    }
}
