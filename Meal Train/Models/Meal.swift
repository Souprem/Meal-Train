import Foundation

struct Meal: Codable {
    let id: String
    let houseId: String // partition by house
    let date: Date
    var cookId: String? // User ID of the cook, nil if open
    var recipeTitle: String?
    var cost: Double?
    var description: String?
    var imageUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case houseId
        case date
        case cookId
        case recipeTitle
        case cost
        case description
        case imageUrl
    }
}
