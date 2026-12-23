
import UIKit
import Supabase

class RegistroViewController: UIViewController {
    
    @IBOutlet weak var txtNombre: UITextField!
    @IBOutlet weak var txtCorreo: UITextField!
    @IBOutlet weak var txtContrasena: UITextField!

    @IBAction func crearCuenta(_ sender: UIButton) {
        let nombre = (txtNombre.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let correo = (txtCorreo.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let contrasena = txtContrasena.text ?? ""
        
        guard !nombre.isEmpty, !correo.isEmpty, !contrasena.isEmpty else {
            mostrarMensaje("Completa el nombre, el correo y la contraseña.")
            return
        }
        
        view.endEditing(true)
        
        let terminos = """
            SmartPantry ofrece sugerencias de recetas generadas por IA. Pueden contener errores y no sustituyen la orientación de un nutricionista ni la atención médica.
            Comprueba los ingredientes, las etiquetas, las posibles trazas y la conservación de los alimentos. Si tienes dudas sobre un alérgeno, evita la receta. Si sospechas una reacción alérgica, busca atención médica.
            """
        
        let alerta = UIAlertController(
            title: "Términos de uso",
            message: terminos,
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Aceptar y crear cuenta", style: .default) { [weak self] _ in
            self?.registrarCuenta(nombre: nombre, correo: correo, contrasena: contrasena, sender: sender)
        })
        present(alerta, animated: true)
    }
    
    private func registrarCuenta(nombre: String, correo: String, contrasena: String, sender: UIButton){
        sender.isEnabled = false
        Task {
            defer { sender.isEnabled = true }
            
            do {
                _ = try await ServiciosSupabase.cliente.auth.signUp(
                    email: correo,
                    password: contrasena,
                    data: [
                        "nombre": .string(nombre),
                        "terminos_version": .string("1.0"),
                        "terminos_aceptados_en": .string(ISO8601DateFormatter().string(from: Date()))
                    ]
                )
                
                guard let navegacion = navigationController,
                      navegacion.topViewController === self else { return }
                
                txtNombre.text = nil
                txtCorreo.text = nil
                txtContrasena.text = nil
                
                navegacion.popViewController(animated: true)
            } catch {
                guard navigationController?.topViewController === self else { return }
                mostrarMensaje("No se pudo completar el registro. Revisa tus datos y la conexion.")
            }
        }
    }
    
    private func mostrarMensaje(_ mensaje: String){
        let alerta = UIAlertController(
            title: "Crear cuenta",
            message: mensaje,
            preferredStyle: .alert
        )
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
    
}
