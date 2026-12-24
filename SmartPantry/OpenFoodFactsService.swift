
import Foundation

struct OpenFoodFactsService {
    
    enum ErrorConsulta: Error {
        case codigoInvalido
        case respuestaInvalida
        case errorHTTP(Int)
    }
    
    private struct Respuesta: Decodable {
        let product: Producto?
    }
    
    private struct Producto: Decodable {
        let product_name: String?
    }
    
    func buscarProducto(codigo: String) async throws -> String? {
        let codigo = codigo.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !codigo.isEmpty, codigo.utf8.allSatisfy({
            (48...57).contains($0) }) else {
            throw ErrorConsulta.codigoInvalido
        }
        
        var componentes = URLComponents()
        componentes.scheme = "https"
        componentes.host = "world.openfoodfacts.org"
        componentes.path = "/api/v3/product/\(codigo)"
        componentes.queryItems = [URLQueryItem(name: "fields", value: "product_name")]
        
        guard let url = componentes.url else { throw ErrorConsulta.codigoInvalido}
        
        var solicitud = URLRequest(url: url, timeoutInterval: 15)
        solicitud.setValue("SmartPantry/1.0", forHTTPHeaderField: "User-Agent")
        
        let (datos, respuesta) = try await URLSession.shared.data(for: solicitud)
        
        guard let respuestaHTTP = respuesta as? HTTPURLResponse else {
            throw ErrorConsulta.respuestaInvalida
        }
        
        if respuestaHTTP.statusCode == 404 { return nil }
        
        guard (200..<300).contains(respuestaHTTP.statusCode) else {
            throw ErrorConsulta.errorHTTP(respuestaHTTP.statusCode)
        }
        
        let resultado = try JSONDecoder().decode(Respuesta.self, from: datos)
        guard let nombre = resultado.product?.product_name?.trimmingCharacters(in: .whitespacesAndNewlines), !nombre.isEmpty else {
            return nil
        }
        
        return nombre
        
    }
}
