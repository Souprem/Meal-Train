import Foundation

struct House: Codable {
    let id: String
    let name: String
    var members: [String] // List of User IDs
    let joinCode: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case members
        case joinCode
    }
}
