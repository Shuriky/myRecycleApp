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

    @StateObject private var locationManager =
        LocationManager()

    private let searchService =
        RecyclingCenterSearchService()

    @State private var recyclingCenters:
        [RecyclingCenter] = []

    @State private var mapPosition:
        MapCameraPosition = .automatic

    @State private var hasLoadedCenters = false

    @State private var isLoading = false

    var body: some View {

        ScrollView {

            VStack(
                alignment: .leading,
                spacing: 24
            ) {

                Text("Center Map")
                    .font(
                        .system(
                            size: 38,
                            weight: .bold
                        )
                    )
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                Text("View Map")
                    .font(
                        .system(
                            size: 25,
                            weight: .bold
                        )
                    )
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                mapSection

                Text("Nearby Recycling Centers")
                    .font(
                        .system(
                            size: 25,
                            weight: .bold
                        )
                    )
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

        switch locationManager
            .authorizationStatus {

        case .denied,
             .restricted:

            locationPermissionDeniedView

        default:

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

    private var locationPermissionDeniedView:
        some View {

        VStack(
            alignment: .leading,
            spacing: 12
        ) {

            Text("Location Access Required")
                .font(.headline)

            Text(
                """
                Enable location access to find \
                recycling centers near you.
                """
            )

            Button("Open Settings") {

                guard
                    let settingsURL = URL(
                        string:
                            UIApplication
                            .openSettingsURLString
                    )
                else {
                    return
                }

                UIApplication.shared.open(
                    settingsURL
                )
            }
            .fontWeight(.semibold)
        }
        .foregroundStyle(
            Color("AppAccent")
        )
        .padding()
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            Color("AppSurface")
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 22
            )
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
                    .font(
                        .system(
                            size: 23,
                            weight: .bold
                        )
                    )
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                Text(center.address)
                    .font(
                        .system(size: 17)
                    )
                    .foregroundStyle(
                        Color("AppAccent")
                    )

                Text(center.formattedDistance)
                    .font(
                        .system(
                            size: 15,
                            weight: .semibold
                        )
                    )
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
