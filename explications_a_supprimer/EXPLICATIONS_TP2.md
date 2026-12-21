# TP2 – Réponses + explications (fichier d'étude, à supprimer avant la remise)

> Le fichier propre à rendre est `reponses_tp2.md`. Ici : réponse courte, puis explication avec exemples, puis comment c'est fait dans ton code.

## L'idée centrale du TP2 : partager l'espace et superposer

Le TP1 empilait des widgets. Le TP2 ajoute deux outils :
- **partager l'espace** dans une `Row` ou une `Column` (`Expanded`, `Flexible`) ;
- **superposer** des widgets les uns sur les autres (`Stack`, `Align`, `Positioned`).

Et il apprend à **décorer** un widget avec `Container` et `BoxDecoration`.

---
## 1. Améliorer les rubriques : Container + BoxDecoration

**Réponse :** on remplace la couleur simple du `Container` par une `decoration` avec `BoxDecoration` (couleur, coins arrondis, bordure).

**Explication :**
```dart
Expanded(
  child: Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.blue.shade50,                     // bleu très clair
      borderRadius: BorderRadius.circular(12),        // coins arrondis
      border: Border.all(color: Colors.blue.shade100), // bordure bleu clair
    ),
    child: const Column(
      children: [Icon(Icons.menu_book), SizedBox(height: 8), Text("Mes cours")],
    ),
  ),
)
```
- **`padding: EdgeInsets.all(16)`** : espace de 16 px à l'intérieur, entre le bord de la carte et l'icône/texte. Le sujet demande au moins 12.
- **`BoxDecoration`** : ensemble des réglages visuels d'un `Container`.
- **`BorderRadius.circular(12)`** : tous les coins ont un rayon de 12.
- **`Colors.blue.shade50`** : la couleur bleue dans sa teinte la plus claire (50 = très clair, 900 = très foncé).

**Piège :** un `Container` ne peut pas avoir **à la fois** `color:` et `decoration:` : Flutter donne une erreur. Quand on utilise `decoration`, la couleur se met **dans** le `BoxDecoration`.

**Les espaces :** `SizedBox(width: 12)` entre les deux colonnes et `SizedBox(height: 12)` entre les deux lignes, pour que les cartes ne se touchent pas.

**Dans ton code :** à la fin du semestre, les rubriques sont dans une `GridView.count` (TP4, Partie 7) et plus dans des `Row` avec `Expanded`. La carte `_RubriqueCard` garde pourtant la même `BoxDecoration` du TP2 (bleu très clair, rayon 12, bordure bleu clair, padding 16). L'idée de `Expanded` est remplacée par la grille, qui donne la même largeur à chaque case.

---
## 2. Expanded dans une Row

**Réponse :** `Expanded` donne à son enfant tout l'espace libre de la ligne, et partage cet espace avec les autres `Expanded`.

**Explication :** une `Row` place ses enfants de gauche à droite. Un enfant normal prend sa **taille naturelle**. S'il y a de la place en plus, elle reste vide. `Expanded` dit « prends tout ce qui reste ».

```dart
Row(children: [
  Expanded(child: carteA),   // 50 %
  SizedBox(width: 12),
  Expanded(child: carteB),   // 50 %
])
```
Avec deux `Expanded`, les deux cartes ont la **même largeur**, quel que soit l'écran (téléphone, tablette). La largeur de `SizedBox(width: 12)` est retirée avant le partage.

**`flex` :** par défaut chaque `Expanded` a `flex: 1`. Avec `flex: 2` et `flex: 1`, le premier prend 2/3 de la place et le second 1/3.

**Pourquoi tester sur un écran étroit ?** Sans `Expanded`, si les cartes ont une largeur fixe (par exemple 200), leur somme peut dépasser l'écran et la `Row` déborde. Avec `Expanded`, elles s'adaptent toujours.

---
## 3. Expanded vs Flexible

**Réponse :** `Expanded` force l'enfant à remplir l'espace. `Flexible` avec `FlexFit.loose` le laisse plus petit.

| | `Expanded` | `Flexible(fit: FlexFit.loose)` |
|---|---|---|
| Espace donné | tout l'espace alloué | jusqu'à l'espace alloué |
| L'enfant peut être plus petit ? | non, il est étiré | oui, il garde sa taille naturelle |
| Résultat visuel | cartes de même largeur | cartes de largeur différente |

