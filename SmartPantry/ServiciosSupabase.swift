import Foundation
import Supabase

@MainActor
enum ServiciosSupabase {
    static let url = URL(string: "https://krarxeijuzicywhydfli.supabase.co")!
    static let clavePublicable = "sb_publishable_6Sp66pRpTzyRAT21M6ngDA_tn68CG9Z"
    static let cliente = SupabaseClient(supabaseURL: url, supabaseKey: clavePublicable)
}
