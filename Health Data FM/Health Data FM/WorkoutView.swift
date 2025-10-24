//
//  WorkoutView.swift
//  Health Data FM
//
//  Created by GRIPHCON on 10/23/25.
//

import SwiftUI

struct WorkoutView: View {
    @State private var isLoading = true
    @State private var workouts: [HealthDataManager.Workout] = []
    @State private var isSyncing = false
    
    var body: some View {
        VStack(spacing: 20) {
            LinearGradient(
                gradient: Gradient(colors: [Color.blue, Color("DeepBlue")]),
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 140)
            .overlay(
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Workouts")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(.white)
                        Text("Recent Activity")
                            .font(.subheadline)
                            .foregroundColor(Color.white.opacity(0.7))
                    }
                    
                    Button(action: {
                        syncWorkoutData()
                    }) {
                        Text(isSyncing ? "Syncing..." : "Sync to Database")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color.blue.opacity(0.7), Color.blue]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(isSyncing)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20),
                alignment: .bottomLeading
            )
            .ignoresSafeArea(edges: .top)
            
            if isSyncing {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                    .padding()
            }
            
            if isLoading {
                Spacer()
                ProgressView("Loading workouts...")
                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                    .padding()
                Spacer()
            } else if workouts.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Text("No Workouts Found")
                        .font(.title3)
                        .fontWeight(.semibold)
                    Text("Once you record workouts in Health, they’ll appear here.")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(workouts, id: \.id) { workout in
                            WorkoutCard(workout: workout)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea(edges: .all)
        .onAppear {
            fetchWorkoutData()
        }
    }
    
    // MARK: - Load real workout data
    private func fetchWorkoutData() {
        isLoading = true
        let healthManager = HealthDataManager()
        healthManager.fetchWorkouts { workouts in
            DispatchQueue.main.async {
                self.workouts = workouts
                self.isLoading = false
            }
        }
    }
    
    // MARK: - Sync workout data to database
    private func syncWorkoutData() {
        guard !isSyncing else { return }
        isSyncing = true
        
        DispatchQueue.global().asyncAfter(deadline: .now() + 2.5) {
            let supabase = SupabaseManager.shared
            let workoutData: [[String: Any]] = workouts.map { workout in
                return [
                    "user_id": "demo-user",
                    "workout_type": workout.type,
                    "duration": workout.duration,
                    "distance": workout.distance,
                    "energy": workout.energy,
                    "start_date": ISO8601DateFormatter().string(from: workout.startDate),
                    "end_date": ISO8601DateFormatter().string(from: workout.endDate)
                ]
            }
            supabase.insertWorkoutData(workouts: workoutData) { success in
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    self.isSyncing = false
                    if success {
                        fetchWorkoutData()
                    }
                }
            }
        }
    }
}

// MARK: - WorkoutCard view
struct WorkoutCard: View {
    let workout: HealthDataManager.Workout
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(workout.type)
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                Text(workout.startDate, style: .date)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            HStack(spacing: 16) {
                Label("\(Int(workout.duration)) min", systemImage: "clock")
                Label("\(workout.distance, specifier: "%.1f") km", systemImage: "figure.walk")
                Label("\(Int(workout.energy)) kcal", systemImage: "flame.fill")
            }
            .font(.subheadline)
            .foregroundColor(.blue)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}

#Preview {
    WorkoutView()
}
