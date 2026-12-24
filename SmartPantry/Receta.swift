
import Foundation

struct Receta: Decodable {
    let nombre: String
    let tiempoMinutos: Int
    let disponibles: [String]
    let faltantes: [String]
    let pasos: [String]
}

