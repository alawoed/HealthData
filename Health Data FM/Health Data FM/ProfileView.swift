//
//  ProfileView.swift
//  Activity Export
//
//  Created by GRIPHCON on 10/23/25.
//

import SwiftUI

struct ProfileView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                
                // Header Section
                LinearGradient(colors: [Color.blue, Color.deepBlue],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                    .frame(height: 220)
                    .overlay(
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.2))
                                    .frame(width: 96, height: 96)
                                Image(systemName: "person.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.white)
                            }
                            Text("Demo User")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                            Text("demo@healthapp.com")
                                .font(.system(size: 16))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 0))
                    .ignoresSafeArea(edges: .top)
                
                // About Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("About This App")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                    
                    InfoCard(icon: "info.circle.fill",
                             iconColor: .blue,
                             title: "HealthKit Integration",
                             text: "This app connects to Apple HealthKit to retrieve and display your health metrics including steps, heart rate, distance, calories, and sleep data.")
                    
                    InfoCard(icon: "shield.fill",
                             iconColor: .green,
                             title: "Privacy & Security",
                             text: "Your health data is stored securely in Snowflake with row-level security enabled. Only you can access your own health metrics.")
                    
                    InfoCard(icon: "gearshape.fill",
                             iconColor: .orange,
                             title: "How It Works",
                             text: "1. Grant HealthKit permissions\n2. View your latest health metrics\n3. Sync data to cloud database\n4. Track your health over time")
                }
                .padding(.horizontal, 16)
                
                // Requirements Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Requirements")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                    
                    RequirementCard(title: "iOS Device Required",
                                    text: "HealthKit is only available on iOS devices. To test on a real device, you'll need to build and run this app using Xcode or TestFlight.")
                    
                    RequirementCard(title: "Setup Steps",
                                    text: "1. Enable HealthKit capability\n2. Add usage descriptions in Info.plist\n3. Install HealthKit framework\n4. Build and deploy to an iOS device")
                }
                .padding(.horizontal, 16)
                
                // Footer
                VStack(spacing: 4) {
                    Text("Health App v1.0.0")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.gray)
                    Text("Built by Mr. Dave")
                        .font(.system(size: 12))
                        .foregroundColor(.gray.opacity(0.6))
                }
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.horizontal, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea(edges: .all)
    }
}

// MARK: - InfoCard Component
struct InfoCard: View {
    var icon: String
    var iconColor: Color
    var title: String
    var text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(.systemGray6))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                    .font(.system(size: 18))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                Text(text)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .lineSpacing(4)
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
        .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
    }
}

// MARK: - RequirementCard Component
struct RequirementCard: View {
    var title: String
    var text: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.black)
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .lineSpacing(4)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
        .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
    }
}


#Preview {
    ProfileView()
}
