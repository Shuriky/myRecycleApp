//
//  About.swift
//  BigApp
//
//  Created by Hoang Do on 1/11/2026.
//

import SwiftUI

struct AboutView: View {

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                HStack {
                    CloseButton { dismiss() }
                    Spacer()
                }

                Text("About myRecycleApp")
                    .font(.largeTitle.bold())

                Text("myRecycleApp helps you identify recyclable items with your camera, keep a history of what you've scanned, and find nearby recycling centres on a map.")
                    .font(.body)

                Rectangle()
                    .fill(Color("AppAccent").opacity(0.25))
                    .frame(height: 0.67)

                section(title: "Developer") {
                    VStack(alignment: .leading, spacing: 6) {
                        detailRow(title: "Name", value: "Hoang Minh Do")
                        detailRow(title: "Student ID", value: "33746842")
                    }
                }

                Rectangle()
                    .fill(Color("AppAccent").opacity(0.25))
                    .frame(height: 0.67)

                section(title: "Acknowledgements") {
                    VStack(alignment: .leading, spacing: 10) {
                        acknowledgement(
                            name: "Apple Frameworks",
                            purpose: "SwiftUI, UIKit, Foundation, MapKit, CoreLocation, CoreML, Vision, PhotosUI, Combine, and CryptoKit were used for the user interface, map rendering, on-device machine-learning inference, camera capture, and secure password hashing."
                        )
                        acknowledgement(
                            name: "Firebase",
                            purpose: "FirebaseCore, FirebaseFirestore, and AppCheck (with supporting dependencies GoogleUtilities, GoogleAppMeasurement, GoogleDataTransport, GTMSessionFetcher, GoogleAdsOnDeviceConversion, InteropForGoogle, gRPC, abseil, nanopb, and leveldb) were used for cloud storage of user accounts and scanned items, and for app attestation."
                        )
                        acknowledgement(
                            name: "YOLOv8 (yolov8n_oiv7.mlpackage)",
                            purpose: "On-device object detection model by Ultralytics used for AR Assist scanning."
                        )
                        acknowledgement(
                            name: "Anthropic Claude API",
                            purpose: "Cloud-based image analysis used for main scan object detection."
                        )
                        acknowledgement(
                            name: "Apple SF Symbols",
                            purpose: "Iconography used throughout the application."
                        )
                    }
                }
            }
            .foregroundStyle(Color("AppAccent"))
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 40)
        }
        .background(Color("AppBackground").ignoresSafeArea())
    }

    @ViewBuilder
    private func section<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title2.bold())
            content()
        }
    }

    private func detailRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.title3.bold())
            Spacer()
            Text(value)
                .font(.body)
        }
    }

    private func acknowledgement(name: String, purpose: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.title3.bold())
            Text(purpose)
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color("AppSurface"))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
