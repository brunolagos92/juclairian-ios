import Foundation
import Security
import WebKit

/// ⚠️⚠️ UNE SEULE CONNEXION POUR TOUTES LES APPS (12/12/2026 — « Je voudrais un SSO sur les apps parce que ça me
/// redemande le mot de passe à chacune », puis « Si je suis connecté à n'importe quelle app ça vaut connexion pour les
/// autres », Bruno). Chaque app et chaque extension a SA mémoire web (cookies, `localStorage`) : la session ouverte
/// dans Hora n'existait pas pour Orla, ouverte 44 secondes plus tard sur le même iPad. Ce qu'elles partagent, c'est
/// un groupe du TROUSSEAU, commun aux apps de l'équipe : l'adresse et le mot de passe y sont rangés à la connexion, et
/// toute app qui n'a pas de session les y reprend. Synchronisé par le trousseau iCloud : un appareil connecté vaut
/// pour les autres du même compte Apple.
///
/// Les identifiants, pas la session : la base change la clé de renouvellement à chaque usage ; deux apps sur la même
/// session périmeraient chacune celle de l'autre. Chaque app ouvre donc SA session, avec les mêmes identifiants.
///
/// **Le contrat avec la page** (`juclairian`, `src/connexion.html`, « UNE SEULE CONNEXION POUR TOUTES LES APPS ») :
/// `window.webkit.messageHandlers.juclairianIdentifiants.postMessage(…)` rend une PROMESSE —
/// - `{ garder: { email, motDePasse } }` → les range (vrai si c'est fait) ;
/// - `{ demander: true }` → `{ email, motDePasse }`, ou `null` s'il n'y a rien ;
/// - `{ oublier: true }` → les efface (« Me déconnecter », ou des identifiants que la base refuse).
/// Seule une page du site de l'app, en HTTPS, dans le cadre principal, est entendue.
///
/// Le groupe est la clé `JuclairianTrousseau` de l'Info.plist (`project.yml`), le même que le droit
/// `keychain-access-groups` de la cible. Sans la clé (Electra), pas de canal : la page fait comme hors de l'app.
enum Identifiants {
    static let canal = "juclairianIdentifiants"
    private static let service = "com.juclairian.connexion"
    private static let compte = "juclairian"

    static var groupe: String? {
        guard let g = Bundle.main.object(forInfoDictionaryKey: "JuclairianTrousseau") as? String,
              !g.isEmpty, !g.contains("$(") else { return nil }
        return g
    }

    /// Le domaine d'une adresse, même quand elle porte des `{url}` que `URL(string:)` refuse avant iOS 17.
    static func hote(_ adresse: String) -> String? {
        guard let debut = adresse.range(of: "://") else { return nil }
        let reste = adresse[debut.upperBound...]
        let fin = reste.firstIndex(where: { $0 == "/" || $0 == "?" || $0 == ":" }) ?? reste.endIndex
        let h = String(reste[..<fin])
        return h.isEmpty ? nil : h
    }

    private static func requete(_ groupe: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: compte,
         kSecAttrAccessGroup as String: groupe,
         kSecAttrSynchronizable as String: kSecAttrSynchronizableAny]
    }

    static func lire() -> [String: String]? {
        guard let groupe = groupe else { return nil }
        var q = requete(groupe)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultat: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &resultat) == errSecSuccess,
              let donnees = resultat as? Data,
              let valeur = (try? JSONSerialization.jsonObject(with: donnees)) as? [String: String],
              let email = valeur["email"], let motDePasse = valeur["motDePasse"],
              !email.isEmpty, !motDePasse.isEmpty else { return nil }
        return ["email": email, "motDePasse": motDePasse]
    }

    @discardableResult
    static func garder(email: String, motDePasse: String) -> Bool {
        guard let groupe = groupe,
              let donnees = try? JSONSerialization.data(withJSONObject: ["email": email, "motDePasse": motDePasse])
        else { return false }
        oublier()
        var q = requete(groupe)
        q[kSecAttrSynchronizable as String] = true
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        q[kSecValueData as String] = donnees
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }

    @discardableResult
    static func oublier() -> Bool {
        guard let groupe = groupe else { return false }
        let statut = SecItemDelete(requete(groupe) as CFDictionary)
        return statut == errSecSuccess || statut == errSecItemNotFound
    }

    /// Branche le canal sur la vue. `site` : le domaine dont les pages ont le droit de parler au trousseau.
    @MainActor
    static func brancher(_ vue: WKWebView, site: String?) {
        guard groupe != nil, let site = site else { return }
        vue.configuration.userContentController.addScriptMessageHandler(
            CanalIdentifiants(site: site), contentWorld: .page, name: canal)
    }
}

/// Le relais du canal. Il ne retient ni la vue ni sa fenêtre : rien ne se retient en boucle.
@MainActor
private final class CanalIdentifiants: NSObject, WKScriptMessageHandlerWithReply {
    private let site: String
    init(site: String) { self.site = site }

    func userContentController(_ controleur: WKUserContentController, didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        // ⚠️ Seule une page du site, en HTTPS, dans le cadre principal : pas un cadre venu d'ailleurs.
        let origine = message.frameInfo.securityOrigin
        guard message.frameInfo.isMainFrame, origine.protocol == "https", origine.host == site,
              let corps = message.body as? [String: Any] else { return replyHandler(nil, nil) }
        if corps["demander"] != nil {
            return replyHandler(Identifiants.lire(), nil)
        }
        if let garder = corps["garder"] as? [String: Any],
           let email = garder["email"] as? String, let motDePasse = garder["motDePasse"] as? String,
           !email.isEmpty, !motDePasse.isEmpty {
            return replyHandler(Identifiants.garder(email: email, motDePasse: motDePasse), nil)
        }
        if corps["oublier"] != nil {
            return replyHandler(Identifiants.oublier(), nil)
        }
        replyHandler(nil, nil)
    }
}
