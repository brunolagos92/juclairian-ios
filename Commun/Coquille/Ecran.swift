import UIKit
import WebKit

/// GARDER L'ÉCRAN ALLUMÉ, à la demande de la page (17/11/2026 — « c'est possible de bloquer la mise en veille de
/// l'iPhone qui regarde une recette ? Avec bouton sur la recette commencer/finir », Bruno ; il cuisine avec l'app
/// Orla). Le verrou d'écran du web (`navigator.wakeLock`) n'est pas sûr dans une vue web d'app ; iOS a, lui, un
/// réglage fait pour ça : `UIApplication.shared.isIdleTimerDisabled`. La coquille ne décide RIEN : la page dit quand
/// commencer et quand finir.
///
/// **Le contrat avec la page** (`juclairian`, `src/orla-recettes.html`, « Commencer · Finir ») :
/// - elle voit le canal `window.webkit.messageHandlers.juclairianEcran` (absent : on n'est pas dans l'app — elle
///   prend alors le verrou du navigateur) et y envoie `{ allume: true }` pour garder l'écran allumé,
///   `{ allume: false }` pour rendre la veille ;
/// - ⚠️ la veille revient D'ELLE-MÊME dès qu'une autre page s'ouvre dans la vue (`relacher`, appelé par la coquille
///   à chaque page) : une page partie sans dire « fini » ne laisse pas l'iPhone allumé pour rien.
/// Toutes les apps ont le canal ; seule une page qui le demande s'en sert. Jamais dans une extension
/// (`UIApplication.shared` y est interdit) : ce fichier est dans `Commun/Coquille`, propre aux apps.
final class Ecran: NSObject, WKScriptMessageHandler {
    static let canal = "juclairianEcran"
    private var site: String?

    /// Branche le canal sur la vue. `site` : le domaine dont les pages ont le droit de demander.
    func brancher(_ vue: WKWebView, site: String?) {
        self.site = site
        vue.configuration.userContentController.add(self, name: Ecran.canal)
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        // ⚠️ Seule une page du site, dans le cadre principal, peut demander : pas un cadre venu d'ailleurs.
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == site,
              let corps = message.body as? [String: Any], let allume = corps["allume"] as? Bool else { return }
        DispatchQueue.main.async { UIApplication.shared.isIdleTimerDisabled = allume }
    }

    /// Une autre page s'ouvre : la veille revient.
    static func relacher() {
        DispatchQueue.main.async { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
