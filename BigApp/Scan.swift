//
//  Scan.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

@preconcurrency import AVFoundation
import SwiftUI
import UIKit

struct Scan: View {
    @State private var camera = CameraModel()

    var body: some View {
        ZStack {
            switch camera.status {
            case .ready:
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()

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

    private func cameraMessage(iconName: String, title: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: iconName)
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(Color(hex: "597226"))

            Text(title)
                .font(.headline)
                .foregroundStyle(Color(hex: "597226"))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

@Observable
private final class CameraModel {
    let session = AVCaptureSession()
    var status: CameraStatus = .loading

    private let sessionQueue = DispatchQueue(label: "BigApp.camera.session")
    private var isConfigured = false

    func start() async {
        status = .loading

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
        let session = session
        sessionQueue.async {
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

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
        return true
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