**Ce qu'on observe :** quand le deuxième `Expanded` devient `Flexible loose`, la deuxième carte rétrécit autour de son contenu (« Planning » seul), tandis que la première prend le reste. Les deux cartes n'ont plus la même largeur. On remet donc deux `Expanded` dans la version finale.

**Astuce :** `Expanded` est un raccourci de `Flexible(fit: FlexFit.tight)`.

---
## 4. La page Profil

**Réponse :** `ProfilePage` est un `StatelessWidget` qui retourne un `Scaffold` avec une `AppBar` « Mon profil » et un `body` en `SingleChildScrollView` + `Padding` + `Column`.

**Explication de l'emboîtement :**
```
Scaffold
 ├ AppBar « Mon profil »
 └ body: SingleChildScrollView        // la page défile si elle est trop haute
          └ Padding (16)              // marge autour de tout
             └ Column                 // empile : bandeau, infos
                 ├ SizedBox(150) → Stack   // bandeau + avatar
                 ├ _InfoTile Nom
                 ├ _InfoTile Filière
                 ├ _InfoTile Niveau
                 └ _InfoTile Email
```
- `crossAxisAlignment: CrossAxisAlignment.stretch` : étire les enfants de la `Column` sur toute la largeur, donc tous les blocs ont la même largeur.
- **Pourquoi Stateless ?** La page affiche des informations fictives qui ne changent pas.

---
## 5. Le bandeau avec Stack

**Réponse :** `Stack` superpose ses enfants : le premier est au fond, les suivants passent par-dessus.

```dart
SizedBox(
  height: 150,
  child: Stack(
    children: [
      Container(height: 110, decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(12))),
      const Align(
        alignment: Alignment.bottomCenter,
        child: CircleAvatar(radius: 45, child: Icon(Icons.person, size: 48)),
      ),
    ],
  ),
)
```
- Le **bandeau** bleu clair fait 110 px de haut, il est en arrière-plan.
- L'**avatar** (rayon 45, donc 90 px de diamètre) est aligné en **bas au centre** de la zone de 150 px : il dépasse du bandeau et en recouvre le bas. C'est l'effet « photo de profil qui chevauche le fond ».
- `Align(alignment: Alignment.bottomCenter)` : place l'enfant en bas, au milieu. `Positioned(bottom: 0, left: 0, right: 0)` ferait presque pareil, mais dans un `Stack` uniquement.

### Pourquoi mettre le Stack dans un SizedBox de hauteur définie ?
Un `Stack` prend la taille de ses enfants non positionnés. Ici le `Container` du fond fait 110, mais l'avatar doit pouvoir descendre jusqu'à 150. Le `SizedBox(height: 150)` donne une **zone de référence** : `Alignment.bottomCenter` place l'avatar au bas de ces 150 px. Sans cette hauteur, le placement n'aurait pas de repère clair.

---
## 6. Les informations : Container avec Padding

