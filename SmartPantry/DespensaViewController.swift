
import UIKit
import CoreData

class DespensaViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    @IBOutlet weak var tblAlimentos: UITableView!
    @IBOutlet weak var lblResumen: UILabel!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var txtBuscar: UITextField!
    @IBOutlet weak var btnFiltroCategoria: UIButton!
    @IBOutlet weak var btnOrdenar: UIButton!
    
    private var alimentos: [Alimento] = []
    private var categoriaFiltrada: String?
    private var vencimientoAscendente = true
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tblAlimentos.dataSource = self
        tblAlimentos.delegate = self
        configurarFiltroCategoria()
        configurarMenuOrden()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarAlimentos()
    }
    
    @IBAction func buscarAlimentos(_ sender: UITextField) {
        cargarAlimentos()
    }
    
    private func configurarFiltroCategoria() {
        let categorias: [String?] = [nil] + CategoriasAlimento.todas.map { Optional($0) }
        let opciones = categorias.map { categoria in
            let titulo = categoria ?? "Todas las categorías"
            return UIAction(title: titulo, state: categoria == categoriaFiltrada ? .on : .off) { [weak self] _ in
                guard let self else { return }
                categoriaFiltrada = categoria
                btnFiltroCategoria.configuration?.title = titulo
                cargarAlimentos()
            }
        }

        btnFiltroCategoria.menu = UIMenu(options: .singleSelection, children: opciones)
        btnFiltroCategoria.showsMenuAsPrimaryAction = true
        btnFiltroCategoria.configuration?.indicator = .popup
    }
    
    private func configurarMenuOrden(){
        let proximos = UIAction(title: "Vencimiento más próximo primero", state: .on) {[weak self] _ in
            self?.vencimientoAscendente = true
            self?.cargarAlimentos()
        }
        
        let lejanos = UIAction(title: "Vencimiento mas lejano primero") {
            [weak self] _ in
            self?.vencimientoAscendente = false
            self?.cargarAlimentos()
        }
        
        btnOrdenar.menu = UIMenu(title: "Ordenar por vencimiento", options: .singleSelection, children: [proximos, lejanos])
        btnOrdenar.showsMenuAsPrimaryAction = true
    }
    
    
    private func cargarAlimentos(){
        defer {
            tblAlimentos.reloadData()
        }
        
        guard let contexto = (UIApplication.shared.delegate as? AppDelegate)?.persistentContainer?.viewContext else {
            mostrarErrorDeCarga()
            return
        }
        
        let solicitud: NSFetchRequest<Alimento> = Alimento.fetchRequest()
        let busqueda = (txtBuscar?.text ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        if !busqueda.isEmpty {
            solicitud.predicate = NSPredicate(format: "nombre CONTAINS[cd] %@", busqueda)
        }
        
        do {
            let encontrados = try contexto.fetch(solicitud)
            let filtrados = encontrados.filter { alimento in
                guard let categoriaFiltrada else { return true }
                return CategoriasAlimento.grupo(para: alimento.categoria).nombre == categoriaFiltrada
            }
            
            alimentos = filtrados.sorted { primero, segundo in
                guard let fechaPrimera = primero.fechaVencimiento else { return false }
                guard let fechaSegunda = segundo.fechaVencimiento else { return true }
                return vencimientoAscendente ? fechaPrimera < fechaSegunda : fechaPrimera > fechaSegunda
            }
            
            let total = alimentos.count
            lblResumen.text = total == 1 ? "1 alimento" : "\(total) alimentos"
            lblEstado.text = busqueda.isEmpty && categoriaFiltrada == nil
                ? "Aún no tienes alimentos.\nToca + para agregar el primero."
                : "No se encontraron alimentos con estos filtros."
            lblEstado.isHidden = !alimentos.isEmpty
        } catch {
            mostrarErrorDeCarga()
            print("Error al cargar los alimentos : \(error.localizedDescription)")
        }
    }
    
    private func mostrarErrorDeCarga(){
        alimentos = []
        lblResumen.text = "Alimentos"
        lblEstado.text = "No se pudo cargar la despensa. Vuelve a intentarlo."
        lblEstado.isHidden = false
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return alimentos.count
    }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let alimento = alimentos[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "AlimentoTarjetaCell", for: indexPath
        )
        
        let nombre = alimento.nombre ?? "Alimento"
        let grupo = CategoriasAlimento.grupo(para: alimento.categoria)
        let cantidad = alimento.cantidad
        let unidad = cantidad == 1 ? "unidad" : "unidades"
        
        (cell.viewWithTag(101) as? UILabel)?.text = nombre
        (cell.viewWithTag(102) as? UILabel)?.text = "\(grupo.nombre) · \(cantidad) \(unidad)"
        
        mostrarVencimiento(alimento.fechaVencimiento, en: cell)
        
        for tag in 110...119 {
            cell.viewWithTag(tag)?.isHidden = tag != grupo.ilustracion
        }
        
        return cell
    }

    private func mostrarVencimiento(_ fecha: Date?, en celda: UITableViewCell) {
        let etiqueta = celda.viewWithTag(103) as? UILabel
        let fondo = celda.viewWithTag(104)
        let estado = EstadoVencimiento.calcular(para: fecha)
        let titulo: String

        switch estado {
        case .sinFecha: titulo = "Sin fecha de vencimiento"
        case .vencido: titulo = "Vencido"
        case .hoy: titulo = "Vence hoy"
        case .proximo: titulo = "Vence pronto"
        case .lejano: titulo = "Vence el"
        }

        if let fecha {
            let formato = Date.FormatStyle(date: .abbreviated, time: .omitted)
                .locale(Locale(identifier: "es_PE"))
            let separador = estado == .lejano ? " " : " · "
            etiqueta?.text = titulo + separador + fecha.formatted(formato)
        } else {
            etiqueta?.text = titulo
        }

        switch estado {
        case .sinFecha:
            etiqueta?.textColor = UIColor(white: 0.30, alpha: 1)
            fondo?.backgroundColor = UIColor(white: 0.92, alpha: 1)
        case .vencido, .hoy, .proximo:
            etiqueta?.textColor = UIColor(red: 0.62, green: 0.13, blue: 0.13, alpha: 1)
            fondo?.backgroundColor = UIColor(red: 1.0, green: 0.88, blue: 0.86, alpha: 1)
        case .lejano:
            etiqueta?.textColor = UIColor(red: 0.08, green: 0.29, blue: 0.14, alpha: 1)
            fondo?.backgroundColor = UIColor(red: 0.90, green: 0.94, blue: 0.82, alpha: 1)
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath){
        let alimento = alimentos[indexPath.row]
        tableView.deselectRow(at: indexPath, animated: true)
        performSegue(withIdentifier: "editarAlimento", sender: alimento)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?){
        guard segue.identifier == "editarAlimento",
              let formulario = segue.destination as?
                AgregarAlimentoViewController,
              let alimento = sender as? Alimento else {
            return
        }
        
        formulario.alimentoAEditar = alimento
    }
}
