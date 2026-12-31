import Foundation
import DealCore
import DesignSystem
#if canImport(SwiftUI)
import SwiftUI

/// PDRC-02: progressive sections with no pre-filled financial values.
public struct DealEntryView: View {
    @State private var viewModel: DealEntryViewModel
    @State private var attemptedEvaluation = false
    public var onCommit: ((CanonicalDeal) -> Void)?

    public init(viewModel: DealEntryViewModel = DealEntryViewModel(), onCommit: ((CanonicalDeal) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onCommit = onCommit
    }

    public var body: some View {
        Form {
            Section("Property details") {
                TextField("Deal name (optional)", text: $viewModel.nameString)
                TextField("Address (optional)", text: $viewModel.addressString)
                numeric("Rental units (1–20)", $viewModel.unitsString)
            }
            Section {
                numeric("Purchase price ($)", $viewModel.purchasePriceString)
                numeric("Closing costs ($)", $viewModel.closingCostsString)
                numeric("Rehabilitation budget ($)", $viewModel.rehabString)
                numeric("Rehab contingency ($)", $viewModel.contingencyString)
                numeric("Financing fees ($)", $viewModel.financingFeesString)
                numeric("Seller credits ($)", $viewModel.sellerCreditsString)
            } header: { Text("Property acquisition") } footer: {
                Text("Enter 0 only when a cost does not apply. All amounts are USD.")
            }
            Section("Income and vacancy") {
                numeric("Scheduled monthly rent ($)", $viewModel.monthlyRentString)
                numeric("Other monthly income ($)", $viewModel.monthlyOtherIncomeString)
                numeric("Vacancy (%)", $viewModel.vacancyPercentageString)
                numeric("Credit loss (%)", $viewModel.creditLossPercentageString)
            }
            Section("Annual operating expenses") {
                numeric("Property tax ($)", $viewModel.annualTaxString)
                numeric("Insurance ($)", $viewModel.annualInsuranceString)
                numeric("Maintenance and repairs ($)", $viewModel.annualMaintenanceString)
                numeric("Property management ($)", $viewModel.annualManagementString)
                numeric("Landlord-paid utilities ($)", $viewModel.annualUtilitiesString)
                numeric("HOA dues ($)", $viewModel.annualHOAString)
                numeric("Other operating expenses ($)", $viewModel.annualOtherExpenseString)
            }
            Section {
                numeric("Capital replacement reserves ($)", $viewModel.annualReservesString)
            } header: { Text("Annual reserves") } footer: {
                Text("Reserves are deducted from owner cash flow but excluded from accounting NOI.")
            }
            Section {
                numeric("Loan principal ($)", $viewModel.mortgagePrincipalString)
                numeric("Annual interest rate (%)", $viewModel.interestRatePercentageString)
                numeric("Amortization months", $viewModel.amortizationMonthsString)
                numeric("Contractual maturity months", $viewModel.termMonthsString)
            } header: { Text("Financing") } footer: {
                Text("For all-cash purchases, enter 0 principal and leave the other three loan fields blank. This iteration supports one amortizing or balloon loan.")
            }
            Section("Assumption review") {
                Label("Manually entered • Unverified", systemImage: "person.crop.circle.badge.questionmark")
                Text("No financial defaults are applied. Review every entry before evaluating. Calculated results depend on your assumptions.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if !viewModel.validationIssues.isEmpty {
                Section("Validation") {
                    ForEach(viewModel.validationIssues) { issue in
                        Label(issue.message, systemImage: issue.severity == .error ? "exclamationmark.circle" : "info.circle")
                            .foregroundStyle(issue.severity == .error ? Color.designHighRisk : Color.secondary)
                            .font(.subheadline)
                    }
                }
            }
            Section {
                Button(action: commitDeal) {
                    Label("Evaluate Deal", systemImage: "chart.bar.xaxis")
                        .font(.designTitleMedium)
                        .foregroundColor(.designStrong)
                }
            }
        }
        .navigationTitle("New Property Check")
        .onChange(of: viewModel.inputSignature) { _, _ in
            if attemptedEvaluation { _ = viewModel.validate() }
        }
    }

    private func numeric(_ title: String, _ binding: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline)
            TextField("Required", text: binding)
                .accessibilityLabel(title)
                #if os(iOS)
                .keyboardType(.decimalPad)
                #endif
        }
    }

    private func commitDeal() {
        attemptedEvaluation = true
        do {
            let canonical = try viewModel.commitToCanonical()
            onCommit?(canonical)
        } catch {
            // Input errors are already field-specific; do not replace them with a generic error.
            if viewModel.validationIssues.isEmpty {
                viewModel.validationIssues = [ValidationIssue(code: "ERR-001", severity: .error, field: "Form", message: "Unable to evaluate this deal. Review your entries.")]
            }
        }
    }
}
#endif
