//
//  HealthDashboardView.swift
//  Activity Export
//
//  Created by GRIPHCON on 10/23/25.
//

import SwiftUI
import HealthKit

struct HealthDashboardView: View {
    @State private var isLoading = false
    @State private var isSyncing = false
    @State private var isConnectedToDatabase = false
    @State private var healthData: [String: Double] = [:]
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            LinearGradient(colors: [Color.blue, Color.deepBlue],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .frame(height: 150)
                .overlay(
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Health Dashboard")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.white)
                        Text("Last updated: 10:45 AM")
                            .font(.system(size: 15))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 70)
                )
                .ignoresSafeArea(edges: .top)
            
            if isLoading {
                ProgressView()
                    .padding(.vertical, 8)
            }
            
            if isConnectedToDatabase {
                Text("Connected to Database")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.green)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(Color.green.opacity(0.2))
                    .transition(.opacity)
                    .animation(.easeInOut, value: isConnectedToDatabase)
            }
            
            // Scrollable Content
            ScrollView {
                VStack(spacing: 16) {
                    // Metrics Section
                    VStack(spacing: 12) {
                        HealthMetricCardView(icon: "figure.walk.circle.fill",
                                             title: "Steps",
                                             value: String(format: "%.0f", healthData["steps"] ?? 0),
                                             unit: "steps",
                                             color: .red)
                        
                        HealthMetricCardView(icon: "heart.fill",
                                             title: "Heart Rate",
                                             value: String(format: "%.0f", healthData["heartRate"] ?? 0),
                                             unit: "bpm",
                                             color: .pink)
                        
                        HealthMetricCardView(icon: "chart.line.uptrend.xyaxis",
                                             title: "Distance",
                                             value: String(format: "%.1f", healthData["distance"] ?? 0),
                                             unit: "km",
                                             color: .blue)
                        
                        HealthMetricCardView(icon: "flame.fill",
                                             title: "Active Energy",
                                             value: String(format: "%.0f", healthData["calories"] ?? 0),
                                             unit: "kcal",
                                             color: .orange)
                        
                        HealthMetricCardView(icon: "moon.fill",
                                             title: "Sleep",
                                             value: String(format: "%.1f", healthData["sleep"] ?? 0),
                                             unit: "hours",
                                             color: .purple)
                    }
                    .padding(.top, 8)
                    
                    // Buttons Section
                    VStack(spacing: 14) {
                        Button(action: {
                            isLoading = true
                            DispatchQueue.global().asyncAfter(deadline: .now() + 1.5) {
                                HealthDataManager.shared.fetchHealthData { data in
                                    DispatchQueue.main.async {
                                        self.healthData = data
                                        isLoading = false
                                    }
                                }
                            }
                        }, label: {
                            Text("Refresh Data")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(red: 0/255, green: 122/255, blue: 255/255))
                                .cornerRadius(16)
                        })
                        
                        Button(action: {
                            syncToDatabase()
                        }, label: {
                            Text(isSyncing ? "Syncing..." : "Sync to Database")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(isSyncing ? Color.gray : Color(red: 52/255, green: 199/255, blue: 89/255))
                                .cornerRadius(16)
                        })
                        .disabled(isSyncing)
                    }
                    .padding(.top, 8)
                    
                    // Demo Notice
                    VStack {
                        Text("Demo Mode - HealthKit requires iOS device")
                            .font(.system(size: 14))
                            .foregroundColor(Color.demoText)
                            .multilineTextAlignment(.center)
                            .padding(14)
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color.demoBackground)
                    .cornerRadius(14)
                    .padding(.top, 12)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 40)
                .background(Color(.systemGray6))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea(edges: .all)
        .onAppear {
            SupabaseManager.shared.testConnection { success in
                if success {
                    withAnimation {
                        isConnectedToDatabase = true
                    }
                }
                HealthDataManager.shared.requestAuthorization { success in
                    if success {
                        HealthDataManager.shared.fetchHealthData { data in
                            DispatchQueue.main.async {
                                self.healthData = data
                            }
                        }
                    } else {
                        print("HealthKit authorization not granted.")
                    }
                }
            }
        }
    }
    // MARK: - Sync to Database
    private func syncToDatabase() {
        isSyncing = true
        let userId = "demo-user"
        let now = ISO8601DateFormatter().string(from: Date())
        
        let metrics: [[String: Any]] = [
            ["user_id": userId, "metric_type": "steps", "value": healthData["steps"] ?? 0, "unit": "steps", "recorded_at": now],
            ["user_id": userId, "metric_type": "heart_rate", "value": healthData["heartRate"] ?? 0, "unit": "bpm", "recorded_at": now],
            ["user_id": userId, "metric_type": "distance", "value": healthData["distance"] ?? 0, "unit": "km", "recorded_at": now],
            ["user_id": userId, "metric_type": "active_energy", "value": healthData["calories"] ?? 0, "unit": "kcal", "recorded_at": now],
            ["user_id": userId, "metric_type": "sleep", "value": healthData["sleep"] ?? 0, "unit": "hours", "recorded_at": now]
        ]
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            SupabaseManager.shared.insertHealthData(metrics: metrics) { success in
                DispatchQueue.main.async {
                    isSyncing = false
                    if success {
                        print("✅ Data synced successfully.")
                    } else {
                        print("❌ Failed to sync data.")
                    }
                }
            }
        }
    }
}

// MARK: - Health Metric Card
struct HealthMetricCardView: View {
    var icon: String
    var title: String
    var value: String
    var unit: String
    var color: Color
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(color.opacity(0.12))
                    .frame(width: 56, height: 56)
                Image(systemName: icon)
                    .font(.system(size: 26))
                    .foregroundColor(color)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.black)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(value)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.black)
                    Text(unit)
                        .font(.system(size: 15))
                        .foregroundColor(.gray)
                }
            }
            Spacer()
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 3)
    }
}

#Preview {
    HealthDashboardView()
}
