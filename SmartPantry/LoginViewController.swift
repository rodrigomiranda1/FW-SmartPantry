
import UIKit
import Supabase

class LoginViewController: UIViewController {
    
    @IBOutlet weak var txtCorreo: UITextField!
    @IBOutlet weak var txtContrasena: UITextField!
    
    private var cierreSesion: Task<Void, Never>?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        (UIApplication.shared.delegate as? AppDelegate)?.cerrarSesion()
        cierreSesion = Task {
            try? await ServiciosSupabase.cliente.auth.signOut(scope: .local)
        }
    }
    
    @IBAction func olvideContrasena(_ sender: UIButton){
        guard let url = URL(string: "https://restless-cloud-d18e.eliezerf-rojas14.workers.dev/") else { return }
        view.endEditing(true)
        UIApplication.shared.open(url)
    }
    
    @IBAction func iniciarSesion(_ sender: UIButton) {
        let correo = (txtCorreo.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let contrasena = txtContrasena.text ?? ""
        
        guard !correo.isEmpty, !contrasena.isEmpty else {
            mostrarMensaje("Completa el correo y la contraseña.")
            return
        }
        
        sender.isEnabled = false
        Task {
            defer { sender.isEnabled = true }
            
            do {
                await cierreSesion?.value
                let resultado = try await ServiciosSupabase.cliente.auth.signIn(
                    email: correo,
                    password: contrasena
                )

                guard navigationController?.topViewController === self else { return }

                let cuenta = CuentaSupabase(
                    uid: resultado.user.id.uuidString,
                    nombre: resultado.user.userMetadata["nombre"]?.stringValue ?? resultado.user.email ?? correo
                )

                guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
                      appDelegate.activarCuenta(cuenta) else {
                    try? await ServiciosSupabase.cliente.auth.signOut(scope: .local)
                    mostrarMensaje("No se pudo abrir tu despensa. Inténtalo de nuevo.")
                    return
                }

                txtContrasena.text = nil
                view.endEditing(true)
                performSegue(withIdentifier: "abrirInicioCuenta", sender: self)
            } catch {
                guard navigationController?.topViewController === self else { return }
                mostrarMensaje("No se pudo iniciar sesión. Revisa tus datos y tu conexión.")
            }
        }
    }

    private func mostrarMensaje(_ mensaje: String){
        let alerta = UIAlertController(title: "Iniciar sesión", message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
}

