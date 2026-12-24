
import UIKit
import CoreData
import AVFoundation
import Vision
import VisionKit

class AgregarAlimentoViewController: UIViewController {
    
    @IBOutlet weak var txtNombre: UITextField!
    @IBOutlet weak var btnCategoria: UIButton!
    @IBOutlet weak var lblCantidad: UILabel!
    @IBOutlet weak var dpVencimiento: UIDatePicker!
    @IBOutlet weak var btnRetirar: UIButton!
    @IBOutlet weak var btnBuscarCodigo: UIButton!
    
    var categoriaSeleccionada: String?
    var cantidad = 1
    var alimentoAEditar: Alimento?
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        dpVencimiento.date = Date()
        configurarMenuCategoria()
        btnRetirar?.isHidden = alimentoAEditar == nil
        btnBuscarCodigo?.isHidden = alimentoAEditar != nil
        
        
        if let alimento = alimentoAEditar {
            navigationItem.title = "Editar alimento"
            txtNombre.text = alimento.nombre
            txtNombre.isEnabled = false
            btnCategoria.isEnabled = false
            dpVencimiento.isEnabled = false
            
            cantidad = max(1, Int(alimento.cantidad))
            
            seleccionarCategoria(alimento.categoria)
            
            if let fecha = alimento.fechaVencimiento {
                dpVencimiento.date = fecha
            }
        }
        
