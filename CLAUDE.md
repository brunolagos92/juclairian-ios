# juclairian-ios — les apps iPhone, iPad et Mac

Les apps natives des outils Juclairian, distribuées en **TestFlight interne** (pas d'App Store, donc
pas de revue d'Apple à chaque version). Chacune est une **coquille** qui ouvre le site, plus une
**extension de partage** quand quelque chose se partage vers elle (Hora n'en a pas). Le code de l'app (écrans, logique, données) **n'est pas ici** : il est sur le
site, dans `juclairian` (Vela, Orla, Hora…) et `juclairian-app` (Patrimonia, Numeria, Livria). Un push
sur le site est dans l'app aussitôt ; ce dépôt ne change que quand l'enveloppe change.

## Ce qui vit ici

| Où | Quoi |
|---|---|
| `project.yml` | Le projet, décrit pour **XcodeGen**. Le `.xcodeproj` est généré, jamais commité. |
| `Commun/Coquille` | L'app : une vue web sur `JuclairianDepart` (Info.plist), liens externes dehors, dialogues du site ; le canal **`juclairianEcran`** qui garde l'écran allumé à la demande de la page (`Ecran.swift`) ; le canal **`juclairianApp`** qui passe la main à une autre app (`Apps.swift`). |
| `Commun/Partage` | L'extension de partage : ouvre `JuclairianPartage` (Info.plist), `{url}` = le lien partagé. Elle pose le canal **`juclairianPartage`** : le site y voit qu'il est dans la feuille (il retire son menu) et y envoie `{ fini: true, texte }` quand tout est écrit — la fenêtre le montre, puis se ferme ; ou `{ titre: true }` pour DEMANDER le titre de la page partagée, que la fenêtre lit depuis le téléphone (Amazon refuse sa page aux serveurs, pas à un iPhone) et rend dans `window.juclairianTitrePartage`. `{texte}` dans l'adresse reçoit le texte joint au lien, sans ses adresses. Contrat avec le site : `nav.html` (`partageFini`) et `orla-lectures.html` (`titreParLApp`) dans `juclairian`. |
| `Commun/Web` | Ce que les deux partagent — dont la connexion unique (`Identifiants.swift`, canal **`juclairianIdentifiants`**). ⚠️ Rien qui appelle `UIApplication.shared` : interdit dans une extension. |
| `Apps/OrlaWidgets` | Les **widgets** d'Orla (ci-dessous). |
| `Apps/<App>` | Ce qui est propre à une app : son icône (1024 px, **sans canal alpha** — App Store refuse). Ses réglages (adresses, permissions) sont dans `project.yml` ; les `Info.plist` en sont générés dans `Plists/`, jamais commités. |
| `.github/workflows/construire.yml` | Compile à chaque push ; signe et envoie dans TestFlight si la clé d'API est posée. À la main, le champ « apps » n'en vise que certaines (vide : toutes). |
| `.github/workflows/diagnostic.yml` | À la main seulement : construit Orla (Release, simulateur), lit le paquet de son extension de widgets, l'installe dans un simulateur et rend ce qu'iOS en voit (inscription, journal, plantages). Ne signe ni n'envoie rien. |
| `fastlane/Fastfile` | La signature et l'envoi. `match` crée une fois le certificat de distribution et les profils App Store, et les garde **chiffrés dans la branche `signature`** — jamais à la main, jamais fusionnée dans `main`. |

**Une app de plus** = une cible et son extension dans `project.yml`, un dossier `Apps/<App>` avec son
icône (1024 px, RGB sans alpha — tirée de celle du site, `scripts/suivi.mjs` de `juclairian`), une ligne
dans `APPS` du `Fastfile`, son schéma dans l'étape « Compiler » de `construire.yml` — et **sa fiche App
Store Connect créée à la main par Bruno** (Apps → + → Nouvelle app, nom « <App> Juclairian », identifiant
`com.juclairian.<app>`), une fois que la construction a déclaré l'identifiant. D'ici là, la construction
envoie les autres et dit laquelle attend. La fiche créée, on relance **en ne visant qu'elle** (Actions → Construire →
Run workflow, champ « apps » : `Kaba` ; ou `gh api repos/brunolagos92/juclairian-ios/actions/workflows/construire.yml/dispatches
-f ref=main -f 'inputs[apps]=Kaba'`) : les autres ne reçoivent pas une version identique (« Il va y avoir 37 pour
chaque ? », Bruno, 12/12/2026). ⚠️ Un push qui ne change que la construction peut porter `[skip ci]` dans son
message : sans lui, il renvoie toutes les apps ; la relance visée qui suit le met à l'épreuve. Rien dans `Commun/` ne doit nommer une app.

**Les apps** : **Orla** (`/orla/`, partage → `/orla/ajouter-lieu/`, et ses widgets), **Vela** (`/voyages/`, partage →
`/ajouter-lieu/`, le choix du voyage puis de la Réserve ou de la journée), **Hora** (`/echeances/`, sans
extension : aucune page de Hora ne reçoit un lien ; ni photo ni position, donc aucune phrase de permission)
**Imago** (`/photos/`, la photothèque — 11/11/2026 ; sans extension : celle d'ici ne reçoit que des liens, pas
des photos ; une phrase de permission pour l'appareil photo, que le sélecteur d'iOS propose au dépôt ; icône : `iconeImago`)
**Kaba** (`/courses/`, les courses — 12/12/2026 ; sans extension, ni photo ni position ; icône : `iconeKaba`, son alpha
ôté ; elle déclare ses domaines, comme Hora, pour s'ouvrir sans réseau : « Kaba hors réseau » ci-dessous)
et **Numeria** (`https://numeria.juclairian.com/`, son propre site, dépôt `juclairian-app` ; sans extension ;
son import CSV passe par le sélecteur de fichiers, sans appareil photo) et **Electra**
(`http://100.112.244.82:8321/` — elle ne tourne que sur le Mac de Bruno, que l'iPhone joint par **Tailscale** ;
d'où l'exception ATS `NSAllowsArbitraryLoadsInWebContent`, propre à sa cible ; son code n'est dans aucun dépôt).
Leur icône vient de `scripts/suivi.mjs` (`icone`, `iconeOrla`, `iconeHora`) : celle de Hora sort en RGBA
opaque, l'alpha s'ôte sans rien changer à l'image. Celle de Numeria vient de `numeria/assets/icon.svg`
(`juclairian-app`), rendue en 1024 px par Chromium **sans son arrondi** (`rx="40"` ôté du fond) : iOS pose
son propre masque, un arrondi dessiné laisserait ses coins. Celle d'Electra est la sienne (la maison et l'éclair,
servie par Electra à `/icone.svg`, que Bruno a collée) : gardée dans `Apps/Electra/icone.svg`, sans l'arrondi de
son fond, car son code n'est dans aucun dépôt.

## Les widgets d'Orla (30/10/2026)

« Un petit widget par onglet », « pas les 7 : Repas, Recettes, Séries », « seulement l'icône et le nom »
(Bruno). L'extension **`OrlaWidgets`** (`Apps/OrlaWidgets/Widgets.swift`, `com.juclairian.orla.widgets`) en
porte trois, petits et carrés, **sans aucune donnée** : un tap ouvre l'app sur
`juclairian-orla://juclairian.com/orla/<onglet>/` (`JuclairianOrla` + le chemin). Orla déclare ce schéma
(`CFBundleURLTypes`) ; la coquille reçoit l'adresse (`onOpenURL`) et charge **la page du site au même chemin**,
jamais un autre domaine (`CoquilleController.ouvrir`) — y compris quand le widget lance l'app. Chaque tap est une
demande neuve : il ramène à l'onglet même si l'on a navigué depuis. Un onglet de plus = une ligne `Onglet` et
un type `Widget` de plus dans le fichier ; son `genre` ne change jamais (un widget posé le garde). ⚠️ Depuis
iOS 17, un widget sans `containerBackground` n'affiche qu'une erreur : le fond passe par `fond(_:)`. ⚠️⚠️ **Le nom et la
description d'un widget sont des chaînes toutes faites**, jamais un littéral à trou (`"… \(x)"`) : WidgetKit le
reçoit comme un texte formaté et **plante** (« Formatted text for `description` is not supported ») quand iOS
lui demande ses widgets — et l'app **manque à la galerie**, sans autre signe (build 25 : l'iPhone redémarré n'y
a rien fait ; la cause n'a été lue que par `diagnostic.yml`, dans le journal du simulateur).

## Le widget d'Imago (11/11/2026)

« On n'a pas plus simple que ouvrir l'app, cliquer sur télé, lancer sur la télé ? » (Bruno). L'extension
**`ImagoWidgets`** (`Apps/ImagoWidgets/Widgets.swift`, `com.juclairian.imago.widgets`) porte un petit carré
« Sur la télé », sur le modèle exact de ceux d'Orla : sans donnée, un tap ouvre l'app sur
`juclairian-imago://juclairian.com/photos/?lancer=tele` (`JuclairianImago` + `?lancer=tele`) ; la coquille charge
la page du site au même chemin, et c'est **la page** qui lance la télé en arrivant (`juclairian`, `src/photos.html`,
`lancerTele`). Les mêmes pièges que pour Orla : chaînes toutes faites, `containerBackground`.

## Lancer une app sur la télé (Imago, 11/11/2026)

« Aucun moyen de lancer l'app de la TV depuis l'iPhone ? » (Bruno). Une page web ne peut pas parler à la télé
(LG webOS : `wss://<adresse>:3001`, certificat signé par elle-même, que Safari refuse) ; la coquille, si
(`Commun/Coquille/Tele.swift`). Une app le peut quand son Info.plist porte `JuclairianTele` à vrai, avec
`NSLocalNetworkUsageDescription` et `NSAppTransportSecurity → NSAllowsLocalNetworking`. La coquille ne décide
rien : **le contrat** est en tête de `Tele.swift` — la page envoie `{ action: "lancer", adresse, app }` sur le
canal `juclairianTele` et reçoit l'évènement `juclairian:tele` (`connexion`, `accord`, `lancee`, `erreur`). Elle
ne se connecte qu'à une adresse IPv4 **privée**, à la demande d'une page du site. La télé demande son accord une
fois, à l'écran ; sa clé est gardée dans l'app. ⚠️ **En veille, la télé ne répond pas** (« télé en veille, cela ne
fonctionne pas », Bruno) : la coquille essaie plusieurs fois pendant 40 s et tente de la **réveiller** par un paquet
« Wake-on-LAN » adressé à elle seule, avec l'adresse matérielle apprise lors d'un lancement allumée (réglage de la
télé « Activer via Wi-Fi »). La forme diffusée à tout le réseau demande un droit accordé par Apple
(`com.apple.developer.networking.multicast`) : non demandé à ce jour.
⚠️ Écrit sans télé ni Mac : le protocole est recopié d'aiowebostv 1.0.2, la mise au point se fait avec Bruno.

## Garder l'écran allumé (toutes les apps, 17/11/2026)

« C'est possible de bloquer la mise en veille de l'iPhone qui regarde une recette ? Avec bouton sur la recette
commencer/finir » (Bruno, qui cuisine avec l'app Orla). Le verrou d'écran du web (`navigator.wakeLock`) n'est pas
sûr dans une vue web d'app ; iOS a un réglage fait pour ça, `UIApplication.shared.isIdleTimerDisabled`
(`Commun/Coquille/Ecran.swift`). La coquille ne décide rien : **le contrat** est en tête d'`Ecran.swift` — la page
envoie `{ allume: true }` ou `{ allume: false }` sur le canal **`juclairianEcran`** (une page du site, cadre
principal seulement). ⚠️ **La veille revient d'elle-même** à chaque nouvelle page de la vue (`didCommit` →
`Ecran.relacher`), et quand iOS a fermé la page : une page partie sans dire « fini » ne laisse pas l'iPhone allumé.
Toutes les apps ont le canal (rien à déclarer dans l'Info.plist) ; seule une page qui le demande s'en sert — à ce jour
le bouton « Commencer · Finir » d'une recette (`juclairian`, `src/orla-recettes.html`), qui prend le verrou du
navigateur hors de l'app.

## Passer la main à une autre app (toutes les apps, 15/12/2026)

« Il faudrait aussi pouvoir accéder directement à l'item dans Vela » (Bruno, depuis Hora), qui a choisi que la ligne
s'ouvre **dans l'app Vela**. Le canal **`juclairianApp`** (`Commun/Coquille/Apps.swift`, le contrat en tête) : la
page envoie `{ app: "vela", chemin: "/voyages/…" }` (une page du site, cadre principal ; l'app en minuscules, le chemin
du même site) ; la coquille ouvre `juclairian-<app>://<domaine><chemin>`, que l'app visée sert comme un widget
(`ouvrir`). ⚠️ **Si iOS ne trouve pas l'app** (pas installée, ou construite avant son schéma), la page s'ouvre **ici**,
dans la vue : le toucher n'est jamais sans effet. La page garde un lien ordinaire du site : hors de l'app, ou dans une
app d'avant le canal, il ouvre la page là où l'on est. **Vela déclare `juclairian-vela`** (`project.yml`). À ce jour,
seule Hora s'en sert (`juclairian`, `src/echeances.html`, `lienVela`) ; une app de plus à viser = son schéma dans
`project.yml`.

## Une seule connexion pour toutes les apps (12/12/2026)

« Je voudrais un SSO sur les apps parce que ça me redemande le mot de passe à chacune », puis « Si je suis connecté à
n'importe quelle app ça vaut connexion pour les autres » (Bruno). Chaque app et chaque extension a **sa** mémoire web :
la session ouverte dans Hora n'existait pas pour Orla, ouverte 44 secondes plus tard sur le même iPad. Ce qu'elles
partagent : un groupe du **trousseau**, `$(DEVELOPMENT_TEAM).com.juclairian.identifiants` — le droit
`keychain-access-groups` de la cible, et la même valeur dans la clé `JuclairianTrousseau` de son Info.plist
(`project.yml`). Les profils App Store de l'équipe permettent `DKUFT47Y46.*` : aucune capacité à déclarer chez Apple.

`Commun/Web/Identifiants.swift` (app et extension) pose le canal **`juclairianIdentifiants`**, avec réponse
(`WKScriptMessageHandlerWithReply` : `postMessage` rend une promesse). **Le contrat** est en tête du fichier : la page
de connexion du site (`juclairian`, `src/connexion.html`) y **range** l'adresse et le mot de passe après une connexion
réussie, les **demande** quand elle n'a pas de session, les fait **oublier** sur un refus de la base ou « Me
déconnecter ». Seule une page du site de l'app, en HTTPS, dans le cadre principal, est entendue. Les identifiants et
pas la session : la base change la clé de renouvellement à chaque usage, deux apps sur une même session se
périmeraient l'une l'autre. L'élément est **synchronisé** par le trousseau iCloud : un appareil connecté vaut pour
les autres du même compte Apple. Une app sans la clé `JuclairianTrousseau` (Electra, qui n'a pas ce compte) n'a pas
le canal. **Une app de plus** = le droit et la clé, comme les autres.

## Kaba hors réseau (12/12/2026)

« Fais une app Kaba » (Bruno), après la connexion unique : l'icône Safari de Kaba n'avait pas accès au trousseau. Mais
Kaba sert **au magasin**, où le réseau manque : sur Safari, la page s'ouvre sans réseau par le **service worker** du
site (`juclairian`, `courses.md`, « Hors réseau »). Une vue web d'app **n'a pas de service worker**, sauf sur les
domaines que son Info.plist déclare dans **`WKAppBoundDomains`** (au plus 10) — et la coquille, qui demande la page
d'ouverture au site sans cache, n'aurait rien eu à montrer. Kaba déclare donc `juclairian.com` et la base ;
`Site.vue` (`Commun/Web/Dialogues.swift`) pose alors `limitsNavigationsToAppBoundDomains` : la vue ne navigue que sur
eux, le reste s'ouvre dehors comme partout. Le service worker sert la page **réseau d'abord** : en ligne, la livraison
du jour arrive toujours. ⚠️ Écrit sans appareil : la preuve est l'app ouverte **en mode avion**, après une première
ouverture en ligne (qui installe le service worker). **Hora aussi** depuis le 28/12/2026 (« Hora est
incroyablement long à charger », Bruno, au Vietnam) : là, le service worker sert la page **depuis l'appareil d'abord**, et
une livraison du site s'y voit à l'ouverture **suivante** (`juclairian`, `echeances.md`, « L'ouverture : l'appareil
d'abord »). **Vela aussi** depuis le 02/01/2027 (« c'est normal que la page Vela se recharge souvent ? », Bruno, au Vietnam : iOS ferme
la page en arrière-plan, et chaque retour la redemandait au réseau) : la préparation d'un voyage et la liste viennent de l'appareil, le
journal reste réseau d'abord (`juclairian`, `app.md`, « L'OUVERTURE DE VELA : L'APPAREIL D'ABORD »). La preuve que
`.reloadIgnoringLocalCacheData` n'écarte pas le service worker : dans les journaux de Netlify du 31/12/2026, Hora redemande sa page **au
même instant** que ses données — elle était donc déjà affichée. Les autres apps ne déclarent rien : rien ne change pour elles.

## Les notifications (Electra, 28/10/2026)

« Je veux juste les notifs » (Bruno), pour Electra d'abord ; puis « la possibilité pour toutes les apps. Après
j'utilise ou pas » : **toutes** les apps peuvent les recevoir. Une app les reçoit quand son Info.plist porte
`JuclairianNotifications` à vrai, et son `project.yml` le droit `aps-environment: production` ; le `Fastfile`
déclare la capacité chez Apple pour chaque app de `APPS` (`CAPACITES`) et s'assure que le profil la porte. ⚠️ Une
app ne reçoit que ce qu'un serveur lui ENVOIE : l'app donne le jeton, le site (ou Electra) envoie — la même clé
APNs, « Team Scoped », sert à toutes. La coquille (`Commun/Coquille/Notifications.swift`)
demande l'autorisation, s'inscrit auprès d'Apple, et **remet le jeton à la page** — elle ne décide rien
d'autre. Toucher une notification ouvre l'app, rien de plus (« pourquoi faire ? je veux juste les notifs »).

**Le contrat, pour le site qui envoie** (Electra : son code est sur le Mac de Bruno, hors de tout dépôt) :
- la page trouve `window.juclairianNotifications = { jeton, sujet, environnement }` en s'ouvrant, et
  l'évènement `juclairian:notifications` quand le jeton arrive après elle. Elle l'envoie à son serveur, qui
  garde **un jeton par iPhone** — une liste sans doublon, pas « le dernier » : le jeton de Valérie aurait
  remplacé celui de Bruno (29/10/2026) — et envoie à chacun ;
- le serveur notifie par **APNs**, en HTTP/2 : `POST https://api.push.apple.com/3/device/<jeton>` (production :
  TestFlight y passe), en-têtes `apns-topic: <sujet>` (`com.juclairian.electra`), `apns-push-type: alert`,
  `authorization: bearer <JWT>` — JWT ES256, `kid` = l'identifiant de la clé APNs, `iss` = l'équipe
  `DKUFT47Y46`, `iat` = maintenant, à refaire au moins toutes les heures. Corps :
  `{"aps":{"alert":{"title":"…","body":"…"},"sound":"default"}}`. Une réponse **410** : le jeton est mort, l'oublier ;
- la **clé APNs** (`.p8`, créée par Bruno : developer.apple.com → Clés → Apple Push Notifications service)
  reste sur la machine qui envoie. Jamais dans un dépôt, jamais dans une session.

## Consignes

- ⚠️ **La page d'ouverture ne vient jamais du cache** — sauf Hora et Vela, que leur service worker sert depuis l'appareil (« Kaba hors réseau ») (`Coquille.swift`, 11/11/2026 : Imago, une seule page,
  montrait celle de sa première ouverture trois livraisons plus tard) : `.reloadIgnoringLocalCacheData` au
  lancement, `reloadFromOrigin()` au geste de rafraîchissement. Quand Bruno dit que l'app n'a pas la livraison,
  on lit **les journaux de Netlify** (ce que l'app demande vraiment) avant toute hypothèse.

- **Pas de Mac ici** : on ne compile pas dans la session. La seule preuve qu'un changement se construit
  est le passage de `construire.yml` sur GitHub — on ne dit pas « ça marche » avant de l'avoir lu.
- **Ici, on pousse SANS demander** : « oui, pousse sans me demander sur juclairian-ios » (Bruno,
  27/10/2026), après six allers-retours pour mettre la construction au point. C'est propre à CE dépôt
  — les autres gardent leur règle. Mais on ne revient vers Bruno qu'avec un résultat : l'app dans
  TestFlight, ou ce qui bloque vraiment et ce qu'il doit faire. Et on pousse peu : les minutes macOS
  de GitHub comptent dix fois sur un dépôt privé — un essai doit être sûr avant de partir.
- **La signature est manuelle en Release, et c'est voulu.** La signature automatique de Xcode a
  échoué six fois sur la machine de GitHub (profil de développement exigé, profils recréés à chaque
  passage, l'app et son extension qui se disputent leur création). Une app de plus = ses identifiants
  dans `APPS` du `Fastfile`, et `PROVISIONING_PROFILE_SPECIFIER: match AppStore <identifiant>` en
  Release dans `project.yml`. Le mot de passe de `signature` est tiré de la clé d'API : changer de
  clé = supprimer la branche, la construction suivante recrée tout.
- **Ce qui a fait passer le premier envoi** (Orla, build 10, 27/10/2026 — dix essais) :
  - **Le SDK de l'année obligatoire** : Apple refuse tout envoi construit avec un SDK plus ancien. D'où
    `runs-on: macos-26` à l'époque ; macos-15 donnait Xcode 16.4 (essai 9, signé puis rejeté). ⚠️ **Depuis le
    15/12/2026, `runs-on: xcode-27`** : Apple prévient sur chaque envoi (ITMS-90725, « Starting April 2027 … must
    be built with the iOS 27 SDK or later ») — un avertissement, l'envoi passe, mais en avril il bloquera. L'image
    `macos-26` de GitHub s'arrête à Xcode 26.6 ; Xcode 27 est servi sur son image à part, **`xcode-27`** (macOS 27,
    mêmes outils). À l'automne suivant, même geste : lire les mails d'App Store Connect sur le build, puis la liste
    des images de GitHub (`actions/runner-images`, son README) pour l'étiquette de l'Xcode suivant.
  - **Les identifiants (bundle ID) doivent exister chez Apple** : le `Fastfile` déclare ceux qui
    manquent. La signature automatique se contentait du joker « XC Wildcard ».
  - **La fiche de l'app dans App Store Connect se crée À LA MAIN**, une fois par app : l'API d'Apple
    ne le permet pas. Orla y porte le nom « Orla Juclairian » (le nom public doit être unique sur
    tout l'App Store ; sous l'icône, c'est `CFBundleDisplayName` qui s'affiche). Une app de plus =
    demander à Bruno de la créer, avec son identifiant, AVANT le premier envoi.
  - **TestFlight interne** : être propriétaire du compte ne suffit pas, il faut un groupe interne
    avec Bruno dedans (fait pour Orla, distribution automatique).
- ⚠️ **Ce que Bruno fait dans App Store Connect, il le fait** — la fiche, puis son groupe de test
  interne. Le lui rappeler une fois qu'il a dit « fait » suppose qu'il ne l'a pas fait (« évidemment
  c'est fait. Pourquoi toujours supposer ce genre de choses ? », 28/10/2026). On ne lui dit que ce
  qu'on ne peut pas faire soi-même, une fois.
- **La session de l'extension est la sienne**, comme celle de chaque app — mais une autre app connectée suffit
  depuis le 12/12/2026 : voir « Une seule connexion pour toutes les apps ».
- Le reste de la doctrine (proposer avant de faire, ne pas supposer, mesurer) est celle des autres
  dépôts : `juclairian-app/AGENTS.md`, `juclairian/CLAUDE.md`.
