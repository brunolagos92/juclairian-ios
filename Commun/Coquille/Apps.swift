import UIKit
import WebKit

/// PASSER LA MAIN À UNE AUTRE APP JUCLAIRIAN, à la demande de la page (15/12/2026 — « il faudrait aussi pouvoir
/// accéder directement à l'item dans Vela », Bruno, depuis Hora ; il a choisi que ça s'ouvre DANS L'APP VELA, pas
/// dans Hora). Une app qui reçoit une adresse à son schéma (`juclairian-<app>://<domaine>/<chemin>`, les
/// `CFBundleURLTypes` de `project.yml`) ouvre la page du site au même chemin (`CoquilleController.ouvrir`) — le même
/// chemin que les widgets d'Orla et d'Imago.
///
/// **Le contrat avec la page** (`juclairian`, `src/echeances.html`, `lienVela`) :
/// - la page garde un LIEN ORDINAIRE du site (`/voyages/…`). Elle voit le canal
///   `window.webkit.messageHandlers.juclairianApp` (absent : un navigateur, ou une app construite avant ce canal —
///   le lien ouvre alors la page là où l'on est) et y envoie `{ app: "vela", chemin: "/voyages/…" }` au toucher ;
/// - la coquille ouvre `juclairian-vela://<domaine><chemin>`. ⚠️ Si iOS ne trouve pas l'app (pas installée, ou
///   construite avant son schéma), la page s'ouvre ICI, dans la vue : le toucher n'est jamais sans effet.
/// Toutes les apps ont le canal ; seule une page qui le demande s'en sert. Jamais dans une extension
/// (`UIApplication.shared` y est interdit) : ce fichier est dans `Commun/Coquille`, propre aux apps.
final class Apps: NSObject, WKScriptMessageHandler {
    static let canal = "juclairianApp"
    private var site: String?
    private weak var vue: WKWebView?

    /// Branche le canal sur la vue. `site` : le domaine dont les pages ont le droit de demander — et le seul qu'on
    /// ouvre.
    func brancher(_ vue: WKWebView, site: String?) {
        self.site = site
        self.vue = vue
        vue.configuration.userContentController.add(self, name: Apps.canal)
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        // ⚠️ Seule une page du site, dans le cadre principal, peut demander ; l'app est un mot en minuscules, le chemin
        // un chemin du MÊME site (« / » en tête, jamais « // », qui viserait un autre domaine).
        guard message.frameInfo.isMainFrame, let site = site, message.frameInfo.securityOrigin.host == site,
              let corps = message.body as? [String: Any],
              let app = corps["app"] as? String, app.range(of: "^[a-z]+$", options: .regularExpression) != nil,
              let chemin = corps["chemin"] as? String, chemin.hasPrefix("/"), !chemin.hasPrefix("//"),
              let ailleurs = URL(string: "juclairian-\(app)://\(site)\(chemin)"),
              let ici = URL(string: "https://\(site)\(chemin)") else { return }
        DispatchQueue.main.async {
            UIApplication.shared.open(ailleurs, options: [:]) { [weak self] ouvert in
                if !ouvert { self?.vue?.load(URLRequest(url: ici)) }
            }
        }
    }
}
