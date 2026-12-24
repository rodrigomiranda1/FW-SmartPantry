import Foundation

enum CategoriasAlimento {
    private static let grupos: [(nombre: String, anteriores: [String], ilustracion: Int)] = [
        ("Frutas y verduras", [], 114),
        ("Carnes y proteínas", ["Carnes y embutidos", "Pescados y mariscos", "Huevos"], 115),
        ("Leche y derivados", ["Lácteos"], 111),
        ("Panes, granos y pastas", ["Panadería", "Granos"], 117),
        ("Bebidas", [], 118),
        ("Snacks y dulces", [], 119),
        ("Otros", [], 110)
    ]

    static let todas = grupos.map { $0.nombre }

    static func grupo(para categoria: String?) -> (nombre: String, ilustracion: Int) {
        let guardada = (categoria ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        
        for grupo in grupos {
            let coincide = ([grupo.nombre] + grupo.anteriores).contains { nombre in
                nombre.compare(guardada, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
            }
            
            if coincide {
                return (grupo.nombre, grupo.ilustracion)
            }
        }
        
        return ("Otros", 110)
    }
}
