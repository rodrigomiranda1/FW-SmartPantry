public import CoreData
public import Foundation

extension Alimento {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Alimento> {
        return NSFetchRequest<Alimento>(entityName: "Alimento")
    }

    @NSManaged nonisolated public var cantidad: Int64
    @NSManaged nonisolated public var categoria: String?
    @NSManaged nonisolated public var fechaRecordatorio: Date?
    @NSManaged nonisolated public var fechaVencimiento: Date?
    @NSManaged nonisolated public var nombre: String?
    @NSManaged nonisolated public var recordatorioConfigurado: Bool
}
