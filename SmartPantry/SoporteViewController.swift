import UIKit
import Supabase

class SoporteViewController: UIViewController, UITableViewDataSource {
    @IBOutlet weak var txtAsunto: UITextField!
    @IBOutlet weak var txtMensaje: UITextView!
    @IBOutlet weak var btnEnviar: UIButton!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var tblConsultas: UITableView!

    private struct Consulta: Decodable {
        let id: UUID
        let asunto: String
        let mensaje: String
        let respuesta: String?
    }

    private struct NuevaConsulta: Encodable {
        let id: UUID
        let asunto: String
        let mensaje: String
    }

    private var consultas: [Consulta] = []
    private var idConsulta = UUID()
    private var carga: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()
        tblConsultas.dataSource = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        actualizar()
    }

    @IBAction func actualizar() {
        carga?.cancel()
        carga = Task { [weak self] in
            await self?.cargarConsultas()
        }
    }

    @IBAction func enviarConsulta(_ sender: UIButton) {
        let asunto = (txtAsunto.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let mensaje = (txtMensaje.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        guard (1...100).contains(asunto.unicodeScalars.count),
              (1...2000).contains(mensaje.unicodeScalars.count) else {
            lblEstado.text = "Escribe un asunto de hasta 100 caracteres y un mensaje de hasta 2000."
            return
        }

        let consulta = NuevaConsulta(id: idConsulta, asunto: asunto, mensaje: mensaje)
        view.endEditing(true)
        btnEnviar.isEnabled = false
        txtAsunto.isEnabled = false
        txtMensaje.isEditable = false
        lblEstado.text = "Enviando consulta…"

        Task {
            defer {
                btnEnviar.isEnabled = true
                txtAsunto.isEnabled = true
                txtMensaje.isEditable = true
            }
            do {
                try await guardar(consulta)
                idConsulta = UUID()
                txtAsunto.text = nil
                txtMensaje.text = nil
                carga?.cancel()
                await cargarConsultas(mensajeExitoso: "Consulta enviada.")
            } catch {
                lblEstado.text = "No pudimos enviar la consulta. Inténtalo de nuevo."
            }
        }
    }

    private func guardar(_ consulta: NuevaConsulta) async throws {
        let tabla = ServiciosSupabase.cliente.from("soporte_consultas")
        do {
            try await tabla.insert(consulta).execute()
        } catch {
            let guardadas: [Consulta] = try await ServiciosSupabase.cliente.from("soporte_consultas")
                .select("id,asunto,mensaje,respuesta")
                .eq("id", value: consulta.id.uuidString)
                .execute().value
            guard !guardadas.isEmpty else { throw error }
        }
    }

    private func cargarConsultas(mensajeExitoso: String? = nil) async {
        do {
            let uid = try await ServiciosSupabase.cliente.auth.session.user.id
            let disponibles: [Consulta] = try await ServiciosSupabase.cliente.from("soporte_consultas")
                .select("id,asunto,mensaje,respuesta")
                .eq("usuario_id", value: uid.uuidString)
                .order("creada_en", ascending: false)
                .limit(100)
                .execute().value
            guard !Task.isCancelled else { return }
            consultas = disponibles
            tblConsultas.reloadData()
            lblEstado.text = mensajeExitoso ?? (consultas.isEmpty ? "Aún no tienes consultas." : " ")
        } catch {
            guard !Task.isCancelled else { return }
            lblEstado.text = mensajeExitoso == nil
                ? "No pudimos cargar tus consultas. Toca Recargar."
                : "Consulta enviada. Toca Recargar para verla."
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        consultas.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let celda = tableView.dequeueReusableCell(withIdentifier: "ConsultaSoporte", for: indexPath)
        let consulta = consultas[indexPath.row]
        (celda.viewWithTag(401) as? UILabel)?.text = consulta.asunto
        (celda.viewWithTag(402) as? UILabel)?.text = consulta.mensaje
        (celda.viewWithTag(403) as? UILabel)?.text = consulta.respuesta.map { "Soporte: \($0)" } ?? "Pendiente de respuesta"
        return celda
    }
}
