//
//  HistoryView.swift
//  Activity Export
//
//  Updated to match React Native history.tsx UI
//

import SwiftUI
import Charts

struct HistoryView: View {
    // UI-only placeholders (no logic/data fetching)
    @State private var selectedQuickDays: Int? = 7
    @State private var startDate: Date = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
    @State private var endDate: Date = Date()

    var daysDiffText: String {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: startDate), to: Calendar.current.startOfDay(for: endDate)).day ?? 0
        return "\(max(days, 0)) days of data"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // Header
                LinearGradient(colors: [Color.blue, Color.deepBlue],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                    .frame(height: 160)
                    .overlay(
                        VStack(spacing: 4) {
                            Text("Health History")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundColor(.white)
                            Text(daysDiffText)
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    )
                    .ignoresSafeArea(edges: .top)

                VStack(spacing: 16) {

                    // Date Range Section (matches DateRangePicker in RN)
                    DateRangePickerView(
                        selectedQuickDays: $selectedQuickDays,
                        startDate: $startDate,
                        endDate: $endDate
                    )

                    // Charts Section
                    VStack(spacing: 16) {
                        MetricChartView(title: "Steps", color: .red, unit: "steps", average: "7,850", total: "54,950")
                        MetricChartView(title: "Heart Rate", color: .pink, unit: "bpm", average: "72", total: "—")
                        MetricChartView(title: "Distance", color: .blue, unit: "km", average: "5.8", total: "40.6")
                        MetricChartView(title: "Active Energy", color: .orange, unit: "kcal", average: "430", total: "3,010")
                        MetricChartView(title: "Sleep", color: .purple, unit: "hours", average: "7.3", total: "51.1")
                    }

                    // Empty State (shown when no data in RN; here as placeholder)
                    EmptyStateView()
                        .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea(edges: .all)
    }
}

// MARK: - DateRangePicker View (UI-only)
struct DateRangePickerView: View {
    @Binding var selectedQuickDays: Int?
    @Binding var startDate: Date
    @Binding var endDate: Date

    private let quickOptions: [Int] = [7, 14, 30, 90]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Quick select buttons
            HStack(spacing: 8) {
                ForEach(quickOptions, id: \.self) { d in
                    Button {
                        selectedQuickDays = d
                        endDate = Date()
                        startDate = Calendar.current.date(byAdding: .day, value: -d, to: endDate) ?? endDate
                    } label: {
                        Text("\(d)d")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(selectedQuickDays == d ? .white : .blue)
                            .frame(minWidth: 52, minHeight: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(selectedQuickDays == d ? Color.blue : Color.blue.opacity(0.1))
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            // Start/End pickers (compact style, like RN date inputs)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Start Date")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.gray)
                    DatePicker("", selection: $startDate, displayedComponents: .date)
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                        .padding(10)
                        .background(Color.white)
                        .cornerRadius(10)
                        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("End Date")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.gray)
                    DatePicker("", selection: $endDate, in: ...Date(), displayedComponents: .date)
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                        .padding(10)
                        .background(Color.white)
                        .cornerRadius(10)
                        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Metric Chart Card (UI-only)
struct MetricChartView: View {
    var title: String
    var color: Color
    var unit: String
    var average: String
    var total: String

    struct MetricData: Identifiable {
        let id = UUID()
        let day: Int
        let value: Double
    }

    let sampleData: [MetricData] = [
        MetricData(day: 1, value: 50),
        MetricData(day: 2, value: 80),
        MetricData(day: 3, value: 65),
        MetricData(day: 4, value: 90),
        MetricData(day: 5, value: 70),
        MetricData(day: 6, value: 85),
        MetricData(day: 7, value: 75)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))

            // Chart using Swift Charts
            Chart {
                ForEach(sampleData) { dataPoint in
                    LineMark(
                        x: .value("Day", dataPoint.day),
                        y: .value("Value", dataPoint.value)
                    )
                    .foregroundStyle(color)
                    .interpolationMethod(.catmullRom)
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 150)
            .background(color.opacity(0.15))
            .cornerRadius(12)

            // Footer: average + total (to mirror RN MetricChart props)
            HStack {
                HStack(spacing: 6) {
                    Text("Average")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.gray)
                    Text(average)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                    Text(unit)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }

                Spacer()

                HStack(spacing: 6) {
                    Text("Total")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.gray)
                    Text(total)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                    Text(unit)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Empty State (matches RN empty card)
struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("No Data Available")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.black)
            Text("Sync your health data from the Today tab to see historical trends here.")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

#Preview {
    HistoryView()
}
