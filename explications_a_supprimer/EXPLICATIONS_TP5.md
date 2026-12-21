# TP5 – Réponses + explications (fichier d'étude, à supprimer avant la remise)

> Les fichiers propres à rendre sont `reponses_tp5-1.md` et `reponses_tp5-2.md`. Ici : réponse courte, puis explication avec exemples, puis comment c'est fait dans ton code.

## Vue d'ensemble : le parcours de l'application

```
LoginPage ──(pushReplacement)──► HomePage ──(push)──► CoursesPage
                                    │  ├──(push)──► ProfilePage ──(push + données)──► StudentDetailsPage
                                    │  ├──(push)──► SettingsPage
                                    │  ├──(push)──► AboutPage
                                    │  └──(push)──► MultimediaPage
                                    └──(pushAndRemoveUntil)──► LoginPage   (Déconnexion)
```
Le TP5-1 apprend à **passer d'une page à une autre** et à **envoyer des données**. Le TP5-2 ajoute une page qui utilise des **fonctions du téléphone** (caméra, galerie, micro) avec des permissions.

---
# TP5-1 – Navigation, Drawer, transmission de données

## 1. La pile de routes (Navigator)

**Réponse :** `Navigator` garde une pile de pages. `push` ajoute une page en haut, `pop` retire la page du haut.

**Explication :** imagine une pile d'assiettes. Tu poses une assiette (`push`), tu ne peux reprendre que celle du dessus (`pop`). C'est le principe **LIFO** : dernier arrivé, premier sorti.

| Méthode | Ce qui se passe dans la pile | Utilisé pour |
|---|---|---|
| `push` | on ajoute une page en haut | ouvrir Cours, Profil, Paramètres |
| `pop` | on retire la page du haut | bouton Retour, fermer le Drawer |
| `pushReplacement` | la page du haut est remplacée | Login → Accueil |
| `pushAndRemoveUntil` | on ajoute une page puis on retire les anciennes | Déconnexion |

Exemple de pile quand on va sur les détails d'un étudiant :
```
[ Login ]                         (remplacé par l'accueil, donc plus là)
[ HomePage ]
[ HomePage, ProfilePage ]
[ HomePage, ProfilePage, StudentDetailsPage ]   ← page visible
```
Un `pop` depuis les détails ramène sur ProfilePage.

