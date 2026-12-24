import CoreData
import UIKit
import Supabase

final class IngredientesViewController: UITableViewController {
    private var ingredientes: [(alimento: Alimento, estado: EstadoVencimiento)] = []
    private struct IngredienteReceta: Encodable {
            let nombre: String
            let cantidad: Int64
            let vencePronto: Bool
        }
    
    private struct PerfilReceta: Encodable {
        let alergias: String?
        let intolerancias: String?
        let preferencias: String?
    }

    private struct SolicitudReceta: Encodable {
        let ingredientes: [IngredienteReceta]
        let perfil: PerfilReceta
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarIngredientes()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        guard let encabezado = tableView.tableHeaderView, tableView.bounds.width > 0 else { return }
        let ancho = tableView.bounds.width
        let altura = ceil(encabezado.systemLayoutSizeFitting(
            CGSize(width: ancho, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height)

        guard encabezado.frame.size != CGSize(width: ancho, height: altura) else { return }
        encabezado.frame.size = CGSize(width: ancho, height: altura)
        tableView.tableHeaderView = encabezado
    }
    
    private func cargarIngredientes() {
        ingredientes = []
        contentUnavailableConfiguration = nil
        defer { tableView.reloadData() }
        
        guard let contexto = (UIApplication.shared.delegate as? AppDelegate)?.persistentContainer?.viewContext else {
            mostrarErrorDeCarga()
            return
        }
        
        let solicitud: NSFetchRequest<Alimento> = Alimento.fetchRequest()
        solicitud.sortDescriptors = [NSSortDescriptor(key: "fechaVencimiento", ascending: true)]
        
        do {
            let hoy = Date()
            ingredientes = try contexto.fetch(solicitud)
                .map { alimento in
                    (alimento: alimento, estado: EstadoVencimiento.calcular(para: alimento.fechaVencimiento, hoy: hoy))
                }
                .filter { ingrediente in
                    ingrediente.alimento.cantidad > 0 &&
                        (ingrediente.estado == .hoy || ingrediente.estado == .proximo)
                }
            
            if ingredientes.isEmpty {
                var mensaje = UIContentUnavailableConfiguration.empty()
                mensaje.text = "Sin alimentos por vencer"
                mensaje.secondaryText = "Aquí aparecen los alimentos que vencen hoy o en los próximos días."
                contentUnavailableConfiguration = mensaje
            }
        } catch {
            mostrarErrorDeCarga()
        }
    }
    
    private func mostrarErrorDeCarga() {
        var mensaje = UIContentUnavailableConfiguration.empty()
        mensaje.text = "No se pudo cargar la despensa"
        mensaje.secondaryText = "Vuelve a Inicio e intenta abrir la lista de nuevo."
        contentUnavailableConfiguration = mensaje
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        ingredientes.count
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "IngredienteCell", for: indexPath)
        let (alimento, estado) = ingredientes[indexPath.row]
        let unidad = alimento.cantidad == 1 ? "unidad" : "unidades"
        
        let vencimiento: String
        switch estado {
        case .hoy: vencimiento = "Vence hoy"
        case .proximo: vencimiento = "Vence pronto"
        case .lejano: vencimiento = "Vigente"
        case .sinFecha: vencimiento = "Sin fecha registrada"
        case .vencido: vencimiento = "Vencido"
        }
        
        var contenido = cell.defaultContentConfiguration()
        contenido.text = alimento.nombre ?? "Alimento"
        contenido.secondaryText = "\(alimento.cantidad) \(unidad) · \(vencimiento)"
        contenido.textProperties.numberOfLines = 0
        contenido.secondaryTextProperties.numberOfLines = 0
        contenido.secondaryTextProperties.color = UIColor(red: 0.62, green: 0.13, blue: 0.13, alpha: 1)
        cell.contentConfiguration = contenido
        cell.backgroundColor = .clear
        return cell
    }
    
    
    @IBAction func solicitarReceta(_ sender: UIButton) {
        guard !ingredientes.isEmpty else {
            mostrarMensajeReceta(
                "Ingredientes para la receta",
                "No tienes alimentos que venzan hoy o en los próximos tres días."
            )
            return
        }
        
        
        guard let app = UIApplication.shared.delegate as? AppDelegate,
              let cuenta = app.cuentaActiva,
              let contexto = app.persistentContainer?.viewContext else {
            mostrarMensajeReceta("Sesion no disponible", "Vuelve a iniciar sesion e intentalo de nuevo.")
            return
        }
        
        let datos: [IngredienteReceta]
        let perfil: PerfilReceta
        do{
            let solicitud: NSFetchRequest<Alimento> = Alimento.fetchRequest()
            solicitud.sortDescriptors = [NSSortDescriptor(key: "fechaVencimiento", ascending: true)]
            let hoy = Date()
            
            datos = try contexto.fetch(solicitud).compactMap {
                alimento in let estado = EstadoVencimiento.calcular(para: alimento.fechaVencimiento, hoy: hoy)
                
                guard alimento.cantidad > 0, estado != .vencido,
                      let nombre = alimento.nombre?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !nombre.isEmpty else { return nil }
                return IngredienteReceta(
                    nombre: nombre,
                    cantidad: alimento.cantidad,
                    vencePronto: estado == .hoy || estado == .proximo
                )
            }
            
            let consulta = PerfilAlimentario.fetchRequest()
            consulta.fetchLimit = 1
            let guardado = try contexto.fetch(consulta).first
            perfil = PerfilReceta(
                alergias: guardado?.alergias,
                intolerancias: guardado?.intolerancias,
                preferencias: guardado?.preferencias
            )
        } catch {
            mostrarMensajeReceta("No se pudo leer la despensa o el perfil","Vuelve a abrir la pantalla e intentalo de nuevo.")
            return
        }
        

        let configuracionOriginal = sender.configuration
        sender.configuration?.title = "Generando receta…"
        sender.configuration?.showsActivityIndicator = true
        sender.isEnabled = false
        Task { [weak self] in
            defer {
                sender.configuration = configuracionOriginal
                sender.isEnabled = true
            }

            do {
                let sesion = try await ServiciosSupabase.cliente.auth.session
                guard let self, navigationController?.topViewController === self, app.cuentaActiva?.uid == cuenta.uid else { return }
                guard sesion.user.id.uuidString == cuenta.uid else {
                    mostrarMensajeReceta("Sesion no disponible", "Vuelve a iniciar sesion e intetalo de nuevo.")
                    return
                }
                
                let url = ServiciosSupabase.url.appendingPathComponent("functions/v1/recetas-perfil")

                var solicitud = URLRequest(url: url, timeoutInterval: 65)
                solicitud.httpMethod = "POST"
                solicitud.setValue(ServiciosSupabase.clavePublicable, forHTTPHeaderField: "apikey")
                solicitud.setValue("application/json", forHTTPHeaderField: "Content-Type")
            solicitud.setValue("Bearer \(sesion.accessToken)", forHTTPHeaderField: "Authorization")
                solicitud.httpBody = try JSONEncoder().encode(
                    SolicitudReceta(ingredientes: datos, perfil: perfil)
                )

                let (respuesta, metadata) = try await URLSession.shared.data(for: solicitud)
            guard navigationController?.topViewController === self,
                  app.cuentaActiva?.uid == cuenta.uid else { return }
            switch (metadata as? HTTPURLResponse)?.statusCode {
            case 200:
                let receta = try JSONDecoder().decode(Receta.self, from: respuesta)
                performSegue(withIdentifier: "mostrarDetalleReceta", sender: receta)
            case 401:
                mostrarMensajeReceta("Sesion no disponible", "Vuelve a iniciar sesion e intetalo de nuevo.")
            case 422:
                let datos = try? JSONDecoder().decode([String: String].self, from: respuesta)
                let mensaje = datos?["error"] ?? "Revisa las restricciones de tu perfil."
                mostrarMensajeReceta("Restricciones por verificar", mensaje)
            case 503:
                mostrarMensajeReceta("Servicio de recetas no disponible", "Intentalo de nuevo en unos minutos")
            default:
                throw URLError(.badServerResponse)
                }
            } catch {
                guard let self, navigationController?.topViewController === self else { return }
                mostrarMensajeReceta(
                    "No se pudo generar la receta",
                    "Revisa tu conexión y vuelve a intentarlo."
                )
            }
        }
    }


    override func prepare(for segue: UIStoryboardSegue, sender: Any?){
        guard segue.identifier == "mostrarDetalleReceta",
              let detalle = segue.destination as? DetalleRecetaViewController,
              let receta = sender as? Receta else { return }
        
        detalle.receta = receta
    }
    
    private func mostrarMensajeReceta(_ titulo: String, _ mensaje: String) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }
        
}
