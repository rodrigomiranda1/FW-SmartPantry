import UIKit
import CoreData
import UserNotifications


struct CuentaSupabase {
    let uid: String
    let nombre: String
}

@main
final class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    private var sesion: (cuenta: CuentaSupabase, contenedor: NSPersistentContainer)?

    var cuentaActiva: CuentaSupabase? { sesion?.cuenta }

    var persistentContainer: NSPersistentContainer? { sesion?.contenedor }

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func activarCuenta(_ cuenta: CuentaSupabase) -> Bool {
        let contenedor = NSPersistentContainer(name: "SmartPantry")
        let directorio = NSPersistentContainer.defaultDirectoryURL()
        do {
            try FileManager.default.createDirectory(at: directorio, withIntermediateDirectories: true)
        } catch {
            print("Error al preparar la despensa de la cuenta: \(error.localizedDescription)")
            return false
        }

        let archivo = directorio.appendingPathComponent("SmartPantry-supabase-\(cuenta.uid).sqlite")
        let descripcion = NSPersistentStoreDescription(url: archivo)
        descripcion.shouldAddStoreAsynchronously = false
        descripcion.shouldMigrateStoreAutomatically = true
        descripcion.shouldInferMappingModelAutomatically = true
        contenedor.persistentStoreDescriptions = [descripcion]

        contenedor.loadPersistentStores { _, error in
            if let error {
                print("Error al abrir la despensa de la cuenta: \(error.localizedDescription)")
            }
        }

        guard !contenedor.persistentStoreCoordinator.persistentStores.isEmpty else { return false }
        sesion = (cuenta, contenedor)
        RecordatoriosVencimiento.reanudar(contexto: contenedor.viewContext, cuenta: cuenta.uid)
        return true
    }

    func cerrarSesion() {
        if let cuenta = sesion?.cuenta {
            RecordatoriosVencimiento.cancelarDespensa(cuenta: cuenta.uid)
        }
        sesion = nil
    }
}
