//
//  Scan.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

@preconcurrency import AVFoundation
import CoreML
import PhotosUI
import SwiftUI
import UIKit
import Vision

struct Scan: View {

    var onClose: () -> Void = {}

    @State private var camera = CameraModel()
    @State private var pickedPhotoItem: PhotosPickerItem?
    @State private var scanResult: ScanResult?
    @State private var isProcessing = false
    @State private var showNoDetectionAlert = false
    @State private var liveInstructionsCache: [RecyclingItem] = []

    @AppStorage(CloudScanConsent.storageKey)
    private var consentRaw: String = CloudScanConsent.unknown.rawValue
    @State private var pendingConsentImage: UIImage?
    @State private var showingConsentAlert = false

    private let firestoreService = FirestoreService()
    private let detectionService = ScanDetectionService()

    var body: some View {

        @Bindable var camera = camera

        VStack(spacing: 0) {

            topBar(camera: $camera.arAssistEnabled)

            cameraSection
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            infoStrip

            buttonRow
        }
        .background(
            Color("AppBackground")
                .ignoresSafeArea()
        )
        .task {
            await camera.start()
            await preloadLiveLookup()
        }
        .onDisappear {
            camera.stop()
        }
        .onChange(of: pickedPhotoItem) { _, newItem in

            guard let newItem else {
                return
            }

            Task {
                await handlePickedPhoto(newItem)
            }
        }
        .alert(
            "No object detected",
            isPresented: $showNoDetectionAlert
        ) {

            Button("OK", role: .cancel) {}

        } message: {
            Text("No object detected, try a different image")
        }
        .alert(
            "Use cloud scanning?",
            isPresented: $showingConsentAlert
        ) {

            Button("Use cloud (more accurate)") {
                consentRaw = CloudScanConsent.granted.rawValue
                runPendingDetection(allowCloud: true)
            }

            Button("Keep on-device only") {
                consentRaw = CloudScanConsent.denied.rawValue
                runPendingDetection(allowCloud: false)
            }

            Button("Cancel", role: .cancel) {
                pendingConsentImage = nil
            }

        } message: {
            Text(
                "To identify items more accurately, this app can send your photo to Anthropic (makers of Claude) for a one-time analysis. The photo is not used to train AI models and is retained for a short period for abuse detection only. If you decline, scanning uses the on-device model only — faster and private, but less accurate. You can change this later in Profile."
            )
        }
        .sheet(item: $scanResult) { result in
            ScanDetailView(
                image: result.image,
                detection: result.detection
            )
        }
    }

