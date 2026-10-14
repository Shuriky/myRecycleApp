//
//  Scan.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

@preconcurrency import AVFoundation
import CoreML
import SwiftUI
import UIKit
import Vision

struct Scan: View {
    @State private var camera = CameraModel()

    var body: some View {
        ZStack {
            switch camera.status {
            case .ready:
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()

                DetectionOverlay(detections: camera.detections)
                    .ignoresSafeArea()

                if camera.modelStatus != .ready {
                    VStack {
                        Spacer()
                        modelStatusMessage
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 102)
                }

            case .loading:
                cameraMessage(
                    iconName: "camera.fill",
                    title: "Starting camera..."
                )

            case .unavailable:
                cameraMessage(
                    iconName: "camera.fill",
                    title: "Camera is not available here."
                )

            case .denied:
                cameraMessage(
                    iconName: "camera.fill",
                    title: "Camera access is needed to scan."
                )

            case .missingUsageDescription:
                cameraMessage(
                    iconName: "exclamationmark.triangle.fill",
                    title: "Add NSCameraUsageDescription in the target Info settings."
                )

            case .failed:
                cameraMessage(
                    iconName: "exclamationmark.triangle.fill",
                    title: "Unable to start the camera."
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            await camera.start()
        }
        .onDisappear {
            camera.stop()
        }
    }

    private var modelStatusMessage: some View {
        Text(camera.modelStatus.message)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color(hex: "FFFBCF"))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(hex: "597226").opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            // Capped so the HUD chip can't overwhelm the live camera feed.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func cameraMessage(iconName: String, title: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: iconName)
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(Color("AppAccent"))

            Text(title)
                .font(.headline)
                .foregroundStyle(Color("AppAccent"))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

@Observable
private final class CameraModel {
    let session = AVCaptureSession()
    var status: CameraStatus = .loading
    var modelStatus: ModelStatus = .loading
    var detections: [DetectedObject] = []

    // AVCaptureSession setup and start/stop calls should stay off the main thread.
    private let sessionQueue = DispatchQueue(label: "BigApp.camera.session")
    private var frameAnalyzer: FrameAnalyzer?
    private var isConfigured = false

    func start() async {
        status = .loading
        configureDetector()

        guard hasCameraUsageDescription else {
            status = .missingUsageDescription
            return
        }

        guard await requestCameraAccess() else {
            status = .denied
            return
        }

        let session = session
        let configurationSucceeded = await withCheckedContinuation { continuation in
            sessionQueue.async { [weak self] in
                guard let self else {
                    continuation.resume(returning: false)
                    return
                }

                if !isConfigured {
                    isConfigured = configureSession(session)
                }

                guard isConfigured else {
                    continuation.resume(returning: false)
                    return
                }

                if !session.isRunning {
                    session.startRunning()
                }

                continuation.resume(returning: true)
            }
        }

        status = configurationSucceeded ? .ready : .unavailable
    }

    func stop() {
        detections = []

        let session = session
        sessionQueue.async {
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    // iOS aborts camera access requests when the usage description is missing.
    private var hasCameraUsageDescription: Bool {
        guard let description = Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String else {
            return false
        }

        return !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func requestCameraAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }

    private func configureDetector() {
        switch FrameAnalyzer.makeYOLOOpenImagesAnalyzer(onDetections: handleDetections(_:)) {
        case .success(let analyzer):
            frameAnalyzer = analyzer
            modelStatus = .ready
        case .failure(let status):
            frameAnalyzer = nil
            modelStatus = status
        }
    }

    private func handleDetections(_ detections: [DetectedObject]) {
        Task { @MainActor in
            self.detections = detections
        }
    }

    private func configureSession(_ session: AVCaptureSession) -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.sessionPreset = .high

        guard let camera = defaultCamera(),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else {
            return false
        }

        session.addInput(input)
        addVideoOutput(to: session)
        return true
    }

    // Video frames are sent to the analyzer so Core ML can run on the live camera feed.
    private func addVideoOutput(to session: AVCaptureSession) {
        guard let frameAnalyzer else { return }

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        ]
        output.setSampleBufferDelegate(frameAnalyzer, queue: frameAnalyzer.queue)

        guard session.canAddOutput(output) else { return }
        session.addOutput(output)
    }

    private func defaultCamera() -> AVCaptureDevice? {
        #if targetEnvironment(macCatalyst)
        AVCaptureDevice.default(for: .video)
        #else
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(for: .video)
        #endif
    }
}

private enum CameraStatus {
    case loading
    case ready
    case unavailable
    case denied
    case missingUsageDescription
    case failed
}

private enum ModelStatus: Equatable, Error {
    case loading
    case ready
    case missingModel
    case invalidModel

    var message: String {
        switch self {
        case .loading:
            "Loading detector..."
        case .ready:
            ""
        case .missingModel:
            "Add yolov8n_oiv7.mlpackage to the BigApp target to enable live object detection."
        case .invalidModel:
            "The YOLO model could not be loaded. Use a Core ML object detector model."
        }
    }
}

private struct DetectedObject: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let confidence: Float
    let boundingBox: CGRect
}

// Runs the YOLO Core ML model on camera frames and converts model output into overlay-friendly detections.
private final class FrameAnalyzer: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    let queue = DispatchQueue(label: "BigApp.camera.frames")

    private let request: VNCoreMLRequest
    private let labels: [String]
    private let onDetections: ([DetectedObject]) -> Void
    private var isProcessingFrame = false

    static func makeYOLOOpenImagesAnalyzer(
        onDetections: @escaping ([DetectedObject]) -> Void
    ) -> Result<FrameAnalyzer, ModelStatus> {
        guard let modelURL = Bundle.main.url(forResource: "yolov8n_oiv7", withExtension: "mlmodelc") else {
            return .failure(.missingModel)
        }

        do {
            let model = try MLModel(contentsOf: modelURL)
            let visionModel = try VNCoreMLModel(for: model)
            return .success(FrameAnalyzer(
                model: visionModel,
                labels: loadOpenImagesLabels(),
                onDetections: onDetections
            ))
        } catch {
            return .failure(.invalidModel)
        }
    }

    private init(model: VNCoreMLModel, labels: [String], onDetections: @escaping ([DetectedObject]) -> Void) {
        self.labels = labels
        self.onDetections = onDetections
        request = VNCoreMLRequest(model: model)
        super.init()
        request.imageCropAndScaleOption = .scaleFill
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard !isProcessingFrame else { return }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        isProcessingFrame = true
        defer { isProcessingFrame = false }

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right)

        do {
            try handler.perform([request])
            let detections = recognizedObjects(from: request.results)
            onDetections(detections)
        } catch {
            onDetections([])
        }
    }

