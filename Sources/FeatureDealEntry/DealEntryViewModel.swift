import Foundation
import DealCore
import DesignSystem
#if canImport(SwiftUI)
import SwiftUI
#endif

/// PDRC-02: explicit manual input buffers. Empty and malformed text never
/// become zero. Only a completely parsed draft may enter underwriting.
#if canImport(SwiftUI)
@Observable
#endif
public final class DealEntryViewModel: @unchecked Sendable {
    public var draftDeal: DraftDeal
    public var nameString = ""
    public var addressString = ""
    public var unitsString = ""
    public var purchasePriceString = ""
    public var closingCostsString = ""
    public var rehabString = ""
    public var contingencyString = ""
    public var financingFeesString = ""
    public var sellerCreditsString = ""
    public var monthlyRentString = ""
    public var monthlyOtherIncomeString = ""
    public var vacancyPercentageString = ""
    public var creditLossPercentageString = ""
    public var annualTaxString = ""
    public var annualInsuranceString = ""
    public var annualMaintenanceString = ""
    public var annualManagementString = ""
    public var annualUtilitiesString = ""
    public var annualHOAString = ""
    public var annualOtherExpenseString = ""
    public var annualReservesString = ""
    public var mortgagePrincipalString = ""
    public var interestRatePercentageString = ""
    public var amortizationMonthsString = ""
    public var termMonthsString = ""
    public var validationIssues: [ValidationIssue] = []

    public init(draftDeal: DraftDeal? = nil) {
        self.draftDeal = draftDeal ?? DraftDeal()
        if draftDeal != nil { updateStringsFromDraft() }
    }

    public func updateStringsFromDraft() {
        let s = draftDeal.baseScenario
        func number(_ value: Decimal) -> String { NSDecimalNumber(decimal: value).stringValue }
        func income(_ category: IncomeCategory) -> String {
            let lines = s.incomeLines.filter { $0.category == category }
            return lines.isEmpty ? "" : number(lines.reduce(Decimal(0)) { $0 + $1.annualizedAmount.amount } / 12)
        }
        func expense(_ category: ExpenseCategory) -> String {
            let lines = s.expenseLines.filter { $0.category == category }
            return lines.isEmpty ? "" : number(lines.reduce(Decimal(0)) { $0 + $1.annualizedAmount.amount })
        }
        nameString = draftDeal.name
        addressString = draftDeal.address
        unitsString = String(draftDeal.property.numberOfUnits)
        purchasePriceString = number(s.projectCost.purchasePrice.amount)
        closingCostsString = number(s.projectCost.closingCosts.amount)
        rehabString = number(s.projectCost.rehabBudget.amount)
        contingencyString = number(s.projectCost.rehabContingency.amount)
        financingFeesString = number(s.projectCost.financingFees.amount)
        sellerCreditsString = number(s.projectCost.sellerCredits.amount)
        monthlyRentString = income(.contractualRent)
        monthlyOtherIncomeString = income(.other)
        vacancyPercentageString = s.assumptions["vacancyRate"].map { number($0.value * 100) } ?? ""
        creditLossPercentageString = s.assumptions["creditLossRate"].map { number($0.value * 100) } ?? ""
        annualTaxString = expense(.propertyTax)
        annualInsuranceString = expense(.insurance)
        annualMaintenanceString = expense(.maintenance)
        annualManagementString = expense(.propertyManagement)
        annualUtilitiesString = expense(.utilities)
        annualHOAString = expense(.hoa)
        annualOtherExpenseString = expense(.otherOperating)
        annualReservesString = expense(.capitalReserves)
        mortgagePrincipalString = number(s.financingPlan.totalDebtPrincipal.amount)
        interestRatePercentageString = ""
        amortizationMonthsString = ""
        termMonthsString = ""
        if let loan = s.financingPlan.firstMortgage {
            interestRatePercentageString = number(loan.interestRate.percentage)
            amortizationMonthsString = String(loan.amortizationMonths)
            termMonthsString = String(loan.contractualTermMonths)
        }
    }

    public var inputSignature: [String] {
        [nameString, addressString, unitsString, purchasePriceString, closingCostsString,
         rehabString, contingencyString, financingFeesString, sellerCreditsString,
         monthlyRentString, monthlyOtherIncomeString, vacancyPercentageString, creditLossPercentageString,
         annualTaxString, annualInsuranceString, annualMaintenanceString, annualManagementString,
         annualUtilitiesString, annualHOAString, annualOtherExpenseString, annualReservesString,
         mortgagePrincipalString, interestRatePercentageString, amortizationMonthsString, termMonthsString]
    }

