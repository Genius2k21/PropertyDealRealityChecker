//
//  MainTabView.swift
//  PropertyDealRealityChecker
//
//  Application shell - connect validated entry to the existing underwriting engine.
//
import Foundation
#if canImport(SwiftUI)
import SwiftUI
import FeatureDealEntry
import FeatureDashboard
import FeatureScenarios
import DealCore
import DesignSystem

public struct MainTabView: View {
    private enum Tab: Hashable { case entry, dashboard, scenarios }
    @State private var selectedTab: Tab = .entry
    @State private var entryViewModel = DealEntryViewModel()
    @State private var dashboardViewModel: DashboardViewModel?
    @State private var scenarioViewModel = ScenarioComparisonViewModel()

    public init() {}

    public var body: some View {
        TabView(selection: $selectedTab) {
            NavigationView {
                DealEntryView(viewModel: entryViewModel) { deal in
                    let snapshot = UnderwritingEngine.evaluate(deal: deal)
                    dashboardViewModel = DashboardViewModel(snapshot: snapshot)
                    let comparison = ScenarioComparisonViewModel()
                    comparison.addScenario(
                        name: "Base Case",
                        noi: snapshot.metrics.netOperatingIncome,
                        capRate: snapshot.metrics.capRate,
                        coc: snapshot.metrics.cashOnCashReturn,
                        dscr: snapshot.metrics.dscr,
                        isPassing: snapshot.verdict.category == .strong || snapshot.verdict.category == .workable
                    )
                    scenarioViewModel = comparison
                    selectedTab = .dashboard
                }
            }
            .tabItem { Label("Entry", systemImage: "doc.badge.plus") }
            .tag(Tab.entry)

            NavigationView {
                if let dashboardViewModel {
                    DashboardView(viewModel: dashboardViewModel)
                } else {
                    ContentUnavailableView("No evaluated deal", systemImage: "chart.bar.xaxis", description: Text("Enter and evaluate a property first."))
                }
            }
            .tabItem { Label("Dashboard", systemImage: "chart.bar.xaxis") }
            .tag(Tab.dashboard)

            NavigationView {
                if scenarioViewModel.columns.isEmpty {
                    ContentUnavailableView("No evaluated scenarios", systemImage: "arrow.left.arrow.right", description: Text("Evaluate a deal to see the base case."))
                } else {
                    ScenarioComparisonView(viewModel: scenarioViewModel)
                }
            }
            .tabItem { Label("Scenarios", systemImage: "arrow.left.arrow.right") }
            .tag(Tab.scenarios)
        }
        .accentColor(.designStrong)
    }
}
#endif
