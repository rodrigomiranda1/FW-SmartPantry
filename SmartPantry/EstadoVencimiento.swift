import Foundation

enum EstadoVencimiento {
    case sinFecha
    case vencido
    case hoy
    case proximo
    case lejano

    private static let diasDeAviso = 3
    
    static func esRecordatorioValido(
        _ fecha: Date,
        para vencimiento: Date?,
        hoy: Date = .now,
        calendario: Calendar = .current
    ) -> Bool {
        guard let vencimiento else { return false }
        return fecha > hoy && fecha < calendario.startOfDay(for: vencimiento)
    }

    static func fechaRecordatorio(
        para vencimiento: Date?,
        hoy: Date = .now,
        calendario: Calendar = .current,
        incluirProximos: Bool
    ) -> Date? {
        let inicioDeHoy = calendario.startOfDay(for: hoy)
        guard let vencimiento,
              calendario.startOfDay(for: vencimiento) > inicioDeHoy,
              let diaDelAviso = calendario.date(byAdding: .day, value: -diasDeAviso,
                                               to: calendario.startOfDay(for: vencimiento)),
              let fechaProgramada = calendario.date(bySettingHour: 9, minute: 0, second: 0, of: diaDelAviso) else {
            return nil
        }

        if fechaProgramada > hoy { return fechaProgramada }
        guard incluirProximos,
              let estaManana = calendario.date(bySettingHour: 9, minute: 0, second: 0, of: inicioDeHoy),
              let manana = calendario.date(byAdding: .day, value: 1, to: inicioDeHoy) else { return nil }
        let fechaCercana = max(estaManana, hoy.addingTimeInterval(5))
        return fechaCercana < manana ? fechaCercana : nil
    }

    static func calcular(para fecha: Date?, hoy: Date = .now, calendario: Calendar = .current) -> Self {
        guard let fecha else { return .sinFecha }

        let inicioDeHoy = calendario.startOfDay(for: hoy)
        let diaDeVencimiento = calendario.startOfDay(for: fecha)
        guard let dias = calendario.dateComponents([.day], from: inicioDeHoy, to: diaDeVencimiento).day else {
            return .sinFecha
        }

        switch dias {
        case ..<0: return .vencido
        case 0: return .hoy
        case 1...diasDeAviso: return .proximo
        default: return .lejano
        }
    }
}
