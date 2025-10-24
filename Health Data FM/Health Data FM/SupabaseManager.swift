import Supabase
import Foundation

struct AnyDecodable: Decodable {}

struct SupabaseConfig {
    static let projectURL = URL(string: "https://uvtlpuzhutotqacctroq.supabase.co")!
    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InV2dGxwdXpodXRvdHFhY2N0cm9xIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjEyNTQxMzcsImV4cCI6MjA3NjgzMDEzN30.skzxe5lz42XfaPjsdq1ps1BcnJ3ObBUYZQ24bYQDkyg"
}

class SupabaseManager {
    static let shared = SupabaseManager()
    private var client: SupabaseClient?

    private init() {
        initializeClient()
    }

    func initializeClient() {
        client = SupabaseClient(supabaseURL: SupabaseConfig.projectURL, supabaseKey: SupabaseConfig.anonKey)
        if client != nil {
            print("Supabase client initialized successfully.")
        } else {
            print("Failed to initialize Supabase client.")
        }
    }

    func insertMetric(type: String, value: Double, unit: String, completion: @escaping (Bool) -> Void) {
        Task {
            if client == nil {
                initializeClient()
                if client != nil {
                    print("Supabase client reinitialized successfully.")
                } else {
                    print("Supabase client is not initialized. Cannot insert metric.")
                    completion(false)
                    return
                }
            }
            struct HealthMetricInsert: Encodable {
                let user_id: String
                let metric_type: String
                let value: Double
                let unit: String
                let recorded_at: String
            }
            do {
                let metric = HealthMetricInsert(
                    user_id: "demo-user",
                    metric_type: type,
                    value: value,
                    unit: unit,
                    recorded_at: ISO8601DateFormatter().string(from: Date())
                )
                try await client!
                    .from("health_metrics")
                    .insert(metric)
                    .execute()
                print("Data inserted successfully.")
                completion(true)
            } catch {
                print("Insert failed:", error.localizedDescription)
                completion(false)
            }
        }
    }

    func testConnection(completion: @escaping (Bool) -> Void) {
        Task {
            do {
                // We only need to prove connectivity; fetch a single id
                let _: [AnyDecodable] = try await client!
                    .from("health_metrics")
                    .select("id")
                    .limit(1)
                    .execute()
                    .value
                print("Connected to Supabase successfully.")
                completion(true)
            } catch {
                print("Failed to connect:", error.localizedDescription)
                completion(false)
            }
        }
    }

    func insertHealthData(metrics: [[String: Any]], completion: @escaping (Bool) -> Void) {
        Task {
            if client == nil {
                initializeClient()
                if client != nil {
                    print("Supabase client reinitialized successfully.")
                } else {
                    print("Supabase client is not initialized. Cannot insert health data.")
                    completion(false)
                    return
                }
            }
            do {
                struct HealthMetricInsert: Encodable {
                    let user_id: String
                    let metric_type: String
                    let value: Double
                    let unit: String
                    let recorded_at: String
                }
                
                // Convert the generic [[String: Any]] into [HealthMetricInsert]
                let inserts: [HealthMetricInsert] = metrics.compactMap { item in
                    guard
                        let user_id = item["user_id"] as? String,
                        let metric_type = item["metric_type"] as? String,
                        let value = item["value"] as? Double,
                        let unit = item["unit"] as? String,
                        let recorded_at = item["recorded_at"] as? String
                    else {
                        return nil
                    }
                    return HealthMetricInsert(
                        user_id: user_id,
                        metric_type: metric_type,
                        value: value,
                        unit: unit,
                        recorded_at: recorded_at
                    )
                }

                let isoFormatter = ISO8601DateFormatter()
                isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                let calendar = Calendar.current

                for insert in inserts {
                    // Parse recorded_at as Date
                    if let recordedAtDate = isoFormatter.date(from: insert.recorded_at) ?? ISO8601DateFormatter().date(from: insert.recorded_at) {
                        // Compute start and end of day using Calendar
                        let startOfDayDate = calendar.startOfDay(for: recordedAtDate)
                        let endOfDayDate = calendar.date(byAdding: DateComponents(day: 1, second: -1), to: startOfDayDate) ?? startOfDayDate
                        // Format as ISO8601 string with fractional seconds
                        let startOfDayStr = isoFormatter.string(from: startOfDayDate)
                        let endOfDayStr = isoFormatter.string(from: endOfDayDate)

                        // Query for existing records for same user_id and metric_type in date range
                        let existing: [AnyDecodable] = try await client!
                            .from("health_metrics")
                            .select("id")
                            .eq("user_id", value: insert.user_id)
                            .eq("metric_type", value: insert.metric_type)
                            .gte("recorded_at", value: startOfDayStr)
                            .lte("recorded_at", value: endOfDayStr)
                            .execute()
                            .value

                        // If no existing records, insert the new record (or upsert to replace duplicates)
                        if existing.isEmpty {
                            try await client!
                                .from("health_metrics")
                                .upsert(insert, onConflict: "user_id, metric_type, recorded_at")
                                .execute()
                        }
                    }
                }

                print("✅ Supabase insert successful.")
                completion(true)
            } catch {
                print("❌ Error inserting data: \(error)")
                completion(false)
            }
        }
    }

