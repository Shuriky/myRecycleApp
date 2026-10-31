//
//  Map.swift
//  BigApp
//
//  Created by Hoang Do on 29/9/2026.
//

import SwiftUI
import MapKit
import CoreLocation

struct CenterMap: View {

    @AppStorage("currentUsername") private var currentUsername: String = ""

    @StateObject private var locationManager =
        LocationManager()

    private let searchService =
        RecyclingCenterSearchService()

    private let userService = UserAccountService()

    @State private var recyclingCenters:
        [RecyclingCenter] = []

    @State private var mapPosition:
        MapCameraPosition = .automatic

    @State private var hasLoadedCenters = false

    @State private var isLoading = false

    @State private var isUsingPostcodeFallback = false

    var body: some View {

        ScrollView {

            VStack(
                alignment: .leading,
                spacing: 24
            ) {

                Text("Center Map")
                    .font(.largeTitle.bold())
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                Text("View Map")
                    .font(.title2.bold())
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                mapSection

                Text("Nearby Recycling Centers")
                    .font(.title2.bold())
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                centerListSection
            }
            .padding(.horizontal, 18)
            .padding(.top, 30)

            // Gives room for the custom bottom navigation.
            .padding(.bottom, 100)
        }
        .background(
            Color("AppBackground")
                .ignoresSafeArea()
        )
        .onAppear {
            locationManager
                .requestLocationPermission()
        }
        .onChange(
            of: locationManager.location
        ) { _, newLocation in

            guard
                let location = newLocation,
                !hasLoadedCenters
            else {
                return
            }

            hasLoadedCenters = true

            centerMap(
                on: location
            )

            Task {
                await loadRecyclingCenters(
                    near: location
                )
            }
        }
        .onChange(
            of: locationManager.authorizationStatus
        ) { _, newStatus in

            switch newStatus {

            case .denied,
                 .restricted:

                guard !hasLoadedCenters else {
                    return
                }

                hasLoadedCenters = true

                Task {
                    await loadFromUserPostcode()
                }

            default:
                break
            }
        }
    }

    private var mapSection: some View {

        ZStack {

            Map(
                position: $mapPosition
            ) {

                UserAnnotation()

                ForEach(recyclingCenters) { center in

                    Marker(
                        center.name,
                        coordinate:
                            center.coordinate
                    )
                    .tint(
                        Color("AppAccent")
                    )
                }
            }
            .mapControls {
                MapCompass()
            }
            .frame(height: 370)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 24,
                    style: .continuous
                )
            )

            if isLoading {

                ProgressView(
                    "Finding nearby centers..."
                )
                .padding()
                .background(
                    .ultraThinMaterial
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 15
                    )
                )
            }
        }
    }

    @ViewBuilder
    private var centerListSection: some View {

        VStack(
            alignment: .leading,
            spacing: 12
        ) {

            if isUsingPostcodeFallback {
                postcodeFallbackNotice
            }

            if isLoading {

                HStack {

                    Spacer()

                    ProgressView()

                    Spacer()
                }
                .padding()

            } else if recyclingCenters.isEmpty {

                Text(
                    "No recycling centers were found nearby."
                )
                .foregroundStyle(
                    Color("AppAccent")
                )

            } else {

                ForEach(recyclingCenters) { center in

                    RecyclingCenterCard(
                        center: center
                    )
                }
            }
        }
    }

    private var postcodeFallbackNotice: some View {

        Text(
            "Location access is off, so results are based on your registered suburb."
        )
        .font(.footnote)
        .foregroundStyle(Color("AppAccent"))
        .padding(14)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(Color("AppSurface"))
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }

    private func centerMap(
        on location: CLLocation
    ) {

        let region = MKCoordinateRegion(
            center: location.coordinate,
            latitudinalMeters: 15000,
            longitudinalMeters: 15000
        )

        mapPosition = .region(region)
    }

    @MainActor
    private func loadRecyclingCenters(
        near location: CLLocation
    ) async {

        isLoading = true

        recyclingCenters =
            await searchService.searchNearby(
                from: location
            )

        isLoading = false
    }

    // Falls back to the user's registered suburb/postcode when
    // location permission is denied, so the map and the nearby
    // list can still render useful results.
    @MainActor
    private func loadFromUserPostcode() async {

        guard !currentUsername.isEmpty else {
            return
        }

        isLoading = true
        isUsingPostcodeFallback = true

        do {
            guard
                let account = try await userService.fetch(
                    username: currentUsername
                ),
                let postcode = account.suburb
                    .split(separator: " ")
                    .last
            else {
                isLoading = false
                return
            }

            guard
                let request = MKGeocodingRequest(
                    addressString: "\(postcode), Australia"
                )
            else {
                isLoading = false
                return
            }

            let mapItems: [MKMapItem] = try await withCheckedThrowingContinuation { continuation in
                request.getMapItems { items, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: items ?? [])
                    }
                }
            }

            guard let location = mapItems.first?.location else {
                isLoading = false
                return
            }

            centerMap(on: location)
            isLoading = false

            await loadRecyclingCenters(near: location)

        } catch {

            print(
                "Postcode fallback failed:",
                error.localizedDescription
            )

            isLoading = false
        }
    }
}

private struct RecyclingCenterCard: View {

    let center: RecyclingCenter

    var body: some View {

        Button {
            openDirections()
        } label: {

            VStack(
                alignment: .leading,
                spacing: 10
            ) {

                Text(center.name)
                    .font(.title3.bold())
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                Text(center.address)
                    .font(.body)
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                Text(center.formattedDistance)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(
                        Color("AppAccent")
                    )
            }
            .padding(20)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background(
                Color("AppSurface")
            )
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 24,
                    style: .continuous
                )
            )
        }
        .buttonStyle(.plain)
    }

    private func openDirections() {

        center.mapItem.openInMaps(
            launchOptions: [
                MKLaunchOptionsDirectionsModeKey:
                    MKLaunchOptionsDirectionsModeDriving
            ]
        )
    }
}
