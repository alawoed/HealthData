//
//  _layout.swift
//  Activity Export
//
//  Created by GRIPHCON on 10/23/25.
//

import SwiftUI

struct TabLayoutView: View {
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea() // full background

            TabView {
                HealthDashboardView()
                    .tabItem {
                        Image(systemName: "figure.walk.circle.fill")
                        Text("Today")
                    }

                HistoryView()
                    .tabItem {
                        Image(systemName: "clock.arrow.circlepath")
                        Text("History")
                    }

                WorkoutView()
                    .tabItem {
                        Image(systemName: "figure.run.circle.fill")
                        Text("Workouts")
                    }

                ProfileView()
                    .tabItem {
                        Image(systemName: "person.crop.circle")
                        Text("Profile")
                    }
            }
            .accentColor(.blue)
        }
    }
}

#Preview {
    TabLayoutView()
}
