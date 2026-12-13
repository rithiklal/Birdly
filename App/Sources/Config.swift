import Foundation

/// Values to change before release.
enum AppConfig {
    /// Must match the product IDs created in App Store Connect (and Configuration.storekit).
    static let yearlyProductID = "com.yourcompany.panchapakshi.pro.yearly"
    static let monthlyProductID = "com.yourcompany.panchapakshi.pro.monthly"
    static var productIDs: [String] { [yearlyProductID, monthlyProductID] }

    // Replace with your own pages before submitting to the App Store.
    static let privacyURL = URL(string: "https://example.com/panchapakshi/privacy")!
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportEmail = "support@example.com"

    /// Free users can add this many people; Pro removes the limit.
    static let freeProfileLimit = 1
    static let proProfileLimit = 8
}
