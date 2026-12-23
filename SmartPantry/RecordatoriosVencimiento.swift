import CoreData
import UIKit
import UserNotifications

@MainActor
enum RecordatoriosVencimiento {
    private static let centro = UNUserNotificationCenter.current()
    private static let prefijo = "smartpantry.vencimiento."

    static func activar() async throws -> Bool {
        guard let app = UIApplication.shared.delegate as? AppDelegate,
              let cuenta = app.cuentaActiva,
              let contexto = app.persistentContainer?.viewContext else { return false }

        let permitido = try await centro.requestAuthorization(options: [.alert, .sound])
        guard permitido else { return false }
        let clave = prefijo + "activado." + cuenta.uid
        let primeraActivacion = !UserDefaults.standard.bool(forKey: clave)
        try await programarDespensa(contexto, cuenta: cuenta.uid, incluirProximos: primeraActivacion)
        UserDefaults.standard.set(true, forKey: clave)
        return true
    }

    static func reanudar(contexto: NSManagedObjectContext, cuenta: String) {
        Task {
            let solicitudes = await centro.pendingNotificationRequests()
            guard contextoActivo(contexto) else { return }
            let anteriores = solicitudes.map(\.identifier).filter {
                $0.hasPrefix(prefijo) && !$0.hasPrefix(prefijo + cuenta + ".")
            }
            centro.removePendingNotificationRequests(withIdentifiers: anteriores)
            guard await tienePermiso() else { return }
            do {
                try await programarDespensa(contexto, cuenta: cuenta, incluirProximos: false)
            } catch {
                print("No se pudieron programar los recordatorios: \(error.localizedDescription)")
            }
        }
    }

    static func reprogramar(_ alimento: Alimento, cuenta: String) {
        guard let contexto = alimento.managedObjectContext else { return }
        let id = alimento.objectID
        if alimento.fechaRecordatorio == nil {
            cancelar(id, cuenta: cuenta)
            return
        }
        Task {
            guard await tienePermiso(), contextoActivo(contexto),
                  let registro = try? contexto.existingObject(with: id) as? Alimento,
                  !registro.isDeleted else { return }
            do {
                try await programar(registro, cuenta: cuenta, incluirProximos: true)
            } catch {
                print("No se pudo programar el recordatorio: \(error.localizedDescription)")
            }
        }
    }

    static func cancelar(_ id: NSManagedObjectID, cuenta: String) {
        centro.removePendingNotificationRequests(withIdentifiers: [identificador(id, cuenta: cuenta)])
    }

    static func cancelarDespensa(cuenta: String) {
        Task {
            let solicitudes = await centro.pendingNotificationRequests()
            let app = UIApplication.shared.delegate as? AppDelegate
            guard app?.cuentaActiva?.uid != cuenta else { return }
            let ids = solicitudes.map(\.identifier).filter { $0.hasPrefix(prefijo + cuenta + ".") }
            centro.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private static func tienePermiso() async -> Bool {
        let estado = await centro.notificationSettings().authorizationStatus
        return estado == .authorized || estado == .provisional
    }

    private static func contextoActivo(_ contexto: NSManagedObjectContext) -> Bool {
        let app = UIApplication.shared.delegate as? AppDelegate
        return app?.persistentContainer?.viewContext === contexto
    }

    private static func programarDespensa(
        _ contexto: NSManagedObjectContext,
        cuenta: String,
        incluirProximos: Bool
    ) async throws {
        guard contextoActivo(contexto) else { return }
        let solicitud: NSFetchRequest<Alimento> = Alimento.fetchRequest()
        solicitud.sortDescriptors = [NSSortDescriptor(key: "fechaVencimiento", ascending: true)]
        for alimento in try contexto.fetch(solicitud) {
            guard contextoActivo(contexto) else { return }
            try await programar(alimento, cuenta: cuenta, incluirProximos: incluirProximos)
        }
    }

    private static func programar(_ alimento: Alimento, cuenta: String, incluirProximos: Bool) async throws {
        guard let contexto = alimento.managedObjectContext, !alimento.isDeleted else { return }
        let calendario = Calendar.current
        let id = alimento.objectID
        let fecha: Date

        if alimento.recordatorioConfigurado {
            guard let elegida = alimento.fechaRecordatorio,
                  EstadoVencimiento.esRecordatorioValido(elegida, para: alimento.fechaVencimiento) else {
                cancelar(id, cuenta: cuenta)
                return
            }
            fecha = elegida
        } else {
            guard let vencimiento = alimento.fechaVencimiento,
                  calendario.startOfDay(for: vencimiento) > calendario.startOfDay(for: .now) else {
                cancelar(id, cuenta: cuenta)
                return
            }
            guard let sugerida = EstadoVencimiento.fechaRecordatorio(
                para: vencimiento, calendario: calendario, incluirProximos: incluirProximos
            ) else { return }
            fecha = sugerida
        }

        let contenido = UNMutableNotificationContent()
        contenido.title = "Alimento por vencer"
        contenido.body = "Abre SmartPantry y consulta Avisos."
        contenido.sound = .default
        var componentes = calendario.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fecha)
        componentes.calendar = calendario
        let aviso = UNCalendarNotificationTrigger(dateMatching: componentes, repeats: false)
        let solicitud = UNNotificationRequest(identifier: identificador(id, cuenta: cuenta),
                                              content: contenido, trigger: aviso)
        try await centro.add(solicitud)
        if alimento.isDeleted || alimento.managedObjectContext == nil || !contextoActivo(contexto) {
            cancelar(id, cuenta: cuenta)
        } else if alimento.recordatorioConfigurado && alimento.fechaRecordatorio != fecha {
            try await programar(alimento, cuenta: cuenta, incluirProximos: false)
        }
    }

    private static func identificador(_ id: NSManagedObjectID, cuenta: String) -> String {
        prefijo + cuenta + "." + id.uriRepresentation().absoluteString
    }
}
