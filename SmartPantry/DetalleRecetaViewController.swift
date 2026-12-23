
import UIKit

class DetalleRecetaViewController: UIViewController {
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblTiempo: UILabel!
    @IBOutlet weak var lblDisponibles: UILabel!
    @IBOutlet weak var lblFaltantes: UILabel!
    @IBOutlet weak var stkPasos: UIStackView!
    
    var receta: Receta?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        guard let receta, let storyboard else { return }
        
        lblNombre.text = receta.nombre
        lblTiempo.text = "\(receta.tiempoMinutos) min"
        lblDisponibles.text = receta.disponibles.joined(separator: "\n")
        lblFaltantes.text = receta.faltantes.isEmpty
        ? "Ninguno"
        : receta.faltantes.joined(separator: "\n")
        
        for (indice, paso) in receta.pasos.enumerated() {
            let plantilla = storyboard.instantiateViewController(
                withIdentifier: "PasoRecetaPlantilla"
            )
            plantilla.loadViewIfNeeded()
            
            guard let fila = plantilla.viewIfLoaded,
                  let numero = fila.viewWithTag(301) as? UILabel,
                  let instruccion = fila.viewWithTag(302) as? UILabel else { continue }
            
            numero.text = "\(indice + 1)"
            instruccion.text = paso
            fila.accessibilityLabel = "Paso \(indice + 1). \(paso)"
            
            addChild(plantilla)
            stkPasos.addArrangedSubview(fila)
            plantilla.didMove(toParent: self)
            
            
            
        }
    }
}
