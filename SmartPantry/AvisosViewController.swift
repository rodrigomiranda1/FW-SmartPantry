
import UIKit
import CoreData

class AvisosViewController: UIViewController, UITableViewDataSource {
    
    @IBOutlet weak var tblAvisos: UITableView!
    @IBOutlet weak var lblEstadoAvisos: UILabel!
    
    private var avisos: [Alimento] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        
        tblAvisos.dataSource = self

    }
    
    override func viewWillAppear(_ animated: Bool){
        super.viewWillAppear(animated)
        cargarAvisos()
    }

    @IBAction func activarRecordatorios(_ sender: UIBarButtonItem) {
        sender.isEnabled = false
        Task { [weak self] in
            defer { sender.isEnabled = true }
            let mensaje: String
            do {
                let permitido = try await RecordatoriosVencimiento.activar()
                mensaje = permitido
                    ? "El iPhone puede avisarte cuando tus alimentos estén por vencer."
                    : "Puedes permitir notificaciones de SmartPantry desde Ajustes del iPhone."
            } catch {
                mensaje = "No se pudieron programar los recordatorios. Inténtalo de nuevo."
            }

            guard let self, navigationController?.topViewController === self else { return }
            let alerta = UIAlertController(title: "Recordatorios", message: mensaje, preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
        }
    }
    
    private func cargarAvisos(){
        defer { tblAvisos.reloadData()}
        
        guard let contexto = (UIApplication.shared.delegate as? AppDelegate)?.persistentContainer?.viewContext else {
            mostrarErrorDeCarga()
            return
        }
        
        let solicitud: NSFetchRequest<Alimento> = Alimento.fetchRequest()
        solicitud.sortDescriptors = [
            NSSortDescriptor(key: "fechaVencimiento", ascending: true)
        ]
        
        
        do {
            let hoy = Date()
            avisos = try contexto.fetch(solicitud).filter { alimento in let estado = EstadoVencimiento.calcular(para: alimento.fechaVencimiento, hoy: hoy)
                return estado == .hoy || estado == .proximo
            }
            
            lblEstadoAvisos.text = "No hay alimentos por vencer en los proximos dias."
            lblEstadoAvisos.isHidden = !avisos.isEmpty
        } catch {
            mostrarErrorDeCarga()
            print("Error al cargar Avisoso: \(error.localizedDescription)")
        }
    }

    private func mostrarErrorDeCarga() {
        avisos = []
        lblEstadoAvisos.text = "No se pudieron cargar los avisos."
        lblEstadoAvisos.isHidden = false
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int{
        return avisos.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let alimento = avisos[indexPath.row]
        let celda = tableView.dequeueReusableCell(withIdentifier: "AvisoCell", for: indexPath)
        
        (celda.viewWithTag(201) as? UILabel)?.text = alimento.nombre ?? "Alimento"
        
        let grupo = CategoriasAlimento.grupo(para: alimento.categoria)
        for tag in 110...119 {
            celda.viewWithTag(tag)?.isHidden = tag != grupo.ilustracion
        }
        
        let etiqueta = celda.viewWithTag(202) as? UILabel
        if let fecha = alimento.fechaVencimiento {
            let calendario = Calendar.current
            let dias = calendario.dateComponents(
                [.day],
                from: calendario.startOfDay(for: Date()),
                to: calendario.startOfDay(for: fecha)
            ).day
            
            switch dias {
            case 0?:
                etiqueta?.text = "Vence hoy"
            case 1?:
                etiqueta?.text = "Vence mañana"
            case let dias? where dias > 1:
                etiqueta?.text = "Vence en \(dias) dias"
            case let dias? where dias < 0:
                etiqueta?.text = "Vencido"
            default:
                etiqueta?.text = "Fecha de vencimiento no disponible"
            }
        } else {
            etiqueta?.text = "Sin fecha de vencimiento"
        }
        
        return celda
        
    }
    
}
