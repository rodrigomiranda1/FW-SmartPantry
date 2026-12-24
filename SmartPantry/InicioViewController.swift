
import UIKit
import CoreData

class InicioViewController: UIViewController {
    @IBOutlet weak var lblSaludo: UILabel!
    @IBOutlet weak var lblTotalAlimentos: UILabel!
    @IBOutlet weak var btnPorVencer: UIButton!
    @IBOutlet weak var lblVistaPreviaVencimientos: UILabel!
    
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        actualizarContadores()
    }
    
    @IBAction func salir(_ sender: UIBarButtonItem){
        tabBarController?.dismiss(animated: true)
    }
    
    
    private func actualizarContadores(){
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
              let cuenta = appDelegate.cuentaActiva,
              let contexto = appDelegate.persistentContainer?.viewContext else {
            mostrarErrorDeCarga()
            return
        }
        lblSaludo.text = "\(cuenta.nombre), tu despensa"
        
        let solicitud: NSFetchRequest<Alimento> = Alimento.fetchRequest()
        solicitud.sortDescriptors = [NSSortDescriptor(key: "fechaVencimiento", ascending: true)]
        
        do {
            let alimentos = try contexto.fetch(solicitud)
            let hoy = Date()
            let porVencer = alimentos.filter { alimento in let estado = EstadoVencimiento.calcular(para: alimento.fechaVencimiento,
                                                                                                   hoy: hoy)
                return estado == .hoy || estado == .proximo
            }
            
            let total = alimentos.count
            lblTotalAlimentos.text = total == 1 ? "1 alimento" : "\(total) alimentos"
            btnPorVencer.configuration?.title = "\(porVencer.count) por vencer ›"
            let nombres = porVencer.prefix(2).map { $0.nombre ?? "Alimento" }
            lblVistaPreviaVencimientos.text = nombres.isEmpty
                ? "No hay alimentos por vencer."
                : nombres.joined(separator: "\n")
        } catch {
            mostrarErrorDeCarga()
            print("Error al cargar Inicio: \(error.localizedDescription)")
        }
    }
    
    private func mostrarErrorDeCarga() {
        lblTotalAlimentos.text = "Sin datos"
        btnPorVencer.configuration?.title = "Por vencer ›"
        lblVistaPreviaVencimientos.text = "No se pudieron cargar los vencimientos."
    }

}