    private func topBar(camera arAssist: Binding<Bool>) -> some View {

        HStack {

            Button {
                onClose()
            } label: {

                Image(systemName: "xmark")
                    .font(.title)
                    .foregroundStyle(Color("AppAccent"))
            }

            Spacer()

            HStack(spacing: 10) {

                Text("AR Assist")
                    .font(.headline)
                    .foregroundStyle(Color("AppAccent"))

                Toggle("", isOn: arAssist)
                    .labelsHidden()
                    .tint(Color("AppPrimary"))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var cameraSection: some View {

        ZStack {

            switch camera.status {

            case .ready:

                CameraPreview(session: camera.session)

                if camera.arAssistEnabled {

                    DetectionOverlay(
                        detections: Array(
                            camera.detections.prefix(1)
                        )
                    )
                }

                if camera.modelStatus != .ready {

                    VStack {

                        Spacer()

                        modelStatusMessage

                        Spacer().frame(height: 12)
                    }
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

            if isProcessing {

                ProgressView("Detecting...")
                    .padding()
                    .background(.ultraThinMaterial)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 12,
                            style: .continuous
                        )
                    )
            }
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: 24,
                style: .continuous
            )
        )
        .padding(.horizontal, 16)
    }

    private var infoStrip: some View {

        let label = currentInfoLabel()

        return Text(label)
            .font(.footnote)
            .foregroundStyle(Color("AppAccent"))
            .multilineTextAlignment(.leading)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
    }

    private var buttonRow: some View {

        HStack(spacing: 36) {

            flashButton

            captureButton

            uploadButton
        }
        .padding(.vertical, 20)
    }

    private var flashButton: some View {

        Button {
            camera.toggleTorch()
        } label: {

            VStack(spacing: 6) {

                Image(
                    systemName: camera.isTorchOn
                        ? "bolt.fill"
                        : "bolt.slash.fill"
                )
                .font(.title2)
                .foregroundStyle(Color("AppAccent"))
                .frame(width: 64, height: 64)
                .background(Color("AppSurface"))
                .clipShape(Circle())

                Text("Flash")
                    .font(.caption)
                    .foregroundStyle(Color("AppAccent"))
            }
        }
        .buttonStyle(.plain)
    }

    private var captureButton: some View {

        Button {
            Task {
                await capturePhotoAndProcess()
            }
        } label: {

            ZStack {

                Circle()
                    .stroke(Color("AppSurface"), lineWidth: 5)
                    .frame(width: 84, height: 84)

                Circle()
                    .fill(Color("AppAccent"))
                    .frame(width: 70, height: 70)
            }
            .frame(height: 90)
        }
        .buttonStyle(.plain)
        .disabled(isProcessing || camera.status != .ready)
    }

    private var uploadButton: some View {

        PhotosPicker(
            selection: $pickedPhotoItem,
            matching: .images,
            photoLibrary: .shared()
        ) {

            VStack(spacing: 6) {

                Image(systemName: "arrow.up")
                    .font(.title2.bold())
                    .foregroundStyle(Color("AppAccent"))
                    .frame(width: 64, height: 64)
                    .background(Color("AppSurface"))
                    .clipShape(Circle())

                Text("Upload")
                    .font(.caption)
                    .foregroundStyle(Color("AppAccent"))
            }
        }
        .disabled(isProcessing)
    }

    private var modelStatusMessage: some View {

        Text(camera.modelStatus.message)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color(hex: "FFFBCF"))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(hex: "597226").opacity(0.92))
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                )
            )
            // Capped so the HUD chip can't overwhelm the live camera feed.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func cameraMessage(
        iconName: String,
        title: String
    ) -> some View {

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

    // Shows the detected item + instructions when live AR has a match,
    // or a guidance placeholder otherwise.
    private func currentInfoLabel() -> String {

        let placeholder =
            "Put the item in front of a clear background so the object detector can detect the item easier"

        guard
            camera.arAssistEnabled,
            let topDetection = camera.detections.first
        else {
            return placeholder
        }

        let needle = topDetection.label.lowercased()

        let match = liveInstructionsCache.first { item in
            item.name.lowercased() == needle
            ||
            item.searchKeywords.contains { keyword in
                keyword.lowercased() == needle
            }
        }

        if let match {
            return "\(match.name): \(match.instructions)"
        }

        return "\(topDetection.label): Recycle info unavailable"
    }

    @MainActor
    private func preloadLiveLookup() async {

        do {
            liveInstructionsCache = try await firestoreService
                .fetchAllItems()
        } catch {

            print(
                "Failed to preload live scan lookup:",
                error.localizedDescription
            )
        }
    }

    @MainActor
    private func capturePhotoAndProcess() async {

        guard !isProcessing else {
            return
        }

        isProcessing = true
        defer { isProcessing = false }

        guard let image = await camera.capturePhoto() else {
            return
        }

        await detectAndPresent(image: image)
    }

    @MainActor
    private func handlePickedPhoto(_ item: PhotosPickerItem) async {

        guard !isProcessing else {
            return
        }

        isProcessing = true
        defer {
            isProcessing = false
            pickedPhotoItem = nil
        }

        guard
            let data = try? await item.loadTransferable(type: Data.self),
            let image = UIImage(data: data)
        else {
            return
        }

        await detectAndPresent(image: image)
    }

    @MainActor
    private func detectAndPresent(image: UIImage) async {

        let consent = CloudScanConsent(rawValue: consentRaw) ?? .unknown

        switch consent {
        case .unknown:
            // Hold the image, surface the consent alert, resume after the user decides.
            pendingConsentImage = image
            showingConsentAlert = true

        case .granted:
            await runDetection(image: image, allowCloud: true)

        case .denied:
            await runDetection(image: image, allowCloud: false)
        }
    }

    @MainActor
    private func runDetection(image: UIImage, allowCloud: Bool) async {

        let detection = await detectionService.detect(
            in: image,
            catalogue: liveInstructionsCache,
            allowCloud: allowCloud
        )

        guard let detection else {
            showNoDetectionAlert = true
            return
        }

        scanResult = ScanResult(
            image: image,
            detection: detection
        )
    }

    // Called from the consent alert buttons once the user has made a choice.
    private func runPendingDetection(allowCloud: Bool) {

        guard let image = pendingConsentImage else {
            return
        }

        pendingConsentImage = nil

        Task { @MainActor in
            isProcessing = true
            await runDetection(image: image, allowCloud: allowCloud)
            isProcessing = false
        }
    }
}

