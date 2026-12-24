public import CoreData

extension PerfilAlimentario {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PerfilAlimentario> {
        return NSFetchRequest<PerfilAlimentario>(entityName: "PerfilAlimentario")
    }

    @NSManaged nonisolated public var alergias: String?
    @NSManaged nonisolated public var intolerancias: String?
    @NSManaged nonisolated public var preferencias: String?
}
