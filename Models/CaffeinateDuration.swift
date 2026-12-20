import Foundation

enum CaffeinateDuration: String, CaseIterable, Identifiable, Codable {
    case minutes15
    case minutes30
    case hour1
    case hours2
    case hours4
    case hours8
    case unlimited

    var id: String { rawValue }

    var title: String {
        switch self {
        case .minutes15: return "15分"
        case .minutes30: return "30分"
        case .hour1: return "1時間"
        case .hours2: return "2時間"
        case .hours4: return "4時間"
        case .hours8: return "8時間"
        case .unlimited: return "無期限"
        }
    }

    /// `nil` means unlimited.
    var seconds: TimeInterval? {
        switch self {
        case .minutes15: return 15 * 60
        case .minutes30: return 30 * 60
        case .hour1: return 60 * 60
        case .hours2: return 2 * 60 * 60
        case .hours4: return 4 * 60 * 60
        case .hours8: return 8 * 60 * 60
        case .unlimited: return nil
        }
    }

    static let `default`: CaffeinateDuration = .hours2
}