struct ScanResult: Identifiable {
    let id = UUID()
    let image: UIImage
    let detection: ScanDetection
}

@Observable
final class CameraModel {

    let session = AVCaptureSession()
    var status: CameraStatus = .loading
    var modelStatus: ModelStatus = .loading
    var detections: [DetectedObject] = []
    var isTorchOn: Bool = false

    var arAssistEnabled: Bool = false {
        didSet {
            frameAnalyzer?.isActive = arAssistEnabled
            if !arAssistEnabled {
                detections = []
            }
        }
    }

    // AVCaptureSession setup and start/stop calls should stay off the main thread.
    private let sessionQueue = DispatchQueue(label: "BigApp.camera.session")
    private var frameAnalyzer: FrameAnalyzer?
    private var photoOutput: AVCapturePhotoOutput?
    private var currentPhotoDelegate: PhotoCaptureDelegate?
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

    func toggleTorch() {

        sessionQueue.async { [weak self] in

            guard
                let self,
                let device = (session.inputs.first as? AVCaptureDeviceInput)?.device,
                device.hasTorch
            else {
                return
            }

            let targetMode: AVCaptureDevice.TorchMode =
                device.torchMode == .on ? .off : .on

            do {
                try device.lockForConfiguration()
                device.torchMode = targetMode
                device.unlockForConfiguration()

                Task { @MainActor in
                    self.isTorchOn = targetMode == .on
                }

            } catch {
                print(
                    "Torch toggle failed:",
                    error.localizedDescription
                )
            }
        }
    }