    // MARK: - Workout Data Sync
    /// Inserts workout data into the "workout_data" table after deleting existing records for the same user and date.
    /// - Parameters:
    ///   - workouts: Array of dictionaries representing workouts.
    ///   - completion: Closure called with true on success, false on failure.
    func insertWorkoutData(workouts: [[String: Any]], completion: @escaping (Bool) -> Void) {
        Task {
            if self.client == nil {
                initializeClient()
                if self.client != nil {
                    print("Supabase client reinitialized successfully.")
                } else {
                    print("Supabase client is not initialized. Cannot insert workout data.")
                    completion(false)
                    return
                }
            }
            do {
                struct WorkoutInsert: Encodable {
                    let user_id: String
                    let workout_type: String
                    let duration: Double
                    let distance: Double
                    let energy: Double
                    let start_date: String
                    let end_date: String
                }

                let inserts: [WorkoutInsert] = workouts.compactMap { item in
                    guard
                        let user_id = item["user_id"] as? String,
                        let workout_type = item["workout_type"] as? String,
                        let duration = item["duration"] as? Double,
                        let distance = item["distance"] as? Double,
                        let energy = item["energy"] as? Double,
                        let start_date = item["start_date"] as? String,
                        let end_date = item["end_date"] as? String
                    else { return nil }

                    return WorkoutInsert(
                        user_id: user_id,
                        workout_type: workout_type,
                        duration: duration,
                        distance: distance,
                        energy: energy,
                        start_date: start_date,
                        end_date: end_date
                    )
                }

                // For each insert, delete existing workouts for same user_id and date
                for insert in inserts {
                    if let dateOnly = insert.start_date.split(separator: "T").first {
                        let dateString = String(dateOnly)
                        let isoFormatter = ISO8601DateFormatter()
                        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                        if let dayDate = isoFormatter.date(from: "\(dateString)T00:00:00Z") ?? ISO8601DateFormatter().date(from: "\(dateString)T00:00:00Z") {
                            let startOfDay = isoFormatter.string(from: dayDate)
                            let endOfDayDate = Calendar.current.date(byAdding: .day, value: 1, to: dayDate)?.addingTimeInterval(-1)
                            let endOfDay = endOfDayDate != nil ? isoFormatter.string(from: endOfDayDate!) : isoFormatter.string(from: dayDate)
                            try await self.client!
                                .from("workout_data")
                                .delete()
                                .eq("user_id", value: insert.user_id)
                                .gte("start_date", value: startOfDay)
                                .lte("start_date", value: endOfDay)
                                .eq("workout_type", value: insert.workout_type)
                                .execute()
                        }
                    }
                }

                try await self.client!
                    .from("workout_data")
                    .insert(inserts)
                    .execute()

                print("✅ Supabase workout insert successful.")
                completion(true)
            } catch {
                print("❌ Error inserting workout data: \(error)")
                completion(false)
            }
        }
    }
}
