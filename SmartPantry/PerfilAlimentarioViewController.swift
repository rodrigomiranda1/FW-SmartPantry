
import UIKit
import CoreData

class PerfilAlimentarioViewController: UIViewController {
    
    @IBOutlet weak var txtAlergias: UITextField!
    @IBOutlet weak var txtIntolerancias: UITextField!
    @IBOutlet weak var txtPreferencias: UITextField!
    @IBOutlet weak var btnGuardarPerfil: UIButton!
    @IBOutlet weak var lblDescripcion: UILabel!
    
    private var contexto: NSManagedObjectContext? {
        let app = UIApplication.shared.delegate as? AppDelegate
        return app?.persistentContainer?.viewContext
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        cargarPerfil()
    }
    
    private func buscarPerfil(en contexto: NSManagedObjectContext) throws -> PerfilAlimentario? {
        let solicitud = PerfilAlimentario.fetchRequest()
        solicitud.fetchLimit = 1
        return try contexto.fetch(solicitud).first
    }
    
    private func cargarPerfil(){
        guard let contexto else {
            btnGuardarPerfil.isEnabled = false
            lblDescripcion.text = "Vuelve a iniciar sesion para editar tu perfil."
            return
        }
        
        do {
            let perfil = try buscarPerfil(en: contexto)
            txtAlergias.text = perfil?.alergias
            txtIntolerancias.text = perfil?.intolerancias
            txtPreferencias.text = perfil?.preferencias
        } catch {
            btnGuardarPerfil.isEnabled = false
            lblDescripcion.text = "No se pudo cargar tu perfil. Vuelve a abrir la pantalla."
        }
    }
    
    @IBAction private func guardarPerfil(_ sender: UIButton){
        guard let contexto else {
            mostrarError("Vuelve a iniciar sesion para guardar tu perfil.")
            return
        }
        
        do {
            let perfil = try buscarPerfil(en: contexto) ?? PerfilAlimentario(context: contexto)
            perfil.alergias = textoOpcional(txtAlergias)
            perfil.intolerancias = textoOpcional(txtIntolerancias)
            perfil.preferencias = textoOpcional(txtPreferencias)
            
            guard guardarContexto(contexto) else { return }
            view.endEditing(true)
            navigationController?.popViewController(animated: true)
        } catch {
            mostrarError("No se pudo consultar tu perfil. Intenta de nuevo.")
        }
    }
    
    private func guardarContexto(_ contexto: NSManagedObjectContext) -> Bool {
        do {
            try contexto.save()
            return true
        } catch {
            contexto.rollback()
            mostrarError("No se pudieron guardar los cambios. Intenta de nuevo.")
            return false
        }
    }
    
    @IBAction private func finalizarEdicion(_ sender: UITextField) {
        sender.resignFirstResponder()
    }
    
    private func textoOpcional(_ campo: UITextField) -> String? {
        let texto = (campo.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return texto.isEmpty ? nil : texto
    }
    
    private func mostrarError(_ mensaje: String) {
        let alerta = UIAlertController(
            title: "Perfil alimentario",
            message: mensaje,
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
}