    @MainActor
    func capturePhoto() async -> UIImage? {

        guard let photoOutput else {
            return nil
        }

        return await withCheckedContinuation { continuation in

            let delegate = PhotoCaptureDelegate { [weak self] image in
                self?.currentPhotoDelegate = nil
                continuation.resume(returning: image)
            }

            // Keep a strong reference so the delegate survives until callback.
            currentPhotoDelegate = delegate

            sessionQueue.async {
                let settings = AVCapturePhotoSettings()
                photoOutput.capturePhoto(with: settings, delegate: delegate)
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
            analyzer.isActive = arAssistEnabled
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
        addPhotoOutput(to: session)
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

    private func addPhotoOutput(to session: AVCaptureSession) {

        let output = AVCapturePhotoOutput()

        guard session.canAddOutput(output) else {
            return
        }

        session.addOutput(output)
        photoOutput = output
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

enum CameraStatus {
    case loading
    case ready
    case unavailable
    case denied
    case missingUsageDescription
    case failed
}

enum ModelStatus: Equatable, Error {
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

struct DetectedObject: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let confidence: Float
    let boundingBox: CGRect
}

// Receives still-photo captures from AVCapturePhotoOutput and decodes to UIImage.
nonisolated final class PhotoCaptureDelegate: NSObject, @unchecked Sendable, AVCapturePhotoCaptureDelegate {

    private let completion: (UIImage?) -> Void

    init(completion: @escaping (UIImage?) -> Void) {
        self.completion = completion
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {

        if error != nil {
            completion(nil)
            return
        }

        guard
            let data = photo.fileDataRepresentation(),
            let image = UIImage(data: data)
        else {
            completion(nil)
            return
        }

        completion(image)
    }
}

// Runs the YOLO Core ML model on camera frames and converts model output into overlay-friendly detections.
nonisolated final class FrameAnalyzer: NSObject, @unchecked Sendable, AVCaptureVideoDataOutputSampleBufferDelegate {
    let queue = DispatchQueue(label: "BigApp.camera.frames")

    // When false, live frames are skipped so Vision inference pauses while AR Assist is off.
    var isActive: Bool = false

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

    // Runs detection synchronously on a still image and returns the top-1 label.
    static func detectHighestConfidenceLabel(in image: UIImage) -> String? {

        guard let cgImage = image.cgImage else {
            return nil
        }

        guard let modelURL = Bundle.main.url(forResource: "yolov8n_oiv7", withExtension: "mlmodelc") else {
            return nil
        }

        do {
            let model = try MLModel(contentsOf: modelURL)
            let visionModel = try VNCoreMLModel(for: model)
            let request = VNCoreMLRequest(model: visionModel)
            request.imageCropAndScaleOption = .scaleFill

            let orientation = CGImagePropertyOrientation(image.imageOrientation)
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
            try handler.perform([request])

            let labels = loadOpenImagesLabels()
            let detections = decodeResults(
                request.results,
                labels: labels,
                limit: 1
            )

            return detections.first?.label

        } catch {
            return nil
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
        guard isActive, !isProcessingFrame else { return }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        isProcessingFrame = true
        defer { isProcessingFrame = false }

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right)

        do {
            try handler.perform([request])
            let detections = FrameAnalyzer.decodeResults(
                request.results,
                labels: labels,
                limit: 1
            )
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
    private static func decodeResults(
        _ observations: [Any]?,
        labels: [String],
        limit: Int
    ) -> [DetectedObject] {

        if let observations = observations as? [VNRecognizedObjectObservation] {
            return decodeVisionObservations(
                observations,
                limit: limit
            )
        }

        guard
            let feature = observations?.compactMap({ $0 as? VNCoreMLFeatureValueObservation }).first,
            let multiArray = feature.featureValue.multiArrayValue
        else {
            return []
        }

        return decodeYOLOOutput(
            multiArray,
            labels: labels,
            limit: limit
        )
    }

    private static func decodeVisionObservations(
        _ observations: [VNRecognizedObjectObservation],
        limit: Int
    ) -> [DetectedObject] {

        observations
            .compactMap { observation -> DetectedObject? in

                guard
                    let label = observation.labels.first,
                    label.confidence >= 0.35
                else {
                    return nil
                }

                return DetectedObject(
                    label: label.identifier,
                    confidence: label.confidence,
                    boundingBox: observation.boundingBox
                )
            }
            .sorted { $0.confidence > $1.confidence }
            .prefix(limit)
            .map { $0 }
    }

    // Decodes YOLOv8 raw output shaped like [1, 605, 8400] or [1, 8400, 605].
    private static func decodeYOLOOutput(
        _ output: MLMultiArray,
        labels: [String],
        limit: Int
    ) -> [DetectedObject] {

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

        return nonMaximumSuppression(
            candidates.sorted { $0.confidence > $1.confidence },
            iouThreshold: 0.45,
            limit: limit
        )
    }

    private static func value(in output: MLMultiArray, channelFirst: Bool, channel: Int, anchor: Int) -> Float {
        let index = channelFirst ? [0, channel, anchor] : [0, anchor, channel]
        return output[index as [NSNumber]].floatValue
    }

    // Removes overlapping boxes for the same label, keeping the highest-confidence candidates.
    private static func nonMaximumSuppression(
        _ detections: [DetectedObject],
        iouThreshold: CGFloat,
        limit: Int
    ) -> [DetectedObject] {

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

    private static func intersectionOverUnion(_ first: CGRect, _ second: CGRect) -> CGFloat {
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
                let color = Color.red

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
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}

#Preview {
    Scan()
}