    // The raw YOLO tensor stores class indexes, so labels are loaded separately from the bundled text file.
    private static func loadOpenImagesLabels() -> [String] {
        guard let url = Bundle.main.url(forResource: "class_names", withExtension: "txt"),
              let contents = try? String(contentsOf: url, encoding: .utf8) else {
            return []
        }

        return contents
            .split(whereSeparator: \.isNewline)
            .map(String.init)
    }

    // Supports both Vision-native detector output and this model's raw MLMultiArray output.
    private func recognizedObjects(from observations: [Any]?) -> [DetectedObject] {
        if let observations = observations as? [VNRecognizedObjectObservation] {
            return recognizedObjects(fromVisionObservations: observations)
        }

        guard let feature = observations?.compactMap({ $0 as? VNCoreMLFeatureValueObservation }).first,
              let multiArray = feature.featureValue.multiArrayValue else {
            return []
        }

        return decodeYOLOOutput(multiArray)
    }

    private func recognizedObjects(fromVisionObservations observations: [VNRecognizedObjectObservation]) -> [DetectedObject] {
        observations
            .compactMap { observation in
                guard let label = observation.labels.first, label.confidence >= 0.35 else {
                    return nil
                }

                return DetectedObject(
                    label: label.identifier,
                    confidence: label.confidence,
                    boundingBox: observation.boundingBox
                )
            }
            .prefix(8)
            .map { $0 }
    }