---
## 2. `Navigator.push` ligne par ligne

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const CoursesPage(),
  ),
);
```
- **`context`** : dit à Flutter *depuis quel endroit de l'arbre* on navigue, pour retrouver le bon `Navigator`.
- **`MaterialPageRoute`** : fabrique la route, avec l'animation de transition Material (glissement sur Android).
- **`builder`** : une fonction qui construit la page de destination. Elle est appelée seulement quand la route est affichée.
- **`const CoursesPage()`** : `const` est possible parce que le constructeur de `CoursesPage` est `const` (pas de paramètre qui change). Ça évite de recréer l'objet pour rien.

**Piège :** `Navigator.pop` n'a pas besoin de la page précédente, il retire juste la route du haut. C'est pour ça que `ElevatedButton(onPressed: () => Navigator.pop(context))` fonctionne dans toutes les pages.

---
## 3. Rendre les cartes de l'accueil cliquables

**Dans ton code :** à l'origine, `_RubriqueCard` n'avait pas de `onTap`. J'ai ajouté un paramètre optionnel :

```dart
class _RubriqueCard extends StatelessWidget {
  const _RubriqueCard({required this.icon, required this.label, this.onTap});
  final VoidCallback? onTap;           // ? : peut être null (Planning, Mes tâches)
  ...
  return GestureDetector(onTap: onTap, child: Container(...));
}
```
- `VoidCallback?` : une fonction sans paramètre ni retour, ou `null`. Si `onTap` est `null`, la carte ne fait rien : c'est le cas de **Planning** et **Mes tâches**, comme le demande le sujet.
- `GestureDetector` détecte le toucher sur toute la carte.

**Pourquoi j'ai enlevé `const` devant la liste des cartes ?** Une liste `const [...]` ne peut contenir que des éléments constants. Une carte avec un `onTap: () { Navigator.push(...) }` n'est pas constante (la fonction utilise `context`). Seules Planning et Mes tâches restent `const _RubriqueCard(...)`.

---
## 4. Le Drawer

**Réponse :** c'est un panneau latéral déclaré dans la propriété `drawer` du `Scaffold`.

**Explication :**
- Dès que le `Scaffold` a un `drawer`, l'`AppBar` affiche tout seul l'icône menu (les trois traits).
- Le contenu est une `ListView` pour pouvoir défiler si le menu est long. `padding: EdgeInsets.zero` colle l'en-tête en haut, sans espace vide au dessus.
- `selected: true` sur « Accueil » le met en couleur, pour montrer la page actuelle.
- `colors` vient de `final colors = Theme.of(context).colorScheme;` au début de `build` : les couleurs de l'en-tête suivent le thème.

### DrawerHeader vs UserAccountsDrawerHeader
| | `DrawerHeader` | `UserAccountsDrawerHeader` |
|---|---|---|
| Contenu | libre (`child`) | prévu pour un compte |
| Propriétés | `child`, `decoration` | `accountName`, `accountEmail`, `currentAccountPicture` |
| Quand | en-tête personnalisé (logo, texte) | profil utilisateur avec nom, mail, photo |

### Pourquoi `Navigator.pop(context)` avant le `push` ?
```dart
onTap: () {
  Navigator.pop(context);                         // 1. ferme le Drawer
  Navigator.push(context, MaterialPageRoute(...)); // 2. ouvre la page
},
```
Flutter traite le Drawer ouvert comme un élément qu'on peut retirer avec `pop`. Sans ce premier `pop`, la nouvelle page s'ouvre par-dessus un Drawer encore ouvert. Quand on revient avec Retour, on retrouve le Drawer ouvert.

### Le Divider et « À propos »
`const Divider()` trace une ligne de séparation. J'ai placé : Accueil, Mes cours, Mon profil, Espace multimédia, À propos, Paramètres, **Divider**, Déconnexion. Le Divider sépare les pages de l'action « sortir ».

### Déconnexion : `pushAndRemoveUntil`
```dart
Navigator.pushAndRemoveUntil(
  context,
  MaterialPageRoute(builder: (context) => const LoginPage()),
  (route) => false,
);
```
Le 3ᵉ paramètre est un **prédicat** : Flutter l'appelle pour chaque page de la pile et garde la page si la réponse est `true`. Avec `(route) => false`, **aucune** page n'est gardée : la pile est vidée et seul le Login reste. Le bouton Retour ne ramène donc pas à l'accueil.

**Important :** c'est une **simulation**. Il n'y a pas de session, pas de jeton, rien n'est effacé. On change juste de page.

---
## 5. StatefulWidget et SettingsPage

**Réponse :** les interrupteurs ont une valeur qui change, donc la page doit être `StatefulWidget`.

**Explication :**
```dart
SwitchListTile(
  title: const Text('Notifications'),
  value: _notificationsEnabled,                          // ce qu'on affiche
  onChanged: (value) {
    setState(() => _notificationsEnabled = value);       // ce qu'on fait au clic
  },
)
```
1. L'utilisateur touche l'interrupteur, Flutter appelle `onChanged` avec la **nouvelle** valeur (`true` ou `false`).
2. `setState` met la variable à jour et demande une reconstruction.
3. `build()` est relancé : `value` prend la nouvelle valeur, donc l'interrupteur change, et le texte « Activées / Désactivées » aussi.

Sans `setState`, la variable change mais rien ne bouge à l'écran.

**Le mode compact :** `padding: EdgeInsets.all(_compactMode ? 8 : 20)` est un opérateur ternaire (`condition ? si_vrai : si_faux`). Quand `_compactMode` change, la carte est redessinée avec le nouveau padding.

**3ᵉ interrupteur (`_showExtraInfo`) :**
```dart
if (_showExtraInfo)
  const Padding(padding: ..., child: Text('Ces paramètres sont stockés ...')),
```
Un `if` dans une liste de widgets (*collection if*) : le widget n'existe dans la liste que si la condition est vraie.

### Pourquoi les valeurs reviennent à zéro quand on rouvre la page ?
Les variables vivent dans l'objet `State`. Quand tu fais Retour, la page est retirée de la pile et son `State` est **détruit**. En la rouvrant, Flutter crée un **nouveau** `State` avec les valeurs initiales (`true` et `false`). Rien n'est enregistré sur le disque. Pour garder les valeurs, il faudrait un stockage persistant (`shared_preferences`, vu plus tard).

---
## 6. Transmission de données

**Réponse :** une page reçoit des valeurs par les **paramètres de son constructeur**.

```dart
class StudentDetailsPage extends StatelessWidget {
  final String studentName;
  final String program;

