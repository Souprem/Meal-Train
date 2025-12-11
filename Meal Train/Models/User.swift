import Foundation

struct User: Codable {
    let id: String
    let name: String
    let email: String
    var houseId: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case houseId
    }
}
