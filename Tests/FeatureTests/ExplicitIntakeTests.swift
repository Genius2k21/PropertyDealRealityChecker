import Foundation
import DealCore
import FeatureDealEntry

#if canImport(Testing)
import Testing

private func validCashDeal() -> DealEntryViewModel {
    let vm = DealEntryViewModel()
    vm.nameString = "Synthetic cash rental"
    vm.unitsString = "1"
    vm.purchasePriceString = "300000"
    vm.closingCostsString = "8000"
    vm.rehabString = "0"
    vm.contingencyString = "0"
    vm.financingFeesString = "0"
    vm.sellerCreditsString = "0"
    vm.monthlyRentString = "3000"
    vm.monthlyOtherIncomeString = "0"
    vm.vacancyPercentageString = "10"
    vm.creditLossPercentageString = "0"
    vm.annualTaxString = "3000"
    vm.annualInsuranceString = "1200"
    vm.annualMaintenanceString = "2400"
    vm.annualManagementString = "1200"
    vm.annualUtilitiesString = "600"
    vm.annualHOAString = "0"
    vm.annualOtherExpenseString = "0"
    vm.annualReservesString = "1200"
    vm.mortgagePrincipalString = "0"
    return vm
}

@Test("Blank financial inputs cannot reach underwriting")
func blankInputsBlocked() {
    let vm = DealEntryViewModel()
    #expect(vm.purchasePriceString.isEmpty)
    #expect(vm.vacancyPercentageString.isEmpty)
    #expect(vm.validate().contains { $0.field == "purchasePrice" && $0.severity == .error })
    #expect(throws: DraftDealValidationError.self) { try vm.commitToCanonical() }
}

@Test("Unknown, malformed and negative expenses are rejected, explicit zero is allowed")
func malformedExpensesBlocked() throws {
    let vm = validCashDeal()
    for invalid in ["", "12abc", "-1", "2.5.0", "NaN"] {
        vm.annualMaintenanceString = invalid
        #expect(throws: DraftDealValidationError.self) { try vm.commitToCanonical() }
        #expect(vm.validationIssues.contains { $0.severity == .error })
    }
    vm.annualMaintenanceString = "0"
    let canonical = try vm.commitToCanonical()
    #expect(canonical.scenario.expenseLines.first { $0.category == .maintenance }?.amount.amount == 0)
}

@Test("Cash deal manual assumptions reconcile independently calculated totals")
func explicitCashFixture() throws {
    let canonical = try validCashDeal().commitToCanonical()
    #expect(canonical.scenario.financingPlan.isAllCash)
    #expect(canonical.scenario.assumptions["vacancyRate"]?.value == Decimal(string: "0.10"))
    let snapshot = UnderwritingEngine.evaluate(deal: canonical)
    #expect(snapshot.metrics.grossScheduledIncome.amount == 36000)
    #expect(snapshot.metrics.effectiveGrossIncome.amount == 32400)
    #expect(snapshot.metrics.netOperatingIncome.amount == 24000)
    #expect(snapshot.metrics.ownerCashFlow.amount == 22800)
    #expect(snapshot.metrics.initialCashRequired.amount == 308000)
    #expect(snapshot.metrics.annualDebtService.amount == 0)
}

@Test("Invalid loss assumptions, units and debt terms cannot pass")
func invalidRangesBlocked() throws {
    let vm = validCashDeal()
    vm.vacancyPercentageString = "90"
    vm.creditLossPercentageString = "11"
    #expect(throws: DraftDealValidationError.self) { try vm.commitToCanonical() }
    vm.vacancyPercentageString = "10"
    vm.creditLossPercentageString = "0"
    vm.unitsString = "21"
    #expect(throws: DraftDealValidationError.self) { try vm.commitToCanonical() }
    vm.unitsString = "1"
    vm.mortgagePrincipalString = "240000"
    #expect(throws: DraftDealValidationError.self) { try vm.commitToCanonical() }
    vm.interestRatePercentageString = "6.5"
    vm.amortizationMonthsString = "360"
    vm.termMonthsString = "60"
    let canonical = try vm.commitToCanonical()
    #expect(canonical.scenario.financingPlan.hasBalloon)
    #expect(canonical.scenario.financingPlan.firstMortgage?.contractualTermMonths == 60)
}

@Test("A failed edit cannot silently reuse the last valid draft")
func invalidEditBlocked() throws {
    let vm = validCashDeal()
    _ = try vm.commitToCanonical()
    vm.annualInsuranceString = ""
    #expect(throws: DraftDealValidationError.self) { try vm.commitToCanonical() }
}

@Test("Cash purchases reject conflicting loan terms")
func ambiguousCashBlocked() {
    let vm = validCashDeal()
    vm.interestRatePercentageString = "5"
    #expect(throws: DraftDealValidationError.self) { try vm.commitToCanonical() }
}
#endif