  const StudentDetailsPage({
    super.key,
    required this.studentName,
    required this.program,
  });
  ...
  Text(studentName), Text(program)
}
```
- **`final`** : la valeur est donnée une fois à la création et ne change plus.
- **`this.studentName`** : raccourci Dart qui copie le paramètre dans le champ.
- **`required`** : l'appelant **doit** donner la valeur, sinon le code ne compile pas. On ne peut pas oublier une donnée.
- **`{ }`** : paramètres **nommés**, on écrit `studentName: '...'`, plus lisible qu'une position.

**Côté appelant (ProfilePage) :**
```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const StudentDetailsPage(
      studentName: 'Sara El Amrani',
      program: 'Informatique',
    ),
  ),
);
```
Le sujet dit « Transmettez les valeurs de ProfilePage à la place » : j'ai donc repris le nom et la filière affichés dans le profil (Sara El Amrani, Informatique) et pas ceux de l'exemple du PDF (Intelligence Artificielle). Comme ça les deux pages montrent les mêmes données.

**Pourquoi `StatelessWidget` ?** La page ne modifie rien, elle affiche ce qu'elle reçoit. Pas d'état, donc pas besoin de `State`.

**Pourquoi `const` marche ici ?** Les deux valeurs sont des textes écrits directement dans le code, donc connus à la compilation. Si elles venaient d'une variable (`nom`), il faudrait enlever `const`.

---
## 7. Intégration : le Login vers l'accueil

**Dans ton code :** la page Login a une méthode `_submit` appelée par le bouton.
```dart
void _submit() {
  if (_formKey.currentState!.validate()) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomePage()),
    );
  } else {
    setState(() => _autoMode = AutovalidateMode.onUserInteraction);
  }
}
```
- **`pushReplacement`** : le Login est remplacé par HomePage dans la pile. Le bouton Retour de l'accueil ne ramène donc plus au formulaire.
- Si le formulaire est invalide, rien ne change de page, les messages d'erreur s'affichent.
- **Ce n'est pas une authentification** : on ne vérifie que la forme des champs. N'importe quel email valide et mot de passe de 8 caractères passe. La vraie vérification sera faite avec un serveur dans un TP suivant.

---
## 8. Parcours de test (ce que tu dois savoir montrer)

1. Login : email vide, email sans `@`, mot de passe de 4 caractères, messages d'erreur.
2. Valeurs valides : on arrive sur l'accueil.
3. Drawer : l'en-tête montre « Étudiant EMSI » et `etudiant@emsi.ma`.
4. Mes cours, puis Retour.
5. Mon profil, puis Voir les détails : le nom et la filière sont ceux du profil.
6. Paramètres : activer/désactiver, la carte « État des paramètres » change.
7. Retour à l'accueil, rouvrir Paramètres : les valeurs sont revenues au départ (nouveau `State`).
8. Déconnexion : on retombe sur le Login, et Retour ne ramène pas à l'accueil.
9. Fenêtre étroite et Chrome : la grille passe de 3 à 2 colonnes sous 600 px.

---
## 9. Bonus

**A – AboutPage :** page `StatelessWidget` avec le nom (EMSI Connect), la version pédagogique, une description et un bouton Retour (`Navigator.pop`). Entrée « À propos » ajoutée dans le Drawer.

**B – Modifier le nom du profil (non fait dans le projet, mais à savoir expliquer) :**
1. Passer `ProfilePage` en `StatefulWidget` : le nom devient une variable `String _name`.
2. Un bouton « Modifier le nom » ouvre un `AlertDialog` avec un `TextField` et un `TextEditingController`.
3. Au clic sur « Valider », on fait `setState(() => _name = controller.text)`.
4. On passe `_name` à `StudentDetailsPage(studentName: _name, ...)`, qui n'est donc plus `const`.
```dart
showDialog(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Modifier le nom'),
    content: TextField(controller: controller),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
      TextButton(
        onPressed: () {
          setState(() => _name = controller.text.trim());
          Navigator.pop(context);       // ferme le dialogue
        },
        child: const Text('Valider'),
      ),
    ],
  ),
);
```
Le dialogue est lui aussi une route : on le ferme avec `Navigator.pop`. Il ne faut pas oublier de libérer le contrôleur avec `dispose()`.

---
# TP5-2 – Multimédia (caméra, galerie, micro, permissions)

## 1. Les notions avant de coder

- **Permission :** autorisation donnée par le système (Android, iOS) pour accéder à une ressource sensible (micro, caméra, photos). L'application doit expliquer pourquoi elle en a besoin, et **accepter un refus** sans planter.
- **Plugin :** un paquet Flutter qui donne accès à du code natif (Kotlin, Swift) de la plateforme.

| Plugin | Rôle | Dans le code |
|---|---|---|
| `image_picker` | prendre/choisir une image | `ImagePicker().pickImage(source: ...)` |
| `record` | enregistrer un fichier audio | `AudioRecorder().start / stop` |
| `audioplayers` | lire un fichier audio | `AudioPlayer().play(...)` |
| `permission_handler` | demander les autorisations | `Permission.microphone.request()` |

**Pourquoi un téléphone réel ?** Une caméra et un micro dépendent du matériel. Sur Chrome, la caméra peut marcher selon le navigateur, et l'enregistrement est désactivé par le code du sujet. L'émulateur n'a souvent pas de vraie caméra.

---
## 2. Installer les dépendances et configurer les permissions

```
flutter pub add image_picker
flutter pub add record
flutter pub add audioplayers
flutter pub add permission_handler
flutter pub get
```
Ces commandes ajoutent les 4 lignes dans `pubspec.yaml`, sous `dependencies`.

**Android** (`android/app/src/main/AndroidManifest.xml`), avant `<application>` :
```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```
Sans cette ligne, Android refuse l'accès au micro, même si l'utilisateur dit oui. La caméra via `image_picker` ouvre l'**application caméra** du téléphone : pas besoin de la permission `CAMERA`.

**iOS** (`ios/Runner/Info.plist`) : trois clés `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSMicrophoneUsageDescription`. Chaque clé contient la phrase qu'iOS montre à l'utilisateur pour expliquer **pourquoi** l'application demande la permission. Sans elles, l'application plante sur iPhone.

**Piège :** après avoir ajouté un plugin, il faut **arrêter complètement** l'application et refaire `flutter run`. Le hot reload ne recharge pas le code natif, sinon on obtient `MissingPluginException`.

---
## 3. Le code de MultimediaPage, étape par étape

### L'état de la page
```dart
final ImagePicker _picker = ImagePicker();
final AudioRecorder _recorder = AudioRecorder();
final AudioPlayer _player = AudioPlayer();
XFile? _image;          // la photo choisie, ou null
String? _audioPath;     // le chemin du fichier audio, ou null
bool _recording = false;  // true pendant l'enregistrement
bool _busy = false;       // true pendant une opération en cours
```
**Pourquoi Stateful ?** Quatre valeurs changent pendant l'utilisation. À chaque changement, `setState` redessine la page (image qui apparaît, bouton qui passe de Enregistrer à Arrêter).

### `_message` : afficher un SnackBar sans risque
```dart
void _message(String text) {
  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
```
Le test `mounted` évite d'utiliser `context` si la page n'existe plus.

### `_chooseImage` : photo ou galerie
```dart
final XFile? selected = await _picker.pickImage(source: source, imageQuality: 75);
if (!mounted) return;
if (selected == null) { _message('Sélection annulée.'); }
else { setState(() => _image = selected); }
```
- `source` vaut `ImageSource.camera` (nouvelle photo) ou `ImageSource.gallery` (image existante).
- `imageQuality: 75` compresse l'image (qualité 75 sur 100) pour qu'elle soit moins lourde.
- `XFile?` : le `?` signifie que le résultat peut être `null`, c'est le cas si l'utilisateur ferme la caméra ou la galerie sans choisir.
- `await` : le téléphone ouvre une autre application (caméra) et rend la main plus tard. Le programme attend **sans bloquer l'interface**.

### `try / catch / finally` et `_busy`
```dart
setState(() => _busy = true);
try { ... }
catch (e) { _message('Impossible de récupérer l’image : $e'); }
finally { if (mounted) setState(() => _busy = false); }
```
- `catch` : attrape les erreurs (permission refusée, pas de caméra, plugin en panne). L'application affiche un message au lieu de planter.
- `finally` : s'exécute **toujours**, même après un `return` ou une erreur. Il remet `_busy` à `false`, sinon les boutons resteraient bloqués.
- `_busy` : désactive les boutons (`onPressed: _busy ? null : ...`, un `onPressed` à `null` grise le bouton) et affiche la `LinearProgressIndicator`. Ça évite deux clics qui lanceraient deux opérations en même temps.

### `mounted` : la question classique
Pendant un `await`, l'utilisateur peut avoir quitté la page. Si on appelle ensuite `setState` ou `context`, Flutter signale une erreur. `if (!mounted) return;` règle ça : « si la page n'existe plus, j'arrête ».

### `_startRecording` : les étapes dans l'ordre
```dart
if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
  final status = await Permission.microphone.request();   // 1. demander la permission
  if (!status.isGranted) { _message('Microphone non autorisé.'); return; }
}
if (!await _recorder.hasPermission()) { ...; return; }    // 2. double vérification
if (kIsWeb) { _message('Enregistrement à tester sur Android/iOS.'); return; }
final path = '${Directory.systemTemp.path}/question_emsi.m4a';   // 3. où écrire le fichier
await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
if (mounted) setState(() => _recording = true);           // 4. le bouton devient « Arrêter »
```
- Les `return` dans le `try` ne bloquent pas le `_busy` : le `finally` s'exécute quand même.
- `!kIsWeb &&` vient **avant** `Platform.isAndroid` : sur le Web, `Platform` n'existe pas et provoquerait une erreur.
- `Directory.systemTemp` : dossier temporaire du téléphone. Le fichier peut être supprimé par le système, ce n'est pas un stockage permanent.
- `AudioEncoder.aacLc` : format de compression audio, donne un fichier `.m4a`.

### `_stopRecording` et `_playAudio`
```dart
final path = await _recorder.stop();           // stop retourne le chemin du fichier
setState(() { _recording = false; _audioPath = path; });