        lblCantidad.text = "\(cantidad)"
        configurarRecordatorio()
    }
    
    private var selectorRecordatorio: UIDatePicker? {
        view.viewWithTag(405) as? UIDatePicker
    }

    private var interruptorRecordatorio: UISwitch? {
        view.viewWithTag(406) as? UISwitch
    }

    private func configurarRecordatorio() {
        guard let selector = selectorRecordatorio,
              let interruptor = interruptorRecordatorio else { return }

        let fecha: Date?
        if let alimento = alimentoAEditar, alimento.recordatorioConfigurado {
            fecha = alimento.fechaRecordatorio
        } else {
            fecha = EstadoVencimiento.fechaRecordatorio(
                para: dpVencimiento.date, incluirProximos: true
            )
        }

        let calendario = Calendar.current
        if let fecha,
           let minuto = calendario.dateInterval(of: .minute, for: fecha)?.start,
           EstadoVencimiento.esRecordatorioValido(minuto, para: dpVencimiento.date) {
            selector.date = fecha
            interruptor.isOn = true
        } else {
            selector.date = Date().addingTimeInterval(60)
            interruptor.isOn = false
        }

        cambiarRecordatorio(interruptor)
        interruptor.addTarget(self, action: #selector(cambiarRecordatorio(_:)), for: .valueChanged)
    }

    @objc private func cambiarRecordatorio(_ interruptor: UISwitch) {
        selectorRecordatorio?.isEnabled = interruptor.isOn
    }

    func configurarMenuCategoria() {
        let opciones = CategoriasAlimento.todas.map { categoria in
            UIAction(title: categoria) { [weak self] _ in
                self?.seleccionarCategoria(categoria)
            }
        }
        
        btnCategoria.menu = UIMenu(title: "Categoría", children: opciones)
        btnCategoria.showsMenuAsPrimaryAction = true
    }
    
    func seleccionarCategoria(_ categoria: String?) {
        let nombre = CategoriasAlimento.grupo(para: categoria).nombre
        categoriaSeleccionada = nombre
        btnCategoria.configuration?.title = nombre
    }
    
    @IBAction func aumentarCantidad(_: UIButton) {
        cantidad += 1
        lblCantidad.text = "\(cantidad)"
    }
    
    @IBAction func disminuirCantidad(_: UIButton) {
        if cantidad > 1 {
            cantidad -= 1
            lblCantidad.text = "\(cantidad)"
        }
    }
    
    @IBAction func guardarAlimento(_: UIButton) {
        let nombre = (txtNombre.text ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        if alimentoAEditar == nil {
            guard !nombre.isEmpty else {
                mostrarAlerta("Escribe el nombre del alimento.")
                return
            }
            
            guard categoriaSeleccionada != nil else {
                mostrarAlerta("Elige una categoría.")
                return
            }
        }
        
        guard let app = UIApplication.shared.delegate as? AppDelegate,
              let contexto = app.persistentContainer?.viewContext,
              let cuenta = app.cuentaActiva else {
            mostrarAlerta("No se pudo acceder a tu despensa. Vuelve a iniciar sesión.")
            return
        }
        
        
        guard let selector = selectorRecordatorio,
              let interruptor = interruptorRecordatorio else {
            mostrarAlerta("No se pudo leer el recordatorio.")
            return
        }

        let vencimiento = alimentoAEditar == nil ? dpVencimiento.date : alimentoAEditar?.fechaVencimiento
        let minuto = Calendar.current.dateInterval(of: .minute, for: selector.date)?.start ?? selector.date
        let fecha = interruptor.isOn ? minuto : nil
        if let fecha, !EstadoVencimiento.esRecordatorioValido(fecha, para: vencimiento) {
            mostrarAlerta("Elige una hora futura antes del día de vencimiento o apaga el recordatorio.")
            return
        }

        let alimento = alimentoAEditar ?? Alimento(context: contexto)
        let cambioRecordatorio = !alimento.recordatorioConfigurado || alimento.fechaRecordatorio != fecha
        alimento.recordatorioConfigurado = true
        alimento.fechaRecordatorio = fecha
        
        if alimentoAEditar == nil {
            alimento.nombre = nombre
            alimento.categoria = categoriaSeleccionada
            alimento.fechaVencimiento = dpVencimiento.date
        }
        
        alimento.cantidad = Int64(cantidad)
        
        do {
            try contexto.save()
            if cambioRecordatorio {
                RecordatoriosVencimiento.reprogramar(alimento, cuenta: cuenta.uid)
            }
            view.endEditing(true)
            navigationController?.popViewController(animated: true)
        } catch {
            if alimentoAEditar == nil {
                contexto.delete(alimento)
            } else {
                contexto.refresh(alimento, mergeChanges: false)
            }
            print("Error al guardar: \(error.localizedDescription)")
            mostrarAlerta("No se pudo guardar el alimento. Intentalo de nuevo.")
        }
    }
    
    func mostrarAlerta(_ mensaje: String){
        let alerta = UIAlertController(
            title: "Agregar alimento",
            message: mensaje,
            preferredStyle: .alert
        )
        
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
        
    }
    
    @IBAction func confirmarRetiro(_: UIButton) {
        guard let alimento = alimentoAEditar else { return }
        
        let nombre = alimento.nombre ?? "Alimento"
        let formato = Date.FormatStyle(date: .abbreviated, time: .omitted)
        let fecha = alimento.fechaVencimiento?.formatted(formato) ?? "Sin fecha registrada"
        let alerta = UIAlertController(
            title: "¿Retirar de tu despensa?",
            message: "\(nombre)\nVencimiento: \(fecha)",
            preferredStyle: .alert
        )
        
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Retirar", style: .destructive) {        [weak self] _ in self?.retirar(alimento)
        })
        
        present(alerta, animated: true)
        
    }
    
    private func retirar(_ alimento: Alimento) {
        guard let contexto = alimento.managedObjectContext else { return }
        let cuenta = (UIApplication.shared.delegate as? AppDelegate)?.cuentaActiva?.uid
        let id = alimento.objectID
        
        contexto.delete(alimento)
        
        do {
            try contexto.save()
            if let cuenta {
                RecordatoriosVencimiento.cancelar(id, cuenta: cuenta)
            }
            navigationController?.popViewController(animated: true)
        } catch {
            contexto.rollback()
            mostrarAlerta("No se pudo retirar el alimento. Intentalo de nuevo.")
        }
    }
    
    @IBAction func pedirCodigo(_ sender: UIButton) {
        view.endEditing(true)

        let opciones = UIAlertController(
            title: "Código de barras",
            message: nil,
            preferredStyle: .actionSheet
        )
        if DataScannerViewController.isSupported {
            opciones.addAction(UIAlertAction(title: "Escanear con cámara", style: .default) { [weak self] _ in
                self?.abrirEscaner()
            })
        }
        opciones.addAction(UIAlertAction(title: "Escribir código", style: .default) { [weak self] _ in
            self?.pedirCodigoManual()
        })
        opciones.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        opciones.popoverPresentationController?.sourceView = sender
        opciones.popoverPresentationController?.sourceRect = sender.bounds
        present(opciones, animated: true)
    }

    private func abrirEscaner() {
        Task { [weak self] in
            let permiso = await AVCaptureDevice.requestAccess(for: .video)
            guard let self, viewIfLoaded?.window != nil else { return }

            guard permiso else {
                mostrarAlerta("Permite el acceso a la cámara en Ajustes o elige Escribir código.")
                return
            }

            guard DataScannerViewController.isAvailable else {
                mostrarAlerta("La cámara no está disponible. Puedes escribir el código.")
                return
            }

            let escaner = DataScannerViewController(
                recognizedDataTypes: [.barcode(symbologies: [.ean8, .ean13, .upce])],
                isHighlightingEnabled: true
            )
            escaner.delegate = self
            escaner.title = "Escanear código"
            escaner.navigationItem.leftBarButtonItem = UIBarButtonItem(
                systemItem: .cancel,
                primaryAction: UIAction { [weak self, weak escaner] _ in
                    guard let escaner else { return }
                    self?.cerrarEscaner(escaner)
                }
            )

            let navegacion = UINavigationController(rootViewController: escaner)
            navegacion.modalPresentationStyle = .fullScreen
            present(navegacion, animated: true) { [weak self] in
                do {
                    try escaner.startScanning()
                } catch {
                    self?.finalizarEscaneoNoDisponible(escaner)
                }
            }
        }
    }

    private func cerrarEscaner(_ escaner: DataScannerViewController, completion: (() -> Void)? = nil) {
        guard escaner.delegate != nil else { return }
        escaner.delegate = nil
        escaner.stopScanning()
        escaner.navigationController?.dismiss(animated: true, completion: completion)
    }

    private func finalizarEscaneoNoDisponible(_ escaner: DataScannerViewController) {
        cerrarEscaner(escaner) { [weak self] in
            self?.mostrarAlerta("La cámara no está disponible. Puedes escribir el código.")
        }
    }

    private func pedirCodigoManual() {
        let alerta = UIAlertController(
            title: "Escribir código",
            message: "Escribe el código del envase.",
            preferredStyle: .alert
        )
        
        alerta.addTextField { campo in
            campo.placeholder = "Código de barras"
            campo.keyboardType = .numberPad
        }
        
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Buscar", style: .default) {[
            weak self, weak alerta] _ in
            let codigo = alerta?.textFields?.first?.text ?? ""
            self?.buscarCodigo(codigo)
        })
        
        present(alerta, animated: true)
    }
    
    private func buscarCodigo(_ codigo: String){
        let servicio = OpenFoodFactsService()
        let nombreAnterior = txtNombre.text
        btnBuscarCodigo.isEnabled = false
        
        Task { [ weak self ] in
            guard let self else { return }
            defer { btnBuscarCodigo.isEnabled = true }
            
            do {
                let nombre = try await servicio.buscarProducto(codigo: codigo)
                guard viewIfLoaded?.window != nil else { return }
                
                guard let nombre else {
                    mostrarAlerta("No se encontró un nombre. Puedes escribirlo a mano.")
                    return
                }
                
                if txtNombre.text == nombreAnterior {
                    txtNombre.text = nombre
                }
            } catch OpenFoodFactsService.ErrorConsulta.codigoInvalido {
                if viewIfLoaded?.window != nil {
                    mostrarAlerta("Escribe un código de barras con solo números.")
                }
            } catch {
                if viewIfLoaded?.window != nil {
                    mostrarAlerta("No se pudo consultar el producto. Puedes registrarlo a mano.")
                }
            }
        }
    }
}

extension AgregarAlimentoViewController: DataScannerViewControllerDelegate {
    func dataScanner(
        _ dataScanner: DataScannerViewController,
        didAdd addedItems: [RecognizedItem],
        allItems _: [RecognizedItem]
    ) {
        guard case .barcode(let codigoDetectado)? = addedItems.first,
              let codigo = codigoDetectado.payloadStringValue else { return }

        cerrarEscaner(dataScanner) { [weak self] in
            self?.buscarCodigo(codigo)
        }
    }

    func dataScanner(
        _ dataScanner: DataScannerViewController,
        becameUnavailableWithError _: DataScannerViewController.ScanningUnavailable
    ) {
        finalizarEscaneoNoDisponible(dataScanner)
    }
}