    /// Strict, locale-stable nonnegative base-ten input. No fallback value.
    private static func parse(_ value: String) -> Decimal? {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.range(of: #"^[0-9]+(\.[0-9]+)?$"#, options: .regularExpression) != nil,
              let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")),
              value <= 999_999_999_999 else { return nil }
        return value
    }

    public func updateDraftFromStrings() {
        var issues: [ValidationIssue] = []
        func issue(_ field: String, _ message: String) {
            issues.append(ValidationIssue(code: "INPUT-\(field)", severity: .error, field: field, message: message))
        }
        func value(_ field: String, _ label: String, _ raw: String, positive: Bool = false, limit: Decimal = 999_999_999_999) -> Decimal? {
            guard let parsed = Self.parse(raw), parsed <= limit, !positive || parsed > 0 else {
                issue(field, "\(label): enter a valid \(positive ? "positive" : "nonnegative") number. Enter 0 explicitly when applicable.")
                return nil
            }
            return parsed
        }
        func integer(_ field: String, _ label: String, _ raw: String, max: Int) -> Int? {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let parsed = Int(text), parsed >= 1, parsed <= max else {
                issue(field, "\(label): enter a whole number from 1 to \(max).")
                return nil
            }
            return parsed
        }
        let units = integer("units", "Rental units", unitsString, max: 20)
        let purchase = value("purchasePrice", "Purchase price", purchasePriceString, positive: true)
        let closing = value("closingCosts", "Closing costs", closingCostsString)
        let rehab = value("rehab", "Rehabilitation budget", rehabString)
        let contingency = value("contingency", "Rehab contingency", contingencyString)
        let fees = value("financingFees", "Financing fees", financingFeesString)
        let credits = value("sellerCredits", "Seller credits", sellerCreditsString)
        let rent = value("rent", "Scheduled monthly rent", monthlyRentString, positive: true)
        let otherIncome = value("otherIncome", "Other monthly income", monthlyOtherIncomeString)
        let vacancy = value("vacancy", "Vacancy percentage", vacancyPercentageString, limit: 100)
        let creditLoss = value("creditLoss", "Credit loss percentage", creditLossPercentageString, limit: 100)
        if let v = vacancy, let c = creditLoss, v + c > 100 {
            issue("loss", "Vacancy and credit loss together cannot exceed 100%.")
        }
        let inputs: [(ExpenseCategory, String, String)] = [
            (.propertyTax, "Annual property tax", annualTaxString),
            (.insurance, "Annual insurance", annualInsuranceString),
            (.maintenance, "Annual maintenance and repairs", annualMaintenanceString),
            (.propertyManagement, "Annual property management", annualManagementString),
            (.utilities, "Annual landlord-paid utilities", annualUtilitiesString),
            (.hoa, "Annual HOA dues", annualHOAString),
            (.otherOperating, "Other annual operating expenses", annualOtherExpenseString),
            (.capitalReserves, "Annual capital reserves", annualReservesString)
        ]
        var expenses: [ExpenseLine] = []
        for (category, label, raw) in inputs {
            if let amount = value(category.rawValue, label, raw) {
                expenses.append(ExpenseLine(category: category, amount: CurrencyAmount(amount: amount), frequency: .annual))
            }
        }
        let principal = value("principal", "Loan principal", mortgagePrincipalString)
        var financing: FinancingPlan = .allCash
        if let p = principal, p > 0 {
            let rate = value("rate", "Interest rate percentage", interestRatePercentageString, limit: 100)
            let amortization = integer("amortization", "Amortization months", amortizationMonthsString, max: 600)
            let term = integer("term", "Maturity months", termMonthsString, max: 600)
            if let a = amortization, let t = term, t > a {
                issue("term", "Maturity months cannot exceed amortization months for this loan.")
            }
            if let rate, let amortization, let term {
                financing = FinancingPlan(debtLayers: [
                    DebtLayer(name: "First Mortgage", financingType: term < amortization ? .balloon : .amortizing,
                              principal: CurrencyAmount(amount: p), interestRate: Rate(fraction: rate / 100),
                              amortizationMonths: amortization, contractualTermMonths: term)
                ])
            }
        }
        // A zero principal with entered loan terms is an ambiguous configuration.
        if principal == 0 && [interestRatePercentageString, amortizationMonthsString, termMonthsString]
            .contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            issue("cashLoan", "For an all-cash purchase, clear the loan interest and term fields.")
        }

        guard issues.isEmpty, let units, let purchase, let closing, let rehab, let contingency,
              let fees, let credits, let rent, let otherIncome, let vacancy, let creditLoss else {
            validationIssues = issues
            return
        }
        var updated = draftDeal
        updated.name = nameString
        updated.address = addressString
        updated.property.numberOfUnits = units
        updated.property.propertyType = units == 1 ? .singleFamily : .multiFamily
        updated.baseScenario.projectCost = ProjectCost(
            purchasePrice: CurrencyAmount(amount: purchase),
            closingCosts: CurrencyAmount(amount: closing),
            rehabBudget: CurrencyAmount(amount: rehab),
            rehabContingency: CurrencyAmount(amount: contingency),
            financingFees: CurrencyAmount(amount: fees),
            sellerCredits: CurrencyAmount(amount: credits))
        updated.baseScenario.incomeLines = [
            IncomeLine(category: .contractualRent, amount: CurrencyAmount(amount: rent)),
            IncomeLine(category: .other, amount: CurrencyAmount(amount: otherIncome))
        ]
        updated.baseScenario.expenseLines = expenses
        updated.baseScenario.assumptions["vacancyRate"] = Assumption(key: "vacancyRate", value: vacancy / 100, unit: "fraction", note: "Manually entered")
        updated.baseScenario.assumptions["creditLossRate"] = Assumption(key: "creditLossRate", value: creditLoss / 100, unit: "fraction", note: "Manually entered")
        updated.baseScenario.financingPlan = financing
        validationIssues = updated.validate()
        if !validationIssues.contains(where: { $0.severity == .error }) { draftDeal = updated }
    }

    public func validate() -> [ValidationIssue] {
        updateDraftFromStrings()
        return validationIssues
    }

    public func commitToCanonical() throws -> CanonicalDeal {
        let issues = validate()
        guard !issues.contains(where: { $0.severity == .error }) else {
            throw DraftDealValidationError.missingRequiredFields(issues: issues)
        }
        return try draftDeal.toCanonical()
    }
}