await _player.stop();                          // arrête une lecture éventuelle
await _player.play(DeviceFileSource(_audioPath!));   // lit le fichier local
```
`DeviceFileSource` : source audio qui est un **fichier sur le téléphone** (par opposition à une URL). Le `stop()` avant `play()` évite de superposer deux lectures si on clique deux fois. Le `!` après `_audioPath` dit « je sais qu'il n'est pas null » (on a testé juste avant).

### `dispose`
```dart
@override
void dispose() {
  _recorder.dispose();
  _player.dispose();
  super.dispose();
}
```
Le micro et le lecteur sont des ressources du système. Si on ne les libère pas, le micro peut rester occupé et la mémoire fuit. `super.dispose()` en dernier.

### L'affichage (`build`)
- `ListView` avec `padding: 16` : la page peut défiler.
- `Wrap(spacing: 8, runSpacing: 8)` : place les deux boutons côte à côte, et les passe à la ligne si l'écran est étroit (une `Row` déborderait).
- `if (_image != null) kIsWeb ? Image.network(...) : Image.file(File(...))` : l'image n'apparaît que si elle existe. Sur le Web le chemin est une URL (`Image.network`), sur mobile c'est un fichier (`Image.file`).
- `ElevatedButton.icon` : bouton avec icône. Le même bouton sert à **démarrer et arrêter** : `_recording ? _stopRecording : _startRecording`, l'icône et le texte changent aussi.
- `if (_audioPath != null) OutlinedButton.icon(...)` : le bouton Écouter n'apparaît qu'après un enregistrement.

---
## 4. Les questions de compréhension

**Pourquoi Stateful ?** Parce que `_image`, `_audioPath`, `_recording`, `_busy` changent et il faut redessiner l'écran.

**`ImageSource.camera` vs `gallery` ?** `camera` ouvre l'appareil photo pour une **nouvelle** photo ; `gallery` ouvre la galerie pour une image **déjà** enregistrée.

**Pourquoi `XFile?` ?** Parce que l'utilisateur peut annuler. Dans ce cas il n'y a pas de fichier, donc `null`. Le type nullable oblige le programmeur à traiter ce cas (`if (selected == null)`), sinon le code ne compile pas.

**`mounted` après un `await` ?** Vérifier que la page est toujours là avant d'utiliser `setState` ou `context`.

**`dispose` sur AudioRecorder et AudioPlayer ?** Libérer le micro et la mémoire quand on quitte la page.

**Permission refusée vs définitivement refusée ?**
| | Refusée (`denied`) | Définitivement refusée (`permanentlyDenied`) |
|---|---|---|
| Situation | l'utilisateur a dit non cette fois | l'utilisateur a refusé avec « Ne plus demander » (ou 2 refus sur Android) |
| Peut-on redemander ? | oui, `request()` ouvre à nouveau la fenêtre | non, Android/iOS n'affichent plus la fenêtre |
| Que faire ? | redemander plus tard | proposer d'ouvrir les réglages avec `openAppSettings()` |

```dart
final status = await Permission.microphone.request();
if (status.isPermanentlyDenied) {
  // afficher un message + un bouton qui appelle openAppSettings()
}
```
On n'ouvre **pas** les réglages automatiquement : on laisse l'utilisateur choisir en cliquant sur un bouton.

---
## 5. Erreurs fréquentes (et celles qu'on a rencontrées)

| Erreur | Cause | Solution |
|---|---|---|
| `MissingPluginException` | plugin natif non chargé | arrêt complet puis `flutter run` |
| Micro refusé | manifest ou Info.plist manquant | vérifier la déclaration et les réglages du téléphone |
| Pas de caméra sur l'émulateur | pas de matériel | téléphone réel ou galerie |
| `Image.file` ne marche pas sur Chrome | pas de fichiers locaux sur le Web | `Image.network` (déjà fait avec `kIsWeb`) |
| Audio perdu après redémarrage | dossier temporaire | stockage persistant, vu dans un autre TP |
| `Espace insuffisant sur le disque` (errno 112) | disque C: plein | libérer de la place, `flutter clean`, supprimer `~/.gradle/caches` |
| `build.gradle.kts` : `Unresolved reference 'compilerOptions'` | blocs `android {}` et `kotlin {}` mis dans le fichier **racine** `android/build.gradle.kts` | les mettre dans `android/app/build.gradle.kts` |

---
## 6. Bonus (idées à savoir expliquer)

- **Effacer l'image :** `TextButton(onPressed: () => setState(() => _image = null), child: Text('Effacer'))`, affiché seulement si `_image != null`.
- **Nom et taille du fichier :** `_image!.name` donne le nom. La taille est asynchrone : `final size = await _image!.length();`.
- **Compteur de durée :** un `Timer.periodic(Duration(seconds: 1), ...)` qui incrémente une variable avec `setState`. Il faut l'annuler dans `dispose` et à l'arrêt.
- **Empêcher de quitter pendant l'enregistrement :** `PopScope` (ou arrêter l'enregistrement dans `dispose`).
- **Permission définitivement refusée :** voir `openAppSettings()` plus haut.

---
## Ce que j'ai modifié dans le projet (résumé TP5)

| Fichier | Modification |
|---|---|
| `home_page.dart` | imports, `colors`, Drawer complet, `onTap` sur Mes cours et Mon profil, `_RubriqueCard` avec `onTap` |
| `login_page.dart` | `pushReplacement` vers `HomePage` dans `_submit` |
| `profile_page.dart` | bouton « Voir les détails » |
| `settings_page.dart` | **nouveau**, 3 interrupteurs |
| `student_details_page.dart` | **nouveau**, paramètres `required` |
| `about_page.dart` | **nouveau**, bonus A |
| `multimedia_page.dart` | **nouveau**, image, audio, permissions |
| `pubspec.yaml` | 4 plugins |
| `AndroidManifest.xml` | permission `RECORD_AUDIO` |
| `Info.plist` | 3 textes d'autorisation |

---
## À retenir en 6 lignes
1. `push` ajoute une page, `pop` la retire, la pile est LIFO.
2. Drawer : `pop` d'abord (fermer), `push` ensuite (ouvrir).
3. `pushReplacement` : plus de retour possible vers la page remplacée. `pushAndRemoveUntil((r) => false)` : on vide toute la pile.
4. Données entre pages : paramètres du constructeur avec `required`.
5. Après un `await` : toujours `if (!mounted) return;`.
6. Ressources (micro, lecteur, contrôleurs) : toujours libérées dans `dispose`.