```dart
class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});
  final String label;
  final String value;
  ...
  Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.shade100)),
    child: Text('$label : $value'),
  )
}
```
- **Un widget réutilisable :** au lieu de recopier 4 fois le même `Container`, on crée `_InfoTile` qui prend un `label` et une `value`. Si on veut changer l'apparence, on le fait en **un seul** endroit.
- **`_`** devant le nom : la classe est **privée** au fichier (seul `profile_page.dart` peut l'utiliser).
- `'$label : $value'` : interpolation de texte, Dart remplace `$label` et `$value` par leur contenu.
- Les `SizedBox(height: 12)` entre les blocs donnent l'espacement demandé.

**Test provisoire demandé (6) :** remplacer `home: const HomePage()` par `home: const ProfilePage()` dans `main.dart` (avec l'import de `profile_page.dart`) pour voir la page, puis remettre `HomePage`. Dans la version finale du projet, on y accède avec le Drawer et la carte « Mon profil » (TP5).

---
## 7. Les questions de la Partie 4

**Padding vs Container :**
```dart
Padding(padding: EdgeInsets.all(8), child: Text('A'))      // juste un espace
Container(padding: EdgeInsets.all(8), color: ..., child: Text('A'))  // espace + couleur + taille ...
```
`Padding` fait une seule chose (l'espacement). `Container` en fait plusieurs : `padding`, `margin`, `decoration`, `width`, `height`, `alignment`. On choisit `Padding` quand c'est suffisant, `Container` quand on veut aussi décorer ou dimensionner.

**Pourquoi garder `SingleChildScrollView` ?** La `Column` ne défile pas (TP3). Si le contenu dépasse (téléphone petit, paysage, ajout d'informations), l'erreur `RenderFlex overflowed` apparaît. `SingleChildScrollView` rend la page défilante.

**Pourquoi on ne peut pas encore ouvrir le profil en cliquant sur « Mon profil » ?** Il n'y a pas encore de `onTap` sur la carte et la navigation (`Navigator.push`) n'a pas été vue. C'est le TP5-1.

---
## 8. Approfondissement

### Adaptation aux petits écrans
**Tester à 320 px :** dans Chrome, redimensionner la fenêtre, ou utiliser un petit appareil dans l'émulateur. On vérifie qu'aucune bande jaune et noire n'apparaît.

**Ce qui aide :** `Expanded` dans les `Row`, `SingleChildScrollView`, des espaces raisonnables (12 à 16 px), des textes qui peuvent passer à la ligne ou être coupés avec `maxLines` et `overflow: TextOverflow.ellipsis`.

### `mainAxisAlignment` sur une Row de trois icônes
```
spaceBetween :  🔹 ─────── 🔹 ─────── 🔹        (aux bords, espace entre)
spaceAround  :   🔹 ───── 🔹 ───── 🔹           (demi-espace aux bords)
spaceEvenly  :    🔹 ──── 🔹 ──── 🔹            (tous les espaces égaux)
```
- `spaceBetween` : 1ʳᵉ et dernière icône collées aux bords.
- `spaceAround` : espace autour de chaque icône, donc l'espace entre deux icônes est le **double** de celui du bord.
- `spaceEvenly` : tous les espaces (bords compris) sont pareils.

### Analyse de code : Row de deux Container de 200 px
**Problème :** 200 + 200 = 400 px. Sur un téléphone de 360 px de large, la `Row` n'a pas assez de place : erreur `A RenderFlex overflowed by 40 pixels on the right`. Une `Row` ne défile pas et ne rétrécit pas des enfants de taille fixe.

**Solution :**
```dart
Row(children: [
  Expanded(flex: 2, child: Container(height: 80, color: Colors.blue)),
  const SizedBox(width: 10),
  Expanded(flex: 1, child: Container(height: 80, color: Colors.orange)),
])
```
- On enlève `width: 200` : `Expanded` choisit la largeur.
- `SizedBox(width: 10)` : espace horizontal, sans toucher à la hauteur (80).
- `flex: 2` et `flex: 1` : le bleu fait 2/3 et l'orange 1/3.

### Défi : la carte étudiant
Elle utilise tout le TP : `Container` + `BoxDecoration` (fond, bordure, ombre), `Stack` (le logo de l'établissement en haut à droite par-dessus la carte), `Row` (photo à gauche, textes à droite), `Column` (nom, filière, numéro), `Padding` et `SizedBox`. Pour qu'elle reste lisible sur petit écran, le texte est dans un `Expanded` et peut passer à la ligne. *(Cette partie n'est pas faite dans ton projet.)*

---
## 9. Les questions de synthèse (ce qu'il faut savoir dire)

1. **`Expanded`** : prend l'espace libre dans une `Row` ou une `Column`, et le partage selon `flex`.
2. **`Expanded` vs `Flexible loose`** : l'un force à remplir, l'autre laisse l'enfant plus petit.
3. **`Stack`** : superpose des widgets. Le premier est au fond.
4. **`Stack` dans `SizedBox`** : donne une hauteur de référence pour le placement.
5. **`Padding` vs `Container`** : espace seul contre espace + décoration + taille.
6. **`SingleChildScrollView`** : évite le débordement quand le contenu est trop haut.
7. **Pas de navigation au TP2** : les écrans existent mais ne sont pas reliés (TP5).

---
## À retenir en 5 lignes
1. `Row` + `Expanded` = colonnes de même largeur qui s'adaptent à l'écran.
2. `Container` = `padding` + `decoration` (jamais `color` et `decoration` ensemble).
3. `Stack` = superposition, `Align` ou `Positioned` pour placer.
4. Un `Stack` a besoin d'une hauteur repère (`SizedBox`).
5. `Column` ne défile pas : `SingleChildScrollView` pour les petits écrans.