    // Decodes YOLOv8 raw output shaped like [1, 605, 8400] or [1, 8400, 605].
    private func decodeYOLOOutput(_ output: MLMultiArray) -> [DetectedObject] {
        let shape = output.shape.map(\ .intValue)
        guard shape.count == 3 else { return [] }

        let channels: Int
        let anchors: Int
        let channelFirst: Bool

        // Some exporters transpose the anchor and channel dimensions.
        if shape[1] > shape[2] {
            anchors = shape[1]
            channels = shape[2]
            channelFirst = false
        } else {
            channels = shape[1]
            anchors = shape[2]
            channelFirst = true
        }

        guard channels >= 5 else { return [] }

        let classCount = channels - 4
        let confidenceThreshold: Float = 0.20
        let modelInputSize: Float = 640
        var candidates: [DetectedObject] = []
        candidates.reserveCapacity(80)

        for anchor in 0..<anchors {
            var bestClassIndex = 0
            var bestScore: Float = 0

            for classIndex in 0..<classCount {
                let score = value(in: output, channelFirst: channelFirst, channel: classIndex + 4, anchor: anchor)
                if score > bestScore {
                    bestScore = score
                    bestClassIndex = classIndex
                }
            }

            guard bestScore >= confidenceThreshold else { continue }

            let centerX = value(in: output, channelFirst: channelFirst, channel: 0, anchor: anchor)
            let centerY = value(in: output, channelFirst: channelFirst, channel: 1, anchor: anchor)
            let width = value(in: output, channelFirst: channelFirst, channel: 2, anchor: anchor)
            let height = value(in: output, channelFirst: channelFirst, channel: 3, anchor: anchor)
            let scale = max(centerX, centerY, width, height) > 2 ? modelInputSize : 1

            // Convert YOLO center-size boxes into normalized Vision-style rectangles.
            let minX = max(0, min(1, (centerX - width / 2) / scale))
            let maxX = max(0, min(1, (centerX + width / 2) / scale))
            let minYFromTop = max(0, min(1, (centerY - height / 2) / scale))
            let maxYFromTop = max(0, min(1, (centerY + height / 2) / scale))
            let boxWidth = maxX - minX
            let boxHeight = maxYFromTop - minYFromTop

            guard boxWidth > 0, boxHeight > 0 else { continue }

            let label = labels.indices.contains(bestClassIndex) ? labels[bestClassIndex] : "Class \(bestClassIndex)"
            candidates.append(DetectedObject(
                label: label,
                confidence: bestScore,
                boundingBox: CGRect(
                    x: CGFloat(minX),
                    y: CGFloat(1 - maxYFromTop),
                    width: CGFloat(boxWidth),
                    height: CGFloat(boxHeight)
                )
            ))
        }

        return nonMaximumSuppression(candidates.sorted { $0.confidence > $1.confidence }, iouThreshold: 0.45, limit: 8)
    }

    private func value(in output: MLMultiArray, channelFirst: Bool, channel: Int, anchor: Int) -> Float {
        let index = channelFirst ? [0, channel, anchor] : [0, anchor, channel]
        return output[index as [NSNumber]].floatValue
    }

    // Removes overlapping boxes for the same label, keeping the highest-confidence candidates.
    private func nonMaximumSuppression(_ detections: [DetectedObject], iouThreshold: CGFloat, limit: Int) -> [DetectedObject] {
        var selected: [DetectedObject] = []
        var remaining = Array(detections.prefix(80))

        while let candidate = remaining.first, selected.count < limit {
            selected.append(candidate)
            remaining.removeFirst()
            remaining.removeAll { other in
                candidate.label == other.label && intersectionOverUnion(candidate.boundingBox, other.boundingBox) > iouThreshold
            }
        }

        return selected
    }

    private func intersectionOverUnion(_ first: CGRect, _ second: CGRect) -> CGFloat {
        let intersection = first.intersection(second)
        guard !intersection.isNull else { return 0 }

        let intersectionArea = intersection.width * intersection.height
        let unionArea = first.width * first.height + second.width * second.height - intersectionArea
        guard unionArea > 0 else { return 0 }

        return intersectionArea / unionArea
    }
}

private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = session
    }
}

private final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}

private struct DetectionOverlay: View {
    let detections: [DetectedObject]
    var body: some View {
        GeometryReader { proxy in
            ForEach(detections) { detection in
                let rect = overlayRect(for: detection.boundingBox, in: proxy.size)
                let color = color(for: detection.label)

                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(color, lineWidth: 3)
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)

                Text("\(detection.label) \(Int(detection.confidence * 100))%")
                    .font(.caption.bold())
                    .foregroundStyle(Color(hex: "FFFBCF"))
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(color.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .position(x: rect.midX, y: max(rect.minY - 14, 18))
            }
        }
        .allowsHitTesting(false)
        // Capped so per-detection chips stay compact even at large accessibility sizes.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func overlayRect(for boundingBox: CGRect, in size: CGSize) -> CGRect {
        // Vision boxes use a bottom-left origin; SwiftUI draws from the top-left.
        CGRect(
            x: boundingBox.minX * size.width,
            y: (1 - boundingBox.maxY) * size.height,
            width: boundingBox.width * size.width,
            height: boundingBox.height * size.height
        )
    }

    private func color(for label: String) -> Color {
        let palette: [Color] = [
            .red,
            .blue,
            .green,
            .orange,
            .purple,
            .pink,
            .cyan,
            .yellow
        ]
        let index = abs(label.hashValue) % palette.count
        return palette[index]
    }
}

#Preview {
    Scan()
}

