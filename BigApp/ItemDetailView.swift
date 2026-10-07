//
//  ItemDetailView.swift
//  BigApp
//
//  Created by Hoang Do on 7/10/2026.
//

import SwiftUI

struct ItemDetailView: View {

    let item: RecyclingItem

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {

        ScrollView {

            VStack(
                alignment: .leading,
                spacing: 16
            ) {

                HStack {

                    Button {
                        dismiss()
                    } label: {

                        Image(
                            systemName: "xmark"
                        )
                        .font(.title)
                    }

                    Spacer()
                }

                Text(item.name)
                    .font(
                        .system(
                            size: 38,
                            weight: .bold
                        )
                    )

                AsyncImage(
                    url: URL(
                        string: item.imageURL
                    )
                ) { image in

                    image
                        .resizable()
                        .scaledToFit()

                } placeholder: {

                    ProgressView()
                }
                .frame(
                    maxWidth: .infinity
                )
                .frame(height: 370)
                .background(.white)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 24
                    )
                )

                VStack(
                    alignment: .leading,
                    spacing: 12
                ) {

                    Text("Recycle Score")
                        .font(
                            .title2
                                .bold()
                        )

                    RecycleScoreView(
                        score: item.score
                    )
                }

                VStack(
                    alignment: .leading,
                    spacing: 8
                ) {

                    Text(
                        "Recycle Instructions"
                    )
                    .font(
                        .title2
                            .bold()
                    )

                    Text(
                        item.instructions
                    )
                    .font(.title3)
                }
            }
            .foregroundStyle(
                Color(hex: "597226")
            )
            .padding(20)
            .padding(.bottom, 60)
        }
        .background(
            Color(hex: "FFFBCF")
                .ignoresSafeArea()
        )
        .navigationBarBackButtonHidden(true)
    }
}
